extends RefCounted
## Пустынные камни объёмной карты: россыпи булыжников, отдельные камни, плиты и редкие
## валуны — как в каменистой пустыне (слова руководителя от 2026-12-08: «разбросать по
## карте камни как в пустыне»). Камни — только украшение: на правила не влияют, стройке
## не мешают; под дорогой, домом и постройкой их нет.
##
## Формы камней лепит программа по листу форм руководителя (валун с трещиной, слоистая
## глыба, плита, изрытый камень, кремень, кучка булыжников); поверхность — картинки
## assets/terrain/stone_<lime|flint|crust>.png (готовит tools/prepare_nature.gd).
## Где какой камень лежит, решает `spots`; землю, высоты и отрисовку даёт view/land3d.gd.

const Terrain = preload("res://sim/terrain.gd")
const Look = preload("res://view/look.gd")
const Env = preload("res://view/env.gd")

## Породы камня — слои общей картинки: светлый известняк, тёмный кремень, известняк
## в охристой корке.
const LIME := 0
const FLINT := 1
const CRUST := 2
const ART := ["res://assets/terrain/stone_lime.png", "res://assets/terrain/stone_flint.png", "res://assets/terrain/stone_crust.png"]

## Формы. size — длина камня в клетках [от, до] (клетка — около 4 м; камни чуть
## крупнее настоящих, чтобы читались издали); squash — пропорции (длина, высота,
## ширина); rough — насколько изрыт; detail — насколько мелкая сетка; sink — на какую
## долю высоты камень утоплен в песок; beds — слои породы; crack — трещина;
## sharp — гранёный, как сколотый кремень; cobbles — кучка из стольких булыжников.
const SHAPES := [
	{"name": "boulder", "size": [0.52, 0.88], "squash": Vector3(1.0, 0.50, 0.76), "rough": 0.30, "detail": 2, "sink": 0.24, "crack": true, "shadow": true, "far": 400.0},
	{"name": "block", "size": [0.44, 0.68], "squash": Vector3(1.0, 0.52, 0.72), "rough": 0.20, "detail": 2, "sink": 0.20, "beds": 4, "shadow": true, "far": 400.0},
	{"name": "slab", "size": [0.32, 0.50], "squash": Vector3(1.0, 0.22, 0.74), "rough": 0.22, "detail": 1, "sink": 0.25, "shadow": true, "far": 200.0},
	{"name": "stone", "size": [0.19, 0.33], "squash": Vector3(1.0, 0.62, 0.84), "rough": 0.36, "detail": 1, "sink": 0.28, "shadow": true, "far": 160.0},
	{"name": "flint", "size": [0.12, 0.21], "squash": Vector3(1.0, 0.58, 0.72), "rough": 0.30, "detail": 0, "sink": 0.22, "sharp": true, "shadow": true, "far": 110.0},
	{"name": "heap", "size": [0.50, 0.80], "squash": Vector3(1.0, 1.0, 1.0), "rough": 0.20, "detail": 1, "sink": 0.30, "cobbles": 9, "shadow": true, "far": 110.0},
]
## В облегчённой копии кучки (для файла модели) булыжников не больше стольких.
const LIGHT_COBBLES := 6
## Разных камней каждой формы.
const VARIANTS := 3
const BOULDER := 0
const BLOCK := 1
const SLAB := 2
const STONE := 3
const FLINT_SHAPE := 4
const HEAP := 5

## Как часто камень лежит на клетке открытой земли: [на чистом песке, прибавка на
## каменистом поле, прибавка у подножия уступа].
const RATES := {
	HEAP: [0.06, 0.55, 0.60],
	STONE: [0.02, 0.22, 0.30],
	FLINT_SHAPE: [0.03, 0.30, 0.12],
	SLAB: [0.006, 0.07, 0.16],
	BLOCK: [0.003, 0.02, 0.06],
	BOULDER: [0.004, 0.02, 0.04],
}
## Каменистые поля: размер пятен в клетках и какая доля карты ими занята.
const FIELD_SIZE := 17.0
const FIELD_SHARE := 0.36

const SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
" + Env.CLOUD_GLSL + "
uniform sampler2DArray skins : source_color, filter_linear_mipmap, repeat_enable;
uniform bool miniature=false;
uniform vec3 tone = vec3(1.0);
uniform vec3 dust = vec3(0.8, 0.7, 0.5);
uniform float wet_film=0.;
varying vec3 at;
varying vec3 facing;
varying float kind;
varying float rep;
varying float cloud_v;

uniform sampler2D road_map : hint_default_black, filter_linear, repeat_disable;
uniform float road_extent=0.;
void vertex() {
	if(road_extent>0.) {
		vec2 center=MODEL_MATRIX[3].xz;
		vec2 dx=vec2(.16,0.);
		float cleared=textureLod(road_map,center/road_extent,0.).r;
		cleared=max(cleared,textureLod(road_map,(center+dx)/road_extent,0.).r);
		cleared=max(cleared,textureLod(road_map,(center-dx)/road_extent,0.).r);
		cleared=max(cleared,textureLod(road_map,(center+dx.yx)/road_extent,0.).r);
		cleared=max(cleared,textureLod(road_map,(center-dx.yx)/road_extent,0.).r);
		VERTEX*=1.-smoothstep(.7,.95,cleared);
	}
	cloud_v = eretz_cloud_shade(MODEL_MATRIX[3].xz, 0.62);
	at = VERTEX;
	facing = NORMAL;
	kind = INSTANCE_CUSTOM.r;
	rep = INSTANCE_CUSTOM.g;
}

void fragment() {
	// Картинка ложится на камень с трёх сторон — без швов и без развёртки.
	vec3 w = pow(abs(normalize(facing)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 skin = texture(skins, vec3(at.zy * rep, kind)).rgb * w.x
		+ texture(skins, vec3(at.xz * rep, kind)).rgb * w.y
		+ texture(skins, vec3(at.xy * rep, kind)).rgb * w.z;
	// Картинка контрастнее: впадины и трещины темнее.
	skin = mix(vec3(dot(skin, vec3(0.3, 0.5, 0.2))), skin, 1.15);
	skin *= 0.55 + 0.75 * smoothstep(0.25, 0.85, dot(skin, vec3(0.3, 0.5, 0.2)));
	vec3 col = skin * tone * COLOR.rgb;
	// Бока темнее верха — камень читается объёмным и в тени.
	col *= mix(0.74, 1.0, smoothstep(-0.3, 0.7, normalize(facing).y));
	// Камень наполовину в песке: у земли он присыпан, сверху на нём пыль.
	float clear = smoothstep(0.0, 0.16, at.y);
	col = mix(dust * 0.86, col, 0.20 + 0.80 * clear);
	col = mix(col, dust, 0.18 * smoothstep(0.75, 1.0, normalize(facing).y));
	if(miniature){
		float crown=smoothstep(-.3,.88,normalize(facing).y);
		vec3 glaze=mix(vec3(.32,.18,.105),vec3(.67,.436,.245),crown);
		col=mix(col,glaze,.27)*mix(.76,.93,crown);
	}
	ALBEDO = col * cloud_v;
	float film=wet_film*(.59+.41*smoothstep(-.22,.83,normalize(facing).y));
	ALBEDO*=mix(vec3(1.),vec3(.55,.63,.72),film);
	ALBEDO=mix(ALBEDO,vec3(.45,.57,.66),film*.54*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.));
	ROUGHNESS=mix(1.,.092,film);
	SPECULAR=.5+.24*film;
}
"

static var _meshes := {}
static var _skins: Texture2DArray
static var _shader: Shader


## Сетка камня: форма (номер в SHAPES) и вариант (0…VARIANTS-1). Низ камня — на
## высоте 0, длина — 1 (на карте камень растягивается до своего размера).
static func mesh(shape: int, variant: int) -> ArrayMesh:
	var key := shape * 16 + variant % VARIANTS
	if not _meshes.has(key):
		_meshes[key] = _to_mesh(build(shape, variant % VARIANTS))
	return _meshes[key]


## Части сетки камня: вершины, нормали, цвета (затенение у земли), порядок граней.
## light — облегчённая копия для файла модели (view/model_export.gd): та же форма,
## но из самой редкой сетки, а в кучке меньше булыжников.
static func build(shape: int, variant: int, light := false) -> Dictionary:
	var spec: Dictionary = SHAPES[shape]
	if light:
		spec = spec.duplicate()
		spec["detail"] = 0
		if spec.has("cobbles"):
			spec["cobbles"] = mini(int(spec["cobbles"]), LIGHT_COBBLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [spec["name"], variant])
	var parts := {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "order": PackedInt32Array()}
	if spec.has("cobbles"):
		# Кучка: булыжники разного размера, крупные в середине, мелкие по краям.
		for k in int(spec["cobbles"]):
			var away := 0.0 if k == 0 else rng.randf_range(0.16, 0.44)
			var turn := rng.randf() * TAU
			var size := rng.randf_range(0.16, 0.30) * (1.15 if k == 0 else 1.0 - away * 0.8)
			_lump(parts, spec, rng, Vector3(cos(turn) * away, 0.0, sin(turn) * away), size, Vector3(1.0, rng.randf_range(0.55, 0.8), rng.randf_range(0.7, 0.95)), rng.randf() * TAU)
	else:
		_lump(parts, spec, rng, Vector3.ZERO, 1.0, spec["squash"], 0.0)
	return parts


## Один камень: шар, который изрыт, сплющен, уложен слоями и утоплен в землю.
static func _lump(parts: Dictionary, spec: Dictionary, rng: RandomNumberGenerator, at: Vector3, size: float, squash: Vector3, turn: float) -> void:
	var ball := _ball(int(spec["detail"]))
	var dirs: PackedVector3Array = ball[0]
	var faces: PackedInt32Array = ball[1]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.seed = rng.randi()
	noise.frequency = 1.0
	var rough: float = spec["rough"]
	var crack_axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.2), rng.randf_range(-1, 1)).normalized()
	var crack_at := rng.randf_range(-0.25, 0.25)
	var points := PackedVector3Array()
	var top := 0.0
	for d in dirs:
		# Крупные бугры и впадины, поверх — мелкая изрытость.
		var r := 1.0 + rough * 1.4 * noise.get_noise_3dv(d * 0.9) + rough * 0.6 * noise.get_noise_3dv(d * 2.6 + Vector3(7, 3, 5))
		if spec.get("crack", false):
			var off := d.dot(crack_axis) - crack_at
			r *= 1.0 - 0.20 * exp(-off * off / 0.004)
		var p := d * r * 0.5
		p = Vector3(p.x * squash.x, p.y * squash.y, p.z * squash.z)
		if spec.has("beds"):
			# Слоистая глыба: бока идут ступеньками-пластами.
			var beds := float(spec["beds"])
			var layer := floorf((p.y / squash.y + 0.5) * beds)
			var step := 1.0 - 0.07 * fmod(layer, 2.0) - 0.03 * layer / beds
			p.x *= step
			p.z *= step
			p.y = lerpf(p.y, ((layer + 0.5) / beds - 0.5) * squash.y, 0.55)
		points.append(p)
		top = maxf(top, p.y)
	# Утопить в землю: низ срезан плоско, камень стоит на высоте 0.
	var floor_y := -squash.y * 0.5 + squash.y * float(spec["sink"])
	var basis := Basis(Vector3.UP, turn)
	var first: int = parts["verts"].size()
	var high := maxf(top - floor_y, 0.001)
	var sharp: bool = spec.get("sharp", false)
	var placed := PackedVector3Array()
	var middle := Vector3.ZERO
	for p in points:
		var q := Vector3(p.x, maxf(p.y - floor_y, 0.0), p.z)
		placed.append(at + basis * (q * size))
		middle += placed[placed.size() - 1]
	middle /= float(placed.size())
	# Грани смотрят наружу: нормаль — от середины камня, обход — как ждёт движок.
	var turned := PackedInt32Array()
	var outward := PackedVector3Array()
	for t in range(0, faces.size(), 3):
		var ia := faces[t]
		var ib := faces[t + 1]
		var ic := faces[t + 2]
		var n := (placed[ib] - placed[ia]).cross(placed[ic] - placed[ia])
		if n.dot(placed[ia] + placed[ib] + placed[ic] - middle * 3.0) < 0.0:
			var swap := ib
			ib = ic
			ic = swap
			n = -n
		turned.append_array([ia, ic, ib])
		outward.append(n)
	if sharp:
		# Сколотый кремень: у каждой грани свои вершины — рёбра острые.
		for t in range(0, turned.size(), 3):
			var n := outward[t / 3].normalized()
			for k in 3:
				var p := placed[turned[t + k]]
				parts["order"].append(parts["verts"].size())
				parts["verts"].append(p)
				var radial:Vector3=(p-middle).normalized()
				parts["normals"].append(n.lerp(radial,.53*smoothstep(.12,.78,n.dot(radial))).normalized())
				parts["colors"].append(_shade((p.y - at.y) / (high * size)))
		return
	var normals := PackedVector3Array()
	normals.resize(placed.size())
	for t in range(0, turned.size(), 3):
		for k in 3:
			normals[turned[t + k]] += outward[t / 3]
	for i in placed.size():
		parts["verts"].append(placed[i])
		parts["normals"].append(normals[i].normalized() if normals[i].length() > 0.0 else Vector3.UP)
		parts["colors"].append(_shade((placed[i].y - at.y) / (high * size)))
	for i in turned:
		parts["order"].append(first + i)


## Затенение у земли: низ камня темнее, верх светлый.
static func _shade(up: float) -> Color:
	var v := lerpf(0.52, 1.0, smoothstep(0.0, 0.60, up))
	return Color(v, v, v)


## Шар из треугольников: направления вершин и порядок граней.
static func _ball(detail: int) -> Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts := PackedVector3Array([
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)])
	for i in verts.size():
		verts[i] = verts[i].normalized()
	var faces := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for pass_no in detail:
		var mids := {}
		var next := PackedInt32Array()
		for f in range(0, faces.size(), 3):
			var corner := [faces[f], faces[f + 1], faces[f + 2]]
			var mid := []
			for k in 3:
				var a: int = corner[k]
				var b: int = corner[(k + 1) % 3]
				var key := mini(a, b) * 100000 + maxi(a, b)
				if not mids.has(key):
					mids[key] = verts.size()
					verts.append(((verts[a] + verts[b]) * 0.5).normalized())
				mid.append(mids[key])
			next.append_array([corner[0], mid[0], mid[2], corner[1], mid[1], mid[0], corner[2], mid[2], mid[1], mid[0], mid[1], mid[2]])
		faces = next
	return [verts, faces]


static func _to_mesh(parts: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts["verts"]
	arrays[Mesh.ARRAY_NORMAL] = parts["normals"]
	arrays[Mesh.ARRAY_COLOR] = parts["colors"]
	arrays[Mesh.ARRAY_INDEX] = parts["order"]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## Общая краска камней: три картинки поверхности слоями одной текстуры.
static func material() -> ShaderMaterial:
	Env.share()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	if _skins == null:
		var images: Array[Image] = []
		for path: String in ART:
			var img: Image
			if ResourceLoader.exists(path):
				img = (load(path) as Texture2D).get_image()
				if img.is_compressed():
					img.decompress()
			else:
				img = Image.create(64, 64, false, Image.FORMAT_RGB8)
				img.fill(Color(0.8, 0.75, 0.65))
			img.convert(Image.FORMAT_RGB8)
			img.resize(512, 512, Image.INTERPOLATE_BILINEAR)
			img.generate_mipmaps()
			images.append(img)
		_skins = Texture2DArray.new()
		_skins.create_from_images(images)
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("skins", _skins)
	mat.set_shader_parameter("tone", Vector3(Look.STONE_TONE.r, Look.STONE_TONE.g, Look.STONE_TONE.b))
	mat.set_shader_parameter("dust", Vector3(Look.DUST.r, Look.DUST.g, Look.DUST.b))
	return mat


static func _hash(x: int, y: int, salt: int) -> int:
	return absi(((x + salt * 131) * 73856093) ^ ((y - salt * 57) * 19349663) ^ ((x + y + salt) * 83492791))


## Насколько каменисто место (0…1): плавные пятна каменистых полей.
static func stony(x: int, y: int) -> float:
	var fx := x / FIELD_SIZE
	var fy := y / FIELD_SIZE
	var x0 := floori(fx)
	var y0 := floori(fy)
	var tx := smoothstep(0.0, 1.0, fx - x0)
	var ty := smoothstep(0.0, 1.0, fy - y0)
	var corner := func(cx: int, cy: int) -> float: return (_hash(cx, cy, 5) % 1000) / 999.0
	var v: float = lerpf(lerpf(corner.call(x0, y0), corner.call(x0 + 1, y0), tx), lerpf(corner.call(x0, y0 + 1), corner.call(x0 + 1, y0 + 1), tx), ty)
	return smoothstep(1.0 - FIELD_SHARE - 0.12, 1.0 - FIELD_SHARE + 0.12, v)


## Какие камни где лежат. Только на открытой земле (равнина): не на дороге, не под
## домом и постройкой, не на пашне, в лесу, на скале и в воде. У подножия уступов и на
## каменистых полях камней больше. Возвращает список записей
## [форма, вариант, порода, место в клетках (Vector2), длина в клетках, поворот].
static func spots(world: RefCounted) -> Array:
	var w: int = world.width
	var h: int = world.height
	# Подножие уступа: открытая клетка рядом с каменной клеткой другого уровня рядом.
	var foot := PackedByteArray()
	foot.resize(w * h)
	for y in h:
		for x in w:
			if world.terrain[y * w + x] != Terrain.ROCK:
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var n := Vector2i(x + dx, y + dy)
					if world.in_bounds(n) and world.terrain[n.y * w + n.x] == Terrain.PLAIN:
						foot[n.y * w + n.x] = 1
	var out := []
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			if world.terrain[y * w + x] != Terrain.PLAIN or world.has_road(c) or world.has_house(c) or world.building_at(c) != 0:
				continue
			var field := stony(x, y)
			var near := float(foot[y * w + x])
			for shape: int in RATES:
				var rate: Array = RATES[shape]
				var roll := _hash(x, y, 11 + shape * 7)
				if (roll % 10000) / 10000.0 >= rate[0] + rate[1] * field + rate[2] * near:
					continue
				var spec: Dictionary = SHAPES[shape]
				var size: float = lerpf(spec["size"][0], spec["size"][1], ((roll >> 5) % 100) / 99.0)
				var spot := Vector2(x + 0.5 + ((roll >> 9) % 17 - 8) / 20.0, y + 0.5 + ((roll >> 13) % 17 - 8) / 20.0)
				var pick := (roll >> 17) % 100
				var kind := LIME
				if shape == FLINT_SHAPE:
					kind = FLINT
				elif shape == HEAP:
					kind = FLINT if pick < 28 else (CRUST if pick < 40 else LIME)
				elif pick < 12:
					kind = CRUST
				out.append([shape, (roll >> 3) % VARIANTS, kind, spot, size, ((roll >> 21) % 64) / 64.0 * TAU])
	return out

