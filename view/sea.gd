extends RefCounted
## Море (ERETZ Water Engine — Aqua Splash): состояние, время и расчёты без графики.
##
## Один на карту, как ветер (view/wind.gd). Здесь то, что по ТЗ воды называется
## WaterCore, WaterBody, WaterFrameState, WaterSurfaceSampler и WaterTerrainData:
##  - время моря (advance) — одно для объёмного вида и классики; вид, поворот, размер
##    окна и качество его не трогают; пауза игры его останавливает; пишется в сохранение;
##  - профили погоды (PRESETS): тихая гавань, обычный залив, ветреный залив — переход
##    между ними плавный;
##  - расчёт волны в точке (sample) — те же 39 волн из metadata.json, по которым
##    нарисованы картинки набора; нужен для проверок и для будущих лодок;
##  - поле моря (field): для каждой клетки — расстояние до берега, глубина и доля
##    скал рядом; по нему шейдер красит воду, кладёт пену и мокрый песок.
##
## Глубины залива в исторических данных карты нет (спутник даёт у моря ноль), поэтому
## глубина здесь — художественное допущение: растёт с расстоянием от берега
## (depth_profile). В файл карты она не попадает. Где карта сама задаёт дно ниже моря
## (гавань острова), берётся большее из двух.
##
## Море — картинка: на правила игры не влияет.

const Terrain = preload("res://sim/terrain.gd")
const Look = preload("res://view/look.gd")
const SeaAssets = preload("res://view/sea_assets.gd")

## Круг ряби: 64 кадра за 6,4 секунды, плитка 8 × 8 метров.
const PERIOD := 6.4
const FRAMES := 64
const TILE_M := 8.0
## Большой круг для медленных движений (пена, накат): 64 круга ряби.
const SLOW := PERIOD * 64.0
## Высота волны в картинках: (значение − 0,5) × 0,60 метра.
const HEIGHT_RANGE := 0.60
## Плитка ряби в клетках карты. Настоящая клетка Эцион-Гевера — 58 м, и рябь в 8 м на
## ней была бы мельче точки экрана; постройки и деревья игра тоже рисует крупнее
## настоящих. Поэтому рябь привязана к игровому масштабу, а не к метрам карты.
const TILE_CELLS := 1.6
## На сколько единиц мира опускается дно на большой глубине (для вида сквозь воду).
const BED_DROP := 0.45
## За сколько секунд море переходит от одного профиля к другому.
const EASE := 5.0
## Куда бежит рябь в картинках набора (радианы от оси X картинки): волны генератора
## набора разбросаны вокруг этого направления.
const WAVE_ANGLE := 0.65
## Ветер повернул больше чем на столько — рябь поворачивается за ним, за TURN_TIME секунд.
const TURN_SLACK := 0.35
const TURN_TIME := 8.0
## Дальше стольких клеток от берега расстояние не считается.
const FAR := 40.0

## Профили: ветер (м/с), размах ряби, шероховатость, пена. Числа — художественные.
const PRESETS := {
	"calm_harbor": {"wind": 1.5, "amp": 0.50, "rough": 0.09, "foam": 0.35},
	"aqaba_default": {"wind": 3.5, "amp": 0.85, "rough": 0.12, "foam": 0.70},
	"windy_bay": {"wind": 7.0, "amp": 1.30, "rough": 0.19, "foam": 1.00},
}
## auto — профиль выбирает ветер карты.
const PRESET_ORDER := ["auto", "calm_harbor", "aqaba_default", "windy_bay"]
const QUALITIES := ["low", "medium", "high"]
## Служебные виды: глубина, расстояние до берега, наклон ряби, блики дна, пена, плитки.
const DEBUGS := ["", "depth", "sdf", "normal", "caustics", "foam", "tiles", "front"]
const SAVE_VERSION := 1

## Время моря в секундах (двойная точность); в шейдер уходит уже свёрнутым в круг.
var coupled81:=false
var cycles81:=0.
var gust81:=0.
var time := 0.0
var preset := "auto"
var quality := 2
var debug := 0
var enabled := true
var seed_value := 1227
## Нынешние (плавно меняющиеся) размах, шероховатость, пена, ветер и доля прямого солнца.
var amp: float = PRESETS["aqaba_default"]["amp"]
var rough: float = PRESETS["aqaba_default"]["rough"]
var foam: float = PRESETS["aqaba_default"]["foam"]
var wind_ms: float = PRESETS["aqaba_default"]["wind"]
var sun := 1.0
## Профиль, к которому море сейчас идёт.
var active := "aqaba_default"
## Куда повёрнуто поле ряби (радианы): рябь бежит по ветру карты. Ветер повернул
## заметно — прежнее поле (heading) плавно сменяется новым (heading_to); turn — доля
## перехода от 0 до 1. Поворачивать само поле нельзя: вдали от начала карты оно бы
## поехало вбок, поэтому два поля перетекают одно в другое.
var heading := 0.0
var heading_to := 0.0
var turn := 1.0
var _aimed := false

static var _modes := []


# --- Время и профили ---

## Профиль по силе ветра карты (0..1).
static func preset_for(wind_power: float) -> String:
	if wind_power < 0.12:
		return "calm_harbor"
	return "aqaba_default" if wind_power < 0.45 else "windy_bay"


## Шаг времени. delta = 0 — пауза: рябь стоит, профиль не меняется. Испорченное или
## отрицательное delta не принимается.
func advance(delta: float, wind_power := 0.2, sun_goal := 1.0, wind_angle := NAN) -> void:
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		# Игра открылась на паузе: рябь всё равно сразу встаёт по ветру.
		if not _aimed:
			_steer(0.0, wind_angle)
		return
	time += delta
	_steer(delta, wind_angle)
	active = preset if PRESETS.has(preset) else preset_for(wind_power)
	var goal: Dictionary = PRESETS[active]
	var k := 1.0 - exp(-delta * 3.0 / EASE)
	if coupled81:
		var speed:=clampf(wind_power,0.,1.)
		if preset!="auto": speed=float(goal["wind"])/12.
		var target_amp:=.012+1.95*pow(speed,1.18)
		var response:=1.-exp(-delta/(2.6 if amp<target_amp else 5.6))
		amp=lerpf(amp,target_amp,response)
		rough=lerpf(rough,.032+.194*speed,k)
		foam=lerpf(foam,smoothstep(.03,1.68,amp),k)
		wind_ms=lerpf(wind_ms,speed*12.,k)
		gust81=smoothstep(1.03,1.79,amp)
		cycles81=fposmod(cycles81+delta*(.197+.147*sqrt(amp)),256.)
		sun=lerpf(sun,clampf(sun_goal,0.,1.),k)
		return
	amp = lerpf(amp, goal["amp"], k)
	rough = lerpf(rough, goal["rough"], k)
	foam = lerpf(foam, goal["foam"], k)
	wind_ms = lerpf(wind_ms, goal["wind"], k)
	sun = lerpf(sun, clampf(sun_goal, 0.0, 1.0), k)


## На какой угол повернуть поле ряби, чтобы она бежала туда, куда дует ветер.
static func heading_for(wind_angle: float) -> float:
	return wrapf(wind_angle - WAVE_ANGLE, -PI, PI)


## Рябь идёт за ветром. Первый раз встаёт сразу; дальше — если ветер ушёл больше чем
## на TURN_SLACK, новое поле проявляется за TURN_TIME секунд. Пока идёт переход, новая
## цель не берётся.
func _steer(delta: float, wind_angle: float) -> void:
	if turn < 1.0:
		turn = minf(turn + delta / TURN_TIME, 1.0)
		if turn >= 1.0:
			heading = heading_to
	if is_nan(wind_angle) or is_inf(wind_angle):
		return
	var want := heading_for(wind_angle)
	if not _aimed:
		_aimed = true
		heading = want
		heading_to = want
		turn = 1.0
	elif turn >= 1.0 and absf(angle_difference(heading, want)) > TURN_SLACK:
		heading_to = want
		turn = 0.0


## Доля нового поля ряби на экране: плавно от 0 до 1; вне перехода — 0.
func turn_share() -> float:
	return smoothstep(0.0, 1.0, turn) if turn < 1.0 else 0.0


## Кадр ряби в момент t: от 0 до 64 (не включая). Отрицательное время сворачивается в
## тот же круг; испорченное — считается нулём.
static func frame_at(t: float) -> float:
	if is_nan(t) or is_inf(t):
		return 0.0
	var f := fposmod(t, PERIOD) / PERIOD * FRAMES
	return 0.0 if f >= FRAMES else f


func frame() -> float:
	return frame_at(time)


## Секунды большого круга (для пены и наката).
func slow() -> float:
	return 0.0 if is_nan(time) else fposmod(time, SLOW)


func set_preset(name: String) -> bool:
	if not name in PRESET_ORDER:
		return false
	preset = name
	return true


func set_quality(name: String) -> bool:
	var at := QUALITIES.find(name)
	if at < 0:
		return false
	quality = at
	return true


func set_debug(name: String) -> bool:
	var at := DEBUGS.find(name)
	if at < 0:
		return false
	debug = at
	return true


## Состояние моря на кадр: одно для всех видов, без камеры.
func snapshot() -> Dictionary:
	return {"time": time, "frame": frame(), "slow": slow(), "preset": preset, "active": active,
		"amp": amp, "rough": rough, "foam": foam, "wind_ms": wind_ms, "sun": sun,
		"heading": heading, "heading_to": heading_to, "turn": turn,
		"quality": QUALITIES[quality], "debug": DEBUGS[debug], "seed": seed_value, "enabled": enabled}


func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "time": time, "preset": preset, "quality": QUALITIES[quality], "seed": seed_value}


## Восстановить из сохранения; испорченные данные не принимаются (false).
func from_dict(d: Variant) -> bool:
	if not d is Dictionary or int(d.get("version", 0)) != SAVE_VERSION:
		return false
	var t: Variant = d.get("time")
	if not (t is float or t is int) or is_nan(float(t)) or is_inf(float(t)) or not d.get("preset") is String or not d.get("quality") is String:
		return false
	if not d["preset"] in PRESET_ORDER or not d["quality"] in QUALITIES:
		return false
	time = float(t)
	preset = d["preset"]
	quality = QUALITIES.find(d["quality"])
	seed_value = int(d.get("seed", seed_value))
	return true


# --- Волна в точке ---

## 39 волн набора: [kx, ky, m, размах, фаза]. Берутся из metadata.json, руками не переписаны.
static func modes() -> Array:
	if _modes.is_empty():
		var meta := SeaAssets.metadata()
		if meta.get("modes") is Array:
			_modes = meta["modes"]
	return _modes


## Высота (м) и нормаль волны в точке p (метры) в момент t (секунды). Нормаль — в осях
## картинки: X вправо, Y вниз по картинке, Z вверх. Это полная сумма 39 волн; картинки
## набора — та же сумма, записанная с шагом 1/256 плитки и в 8 разрядов.
static func sample(p: Vector2, t: float) -> Array:
	var h := 0.0
	var dx := 0.0
	var dy := 0.0
	var x := fposmod(p.x, TILE_M) / TILE_M
	var y := fposmod(p.y, TILE_M) / TILE_M
	var turn := fposmod(t, PERIOD) / PERIOD
	for m: Array in modes():
		var kx: float = m[0]
		var ky: float = m[1]
		var turns: float = m[2]
		var a: float = m[3]
		var shift: float = m[4]
		var ph := TAU * (kx * x + ky * y - turns * turn) + shift
		h += a * sin(ph)
		var c := a * cos(ph)
		dx += c * TAU * kx / TILE_M
		dy += c * TAU * ky / TILE_M
	return [h, Vector3(-dx, -dy, 1.0).normalized()]


## Высота волны из значения картинки (0..1).
static func decode_height(value: float) -> float:
	return (value - 0.5) * HEIGHT_RANGE


# --- Глубина и цвет ---

## Глубина (м) по расстоянию от берега в клетках: мелководье у берега, переход, глубина.
## У скал дно уходит круче. Суша (расстояние не больше нуля) — глубины нет.
static func depth_profile(shore: float, rock := 0.0) -> float:
	if is_nan(shore) or shore <= 0.0:
		return 0.0
	var s := minf(shore, FAR)
	return minf((0.9 * s + 0.12 * s * s) * (1.0 + clampf(rock, 0.0, 1.0)), 40.0)


## На сколько единиц мира опущено дно при такой глубине.
static func bed_drop(depth: float) -> float:
	return BED_DROP * (1.0 - exp(-maxf(depth, 0.0) / 6.0))


## Цвет толщи воды по глубине — плавный переход по палитре Aqua Splash (view/look.gd).
static func scatter(depth: float) -> Color:
	var d := maxf(depth, 0.0)
	var c: Color = Look.SEA_SHALLOW.srgb_to_linear().lerp(Look.SEA_AQUA.srgb_to_linear(), smoothstep(0.0, 1.5, d))
	c = c.lerp(Look.SEA_TURQUOISE.srgb_to_linear(), smoothstep(1.2, 4.5, d))
	c = c.lerp(Look.SEA_DEEP_EDGE.srgb_to_linear(), smoothstep(4.0, 9.0, d))
	return c.lerp(Look.SEA_DEEP.srgb_to_linear(), smoothstep(8.0, 18.0, d))


## Цвет воды над дном цвета bed (линейный) на глубине depth — тот же расчёт, что в
## шейдере моря при взгляде сверху: дно гаснет с глубиной, толща воды набирает цвет.
static func water_color(depth: float, bed: Color) -> Color:
	var d := maxf(depth, 0.0)
	var sc := scatter(d)
	var tr := Vector3(exp(-0.70 * d), exp(-0.24 * d), exp(-0.16 * d))
	return Color(bed.r * tr.x + sc.r * (1.0 - tr.x), bed.g * tr.y + sc.g * (1.0 - tr.y), bed.b * tr.z + sc.b * (1.0 - tr.z))


# --- Поле моря ---

static func _distance(open: PackedByteArray, w: int, h: int) -> PackedFloat32Array:
	# Расстояние (в клетках) от каждой клетки до ближайшей клетки с open = 0.
	var d := PackedFloat32Array()
	d.resize(w * h)
	for i in w * h:
		d[i] = FAR if open[i] == 1 else 0.0
	var diag := 1.41421
	for y in h:
		for x in w:
			var i := y * w + x
			var v := d[i]
			if v == 0.0:
				continue
			if x > 0:
				v = minf(v, d[i - 1] + 1.0)
			if y > 0:
				v = minf(v, d[i - w] + 1.0)
				if x > 0:
					v = minf(v, d[i - w - 1] + diag)
				if x < w - 1:
					v = minf(v, d[i - w + 1] + diag)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var v := d[i]
			if v == 0.0:
				continue
			if x < w - 1:
				v = minf(v, d[i + 1] + 1.0)
			if y < h - 1:
				v = minf(v, d[i + w] + 1.0)
				if x < w - 1:
					v = minf(v, d[i + w + 1] + diag)
				if x > 0:
					v = minf(v, d[i + w - 1] + diag)
			d[i] = v
	return d


## Поле моря карты. shore — расстояние до берега в клетках: в воде больше нуля, на суше
## меньше, на самой кромке ноль. depth — глубина в метрах (на суше 0). rock — доля скал
## среди суши рядом (0 — песок, 1 — скала). cells — сколько клеток моря; 0 — моря нет.
const River=preload("res://view/east_river.gd")
static func field(world: RefCounted, sandy:=false, valley:=false) -> Dictionary:
	var w: int = world.width
	var h: int = world.height
	var sea := PackedByteArray()
	sea.resize(w * h)
	var land := PackedByteArray()
	land.resize(w * h)
	var cells := 0
	for i in w * h:
		var wet: bool = world.terrain[i] == Terrain.SEA or (valley and world.terrain[i]==Terrain.WATER)
		sea[i] = 1 if wet else 0
		land[i] = 0 if wet else 1
		cells += 1 if wet else 0
	var result := {"w": w, "h": h, "cells": cells, "shore": PackedFloat32Array(), "depth": PackedFloat32Array(), "rock": PackedFloat32Array(), "image": null}
	if cells == 0:
		return result
	var to_land := _distance(sea, w, h)
	var to_sea := _distance(land, w, h)
	var shore := PackedFloat32Array()
	shore.resize(w * h)
	var depth := PackedFloat32Array()
	depth.resize(w * h)
	var rock := PackedFloat32Array()
	rock.resize(w * h)
	var real: bool = world.ground.size() == w * h and world.cell_size > 0.0
	var data := PackedFloat32Array()
	data.resize(w * h * 4)
	for y in h:
		for x in w:
			var i := y * w + x
			shore[i] = to_land[i] - 0.5 if sea[i] == 1 else 0.5 - to_sea[i]
			if absf(shore[i]) < 3.5:
				var stone := 0
				var dry := 0
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var nx := x + dx
						var ny := y + dy
						if nx < 0 or ny < 0 or nx >= w or ny >= h or sea[ny * w + nx] == 1:
							continue
						dry += 1
						if not sandy and world.terrain[ny * w + nx] == Terrain.ROCK:
							stone += 1
				rock[i] = float(stone) / dry if dry > 0 else 0.0
			if sea[i] == 1:
				depth[i] = depth_profile(shore[i], rock[i])
				# Карта сама задала дно ниже моря (гавань) — берём большее.
				if real and world.ground[i] < 0.0:
					depth[i] = maxf(depth[i], -world.ground[i])
			var fresh:=0.
			if valley and x>=60 and y<30:
				var p:=Vector2(x+.5,y+.5)
				fresh=River.weight(p)
				var distance=River.shore(p)+.36
				if y<24 and distance> -2.:
					shore[i]=lerpf(shore[i],distance,smoothstep(-2.,-.7,distance))
				var bed=maxf(0.,shore[i])*(.85+.19*sin(p.y*.73))
				var turn=River.bend(p)
				bed*=1.-.56*turn
				# Fade shallow water to a thin film on the sand bar.
				bed*=smoothstep(-.21,.52,shore[i])
				depth[i]=lerpf(depth[i],minf(bed,1.85),fresh)
				# Inland cells use the third texture channel for signed curvature.
				data[i * 4 + 2]=turn
			data[i * 4] = shore[i]
			data[i * 4 + 1] = depth[i]
			if fresh<.001: data[i * 4 + 2] = rock[i]
			data[i * 4 + 3] = fresh if valley else 1.0
	var image := Image.create_from_data(w, h, false, Image.FORMAT_RGBAF, data.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	result["shore"] = shore
	result["depth"] = depth
	result["rock"] = rock
	result["image"] = image
	return result


## Поле в точке g (клетки, дробные): [расстояние до берега, глубина, скалы]. Значение
## клетки стоит в её середине, между серединами — плавный переход (как в шейдере).
## Пустое поле (моря нет) — суша: [-FAR, 0, 0].
static func at(fld: Dictionary, g: Vector2) -> Array:
	if fld.get("cells", 0) == 0:
		return [-FAR, 0.0, 0.0]
	var w: int = fld["w"]
	var h: int = fld["h"]
	var fx := clampf(g.x - 0.5, 0.0, w - 1.0)
	var fy := clampf(g.y - 0.5, 0.0, h - 1.0)
	var x0 := int(fx)
	var y0 := int(fy)
	var x1 := mini(x0 + 1, w - 1)
	var y1 := mini(y0 + 1, h - 1)
	var tx := fx - x0
	var ty := fy - y0
	var tl := y0 * w + x0
	var tr := y0 * w + x1
	var bl := y1 * w + x0
	var br := y1 * w + x1
	var shore: PackedFloat32Array = fld["shore"]
	var depth: PackedFloat32Array = fld["depth"]
	var rock: PackedFloat32Array = fld["rock"]
	return [
		lerpf(lerpf(shore[tl], shore[tr], tx), lerpf(shore[bl], shore[br], tx), ty),
		lerpf(lerpf(depth[tl], depth[tr], tx), lerpf(depth[bl], depth[br], tx), ty),
		lerpf(lerpf(rock[tl], rock[tr], tx), lerpf(rock[bl], rock[br], tx), ty),
	]
