extends RefCounted
## Живая трава объёмной карты: на зелёной земле (плодородная земля и пастбище) стоят
## густые пучки травинок. Ветер карты (view/wind.gd) клонит их в одну сторону, по лугу
## бегут волны порывов, каждая травинка ещё и покачивается сама.
##
## Трава — украшение: на правила не влияет, стройке не мешает (под дорогой, домом и
## постройкой её нет). Где растёт — spots; на карту ставит _build_grass в
## view/land3d.gd. Цвет — в view/look.gd (GRASS_LOW, GRASS_TIP).

const Wind = preload("res://view/wind.gd")
const Look = preload("res://view/look.gd")
const Env = preload("res://view/env.gd")
const Terrain = preload("res://sim/terrain.gd")

## Сколько пучков на зелёной клетке и на клетке рядом с лугом (край луга — реже).
const TUFTS := 30
const EDGE_TUFTS := 8
## Травинок в пучке, разных пучков (форм).
const BLADES := 9
const VARIANTS := 4
## Высота травинки в клетках: от и до; ширина у корня; разлёт пучка.
const TALL := [0.08, 0.17]
const WIDE := 0.017
const SPREAD := 0.075
## Трава собрана кусками карты по столько клеток; дальше FAR клеток от камеры куска
## не видно — там луг показывает сама картинка земли.
const CHUNK := 12
const FAR := 70.0
## Ближе NEAR клеток пучок полный; дальше — облегчённый (травинок меньше, они шире и
## проще) и пучков вдвое меньше: издали разницы не видно, а рисовать впятеро легче.
const NEAR := 26.0
const FAR_BLADES := 5

const SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, world_vertex_coords;
" + Wind.GLSL + Env.CLOUD_GLSL + "
uniform sampler2D court_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 court_size=vec2(1.);
uniform sampler2D road_map : hint_default_black, filter_linear, repeat_disable;
uniform float road_extent=0.;
uniform float plant_clock=-1.;
uniform float plant_sway=1.;
uniform vec3 plant_tone=vec3(1.);
uniform bool plant_debug=false;
uniform bool miniature=false;
uniform vec3 sky_tint=vec3(1.);
uniform vec3 low_color = vec3(0.14, 0.24, 0.04);
uniform vec3 tip_color = vec3(0.42, 0.56, 0.12);
varying float up;
varying float bend;
varying float dampness;
varying float cloud_v;

void vertex() {
	vec2 g = VERTEX.xz;
	VERTEX.y-=.64*textureLod(court_mask,g/court_size,0.).g;
	if(road_extent>0.) VERTEX.y-=.55*textureLod(road_map,g/road_extent,0.).r;
	cloud_v = eretz_cloud_shade(g, 0.62);
	// Чем выше точка травинки, тем сильнее её клонит: корень стоит на месте.
	float k = UV.y * UV.y;
	if(miniature){
		float turn=UV.x*6.283;
		VERTEX.xz+=vec2(sin(turn),cos(turn))*.084*INSTANCE_CUSTOM.b*k;
		VERTEX.y-=.055*INSTANCE_CUSTOM.b*k*UV.x;
	}
	float gust = wind_gust(g);
	float push = wind_power * (0.30 + 1.10 * gust);
	// Своё покачивание: у каждого пучка свой такт.
	float now=plant_clock<0. ? TIME : plant_clock;
	float beat = sin(now * (1.9 + INSTANCE_CUSTOM.r * 1.6) + INSTANCE_CUSTOM.g * 6.283);
	float flutter = sin(now * 5.3 + INSTANCE_CUSTOM.g * 17.0 + UV.x * 9.0) * 0.25;
	vec2 lean = wind_dir * (push * 0.85 + (beat + flutter) * 0.10 * (0.35 + wind_power));
	lean += vec2(-wind_dir.y, wind_dir.x) * beat * 0.04;
	float reach = INSTANCE_CUSTOM.b;
	if(miniature){
		float front=meadow_wave(g);
		float force=wind_power*(.48+.58*gust+.38*front);
		float tremor=sin(4.2*now+UV.x*7.+dot(g,vec2(2.3,-1.9)));
		vec2 lateral=vec2(-wind_dir.y,wind_dir.x);
		lean=wind_dir*(.93*force+.095*push*tremor)+lateral*(.29*push*front+.16*beat*wind_power);
		lean=lean*inversesqrt(1.+dot(lean,lean)*1.5);
		k=UV.y*UV.y*(1.42-.42*UV.y);
		push=force;
	}
	lean*=plant_sway;
	VERTEX.xz += lean * k * reach;
	VERTEX.y -= dot(lean, lean) * k * reach * 0.45;
	// Свет на траве — как на земле под ней: травинки не мерцают при повороте карты.
	NORMAL = vec3(0.0, 1.0, 0.0);
	up = UV.y;
	bend = push;
	dampness=INSTANCE_CUSTOM.a;
}

void fragment() {
	vec3 col = mix(low_color, tip_color, smoothstep(0.0, 1.0, up)) * COLOR.rgb;
	// Под порывом трава ложится и светлеет — по лугу идут светлые волны.
	col *= 1.0 + 0.22 * bend * up;
	if(miniature){
		float fresh=clamp(dampness+.17*(UV.x-.5),0.,1.);
		vec3 root=mix(vec3(.607,.432,.202),vec3(.246,.347,.112),fresh);
		vec3 tip=mix(vec3(.855,.705,.398),vec3(.62,.747,.267),fresh);
		col=mix(root,tip,smoothstep(.01,.76,up))*COLOR.rgb*(.885+.16*UV.x+.23*bend*up);
		EMISSION=sky_tint*col*(.59+.205*up)*cloud_v*plant_tone;
		col*=.66;
	}
	ALBEDO = plant_debug ? vec3(.89,.84,.12) : col * cloud_v * plant_tone;
	ROUGHNESS = 1.0;
}
"

static var _meshes := {}


static func _hash(x: int, y: int, salt: int) -> int:
	return absi(hash(Vector3i(x, y, salt)))


## Растёт ли трава на клетке: 2 — луг, 1 — край луга (открытая земля рядом), 0 — нет.
static func grows(world: RefCounted, c: Vector2i) -> int:
	if not world.in_bounds(c) or world.has_road(c) or world.has_house(c) or world.building_at(c) != 0:
		return 0
	var t: int = world.terrain[c.y * world.width + c.x]
	if t == Terrain.FERTILE or t == Terrain.PASTURE:
		return 2
	if t != Terrain.PLAIN:
		return 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := c + d
		if world.in_bounds(n):
			var nt: int = world.terrain[n.y * world.width + n.x]
			if nt == Terrain.FERTILE or nt == Terrain.PASTURE:
				return 1
	return 0


## Пучки травы карты: [место на карте (клетки), рост 0…1, поворот, форма, такт 0…1].
static func spots(world: RefCounted) -> Array:
	var out := []
	for y in world.height:
		for x in world.width:
			var kind := grows(world, Vector2i(x, y))
			if kind == 0:
				continue
			for i in (TUFTS if kind == 2 else EDGE_TUFTS):
				var roll := _hash(x, y, 300 + i)
				var at := Vector2(x + (roll % 1000) / 1000.0, y + ((roll >> 10) % 1000) / 1000.0)
				var tall := ((roll >> 20) % 100) / 99.0
				out.append([at, tall * (1.0 if kind == 2 else 0.6), ((roll >> 5) % 64) / 64.0 * TAU, (roll >> 3) % VARIANTS, ((roll >> 13) % 100) / 99.0])
	return out


## Пучок травинок: каждая — узкая полоска в два звена с острым концом, растёт из
## середины пучка наружу и слегка изогнута. UV.y — высота вдоль травинки (0 у корня).
static func mesh(variant: int, far := false) -> ArrayMesh:
	var key := [variant, far]
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + variant
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var count := FAR_BLADES if far else BLADES
	for b in count:
		var turn := TAU * (b + rng.randf()) / count
		var out := Vector3(cos(turn), 0, sin(turn))
		var side := Vector3(-out.z, 0, out.x) * WIDE * rng.randf_range(0.8, 1.25) * (2.0 if far else 1.0)
		var root := out * SPREAD * rng.randf_range(0.15, 1.0)
		var tall := rng.randf_range(0.6, 1.0)
		var lean := out * rng.randf_range(0.04, 0.14)
		var mid := root + lean * 0.35 + Vector3.UP * tall * 0.55
		var tip := root + lean + Vector3.UP * tall
		var at := verts.size()
		var hue := rng.randf()
		var points := [[root - side, 0.0], [root + side, 0.0], [tip, 1.0]] if far else [[root - side, 0.0], [root + side, 0.0], [mid - side * 0.7, 0.55], [mid + side * 0.7, 0.55], [tip, 1.0]]
		for item: Array in points:
			verts.append(item[0])
			normals.append(Vector3.UP)
			uvs.append(Vector2(hue, item[1]))
		if far:
			order.append_array([at, at + 1, at + 2])
		else:
			order.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2, at + 2, at + 3, at + 4])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[key] = m
	return m


## Высота пучка в клетках по его росту 0…1.
static func height(tall: float) -> float:
	return lerpf(TALL[0], TALL[1], tall)


static func material(wind: RefCounted) -> ShaderMaterial:
	Env.share()
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("low_color", Vector3(Look.GRASS_LOW.r, Look.GRASS_LOW.g, Look.GRASS_LOW.b))
	mat.set_shader_parameter("tip_color", Vector3(Look.GRASS_TIP.r, Look.GRASS_TIP.g, Look.GRASS_TIP.b))
	wind.prepare(mat)
	return mat


