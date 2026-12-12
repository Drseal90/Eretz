extends RefCounted
## Среда карты — одно состояние на всех: время, солнце, ветер, погода, облака, влага.
##
## Его читают и горы (view/mountain.gd, view/mountain3d.gd), и море (view/sea.gd):
## у них одно время, один ветер, одно солнце и одна погода. Сама среда ничего не рисует
## и правил игры не меняет.
##
## Откуда берутся числа:
##  - ветер — view/wind.gd (направление, сила, бег порывов); без него — свой, ровный;
##  - дождь и пыль — погода игры (view/weather_view.gd) или профиль лаборатории;
##  - солнце — в игре стоит неподвижно на 55° (решение руководителя, view/look.gd);
##    в лаборатории гор его ведёт час суток (hour);
##  - облака, влага, жар, пыль от ветра считаются здесь.
##
## Время среды идёт только в step: пауза (delta = 0) останавливает всё разом, а
## одинаковые шаги дают одинаковую картинку. Шейдеры получают готовые числа и своих
## часов не заводят.

const Look = preload("res://view/look.gd")

## Сколько клеток в секунду проходят тени облаков при полной силе ветра.
const CLOUD_SPEED := 2.4
## Через сколько клеток повторяется узор облаков.
const CLOUD_TILE := 512.0
## За сколько секунд камень намокает под ливнем и за сколько высыхает на солнце.
const WET_TIME := 14.0
const DRY_TIME := 60.0
## Сила ветра, с которой он начинает поднимать пыль с сухого рыхлого грунта.
const DUST_WIND := 0.38

## Профили лаборатории: час суток, сила ветра, дождь, пыль, облачность, дымка.
## science — научный нейтральный вид: ровный свет, без облаков, пыли, марева и дымки.
const PRESETS := {
	"dawn": {"hour": 6.3, "wind": 0.12, "rain": 0.0, "dust": 0.0, "cloud": 0.25, "haze": 0.55},
	"day": {"hour": 9.5, "wind": 0.22, "rain": 0.0, "dust": 0.0, "cloud": 0.35, "haze": 0.50},
	"sunset": {"hour": 17.6, "wind": 0.15, "rain": 0.0, "dust": 0.0, "cloud": 0.30, "haze": 0.60},
	"wind": {"hour": 13.0, "wind": 0.85, "rain": 0.0, "dust": 0.55, "cloud": 0.20, "haze": 0.75},
	"rain": {"hour": 10.0, "wind": 0.45, "rain": 0.9, "dust": 0.0, "cloud": 0.95, "haze": 0.50},
	"science": {"hour": 12.0, "wind": 0.0, "rain": 0.0, "dust": 0.0, "cloud": 0.0, "haze": 0.0},
}
const PRESET_ORDER := ["dawn", "day", "sunset", "wind", "rain", "science"]
const SAVE_VERSION := 1

## Время среды, секунды.
var time := 0.0
## Час суток (0–24). NAN — солнце игры: неподвижное, как в view/look.gd.
var hour := NAN
## Идут ли сутки сами (лаборатория) и сколько часов проходит за секунду.
var day_runs := false
var day_pace := 0.5
## Ветер: куда дует (радианы на карте), сила 0…1, пробег порывов.
var wind_angle := 0.12
var wind_power := 0.2
var wind_flow := Vector2.ZERO
var wind_run := 0.0
## Погода 0…1: дождь, пыль в воздухе, облачность, дымка.
var rain := 0.0
var dust := 0.0
var cloud := 0.3
var haze := 0.35
## То, что среда считает сама: насколько намок камень, сколько пыли поднял ветер,
## насколько горяч воздух у земли, куда уехали тени облаков.
var wetness := 0.0
var lifted := 0.0
var heat := 0.0
var cloud_drift := Vector2.ZERO
## Влага в ложбинах: набирается с дождём, а сохнет втрое медленнее открытого камня.
var pooled := 0.0
## Научный нейтральный вид: свет ровный, эффекты выключены.
var neutral := false
var preset := ""


## Шаг времени. wind — ветер карты (view/wind.gd) или null; rain_now и dust_now —
## погода 0…1. delta = 0 — пауза: ничего не меняется. Испорченное delta не принимается.
func step(delta: float, wind: RefCounted = null, rain_now := NAN, dust_now := NAN) -> void:
	if wind != null:
		wind_angle = wind.angle
		wind_power = wind.power
		wind_flow = wind.flow
		wind_run = wind.run
	if not is_nan(rain_now):
		rain = clampf(rain_now, 0.0, 1.0)
	if not is_nan(dust_now):
		dust = clampf(dust_now, 0.0, 1.0)
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		return
	time += delta
	if day_runs and not is_nan(hour):
		hour = fposmod(hour + delta * day_pace, 24.0)
	if wind == null:
		# Своего ветра нет — порывы ведёт сама среда.
		var pace := 7.0 * (0.25 + 0.75 * wind_power)
		wind_flow = (wind_flow + Vector2.from_angle(wind_angle) * pace * delta).posmodv(Vector2(64.0, 64.0))
		wind_run = fposmod(wind_run + pace * delta, 64.0)
	# Тени облаков едут по ветру; в полный штиль — еле ползут.
	cloud_drift = (cloud_drift + Vector2.from_angle(wind_angle) * CLOUD_SPEED * (0.15 + 0.85 * wind_power) * delta).posmodv(Vector2(CLOUD_TILE, CLOUD_TILE))
	# Влага: под дождём камень намокает быстро, на солнце сохнет медленно.
	if rain > 0.05:
		wetness = minf(wetness + delta * rain / WET_TIME, 1.0)
	else:
		wetness = maxf(wetness - delta * (0.25 + 0.75 * sun_share()) / DRY_TIME, 0.0)
	pooled = maxf(wetness, pooled - delta / (DRY_TIME * 3.0))
	# Пыль с земли: сухо и ветрено — поднимается, намокло или стихло — оседает.
	var want := smoothstep(DUST_WIND, 0.9, wind_power) * (1.0 - smoothstep(0.05, 0.4, wetness)) * (1.0 - rain)
	lifted = lerpf(lifted, want, 1.0 - exp(-delta / 3.0))
	# Жар у земли: высокое солнце, сухо, нет облаков и сильного ветра.
	var hot := smoothstep(0.35, 0.85, sun_dir().y) * sun_share() * (1.0 - wetness) * (1.0 - 0.6 * smoothstep(0.5, 1.0, wind_power))
	heat = lerpf(heat, hot, 1.0 - exp(-delta / 4.0))


## Поставить профиль лаборатории сразу (без плавного перехода); false — нет такого.
func set_preset(name: String) -> bool:
	if not PRESETS.has(name):
		return false
	var p: Dictionary = PRESETS[name]
	preset = name
	hour = p["hour"]
	wind_power = p["wind"]
	rain = p["rain"]
	dust = p["dust"]
	cloud = p["cloud"]
	haze = p["haze"]
	neutral = name == "science"
	wetness = 1.0 if rain > 0.5 else 0.0
	pooled = wetness
	lifted = smoothstep(DUST_WIND, 0.9, wind_power) * (1.0 - wetness)
	heat = smoothstep(0.35, 0.85, sun_dir().y) * sun_share() * (1.0 - wetness) * (1.0 - 0.6 * smoothstep(0.5, 1.0, wind_power))
	return true


## Высота солнца над горизонтом (радианы) в час h: восход в 6, закат в 18, в полдень 72°.
static func sun_height(h: float) -> float:
	return deg_to_rad(72.0) * sin(PI * (h - 6.0) / 12.0)


## Откуда светит солнце (единичный вектор; y — вверх). Без часа — солнце игры. Ночью
## светит луна — слабее, с той же стороны неба, не ниже 12° (чтобы тени не тянулись).
func sun_dir() -> Vector3:
	if is_nan(hour):
		return Look.SUN_FROM.normalized()
	var alt := sun_height(hour)
	if alt < deg_to_rad(4.0):
		alt = maxf(absf(alt), deg_to_rad(12.0)) if alt < 0.0 else deg_to_rad(4.0)
	# Восток — +x, юг — +z: солнце идёт с востока через юг на запад.
	var az := PI * (hour - 6.0) / 12.0
	return Vector3(cos(az) * cos(alt), sin(alt), 0.45 * sin(az) * cos(alt) + 0.2 * cos(alt)).normalized()


## Сейчас ночь (светит луна).
func night() -> bool:
	return not is_nan(hour) and sun_height(hour) < 0.0


## Доля прямого солнца 0…1: дождь, пыль и сплошные облака её съедают.
func sun_share() -> float:
	var veil := maxf(rain, maxf(dust, lifted) * 0.7)
	return clampf((1.0 - veil) * (1.0 - 0.75 * smoothstep(0.7, 1.0, cloud)), 0.0, 1.0)


## Цвет и сила прямого света. Низкое солнце — тёплое и слабое; ночь — холодная луна.
func sun_light() -> Color:
	if neutral:
		return Color(1.0, 1.0, 1.0)
	if is_nan(hour):
		return Look.SUN_COLOR
	if night():
		return Color(0.55, 0.66, 0.90)
	var low := 1.0 - smoothstep(0.08, 0.60, sun_dir().y)
	return Look.SUN_COLOR.lerp(Color(1.0, 0.62, 0.36), low)


func sun_energy() -> float:
	if neutral:
		return Look.SUN_ENERGY
	if night():
		return Look.SUN_ENERGY * 0.22
	var up := 1.0 if is_nan(hour) else smoothstep(0.0, 0.35, sun_dir().y)
	return Look.SUN_ENERGY * (0.55 + 0.45 * up) * (0.30 + 0.70 * sun_share())


## Свет в тени: днём тёплый, на заре розоватый, под тучами серый, ночью синий.
func shade_light() -> Color:
	if neutral:
		return Color(1.0, 1.0, 1.0)
	if night():
		return Color(0.42, 0.52, 0.80)
	var c: Color = Look.SHADE_COLOR
	if not is_nan(hour):
		c = c.lerp(Color(0.86, 0.74, 0.88), 1.0 - smoothstep(0.08, 0.55, sun_dir().y))
	return c.lerp(Color(0.78, 0.80, 0.84), 1.0 - sun_share())


func shade_energy() -> float:
	if neutral:
		return Look.SHADE_ENERGY
	if night():
		return Look.SHADE_ENERGY * 0.35
	return Look.SHADE_ENERGY * (0.78 + 0.22 * sun_share())


## Цвет неба над головой и у горизонта (он же цвет дымки на дальних хребтах).
func sky_color() -> Color:
	if night():
		return Color(0.05, 0.07, 0.14)
	var c: Color = Look.SEA_SKY
	if not is_nan(hour):
		c = c.lerp(Color(0.42, 0.50, 0.72), 1.0 - smoothstep(0.08, 0.5, sun_dir().y))
	return c.lerp(Color(0.60, 0.63, 0.67), 1.0 - sun_share())


func horizon_color() -> Color:
	if night():
		return Color(0.10, 0.13, 0.22)
	var c: Color = Look.SEA_HORIZON
	if not is_nan(hour):
		c = c.lerp(Color(0.98, 0.72, 0.52), 1.0 - smoothstep(0.08, 0.5, sun_dir().y))
	c = c.lerp(Color(0.70, 0.72, 0.74), 1.0 - sun_share())
	# Пыль в воздухе красит даль в песочный.
	return c.lerp(Color(0.80, 0.68, 0.50), clampf(maxf(dust, lifted) * 0.8, 0.0, 1.0))


## Состояние на кадр — одно для всех видов, без камеры.
func snapshot() -> Dictionary:
	return {"time": time, "hour": hour, "preset": preset, "wind_angle": wind_angle, "wind_power": wind_power,
		"rain": rain, "dust": dust, "cloud": cloud, "haze": haze, "wetness": wetness, "lifted": lifted,
		"heat": heat, "cloud_drift": cloud_drift, "sun": sun_dir(), "sun_share": sun_share(), "neutral": neutral}


func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "time": time, "hour": -1.0 if is_nan(hour) else hour, "wetness": wetness,
		"cloud_x": cloud_drift.x, "cloud_y": cloud_drift.y}


## Восстановить из сохранения; испорченные данные не принимаются (false).
func from_dict(d: Variant) -> bool:
	if not d is Dictionary or int(d.get("version", 0)) != SAVE_VERSION:
		return false
	for key: String in ["time", "hour", "wetness", "cloud_x", "cloud_y"]:
		var v: Variant = d.get(key)
		if not (v is float or v is int) or is_nan(float(v)) or is_inf(float(v)):
			return false
	time = float(d["time"])
	hour = NAN if float(d["hour"]) < 0.0 else fposmod(float(d["hour"]), 24.0)
	wetness = clampf(float(d["wetness"]), 0.0, 1.0)
	cloud_drift = Vector2(float(d["cloud_x"]), float(d["cloud_y"])).posmodv(Vector2(CLOUD_TILE, CLOUD_TILE))
	return true


# --- Для шейдеров ---

## Общий кусок шейдера: тени облаков едут по карте вместе с ветром. Его подключают
## материалы, которым нужна погода среды (горы; при желании — земля и море).
const GLSL := "
uniform sampler2D env_cloud_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 env_cloud_drift = vec2(0.0, 0.0);
uniform float env_cloud_cover = 0.3;
uniform float env_cloud_on = 1.0;
uniform float env_wet = 0.0;
uniform float env_pool = 0.0;
uniform float env_dusty = 0.0;
uniform float env_haze = 0.35;
uniform vec3 env_haze_color = vec3(0.71, 0.81, 0.87);

// Доля прямого солнца в точке карты g (клетки): 1 — солнце, около 0,3 — тень облака.
// Узор повторяется через 512 клеток и едет по ветру; это маска, а не короткий круг.
float env_cloud_light(vec2 g) {
	vec2 p = (g - env_cloud_drift) / 512.0;
	float c = textureLod(env_cloud_tex, p * 2.0, 0.0).r * 0.66 + textureLod(env_cloud_tex, p * 5.0 + vec2(0.37, 0.61), 0.0).r * 0.34;
	float edge = 1.0 - env_cloud_cover;
	return 1.0 - 0.70 * smoothstep(edge - 0.10, edge + 0.10, c) * env_cloud_on;
}
"

static var _cloud_tex: ImageTexture

## Тени облаков для всего, что стоит на земле (деревья, камни, трава, постройки): один
## общий набор чисел на всю игру, чтобы не раздавать его каждому материалу. Шейдер
## подключает CLOUD_GLSL и умножает свой цвет на eretz_cloud_shade(точка мира).
## Пока среда не включила тени (share_clouds), множитель равен единице.
const CLOUD_GLSL := "
global uniform sampler2D eretz_cloud_tex;
global uniform vec2 eretz_cloud_drift;
global uniform float eretz_cloud_cover;
global uniform float eretz_cloud_on;

// Во сколько раз темнее под облаком в точке карты g: 1 — солнце. Тот же узор, что
// на земле (env_cloud_light), поэтому тень на дереве и под деревом одна.
float eretz_cloud_shade(vec2 g, float depth) {
	if (eretz_cloud_on <= 0.0) {
		return 1.0;
	}
	vec2 p = (g - eretz_cloud_drift) / 512.0;
	float c = textureLod(eretz_cloud_tex, fract(p * 2.0), 0.0).r * 0.66 + textureLod(eretz_cloud_tex, fract(p * 5.0 + vec2(0.37, 0.61)), 0.0).r * 0.34;
	float edge = 1.0 - eretz_cloud_cover;
	float light = 1.0 - 0.70 * smoothstep(edge - 0.10, edge + 0.10, c) * eretz_cloud_on;
	return mix(1.0, light, depth);
}
"
## Насколько тень облака гасит цвет: земля и то, что на ней стоит, темнеют одинаково.
const CLOUD_DEPTH := 0.62
static var _shared := false


## Завести общие числа теней облаков (один раз; зовёт каждый материал перед сборкой
## шейдера, иначе шейдер с CLOUD_GLSL не соберётся).
static func share() -> void:
	if _shared:
		return
	_shared = true
	RenderingServer.global_shader_parameter_add(&"eretz_cloud_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, cloud_texture().get_rid())
	RenderingServer.global_shader_parameter_add(&"eretz_cloud_drift", RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	RenderingServer.global_shader_parameter_add(&"eretz_cloud_cover", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.3)
	RenderingServer.global_shader_parameter_add(&"eretz_cloud_on", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)


## Передать тени облаков всему, что стоит на земле. power — сила 0…1 (0 — теней нет).
func share_clouds(power: float) -> void:
	share()
	RenderingServer.global_shader_parameter_set(&"eretz_cloud_drift", cloud_drift)
	RenderingServer.global_shader_parameter_set(&"eretz_cloud_cover", cloud)
	RenderingServer.global_shader_parameter_set(&"eretz_cloud_on", 0.0 if neutral else clampf(power, 0.0, 1.0))


## Картинка облаков (одна на все материалы): крупные мягкие пятна, края сшиты.
static func cloud_texture() -> ImageTexture:
	if _cloud_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 5121
		noise.frequency = 0.011
		noise.fractal_octaves = 4
		var img := noise.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_cloud_tex = ImageTexture.create_from_image(img)
	return _cloud_tex


## Доля прямого солнца под облаками в точке карты g — то же, что считает шейдер
## (приближённо), для проверок и для того, что рисуется не шейдером.
func cloud_light(g: Vector2, on := true) -> float:
	var img := cloud_texture().get_image()
	var p := (g - cloud_drift) / CLOUD_TILE
	var a := img.get_pixelv(Vector2i(Vector2(p * 2.0).posmod(1.0) * 255.0)).r
	var b := img.get_pixelv(Vector2i(Vector2(p * 5.0 + Vector2(0.37, 0.61)).posmod(1.0) * 255.0)).r
	var edge := 1.0 - cloud
	return 1.0 - 0.70 * smoothstep(edge - 0.10, edge + 0.10, a * 0.66 + b * 0.34) * (1.0 if on else 0.0)


## Передать состояние среды материалу, шейдер которого подключил GLSL. clouds, wet —
## включены ли тени облаков и влага.
func apply(material: ShaderMaterial, clouds := true, wet := true) -> void:
	material.set_shader_parameter("env_cloud_tex", cloud_texture())
	material.set_shader_parameter("env_cloud_drift", cloud_drift)
	material.set_shader_parameter("env_cloud_cover", cloud)
	material.set_shader_parameter("env_cloud_on", 1.0 if clouds and not neutral else 0.0)
	material.set_shader_parameter("env_wet", wetness if wet and not neutral else 0.0)
	material.set_shader_parameter("env_pool", pooled if wet and not neutral else 0.0)
	material.set_shader_parameter("env_dusty", 0.0 if neutral else clampf(maxf(dust, lifted), 0.0, 1.0) * (1.0 - wetness))
	material.set_shader_parameter("env_haze", 0.0 if neutral else clampf(haze + 0.6 * maxf(dust, lifted), 0.0, 1.0))
	var far := horizon_color() * (0.5 if night() else 1.0)
	material.set_shader_parameter("env_haze_color", Vector3(far.r, far.g, far.b))
