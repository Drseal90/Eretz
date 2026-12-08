extends RefCounted
## Живая вода объёмной карты: в колодцах, цистернах, водоёмах, в чаше источника, в
## каменных желобах, в родниках и в ручейках стока, которые в дождь бегут с водосбора
## в цистерну.
##
## Вода — тонкие сетки (круг, прямоугольник, лента), а всю жизнь ей даёт шейдер:
##  - рябь: по стоячей воде её гонит ветер карты (view/wind.gd), в желобе и ручье
##    она бежит по течению;
##  - блики солнца на гребнях ряби и отражение неба под пологим взглядом;
##  - у берега вода светлее и прозрачнее, в середине — глубже и темнее;
##  - в дождь по воде расходятся круги от капель;
##  - родник бьёт: от середины идут кольца;
##  - ручьи стока видны, только пока идёт дождь.
## Сколько воды в хранилище — видно по уровню: поверхность поднимается и опускается.
##
## Это только картинка: сколько воды и куда она течёт, считают sim/water.gd и
## sim/month.gd.

const Wind = preload("res://view/wind.gd")
const Look = preload("res://view/look.gd")

## Виды воды (идут в вершины, шейдер рисует каждый по-своему).
const STILL := 0.0
const FLOW := 1.0
const SPRING := 2.0
const RUNOFF := 3.0

const CLEAR := Color(0.20, 0.47, 0.58)
const STORED := Color(0.17, 0.39, 0.45)
const FRESH := Color(0.30, 0.60, 0.68)
const MUDDY := Color(0.52, 0.44, 0.32)
const SUN := Look.SUN_FROM

## Общая часть шейдеров воды: её берёт и шейдер земли (открытая вода карты).
const GLSL := "
uniform sampler2D water_ripple : filter_linear_mipmap, repeat_enable;
uniform float water_rain = 0.0;
uniform vec3 water_sun = vec3(-0.62, 0.66, 0.42);

float water_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Высота ряби в точке p (клетки); drift — на сколько рябь уже уехала.
float water_height(vec2 p, vec2 drift) {
	float a = texture(water_ripple, (p - drift) * 1.0).r;
	float b = texture(water_ripple, (p - drift) * 2.5 + vec2(0.37, TIME * 0.045)).r;
	return a * 0.62 + b * 0.38;
}

// Круги от капель дождя.
float water_rings(vec2 p) {
	float sum = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (4.0 + float(i) * 2.5) + float(i) * 17.3;
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5;
		float r = water_hash(cell + float(i));
		float t = fract(TIME * (0.8 + r * 0.6) + r * 10.0);
		vec2 c = (vec2(water_hash(cell + 3.1), water_hash(cell + 7.7)) - 0.5) * 0.5;
		sum += smoothstep(0.045, 0.0, abs(length(f - c) - t * 0.42)) * (1.0 - t);
	}
	return sum;
}

// Цвет воды: tint — её собственный цвет, depth — 0 у берега, 1 в середине,
// to_eye — направление на камеру, drift — куда уехала рябь.
vec3 water_look(vec2 p, vec2 drift, vec3 tint, float depth, vec3 to_eye) {
	float h = water_height(p, drift);
	float hx = water_height(p + vec2(0.04, 0.0), drift);
	float hz = water_height(p + vec2(0.0, 0.04), drift);
	vec3 n = normalize(vec3((h - hx) * 5.0, 1.0, (h - hz) * 5.0));
	vec3 col = mix(tint * 1.18 + vec3(0.03, 0.05, 0.04), tint * 0.66, depth);
	// Небо отражается тем сильнее, чем положе взгляд.
	float fresnel = pow(1.0 - max(dot(n, to_eye), 0.0), 3.0);
	col = mix(col, vec3(0.62, 0.74, 0.86), fresnel * 0.55);
	// Блики солнца на гребнях ряби.
	vec3 mid = normalize(normalize(water_sun) + to_eye);
	col += vec3(1.0, 0.96, 0.86) * pow(max(dot(n, mid), 0.0), 70.0) * 0.85;
	col += vec3(0.07, 0.10, 0.10) * smoothstep(0.56, 0.72, h);
	col += vec3(0.75, 0.85, 0.95) * water_rings(p) * water_rain * 0.55;
	return col;
}
"

const SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
" + Wind.GLSL + GLSL + "
varying vec3 wp;
varying vec2 flow;
varying float kind;
varying float amount;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow = UV2;
	kind = UV.x;
	amount = UV.y;
}

void fragment() {
	// Без перспективы (изометрия) взгляд на всю воду — с одной стороны.
	vec3 to_eye = PROJECTION_MATRIX[3][3] > 0.5 ? normalize(INV_VIEW_MATRIX[2].xyz) : normalize(CAMERA_POSITION_WORLD - wp);
	float depth = COLOR.a;
	vec2 p = wp.xz;
	float alpha = mix(0.80, 0.97, depth);
	vec3 col;
	if (kind < 0.5) {
		// Стоячая вода: рябь гонит ветер.
		col = water_look(p, wind_flow * 0.25, COLOR.rgb, depth, to_eye);
	} else if (kind < 1.5 || kind > 2.5) {
		// Течение: рябь и светлые струи бегут вдоль потока.
		float speed = max(length(flow), 0.001);
		vec2 way = flow / speed;
		col = water_look(p, way * TIME * speed, COLOR.rgb, depth, to_eye);
		float along = dot(p, way) - TIME * speed;
		float across = dot(p, vec2(-way.y, way.x));
		float jet = texture(water_ripple, vec2(along * 0.55, across * 4.0)).r;
		col += vec3(0.42, 0.48, 0.50) * smoothstep(0.58, 0.80, jet) * 0.45;
		if (kind > 2.5) {
			// Ручей стока: есть, только пока идёт дождь.
			alpha *= smoothstep(0.05, 0.35, water_rain) * (0.45 + 0.55 * smoothstep(0.40, 0.62, jet));
		}
	} else {
		// Родник: вода бьёт из середины, кольца расходятся к краям.
		float d = length(flow);
		col = water_look(p, normalize(flow + vec2(0.0001)) * TIME * 0.12, COLOR.rgb, depth, to_eye);
		float ring = sin(d * 46.0 - TIME * 5.5) * 0.5 + 0.5;
		col += vec3(0.50, 0.58, 0.60) * ring * ring * (0.10 + 0.25 * depth);
		col += vec3(0.6, 0.7, 0.72) * smoothstep(0.55, 0.9, depth) * (0.25 + 0.15 * sin(TIME * 9.0));
	}
	ALBEDO = col;
	ALPHA = alpha * amount;
}
"

static var _shader: Shader
static var _ripple: ImageTexture


## Картинка ряби (одна на все материалы с водой).
static func ripple_texture() -> ImageTexture:
	if _ripple == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 2261
		noise.frequency = 0.045
		noise.fractal_octaves = 2
		var img := noise.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_ripple = ImageTexture.create_from_image(img)
	return _ripple


## Материал воды. Ветер и дождь передаются ему каждый кадр (update).
static func material(wind: RefCounted) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	prepare(mat, wind)
	return mat


## Настроить любой материал, шейдер которого включает GLSL воды.
static func prepare(mat: ShaderMaterial, wind: RefCounted) -> void:
	mat.set_shader_parameter("water_ripple", ripple_texture())
	mat.set_shader_parameter("water_sun", SUN)
	wind.prepare(mat)


static func update(mat: ShaderMaterial, wind: RefCounted, rain: float) -> void:
	wind.apply(mat)
	mat.set_shader_parameter("water_rain", rain)


# --- Сетки воды ---

static func begin() -> Dictionary:
	return {"verts": PackedVector3Array(), "colors": PackedColorArray(), "uv": PackedVector2Array(),
		"uv2": PackedVector2Array(), "order": PackedInt32Array()}


static func _add(parts: Dictionary, at: Vector3, tint: Color, depth: float, kind: float, flow: Vector2, amount := 1.0) -> int:
	parts["verts"].append(at)
	parts["colors"].append(Color(tint.r, tint.g, tint.b, depth))
	parts["uv"].append(Vector2(kind, amount))
	parts["uv2"].append(flow)
	return parts["verts"].size() - 1


## Круглая вода: колодец, цистерна, чаша. У родника (kind SPRING) в вершинах —
## расстояние от середины, по нему шейдер пускает кольца.
static func disc(parts: Dictionary, at: Vector3, radius: float, tint: Color, kind := STILL, sides := 16) -> void:
	var mid := _add(parts, at, tint, 1.0, kind, Vector2.ZERO)
	var first: int = parts["verts"].size()
	for i in sides:
		var a := TAU * i / sides
		var out := Vector2(cos(a), sin(a)) * radius
		_add(parts, at + Vector3(out.x, 0, out.y), tint, 0.0, kind, out if kind == SPRING else Vector2.ZERO)
	for i in sides:
		parts["order"].append_array([mid, first + i, first + (i + 1) % sides])


## Прямоугольная вода: водоём, запруда. half — половины сторон.
static func rect(parts: Dictionary, at: Vector3, half: Vector2, tint: Color, kind := STILL) -> void:
	var shore := minf(minf(half.x, half.y) * 0.6, 0.35)
	var first: int = parts["verts"].size()
	var xs := [-half.x, -half.x + shore, half.x - shore, half.x]
	var zs := [-half.y, -half.y + shore, half.y - shore, half.y]
	for j in 4:
		for i in 4:
			var inside := i in [1, 2] and j in [1, 2]
			_add(parts, at + Vector3(xs[i], 0, zs[j]), tint, 1.0 if inside else 0.0, kind, Vector2.ZERO)
	for j in 3:
		for i in 3:
			var a := first + j * 4 + i
			parts["order"].append_array([a, a + 1, a + 5, a, a + 5, a + 4])


## Лента воды по точкам: жёлоб, ручей. Течёт от первой точки к последней со
## скоростью speed клеток в секунду. fade — растворить концы (ручей стока).
static func ribbon(parts: Dictionary, points: Array, width: float, tint: Color, kind := FLOW, speed := 0.8, fade := false) -> void:
	if points.size() < 2:
		return
	var first: int = parts["verts"].size()
	for k in points.size():
		var p: Vector3 = points[k]
		var along: Vector3 = points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]
		var way := Vector2(along.x, along.z).normalized()
		var side := Vector3(-way.y, 0, way.x) * width * 0.5
		var amount := 1.0
		if fade:
			amount = sin(PI * (0.08 + 0.92 * float(k) / (points.size() - 1)))
		_add(parts, p - side, tint, 0.0, kind, way * speed, amount)
		_add(parts, p, tint, 1.0, kind, way * speed, amount)
		_add(parts, p + side, tint, 0.0, kind, way * speed, amount)
	for k in points.size() - 1:
		var a := first + k * 3
		parts["order"].append_array([a, a + 1, a + 4, a, a + 4, a + 3, a + 1, a + 2, a + 5, a + 1, a + 5, a + 4])


## Вода построек из набора view/build3d.gd: pools — список [вид, место, размер, цвет].
static func from_pools(pools: Array) -> Dictionary:
	var parts := begin()
	for pool: Array in pools:
		if pool[0] == "rect":
			rect(parts, pool[1], pool[2], pool[3])
		else:
			disc(parts, pool[1], pool[2].x, pool[3], SPRING if pool[0] == "spring" else STILL)
	return parts


static func mesh(parts: Dictionary) -> ArrayMesh:
	if parts["verts"].is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts["verts"]
	arrays[Mesh.ARRAY_COLOR] = parts["colors"]
	arrays[Mesh.ARRAY_TEX_UV] = parts["uv"]
	arrays[Mesh.ARRAY_TEX_UV2] = parts["uv2"]
	arrays[Mesh.ARRAY_INDEX] = parts["order"]
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
