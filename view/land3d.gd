extends Node3D
## Объёмная карта: та же земля, те же высоты и те же постройки, что в плоском виде,
## но как настоящая объёмная сцена. Камеру можно плавно поворачивать вокруг любой
## точки, наклонять, приближать и отдалять (view/orbit.gd) — как в Caesar IV и
## Desperados III. Высоты берутся из view/relief.gd, правила игры не меняются.
##
## Пока это пробный вид: людей на улицах, погоды и слоёв в нём ещё нет.

const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")
const Orbit = preload("res://view/orbit.gd")
const Build3D = preload("res://view/build3d.gd")
const World = preload("res://sim/world.gd")
const Overlay = preload("res://view/overlay_view.gd")

## Сколько единиц мира в одной единице высоты рельефа: при исходном наклоне холмы
## выглядят той же высоты, что на плоской карте.
const RISE := 0.41
## На сколько частей делится сторона клетки в сетке земли.
const SUB := 5
## Земля режется на куски по столько клеток: видеокарта не рисует то, что за кадром.
const CHUNK := 20
## Точек плоской карты в одной клетке — по ней считаются размеры картинок деревьев.
const PX := 45.25
const SKIRT := 2.5
const PERSON := 1.25
const ALARM_HEIGHT := 1.05
## Откуда светит солнце: сверху-слева при исходном виде, как на макете.
const SUN_FROM := Vector3(-0.62, 0.66, 0.42)
const SUN_COLOR := Color(1.0, 0.95, 0.84)
const SKY_COLOR := Color(0.62, 0.70, 0.86)
const NO_CELL := Vector2i(-1, -1)
const ART_GROUND := "res://assets/terrain/"

const LAND_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform sampler2D extra : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 map_size = vec2(80.0, 80.0);
uniform float level_h = 0.41;
uniform float grid = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
}

void fragment() {
	vec2 g = wp.xz;
	float n1 = texture(noise, g * 0.071).r;
	float n2 = texture(noise, g * 0.233 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise, g * 0.61 + vec2(0.7, 0.2)).r;
	vec2 wob = vec2(n1 - 0.5, n2 - 0.5) * 0.8;
	vec4 c = texture(cover, (g + wob) / map_size);
	vec4 e = texture(extra, (g + wob * 0.35) / map_size);
	vec3 nn = normalize(wn);
	// Настоящий наклон грани (а не сглаженный): по нему видно, где стена.
	vec3 fn = normalize(cross(dFdx(wp), dFdy(wp)));
	fn = fn.y < 0.0 ? -fn : fn;
	float steep = 1.0 - mix(nn.y, fn.y, 0.7);

	// Песок, пучки сухой травы, тень под лесом, зелёная трава.
	vec3 col = texture(sand, g / 8.0).rgb;
	col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))) * vec3(1.08, 1.0, 0.86), 0.45) * 0.96;
	float tuft = smoothstep(0.50, 0.72, e.b * 1.6 + (n3 - 0.5) * 1.1);
	col = mix(col, texture(grass, g / 5.0).rgb * vec3(0.86, 0.92, 0.50), tuft * 0.38);
	col = mix(col, col * vec3(0.74, 0.76, 0.58), smoothstep(0.3, 0.7, c.b));
	float green = smoothstep(0.36, 0.60, c.r + (n2 - 0.5) * 0.3);
	col = mix(col, texture(grass, g / 8.0).rgb * vec3(0.72, 0.88, 0.60), green);
	// Утоптанная земля во дворах и светлая грунтовая дорога.
	col = mix(col, col * vec3(0.95, 0.90, 0.82), smoothstep(0.4, 0.7, e.a) * 0.55);
	float way = smoothstep(0.40, 0.54, e.r + (n3 - 0.5) * 0.16);
	col = mix(col, texture(road, g / 6.0).rgb * vec3(1.10, 1.05, 0.96), way);

	// Камень. Крутые грани — обрыв со слоями породы, пологие — выветренный верх;
	// у подножия — осыпь. На склоне холма крутая грань — кладка подпорной стены.
	float stone = smoothstep(0.22, 0.50, c.g + (n2 - 0.5) * 0.22);
	vec2 face = vec2(abs(fn.x), abs(fn.z)) / (abs(fn.x) + abs(fn.z) + 0.0001);
	face = smoothstep(0.25, 0.75, face);
	float up = wp.y / level_h;
	vec3 crag = texture(cliff, vec2(g.y / 3.2, -up / 3.4)).rgb * face.x + texture(cliff, vec2(g.x / 3.2, -up / 3.4)).rgb * face.y;
	vec3 masonry = texture(wall, vec2(g.y / 1.5, -up / 1.5)).rgb * face.x + texture(wall, vec2(g.x / 1.5, -up / 1.5)).rgb * face.y;
	vec3 top = texture(rock, g / 7.0).rgb;
	// Слои породы: полосы по высоте, чуть наклонённые и рваные.
	float beds = texture(noise, vec2(up * 0.23 + n1 * 0.10 + g.x * 0.004, 0.31 + n2 * 0.03)).r;
	float bed_line = smoothstep(0.42, 0.5, abs(fract(up * 1.9 + n2 * 0.6) - 0.5));
	float side = smoothstep(0.10, 0.34, steep + (n3 - 0.5) * 0.08);
	vec3 mount = mix(top * vec3(1.04, 1.01, 0.95), crag * (0.80 + 0.42 * beds) * (1.0 - 0.16 * bed_line), side);
	// Трава и кустики на пологих полках горы.
	float ledge = (1.0 - smoothstep(0.03, 0.12, steep)) * smoothstep(0.52, 0.68, n2) * smoothstep(0.75, 1.0, c.g);
	mount = mix(mount, texture(grass, g / 5.0).rgb * vec3(0.78, 0.84, 0.50), ledge * 0.55);
	// Осыпь у подножия: мелкий светлый щебень на границе камня и земли.
	float scree = smoothstep(0.22, 0.42, c.g) * (1.0 - smoothstep(0.50, 0.80, c.g));
	mount = mix(mount, top * vec3(0.98, 0.93, 0.84) * (0.9 + 0.2 * n3), scree * (1.0 - side) * 0.7);
	vec3 terrace = mix(mix(col, top, 0.30), masonry * masonry * vec3(1.02, 0.94, 0.78), smoothstep(0.07, 0.22, steep));
	vec3 rocky = mix(mount, terrace, smoothstep(0.35, 0.65, e.g));
	col = mix(col, rocky, stone);

	// Вода.
	float wet = smoothstep(0.40, 0.60, c.a);
	col = mix(col, vec3(0.16, 0.36, 0.48) * (0.9 + 0.2 * n3), wet);
	// Сетка клеток.
	vec2 cell = abs(fract(g) - 0.5);
	col = mix(col, col * 0.62, smoothstep(0.47, 0.495, max(cell.x, cell.y)) * grid);

	ALBEDO = col * COLOR.r;
	ROUGHNESS = mix(1.0, 0.25, wet);
}
"

const PLANT_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec3 light = vec3(1.0, 1.0, 1.0);

void vertex() {
	// Картинка всегда повёрнута лицом к камере, но стоит прямо.
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 front = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x * size.x + vec3(0.0, VERTEX.y * size.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	NORMAL = front;
}

void fragment() {
	vec4 px = texture(art, UV);
	if (px.a < 0.5) {
		discard;
	}
	ALBEDO = px.rgb * COLOR.rgb * light;
}
"

var world: RefCounted
var relief: RefCounted
## Плоская карта: у неё берём картинки деревьев и те же случайные числа клеток.
var map_view: Node2D
var orbit := Orbit.new()
var walkers: Node
var camera: Camera3D
var show_grid := false:
	set(value):
		show_grid = value
		if _land_mat != null:
			_land_mat.set_shader_parameter("grid", 1.0 if value else 0.0)

var _sun: DirectionalLight3D
var _land: Node3D
var _plants: Node3D
var _town: Node3D
var _people: Node3D
var _blocks: Node3D
var _figures := []
var _blocks_key := 0
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _land_mat: ShaderMaterial
var _plant_shader: Shader
var _build_mat: StandardMaterial3D
var _cover: ImageTexture
var _extra: ImageTexture
var _dirty := true
var _land_key := 0
var _cover_key := 0
var _plants_key := 0
## Что уже стоит: ключ постройки -> [узел, состояние].
var _standing := {}
var _meshes := {}
var _mark_key := []


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = Orbit.FOV
	camera.near = 0.5
	camera.far = 900.0
	add_child(camera)
	_sun = DirectionalLight3D.new()
	_sun.light_color = SUN_COLOR
	_sun.light_energy = 1.0
	_sun.shadow_enabled = true
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)
	_sun.look_at_from_position(SUN_FROM * 100.0, Vector3.ZERO)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = SKY_COLOR
	env.ambient_light_energy = 0.5
	var sky := WorldEnvironment.new()
	sky.environment = env
	add_child(sky)
	_land = Node3D.new()
	add_child(_land)
	_plants = Node3D.new()
	add_child(_plants)
	_town = Node3D.new()
	add_child(_town)
	_people = Node3D.new()
	add_child(_people)
	_blocks = Node3D.new()
	add_child(_blocks)
	_mark = MeshInstance3D.new()
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark_mat.no_depth_test = true
	add_child(_mark)

	var shader := Shader.new()
	shader.code = LAND_SHADER
	_land_mat = ShaderMaterial.new()
	_land_mat.shader = shader
	for file in ["sand", "grass", "rock", "cliff", "wall", "road"]:
		_land_mat.set_shader_parameter(file, _art(ART_GROUND + file + ".png"))
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 1020
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	var noise_img := noise.get_seamless_image(256, 256)
	noise_img.generate_mipmaps()
	_land_mat.set_shader_parameter("noise", ImageTexture.create_from_image(noise_img))
	_land_mat.set_shader_parameter("level_h", RISE)
	_land_mat.set_shader_parameter("grid", 1.0 if show_grid else 0.0)
	_plant_shader = Shader.new()
	_plant_shader.code = PLANT_SHADER
	_build_mat = StandardMaterial3D.new()
	_build_mat.vertex_color_use_as_albedo = true
	_build_mat.albedo_color = Color(0.74, 0.73, 0.70)
	_build_mat.roughness = 1.0
	_build_mat.metallic_specular = 0.0
	_build_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


func _art(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(_mark_dirty):
		world.changed.disconnect(_mark_dirty)
	world = new_world
	world.changed.connect(_mark_dirty)
	_dirty = true
	_land_key = 0
	_cover_key = 0
	_plants_key = 0
	_blocks_key = 0
	for key in _standing:
		_standing[key][0].queue_free()
	_standing.clear()


func _mark_dirty() -> void:
	_dirty = true


## Навести взгляд на клетку карты (сразу, без плавного перехода — если snap).
func focus(cell: Vector2i, snap := false) -> void:
	relief.update(world)
	var g := Vector2(cell) + Vector2(0.5, 0.5)
	orbit.goal_target = Vector3(g.x, relief.height_at(g) * RISE, g.y)
	if snap:
		orbit.snap()


## Клетка, на которую смотрит середина экрана.
func seen_cell() -> Vector2i:
	return Vector2i(floori(orbit.goal_target.x), floori(orbit.goal_target.z))


## Точка земли под точкой экрана; Orbit.NO_HIT — мимо карты.
func ground_under(screen: Vector2) -> Vector3:
	var view := get_viewport().get_visible_rect().size
	var r := orbit.ray(screen, view)
	return Orbit.hit(relief, r[0], r[1], RISE, world.width, world.height)


## Клетка под точкой экрана; NO_CELL — мимо карты.
func pick(screen: Vector2) -> Vector2i:
	var p := ground_under(screen)
	if p == Orbit.NO_HIT:
		return NO_CELL
	return Vector2i(clampi(floori(p.x), 0, world.width - 1), clampi(floori(p.z), 0, world.height - 1))


func _process(delta: float) -> void:
	if not visible or world == null:
		return
	if _dirty:
		_dirty = false
		_sync()
	_sync_people()
	orbit.keep_inside(world.width, world.height)
	# Точка, на которую смотрим, лежит на земле — тогда поворот идёт вокруг неё.
	orbit.goal_target.y = relief.height_at(Vector2(orbit.goal_target.x, orbit.goal_target.z)) * RISE
	orbit.step(delta)
	camera.transform = Transform3D(orbit.basis(), orbit.eye())
	_sun.directional_shadow_max_distance = orbit.dist * 2.2 + 30.0


func _sync() -> void:
	relief.update(world)
	var mask := PackedByteArray()
	mask.resize(world.terrain.size())
	for i in world.terrain.size():
		mask[i] = 1 if world.terrain[i] == Terrain.ROCK else 0
	var land_key := hash([world.width, world.height, world.levels, mask])
	if land_key != _land_key:
		_land_key = land_key
		_build_land()
	var cover_key := hash([world.terrain, world.roads, world.occupied, world.houses.keys()])
	if cover_key != _cover_key:
		_cover_key = cover_key
		_build_cover()
		_build_plants()
	_sync_town()
	var blocks_key := hash(world.roads)
	if blocks_key != _blocks_key:
		_blocks_key = blocks_key
		_sync_blocks()


# --- Земля ---

func _build_land() -> void:
	for child in _land.get_children():
		child.queue_free()
	var w: int = world.width
	var h: int = world.height
	var nx := w * SUB + 1
	var ny := h * SUB + 1
	var high := PackedFloat32Array()
	high.resize(nx * ny)
	for j in ny:
		for i in nx:
			high[j * nx + i] = relief.height_at(Vector2(float(i) / SUB, float(j) / SUB)) * RISE
	# Нормали и затенение впадин: точка ниже соседей — темнее (щели, подножия стен).
	var normals := PackedVector3Array()
	normals.resize(nx * ny)
	var shade := PackedFloat32Array()
	shade.resize(nx * ny)
	var far := 3
	for j in ny:
		for i in nx:
			var at := j * nx + i
			var l := high[j * nx + maxi(i - 1, 0)]
			var r := high[j * nx + mini(i + 1, nx - 1)]
			var u := high[maxi(j - 1, 0) * nx + i]
			var d := high[mini(j + 1, ny - 1) * nx + i]
			normals[at] = Vector3((l - r) * SUB * 0.5, 1.0, (u - d) * SUB * 0.5).normalized()
			var around := (high[j * nx + maxi(i - far, 0)] + high[j * nx + mini(i + far, nx - 1)] + high[maxi(j - far, 0) * nx + i] + high[mini(j + far, ny - 1) * nx + i]) * 0.25
			shade[at] = clampf(1.0 - 1.1 * maxf(around - high[at], 0.0), 0.62, 1.0)
	for cy in range(0, h, CHUNK):
		for cx in range(0, w, CHUNK):
			var i0 := cx * SUB
			var j0 := cy * SUB
			var cols := mini(CHUNK, w - cx) * SUB
			var rows := mini(CHUNK, h - cy) * SUB
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var colors := PackedColorArray()
			var order := PackedInt32Array()
			for j in rows + 1:
				for i in cols + 1:
					var at := (j0 + j) * nx + i0 + i
					verts.append(Vector3(float(i0 + i) / SUB, high[at], float(j0 + j) / SUB))
					norms.append(normals[at])
					colors.append(Color(shade[at], 0, 0))
			for j in rows:
				for i in cols:
					var a := j * (cols + 1) + i
					var b := a + 1
					var c := a + cols + 2
					var d := a + cols + 1
					# Диагональ кладём вдоль гребня: так склоны ровнее.
					if absf(verts[a].y - verts[c].y) > absf(verts[b].y - verts[d].y):
						order.append_array([a, b, d, b, c, d])
					else:
						order.append_array([a, b, c, a, c, d])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = order
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = _land_mat
			_land.add_child(node)
	_build_skirt(high, nx, ny)
	_land_mat.set_shader_parameter("map_size", Vector2(w, h))


## Срез земли по краям карты — карта выглядит как макет на столе.
func _build_skirt(high: PackedFloat32Array, nx: int, ny: int) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	var edges := []
	for i in nx - 1:
		edges.append([Vector2i(i, 0), Vector2i(i + 1, 0), Vector3(0, 0, -1)])
		edges.append([Vector2i(i, ny - 1), Vector2i(i + 1, ny - 1), Vector3(0, 0, 1)])
	for j in ny - 1:
		edges.append([Vector2i(0, j), Vector2i(0, j + 1), Vector3(-1, 0, 0)])
		edges.append([Vector2i(nx - 1, j), Vector2i(nx - 1, j + 1), Vector3(1, 0, 0)])
	for e: Array in edges:
		var at := verts.size()
		for p: Vector2i in [e[0], e[1]]:
			var y := high[p.y * nx + p.x]
			verts.append(Vector3(float(p.x) / SUB, y, float(p.y) / SUB))
			verts.append(Vector3(float(p.x) / SUB, -SKIRT, float(p.y) / SUB))
			colors.append(Color(0.52, 0.42, 0.31))
			colors.append(Color(0.30, 0.24, 0.19))
			norms.append(e[2])
			norms.append(e[2])
		order.append_array([at, at + 1, at + 2, at + 2, at + 1, at + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _build_mat
	_land.add_child(node)


## Две картинки «что где лежит», по точке на клетку: шейдер земли сам сглаживает
## границы. cover: трава, камень, лес, вода. extra: дорога, склон холма (там камень —
## подпорная стена), пучки сухой травы, двор под постройкой.
func _build_cover() -> void:
	var w: int = world.width
	var h: int = world.height
	var cover := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var extra := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			var t: int = world.terrain[y * w + x]
			cover.set_pixel(x, y, Color(
				1.0 if t == Terrain.FERTILE or t == Terrain.PASTURE else 0.0,
				1.0 if t == Terrain.ROCK else 0.0,
				1.0 if t == Terrain.FOREST else 0.0,
				1.0 if t == Terrain.WATER or t == Terrain.SEA else 0.0))
			var tuft: float = map_view._tuft(x, y) if t == Terrain.PLAIN else 0.0
			var yard: bool = world.building_at(c) != 0 or world.has_house(c)
			extra.set_pixel(x, y, Color(
				1.0 if world.has_road(c) else 0.0,
				relief.hill_at(Vector2(x + 0.5, y + 0.5)),
				tuft, 1.0 if yard else 0.0))
	if _cover == null or _cover.get_width() != w or _cover.get_height() != h:
		_cover = ImageTexture.create_from_image(cover)
		_extra = ImageTexture.create_from_image(extra)
		_land_mat.set_shader_parameter("cover", _cover)
		_land_mat.set_shader_parameter("extra", _extra)
	else:
		_cover.update(cover)
		_extra.update(extra)


# --- Деревья ---

## Деревья и одиночные маслины — те же, на тех же клетках, что в плоском виде:
## картинки, всегда повёрнутые лицом к камере.
func _build_plants() -> void:
	for child in _plants.get_children():
		child.queue_free()
	var lists := {}
	var objects: Dictionary = map_view._objects
	var trees: Array = map_view._trees
	for y in world.height:
		for x in world.width:
			var c := Vector2i(x, y)
			var t: int = world.terrain[y * world.width + x]
			if (t != Terrain.FOREST and t != Terrain.PLAIN) or world.has_road(c) or world.has_house(c) or world.building_at(c) != 0:
				continue
			var pick: int = map_view._cell_hash(c)
			var spot := Vector2(x + 0.5 + ((pick >> 8) % 13 - 6) / 40.0, y + 0.5 + ((pick >> 12) % 13 - 6) / 40.0)
			if t == Terrain.PLAIN:
				if pick % 1000 < map_view.LONE_OLIVES and objects.has("olive"):
					var v := 0.84 + ((pick >> 20) % 15) / 100.0
					_plant(lists, objects["olive"], pick >> 4, spot, 44.0 + (pick >> 12) % 18, Color(v, v, v * 0.92))
				elif pick % 1000 < map_view.LONE_OLIVES + 9 and not objects.get("cypress", []).is_empty():
					_plant(lists, objects["cypress"], pick >> 4, spot, 26.0 + (pick >> 12) % 8, Color.WHITE)
				continue
			if trees.is_empty():
				continue
			var edge := false
			for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var n: Vector2i = c + side
				if world.in_bounds(n) and world.terrain_at(n) != Terrain.FOREST:
					edge = true
			if pick % 100 < (18 if edge else 5):
				continue
			var kind: String = trees[int(map_view._soft(c, 9.0, 5) * trees.size() * 0.999)]
			if (pick >> 3) % 10 < 2:
				kind = trees[(pick >> 6) % trees.size()]
			var width: float = (56.0 + map_view._soft(c, 6.0, 11) * 30.0 + (pick >> 16) % 10) * (0.78 if edge else 1.0)
			var v := 0.80 + ((pick >> 20) % 21) / 100.0
			var tint := Color(v * (0.94 + ((pick >> 24) % 13) / 100.0), v, v * (0.82 + ((pick >> 27) % 19) / 100.0))
			if (pick >> 5) % 10 < 3:
				_plant(lists, objects[kind], pick >> 7, spot + Vector2(-0.22, -0.22), width * 0.55 * map_view.TREE_KINDS[kind], tint.darkened(0.08))
			if (pick >> 13) % 100 < 9 and not objects.get("olive", []).is_empty():
				_plant(lists, objects["olive"], pick, spot, width * 0.72, tint)
			else:
				_plant(lists, objects[kind], pick, spot, width * map_view.TREE_KINDS[kind], tint)
	for tex: Texture2D in lists:
		var items: Array = lists[tex]
		var quad := QuadMesh.new()
		quad.size = Vector2(1, 1)
		# Картинка стоит на земле: низ ствола — на 10% выше нижнего края.
		quad.center_offset = Vector3(0, 0.40, 0)
		var mat := ShaderMaterial.new()
		mat.shader = _plant_shader
		mat.set_shader_parameter("art", tex)
		mat.set_shader_parameter("light", Vector3(1.04, 1.0, 0.94))
		quad.material = mat
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = quad
		multi.instance_count = items.size()
		for i in items.size():
			multi.set_instance_transform(i, items[i][0])
			multi.set_instance_color(i, items[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Картинки поворачиваются к камере — границы для отсечения берём с запасом.
		node.extra_cull_margin = 4.0
		_plants.add_child(node)


func _plant(lists: Dictionary, variants: Array, pick: int, spot: Vector2, width_px: float, tint: Color) -> void:
	if variants.is_empty():
		return
	var tex: Texture2D = variants[pick % variants.size()]
	var width := width_px / PX
	# Картинка нарисована с наклоном камеры 30°, поэтому настоящая высота больше.
	var height := width * tex.get_height() / tex.get_width() / 0.866
	var at := Vector3(spot.x, relief.height_at(spot) * RISE, spot.y)
	if not lists.has(tex):
		lists[tex] = []
	lists[tex].append([Transform3D(Basis.from_scale(Vector3(width, height, 1.0)), at), tint])


# --- Постройки ---

func _sync_town() -> void:
	var wanted := {}
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		var size: int = Balance.BUILDINGS[type]["size"]
		var grow := 1.0
		if Balance.FIELDS.has(type):
			grow = snappedf(float(b.get("sown", 0.0)), 0.25)
		elif Balance.RAIN_STORES.has(type) or type == "pool":
			grow = 1.0 if int(b.get("stock", 0)) > 0 else 0.0
		wanted["b%d" % id] = [type, size, Vector2i(b["x"], b["y"]), 1, grow]
	for at: int in world.houses:
		var hs: Dictionary = world.houses[at]
		var c := Vector2i(at % world.width, at / world.width)
		if hs["people"] > 0:
			wanted["h%d" % at] = ["house", 1, c, hs["level"], 1.0, (1 if hs["thirst"] > 0 else 0) + (2 if hs["hunger"] > 0 else 0)]
		else:
			wanted["h%d" % at] = ["plot", 1, c, 0, 1.0]
	for key in _standing.keys():
		if not wanted.has(key) or wanted[key] != _standing[key][1]:
			_standing[key][0].queue_free()
			_standing.erase(key)
	for key in wanted:
		if _standing.has(key):
			continue
		var want: Array = wanted[key]
		var type: String = want[0]
		if not Build3D.knows(type):
			continue
		var size: int = want[1]
		var origin: Vector2i = want[2]
		var pick: int = map_view._cell_hash(origin) % 5
		var mesh_key := [type, size, pick, want[3], want[4], 0]
		if not _meshes.has(mesh_key):
			_meshes[mesh_key] = Build3D.build(type, size, pick, want[3], want[4])
		var node := MeshInstance3D.new()
		node.mesh = _meshes[mesh_key]
		node.material_override = _build_mat
		var mid := Vector2(origin) + Vector2(size, size) * 0.5
		node.position = Vector3(mid.x, relief.height_at(mid) * RISE, mid.y)
		if want.size() > 5 and want[5] > 0:
			var sign_key := ["alarm", want[5]]
			if not _meshes.has(sign_key):
				_meshes[sign_key] = Build3D.alarm(want[5] & 1 == 1, want[5] & 2 == 2).mesh()
			var flag := MeshInstance3D.new()
			flag.mesh = _meshes[sign_key]
			flag.material_override = _mark_mat_solid()
			flag.position = Vector3(0, ALARM_HEIGHT, 0)
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(flag)
		_town.add_child(node)
		_standing[key] = [node, want]


var _solid: StandardMaterial3D


func _mark_mat_solid() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _solid


# --- Указатель ---

## Подсветка участка под указателем: квадрат size×size клеток от клетки corner,
## лежит на земле. corner == NO_CELL — убрать.
func show_mark(corner: Vector2i, size: int, color: Color) -> void:
	var key := [corner, size, color]
	if key == _mark_key:
		return
	_mark_key = key
	if corner == NO_CELL:
		_mark.visible = false
		return
	_mark.visible = true
	var steps := size * 2
	var verts := PackedVector3Array()
	var order := PackedInt32Array()
	for j in steps + 1:
		for i in steps + 1:
			var g := Vector2(corner) + Vector2(i, j) * 0.5
			verts.append(Vector3(g.x, relief.height_at(g) * RISE + 0.03, g.y))
	for j in steps:
		for i in steps:
			var a := j * (steps + 1) + i
			order.append_array([a, a + 1, a + steps + 2, a, a + steps + 2, a + steps + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mark_mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	_mark.mesh = mesh
	_mark.material_override = _mark_mat


# --- Люди на улицах, заставы, знаки бед ---

## Кто сейчас идёт по улицам, знает view/walkers_view.gd (walkers); здесь каждому
## ставится объёмная фигурка на его месте пути.
func _sync_people() -> void:
	if walkers == null:
		return
	var list: Array = walkers._walkers
	while _figures.size() < list.size():
		var node := MeshInstance3D.new()
		node.material_override = _build_mat
		_people.add_child(node)
		_figures.append(node)
	for i in _figures.size():
		var node: MeshInstance3D = _figures[i]
		node.visible = false
		if i >= list.size():
			continue
		var walker: Dictionary = list[i]
		var path: Array = walker["path"]
		var k := int(walker["at"])
		if k >= path.size() - 1:
			continue
		var a := Vector2(path[k]) + Vector2(0.5, 0.5)
		var b := Vector2(path[k + 1]) + Vector2(0.5, 0.5)
		var g := a.lerp(b, walker["at"] - k)
		var kind := "goods"
		var cloth := Build3D.TUNIC
		match int(walker["kind"]):
			0: kind = "water_full" if walker["at"] > (path.size() - 1) * 0.5 else "water"
			2:
				kind = "service"
				cloth = Overlay.SERVICE_COLORS.get(walker["service"], Build3D.TUNIC)
			3: kind = "donkey" if walker["donkey"] else ("water_full" if walker["at"] > (path.size() - 1) * 0.5 else "water")
		var key := [kind, cloth]
		if not _meshes.has(key):
			_meshes[key] = Build3D.figure(kind, cloth).mesh()
		node.mesh = _meshes[key]
		var bob := absf(sin(walker["at"] * TAU)) * 0.015
		node.transform = Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)).scaled(Vector3.ONE * PERSON), Vector3(g.x, relief.height_at(g) * RISE + bob, g.y))
		node.visible = true


## Заставы на дорогах.
func _sync_blocks() -> void:
	for child in _blocks.get_children():
		child.queue_free()
	var key := ["roadblock"]
	for i in world.roads.size():
		if world.roads[i] != World.ROADBLOCK:
			continue
		if not _meshes.has(key):
			_meshes[key] = Build3D.roadblock().mesh()
		var c := Vector2(i % world.width + 0.5, i / world.width + 0.5)
		var node := MeshInstance3D.new()
		node.mesh = _meshes[key]
		node.material_override = _build_mat
		# Перекладина встаёт поперёк дороги.
		var along: bool = world.has_road(Vector2i(c) + Vector2i(1, 0)) or world.has_road(Vector2i(c) - Vector2i(1, 0))
		node.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 if along else 0.0), Vector3(c.x, relief.height_at(c) * RISE, c.y))
		_blocks.add_child(node)
