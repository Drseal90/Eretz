extends RefCounted
## Горы (ERETZ Mountain Engine): состояние, формы и расчёты без графики — Mountain Core.
##
## Здесь то, что решает, какие горы и где; картинку по этим данным строит
## view/mountain3d.gd, а время, солнце, ветер и погоду даёт общая среда view/env.gd —
## та же, что у моря (view/sea.gd).
##
## Горы неподвижны: поле высот и сетки считаются один раз и больше не меняются.
## Движутся только свет, тени облаков, пыль, марево, влага и вода.
##
## Семь семейств форм по фотографиям руководителя (assets/mountains/, каталог —
## assets/generated/mountain/catalog.json):
##   F01 зубчатый хребет с отрогами и седловинами;     F02 трещиноватый массив с тёмными зонами;
##   F03 слоистый уступ, останец;                      F04 скальные столбы (отдельные тела);
##   F05 узкое ущелье (стены с нишами и навесами);     F06 осыпь и сухое русло;
##   F07 открытая долина и дальние хребты.
## Поле высот не может описать навес, поэтому столбы и стены ущелья — отдельные сетки.
##
## Откуда форма (source): "procedural" — выдумана программой по образцу фотографий;
## "dem" — настоящие высоты карты (from_world). Выдуманная форма настоящие высоты
## не подменяет: карта Эцион-Гевер этим кодом не меняется.
##
## Горы — картинка: на правила игры не влияют.

const Assets = preload("res://view/mountain_assets.gd")
const Terrain = preload("res://sim/terrain.gd")

## Что можно выключить по отдельности: тени облаков, пыль, марево, дымка дали, влага,
## мелкий рельеф камня, осыпные камни.
const EFFECTS := ["clouds", "dust", "haze", "air", "wet", "relief", "scree", "plants", "rain"]
## Служебные виды: материалы, уклон, происхождение формы, наклон мелкого рельефа,
## тени облаков, сток, влага, семейства форм.
const DEBUGS := ["", "material", "slope", "source", "normal", "clouds", "flow", "wet", "family", "albedo"]
const QUALITIES := ["low", "medium", "high"]
const SAVE_VERSION := 1

## Семейства форм в поле: что стоит в field["family"].
const VALLEY := 0
const RIDGE := 1
const MASSIF := 2
const SCARP := 3
const PILLAR := 4
const CANYON := 5
const SCREE := 6
const SEA := 7
## Климаты карт, где горы — как на снимках (Эйлат и Негев): там камень карты берётся
## из фотографий. На известняковых холмах (Иудея, Шефела) камень остаётся прежним.
const PHOTO_CLIMATES := ["aravah", "negev"]
const FAMILY_NAMES := ["F07 долина", "F01 хребет", "F02 массив", "F03 уступ", "F04 столбы", "F05 ущелье", "F06 осыпь и русло", "море"]

## Угол естественного откоса осыпи (тангенс): круче щебень не лежит.
const REPOSE := 0.66
## Пробная карта лаборатории: 128 × 128 клеток по 4 м — участок 512 × 512 м.
const LAB_CELLS := 128
const LAB_CELL_M := 4.0
const LAB_SAMPLES := 513
## Пласты останца снизу вверх: [толщина в метрах, твёрдый ли, материал]. Твёрдый пласт
## стоит стенкой, мягкий лежит откосом. Толщины разные — ступени не одинаковые.
const STRATA := [
	[5.0, false, Assets.RED], [8.0, true, Assets.RED], [3.5, false, Assets.RED], [6.0, true, Assets.RED],
	[4.5, false, Assets.PALE], [9.0, true, Assets.RED], [3.0, false, Assets.RED], [7.0, true, Assets.PALE],
	[4.0, false, Assets.PALE], [8.0, true, Assets.PALE],
]
## Сколько метров по горизонтали занимает метр высоты: у стенки и у откоса.
const RUN_HARD := 0.10
const RUN_SOFT := 1.55

var effects := {"clouds": true, "dust": true, "haze": true, "air": true, "wet": true, "relief": true, "scree": true, "plants": true, "rain": true}
var debug := 0
var quality := 2
var seed_value := 1227
var enabled := true


func toggle(effect: String) -> bool:
	if not effects.has(effect):
		return false
	effects[effect] = not effects[effect]
	return true


func set_debug(name: String) -> bool:
	var at := DEBUGS.find(name)
	if at < 0:
		return false
	debug = at
	return true


func set_quality(name: String) -> bool:
	var at := QUALITIES.find(name)
	if at < 0:
		return false
	quality = at
	return true


## Включён ли эффект с учётом научного вида: в нём работают только рельеф и осыпь.
func on(effect: String, neutral := false) -> bool:
	if neutral and not effect in ["relief", "scree", "plants"]:
		return false
	return effects.get(effect, false)


func snapshot() -> Dictionary:
	return {"effects": effects.duplicate(), "debug": DEBUGS[debug], "quality": QUALITIES[quality], "seed": seed_value, "enabled": enabled}


func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "enabled": enabled, "effects": effects.duplicate(), "quality": QUALITIES[quality], "seed": seed_value}


func from_dict(d: Variant) -> bool:
	if not d is Dictionary or int(d.get("version", 0)) != SAVE_VERSION:
		return false
	if not d.get("effects") is Dictionary or not d.get("quality") is String or not d["quality"] in QUALITIES:
		return false
	for key: String in EFFECTS:
		if not d["effects"].get(key) is bool:
			return false
	for key: String in EFFECTS:
		effects[key] = d["effects"][key]
	quality = QUALITIES.find(d["quality"])
	seed_value = int(d.get("seed", seed_value))
	if d.get("enabled") is bool:
		enabled = d["enabled"]
	return true


## Годятся ли горы из фотографий карте с таким климатом.
static func fits(climate: String) -> bool:
	return climate in PHOTO_CLIMATES


# --- Шум ---

static func _noise(seed_value: int, period_m: float, octaves := 1, ridged := false) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = seed_value
	n.frequency = 1.0 / period_m
	if octaves > 1:
		n.fractal_type = FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = octaves
		n.fractal_gain = 0.5
	else:
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n


## Расстояние от точки до ломаной: [расстояние, доля пути вдоль ломаной 0…1, с какой
## стороны (+1 — справа по ходу, −1 — слева)].
static func poly_dist(p: Vector2, poly: PackedVector2Array) -> Array:
	var best := INF
	var along := 0.0
	var side := 1.0
	var total := 0.0
	var lens := []
	for i in poly.size() - 1:
		lens.append(poly[i].distance_to(poly[i + 1]))
		total += lens[i]
	var run := 0.0
	for i in poly.size() - 1:
		var a := poly[i]
		var ab := poly[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			along = (run + lens[i] * t) / total
			side = 1.0 if ab.cross(p - a) > 0.0 else -1.0
		run += lens[i]
	return [best, along, side]


# --- Пробная карта лаборатории ---

## Ось хребта, метры (с запада на восток вдоль северного края).
static func ridge_axis() -> PackedVector2Array:
	var knots := PackedVector2Array([Vector2(-20, 138), Vector2(70, 104), Vector2(165, 86), Vector2(250, 60), Vector2(330, 52), Vector2(400, 20)])
	# Ось — плавная кривая через опорные точки: на изломах ломаной склон шёл бы ступенькой.
	var out := PackedVector2Array()
	for i in knots.size() - 1:
		var p0 := knots[maxi(i - 1, 0)]
		var p3 := knots[mini(i + 2, knots.size() - 1)]
		for s in 6:
			out.append(knots[i].cubic_interpolate(knots[i + 1], p0, p3, s / 6.0))
	out.append(knots[knots.size() - 1])
	return out


## Середина сухого русла на широте z, метры.
static func wadi_x(z: float) -> float:
	return 205.0 + 30.0 * sin(z / 58.0) + 13.0 * sin(z / 23.0 + 1.3)


## Середина ущелья на долготе x, метры.
static func canyon_z(x: float) -> float:
	return 292.0 + 17.0 * sin(x / 22.0) + 7.0 * sin(x / 9.5 + 1.0)


## Полуширина дна ущелья на долготе x, метры: то теснее, то шире.
static func canyon_half(x: float) -> float:
	return 4.6 + 1.9 * sin(x / 13.0 + 0.7) + 1.0 * sin(x / 5.3)


## Где берег на долготе x, метры (южнее — море).
static func shore_z(x: float) -> float:
	return 446.0 + 20.0 * sin(x / 74.0 + 0.4) + 8.0 * sin(x / 27.0)


## Пробная карта: тёмный зубчатый хребет на севере, красно-светлый слоистый останец с
## ущельем на востоке, столбы у его юго-западного угла, осыпи, сухое русло через
## светлую долину и залив на юге. samples — точек поля по стороне (513 — метр на точку).
## Возвращает поле: высоты в метрах, веса материалов, семейства, рыхлый грунт, сток,
## места столбов, ось ущелья. Одно зерно — одна и та же карта.
static func lab(seed_value := 1227, samples := LAB_SAMPLES) -> Dictionary:
	var n := samples
	var size_m := LAB_CELLS * LAB_CELL_M
	var step := size_m / (n - 1)
	var low := _noise(seed_value, 190.0)
	var mid := _noise(seed_value + 1, 62.0)
	var fine := _noise(seed_value + 2, 17.0, 2)
	var crag := _noise(seed_value + 3, 48.0, 4, true)
	var chip := _noise(seed_value + 4, 11.0, 3, true)
	var bed := _noise(seed_value + 5, 34.0)
	var axis := ridge_axis()
	var height := PackedFloat32Array()
	height.resize(n * n)
	var family := PackedByteArray()
	family.resize(n * n)
	# Заготовки для весов материалов: осыпь, тёмная зона, доля светлого пласта, русло,
	# стены ущелья.
	var talus := PackedFloat32Array()
	var dark := PackedFloat32Array()
	var pale := PackedFloat32Array()
	var wadi := PackedFloat32Array()
	var ochre := PackedFloat32Array()
	var sandy := PackedFloat32Array()
	for arr: PackedFloat32Array in [talus, dark, pale, wadi, ochre, sandy]:
		arr.resize(n * n)
	var strata_top := 0.0
	for layer: Array in STRATA:
		strata_top += layer[0]
	for j in n:
		var z := j * step
		for i in n:
			var x := i * step
			var at := j * n + i
			var p := Vector2(x, z)
			var n_low := low.get_noise_2d(x, z)
			var n_mid := mid.get_noise_2d(x, z)
			# F07. Долина: пологая, поднимается к северу, у берега сходит к воде.
			var to_shore := shore_z(x) - z + 10.0 * n_low
			var h := 7.0 + 4.0 * n_low + 1.2 * n_mid + (1.0 - z / size_m) * 11.0
			h = h * smoothstep(0.0, 70.0, to_shore) + 0.5
			var kind := VALLEY
			if to_shore < 0.0:
				# Дно залива: полого уходит вниз.
				height[at] = maxf(to_shore * 0.11, -7.0)
				family[at] = SEA
				continue
			# F06. Сухое русло: неглубокая ложбина с галькой.
			var off := absf(x - wadi_x(z)) / (8.0 + 3.0 * sin(z / 31.0))
			if z > 118.0 and off < 1.6:
				var cut := 1.0 - smoothstep(0.35, 1.0, off)
				h -= 1.7 * cut * smoothstep(118.0, 150.0, z)
				wadi[at] = 1.0 - smoothstep(0.7, 1.5, off)
				if wadi[at] > 0.5:
					kind = SCREE
			var ground := h
			# F01, F02. Хребет: гребень разной высоты с седловинами, отроги и промоины.
			if z < 340.0:
				var near: Array = poly_dist(p, axis)
				var d: float = near[0]
				var t: float = near[1]
				var south: bool = near[2] > 0.0
				# Гребень: несколько вершин и седловин, к концам хребет плавно сходит на нет.
				var crest := 100.0 * (0.58 + 0.42 * (0.5 + 0.5 * bed.get_noise_2d(t * 170.0, 7.0))) * smoothstep(-0.02, 0.26, t) * (1.0 - 0.55 * smoothstep(0.70, 1.0, t))
				# Отроги: подножие то выдаётся в долину, то отступает промоиной.
				var spur := 0.5 + 0.5 * mid.get_noise_2d(t * 440.0, 40.0 if south else 160.0)
				spur = spur * spur
				# У гребня промоины сходят на нет: отроги расходятся только книзу.
				var wide := (128.0 if south else 92.0) + (78.0 * spur - 22.0) * smoothstep(20.0, 110.0, d) + 18.0 * n_low
				var u := d / wide
				# Сам гребень скруглён: не лезвие, а выветренная вершина.
				var uu := sqrt(u * u + 0.0036) - 0.06
				var rock := 0.0
				if u < 1.0:
					var rid := 0.5 + 0.5 * crag.get_noise_2d(x, z)
					# Склон вогнутый, как у настоящей горы: у гребня круче, к подножию положе;
					# рёбра и ложбины размыва идут от гребня вниз.
					rock = crest * pow(1.0 - uu, 1.6) * (0.64 + 0.36 * rid)
					# Скальные выходы у гребня и мелкая рваная порода по склону — без частокола.
					rock += 3.5 * (0.5 + 0.5 * chip.get_noise_2d(x * 0.6, z * 0.6)) * (1.0 - smoothstep(0.0, 0.35, u)) * crest / 100.0
					rock += 1.3 * chip.get_noise_2d(x * 1.7, z * 1.7) * smoothstep(0.02, 0.2, 1.0 - u)
				# Осыпь у подножия: в промоинах её больше и тянется она дальше.
				var gully := 1.0 - spur
				var reach := 34.0 + 34.0 * gully
				var apron := 0.0
				var from_foot := d - 0.80 * wide
				if from_foot < reach and crest > 20.0:
					apron = (7.0 + 11.0 * gully) * pow(clampf(1.0 - maxf(from_foot, 0.0) / reach, 0.0, 1.0), 1.7)
					apron *= crest / 100.0
				if rock > 0.5 or apron > 0.05:
					h = ground + maxf(rock, apron)
					# Край шлейфа тонет в песке долины, а не обрывается чертой.
					sandy[at] = 1.0 - smoothstep(0.1, 3.2, maxf(rock, apron) + 0.8 * n_mid)
					talus[at] = smoothstep(-1.5, 1.5, apron - rock) * smoothstep(0.2, 1.2, apron)
					kind = SCREE if talus[at] > 0.5 else RIDGE
					# Тёмная зона — не пятнами, а жилой поперёк хребта и участком на склоне.
					var vein := 1.0 - smoothstep(5.0, 11.0, absf((x - 150.0) - (z - 60.0) * 0.38 + 9.0 * n_mid))
					var patch := smoothstep(0.15, 0.4, low.get_noise_2d(x * 1.6 + 300.0, z * 1.6)) * smoothstep(0.52, 0.66, t) * (1.0 - smoothstep(0.80, 0.88, t))
					dark[at] = maxf(vein, patch) * (1.0 - talus[at])
					if dark[at] > 0.5 and kind == RIDGE:
						kind = MASSIF
			# F03. Останец: пласты разной толщины, твёрдые стоят стенкой, мягкие — откосом.
			var q := mesa_q(p, n_low, n_mid)
			if q > -0.32:
				var inward := q * 96.0
				var layered := 0.0
				var tone := 0.0
				if inward > 0.0:
					var rem := inward + 2.5 * fine.get_noise_2d(x, z)
					for li in STRATA.size():
						if rem <= 0.0:
							break
						var layer: Array = STRATA[li]
						var hard: bool = layer[1]
						var run: float = layer[0] * (RUN_HARD if hard else RUN_SOFT) * (1.0 + 0.45 * bed.get_noise_2d(x + li * 97.0, z - li * 53.0))
						var f := minf(rem / maxf(run, 0.05), 1.0)
						layered += layer[0] * (smoothstep(0.0, 1.0, f) if hard else f)
						tone = lerpf(tone, 1.0 if layer[2] == Assets.PALE else 0.0, smoothstep(0.0, 0.6, f))
						if not hard and f < 1.0:
							talus[at] = maxf(talus[at], 0.55 * smoothstep(0.1, 0.5, f) * (0.5 + 0.5 * n_mid))
						rem -= run
					# Верх останца не плоский стол: пологие бугры.
					if layered >= strata_top - 0.01:
						layered += 1.5 * n_mid + 0.6 * fine.get_noise_2d(x, z)
				# Осыпь под уступом.
				var skirt := 6.0 * (1.0 + 0.5 * n_mid) * pow(clampf(1.0 + inward / 30.0, 0.0, 1.0), 1.6) if inward <= 4.0 else 0.0
				if layered > 0.3 or skirt > 0.2:
					h = maxf(h, ground + maxf(layered, skirt))
					if skirt > layered:
						talus[at] = maxf(talus[at], smoothstep(0.2, 1.5, skirt))
						sandy[at] = 1.0 - smoothstep(0.2, 2.6, skirt + 0.6 * n_mid)
						kind = SCREE
					else:
						kind = SCARP
						pale[at] = tone
						talus[at] *= 0.8
				# F05. Ущелье прорезает останец: дно почти ровное, стены круты.
				if x > 300.0:
					var cz := canyon_z(x)
					var slope := 17.0 / 22.0 * cos(x / 22.0) + 7.0 / 9.5 * cos(x / 9.5 + 1.0)
					var across := absf(z - cz) / sqrt(1.0 + slope * slope)
					var half := canyon_half(x) + 2.5
					if across < half + 9.0:
						var floor_h := ground + (x - 300.0) * 0.025 + 0.4 * fine.get_noise_2d(x, z)
						if across < half + 1.2 and h > floor_h:
							h = lerpf(floor_h, h, pow(clampf((across - half) / 1.2, 0.0, 1.0), 0.7))
							kind = CANYON
							talus[at] = 0.0
						# У самой кромки ущелья камень один — охристый: иначе по отвесу шли бы полосы.
						ochre[at] = (1.0 - smoothstep(half + 3.5, half + 10.0, across)) * maxf(smoothstep(1.0, 4.0, h - floor_h + 1.0), 1.0 - smoothstep(half + 2.0, half + 3.5, across))
						if across < half:
							wadi[at] = maxf(wadi[at], 0.7)
			height[at] = h
			family[at] = kind
	var field := {"n": n, "cells": LAB_CELLS, "cell_m": LAB_CELL_M, "step_m": step, "sea_level": 0.0,
		"height": height, "family": family, "source": "procedural", "seed": seed_value,
		"pillars": [], "canyon": {"x_from": 318.0, "x_to": size_m, "lift": 2.5}}
	_paint(field, talus, dark, pale, wadi, ochre, mid, PackedFloat32Array(), sandy)
	field["flow"] = flow(field)
	field["pillars"] = _lab_pillars(field, seed_value)
	return field


## Насколько точка внутри останца: больше нуля — внутри, меньше — снаружи (доли его
## радиуса). Край гуляет: мысы и выемки.
static func mesa_q(p: Vector2, n_low: float, n_mid: float) -> float:
	var dx := (p.x - 428.0) / 100.0
	var dz := (p.y - 290.0) / 138.0
	return 1.0 - sqrt(dx * dx + dz * dz) + 0.20 * n_low + 0.07 * n_mid


## Веса материалов по заготовкам и уклону: две картинки по четыре веса и рыхлый грунт.
static func _paint(field: Dictionary, talus: PackedFloat32Array, dark: PackedFloat32Array, pale: PackedFloat32Array,
		wadi: PackedFloat32Array, ochre: PackedFloat32Array, mid: FastNoiseLite, rocky := PackedFloat32Array(), sandy := PackedFloat32Array()) -> void:
	var n: int = field["n"]
	var step: float = field["step_m"]
	var height: PackedFloat32Array = field["height"]
	var family: PackedByteArray = field["family"]
	var a := PackedByteArray()
	var b := PackedByteArray()
	a.resize(n * n * 4)
	b.resize(n * n * 4)
	var loose := PackedFloat32Array()
	loose.resize(n * n)
	var slope_map := PackedFloat32Array()
	slope_map.resize(n * n)
	var w := PackedFloat32Array()
	w.resize(8)
	for j in n:
		var up := maxi(j - 1, 0) * n
		var down := mini(j + 1, n - 1) * n
		for i in n:
			var at := j * n + i
			var dx := (height[j * n + mini(i + 1, n - 1)] - height[j * n + maxi(i - 1, 0)]) / (2.0 * step)
			var dz := (height[down + i] - height[up + i]) / (2.0 * step)
			var slope := sqrt(dx * dx + dz * dz)
			slope_map[at] = slope
			w.fill(0.0)
			var kind := family[at]
			var patch := 0.5 + 0.5 * mid.get_noise_2d(i * step * 2.1 + 90.0, j * step * 2.1)
			# На пологом месте скалы лежит щебень, на крутом камень голый.
			var debris := maxf(talus[at], 0.75 * (1.0 - smoothstep(0.45, 0.80, slope)) if kind in [RIDGE, MASSIF, SCARP] else talus[at])
			# Круче естественного откоса щебень не держится.
			debris *= 1.0 - smoothstep(REPOSE + 0.12, REPOSE + 0.45, slope)
			# Русло — галька долины, а не скала.
			if kind == SCREE and wadi[at] > 0.3 and talus[at] < 0.1:
				kind = VALLEY
			if not rocky.is_empty():
				# Настоящие высоты: порода, осыпь и песок переходят друг в друга плавно.
				if kind != SEA:
					var rest := maxf(1.0 - rocky[at] - talus[at], 0.0)
					var pebbles := maxf(wadi[at], smoothstep(0.55, 0.8, patch) * 0.7)
					w[Assets.RUST] = rocky[at] * (1.0 - dark[at])
					w[Assets.DARK] = rocky[at] * dark[at]
					w[Assets.TALUS] = talus[at]
					w[Assets.GRAVEL] = rest * pebbles
					w[Assets.SAND] = rest * (1.0 - pebbles)
				else:
					w[Assets.SAND] = 1.0
			match kind if rocky.is_empty() else -1:
				-1:
					pass
				RIDGE, MASSIF, SCREE, SCARP, CANYON:
					var rock := 1.0 - debris
					if kind == SCARP or kind == CANYON or pale[at] > 0.0 or ochre[at] > 0.0:
						var o := ochre[at]
						w[Assets.OCHRE] = rock * o
						w[Assets.RED] = rock * (1.0 - o) * (1.0 - pale[at])
						w[Assets.PALE] = rock * (1.0 - o) * pale[at]
					else:
						w[Assets.RUST] = rock * (1.0 - dark[at])
						w[Assets.DARK] = rock * dark[at]
					w[Assets.TALUS] = debris
					if kind == SCARP and slope < 0.25 and talus[at] < 0.2:
						# Ровный верх останца и полки: выветренная плита, галька, песок.
						w[Assets.TALUS] = debris * 0.25
						w[Assets.GRAVEL] = debris * (0.25 + 0.4 * patch)
						w[Assets.SAND] = debris * (0.5 - 0.4 * patch)
					if kind == CANYON and slope < 0.3:
						w[Assets.SAND] = 0.6
						w[Assets.GRAVEL] = 0.4
						w[Assets.TALUS] = 0.0
						w[Assets.OCHRE] = 0.0
					if not sandy.is_empty() and sandy[at] > 0.0 and kind != CANYON:
						var s := sandy[at]
						for k in 8:
							w[k] *= 1.0 - s
						w[Assets.SAND] += s * (0.75 - 0.4 * patch)
						w[Assets.GRAVEL] += s * (0.25 + 0.4 * patch)
				_:
					var gravel := maxf(wadi[at], smoothstep(0.55, 0.8, patch) * 0.7)
					w[Assets.GRAVEL] = gravel
					w[Assets.SAND] = 1.0 - gravel
					w[Assets.TALUS] = debris
			var sum := 0.0
			for k in 8:
				sum += w[k]
			for k in 8:
				var byte := int(w[k] / maxf(sum, 0.001) * 255.0 + 0.5)
				if k < 4:
					a[at * 4 + k] = byte
				else:
					b[at * 4 + k - 4] = byte
			# Рыхлый грунт (с него ветер поднимает пыль): песок, меньше — галька и осыпь.
			loose[at] = 0.0 if kind == SEA else (w[Assets.SAND] + 0.5 * w[Assets.GRAVEL] + 0.25 * w[Assets.TALUS]) / maxf(sum, 0.001)
	field["splat_a"] = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, a)
	field["splat_b"] = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, b)
	field["loose"] = loose
	field["slope"] = slope_map


## Сток по полю (приближение для вида): сколько воды собирается в точке, 0…1. Считается
## на сетке вчетверо реже поля: вода идёт в самого низкого соседа. Возвращает
## {"n": сторона сетки, "data": числа}. Это не гидрология правил игры (sim/water.gd), а
## только рисунок мокрых ложбин после дождя.
static func flow(field: Dictionary) -> Dictionary:
	var n: int = field["n"]
	var k := maxi((n - 1) / 128, 1)
	var m := (n - 1) / k + 1
	var height: PackedFloat32Array = field["height"]
	var h := PackedFloat32Array()
	h.resize(m * m)
	var order := []
	for j in m:
		for i in m:
			h[j * m + i] = height[mini(j * k, n - 1) * n + mini(i * k, n - 1)]
			order.append(j * m + i)
	order.sort_custom(func(x: int, y: int) -> bool: return h[x] > h[y])
	var acc := PackedFloat32Array()
	acc.resize(m * m)
	acc.fill(1.0)
	var sea: float = field["sea_level"]
	for at: int in order:
		if h[at] <= sea:
			continue
		var i: int = at % m
		var j: int = at / m
		var best := -1
		var drop := 0.0
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var x := i + di
				var y := j + dj
				if (di == 0 and dj == 0) or x < 0 or y < 0 or x >= m or y >= m:
					continue
				var fall := (h[at] - h[y * m + x]) / (1.414 if di != 0 and dj != 0 else 1.0)
				if fall > drop:
					drop = fall
					best = y * m + x
		if best >= 0:
			acc[best] += acc[at]
	var out := PackedFloat32Array()
	out.resize(m * m)
	for at in m * m:
		out[at] = 0.0 if h[at] <= sea else clampf(log(acc[at]) / log(float(m) * 6.0), 0.0, 1.0)
	return {"n": m, "data": out}


## Высота поля (метры) в точке p (метры), между точками — плавно.
static func height_at(field: Dictionary, p: Vector2) -> float:
	var n: int = field["n"]
	var step: float = field["step_m"]
	var fx := clampf(p.x / step, 0.0, n - 1.001)
	var fy := clampf(p.y / step, 0.0, n - 1.001)
	var x0 := int(fx)
	var y0 := int(fy)
	var tx := fx - x0
	var ty := fy - y0
	var h: PackedFloat32Array = field["height"]
	return lerpf(lerpf(h[y0 * n + x0], h[y0 * n + x0 + 1], tx), lerpf(h[(y0 + 1) * n + x0], h[(y0 + 1) * n + x0 + 1], tx), ty)


## Вес материала k (0…7) в точке поля (i, j), 0…1.
static func weight(field: Dictionary, i: int, j: int, k: int) -> float:
	var img: Image = field["splat_a"] if k < 4 else field["splat_b"]
	return img.get_pixel(i, j)[k % 4]


# --- F04. Столбы ---

## Где стоят столбы пробной карты: у юго-западного угла останца, вплотную к уступу.
static func _lab_pillars(field: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 3
	var low := _noise(seed_value, 190.0)
	var mid := _noise(seed_value + 1, 62.0)
	var out := []
	for k in 5:
		# Идём от середины останца наружу, пока не выйдем за его край.
		var angle := PI * (0.60 + 0.085 * k) + rng.randf_range(-0.02, 0.02)
		var dir := Vector2(cos(angle), sin(angle))
		var p := Vector2(428.0, 290.0)
		for s in 400:
			p += dir
			if mesa_q(p, low.get_noise_2d(p.x, p.y), mid.get_noise_2d(p.x, p.y)) < -0.02:
				break
		p += dir * rng.randf_range(1.0, 5.0)
		var radius := rng.randf_range(6.5, 9.5)
		out.append({"at": p, "base": height_at(field, p) - 1.5, "radius": radius, "height": rng.randf_range(34.0, 47.0), "seed": seed_value + k * 131})
	return out


## Сетка одного столба (метры, от середины подошвы): [точки, нормали, номера вершин].
## Столб не круглый: бока в лопастях, вдоль — расселины, по высоте — уступчики пластов,
## под шапкой шея уже самой шапки (навес), верх скруглён.
static func pillar(seed_value: int, radius: float, tall: float, rings := 30, segs := 32) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var cracks := []
	for k in rng.randi_range(3, 5):
		cracks.append([rng.randf() * TAU, rng.randf_range(0.18, 0.34), rng.randf() * TAU, rng.randf_range(0.07, 0.12)])
	var beds := _noise(seed_value, 9.0)
	var lean := Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
	var verts := PackedVector3Array()
	for r in rings + 1:
		var v := float(r) / rings
		var y := v * tall
		# Очертание по высоте: расширение у подошвы, шея, шапка, скруглённый верх.
		var prof := 1.16 - 0.16 * smoothstep(0.0, 0.16, v)
		prof -= 0.07 * smoothstep(0.2, 0.7, v)
		prof -= 0.10 * smoothstep(0.66, 0.74, v) * (1.0 - smoothstep(0.76, 0.82, v))
		prof += 0.10 * smoothstep(0.78, 0.84, v)
		prof *= 1.0 - 0.50 * smoothstep(0.90, 1.0, v) * smoothstep(0.90, 1.0, v)
		# Уступчики пластов: резкие, разной высоты.
		var ledge := smoothstep(-0.15, 0.15, beds.get_noise_1d(y * 2.3)) - 0.5
		for s in segs:
			var a := TAU * s / segs
			var lobes := 0.10 * sin(2.0 * a + phase[0]) + 0.06 * sin(3.0 * a + phase[1]) + 0.035 * sin(5.0 * a + phase[2])
			var cut := 0.0
			for c: Array in cracks:
				var da := angle_difference(a, c[0] + 0.16 * sin(y * 0.19 + c[2]))
				cut = maxf(cut, c[1] * exp(-(da * da) / (c[3] * c[3])) * (1.0 - 0.6 * smoothstep(0.85, 1.0, v)))
			var rad := radius * (prof * (1.0 + lobes) * (1.0 - cut) + 0.045 * ledge)
			verts.append(Vector3(cos(a) * rad + lean.x * y, y, sin(a) * rad + lean.y * y))
	var top := verts.size()
	verts.append(Vector3(lean.x * tall, tall + radius * 0.06, lean.y * tall))
	var idx := PackedInt32Array()
	for r in rings:
		for s in segs:
			var a := r * segs + s
			var b := r * segs + (s + 1) % segs
			var c := a + segs
			var d := b + segs
			idx.append_array([a, c, b, b, c, d])
	for s in segs:
		idx.append_array([rings * segs + s, top, rings * segs + (s + 1) % segs])
	return [verts, smooth_normals(verts, idx), idx]


## Нормали вершин по соседним граням.
static func smooth_normals(verts: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(verts.size())
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var face := (verts[idx[t + 2]] - a).cross(verts[idx[t + 1]] - a)
		out[idx[t]] += face
		out[idx[t + 1]] += face
		out[idx[t + 2]] += face
	for i in out.size():
		out[i] = out[i].normalized() if out[i].length_squared() > 1e-12 else Vector3.UP
	return out


# --- F05. Стены ущелья ---

## Сетки двух стен ущелья пробной карты (метры, в координатах карты): по одной на
## сторону, [точки, нормали, номера вершин]. Стена гуляет: ниши, округлые выступы, в
## верхней трети местами нависает над дном. Верхний ряд уходит под кромку останца.
static func canyon_walls(field: Dictionary, rows := 16) -> Array:
	var info: Dictionary = field["canyon"]
	var seed_value: int = field["seed"]
	var bulge := _noise(seed_value + 21, 13.0, 2)
	var niche := _noise(seed_value + 22, 6.0)
	var walls := []
	var x0: float = info["x_from"]
	var x1: float = info["x_to"]
	var count := int((x1 - x0) / 1.5) + 1
	for side: float in [-1.0, 1.0]:
		var verts := PackedVector3Array()
		for s in count:
			var x := x0 + (x1 - x0) * s / (count - 1)
			var cz := canyon_z(x)
			var slope := 17.0 / 22.0 * cos(x / 22.0) + 7.0 / 9.5 * cos(x / 9.5 + 1.0)
			var normal := Vector2(-slope, 1.0).normalized() * side
			var half := canyon_half(x)
			var lift: float = info["lift"]
			var floor_h := height_at(field, Vector2(x, cz)) - 0.4
			var rim := Vector2(x, cz) + normal * (half + lift + 3.4)
			var top := height_at(field, rim)
			var tall := maxf(top - floor_h, 0.0)
			# У устья стена сходит на нет.
			var fade := smoothstep(0.0, 14.0, x - x0) * smoothstep(1.5, 9.0, tall)
			for r in rows + 1:
				var v := float(r) / rows
				var y := floor_h + tall * v
				var off := half + lift * 0.45
				# Округлые выступы и ниши: крупные и мелкие.
				off += fade * (1.7 * bulge.get_noise_3d(x, y * 0.8, side * 40.0) + 0.9 * maxf(niche.get_noise_3d(x, y * 1.6, side * 70.0), 0.0))
				# Навес: в верхней трети стена местами выдаётся над дном.
				off -= fade * 1.5 * smoothstep(0.45, 0.8, v) * (1.0 - smoothstep(0.86, 0.97, v)) * (0.5 + 0.5 * bulge.get_noise_2d(x * 0.7, side * 90.0))
				# Подошва стены чуть расходится, верхний ряд уходит под кромку.
				off -= 0.8 * (1.0 - smoothstep(0.0, 0.12, v))
				off = clampf(off, half - 1.6, half + lift + 0.7)
				if r == rows:
					off = half + lift + 3.4
					y = top - 0.35
				var at := Vector2(x, cz) + normal * off
				verts.append(Vector3(at.x, y, at.y))
		var idx := PackedInt32Array()
		for s in count - 1:
			for r in rows:
				var a := s * (rows + 1) + r
				var b := a + rows + 1
				if side > 0.0:
					idx.append_array([a, a + 1, b, b, a + 1, b + 1])
				else:
					idx.append_array([a, b, a + 1, b, b + 1, a + 1])
		walls.append([verts, smooth_normals(verts, idx), idx])
	return walls


# --- F06. Осыпные камни ---

## Угловатый обломок (метры, размером около единицы): [точки, нормали] — грани плоские.
static func boulder(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var t := (1.0 + sqrt(5.0)) / 2.0
	var base := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var squash := Vector3(rng.randf_range(0.8, 1.25), rng.randf_range(0.45, 0.8), rng.randf_range(0.7, 1.1))
	var pts := []
	for v: Vector3 in base:
		pts.append(v.normalized() * rng.randf_range(0.62, 1.0) * squash * 0.5)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for f in range(0, faces.size(), 3):
		var a: Vector3 = pts[faces[f]]
		var b: Vector3 = pts[faces[f + 1]]
		var c: Vector3 = pts[faces[f + 2]]
		var nrm := (c - a).cross(b - a).normalized()
		if nrm.dot(a + b + c) < 0.0:
			nrm = -nrm
			verts.append_array([a, c, b])
		else:
			verts.append_array([a, b, c])
		normals.append_array([nrm, nrm, nrm])
	return [verts, normals]


## Где растут кусты и деревья пустыни: [место (метры, y — высота), порода, зерно]. Не
## ровным слоем: акации и тамариски держатся сухого русла (там под галькой вода), на
## песке долины — редкие кустики, у подножия осыпей — колючки. На голой скале, крутом
## склоне и у самой воды ничего не растёт.
static func plant_spots(field: Dictionary, count: int, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 17 + 3
	var n: int = field["n"]
	var step: float = field["step_m"]
	var slope: PackedFloat32Array = field["slope"]
	var family: PackedByteArray = field["family"]
	var out := []
	var tries := 0
	while out.size() < count and tries < count * 60:
		tries += 1
		var i := rng.randi_range(2, n - 3)
		var j := rng.randi_range(2, n - 3)
		var at := j * n + i
		if family[at] == SEA or slope[at] > 0.28 or field["height"][at] < field["sea_level"] + 1.2:
			continue
		var gravel := weight(field, i, j, Assets.GRAVEL)
		var sand := weight(field, i, j, Assets.SAND)
		var talus := weight(field, i, j, Assets.TALUS)
		if gravel + sand + talus < 0.7:
			continue
		var species := ""
		var roll := rng.randf()
		if gravel > 0.45:
			# Русло: деревья и высокие кусты.
			if rng.randf() > 0.55:
				continue
			species = "acacia" if roll < 0.5 else ("tamarisk" if roll < 0.75 else "broom")
		elif talus > 0.4:
			if rng.randf() > 0.10:
				continue
			species = "burnet"
		else:
			if rng.randf() > 0.07:
				continue
			species = "broom" if roll < 0.35 else ("burnet" if roll < 0.8 else ("sage" if roll < 0.95 else "acacia"))
		var p := Vector2(i * step + rng.randf_range(-0.5, 0.5) * step, j * step + rng.randf_range(-0.5, 0.5) * step)
		out.append([Vector3(p.x, height_at(field, p), p.y), species, rng.randi()])
	return out


## Где лежат обломки: [место (метры, y — высота), размер в метрах, поворот]. Не ровным
## слоем: там, где осыпь, и гуще в ложбинах, куда камень скатывается; крупных мало,
## мелких много.
static func scree_spots(field: Dictionary, count: int, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13 + 5
	var n: int = field["n"]
	var step: float = field["step_m"]
	var fl: Dictionary = field["flow"]
	var slope: PackedFloat32Array = field["slope"]
	var out := []
	var tries := 0
	while out.size() < count and tries < count * 40:
		tries += 1
		var i := rng.randi_range(1, n - 2)
		var j := rng.randi_range(1, n - 2)
		var w := weight(field, i, j, Assets.TALUS)
		if w < 0.35 or slope[j * n + i] > REPOSE + 0.2:
			continue
		var m: int = fl["n"]
		var gather: float = fl["data"][mini(j * (m - 1) / (n - 1), m - 1) * m + mini(i * (m - 1) / (n - 1), m - 1)]
		if rng.randf() > w * (0.25 + 0.75 * smoothstep(0.15, 0.6, gather)):
			continue
		var p := Vector2(i * step + rng.randf_range(-0.5, 0.5) * step, j * step + rng.randf_range(-0.5, 0.5) * step)
		# Размеры по степенному закону: редкие глыбы, много мелочи.
		var size := 0.5 / pow(rng.randf_range(0.02, 1.0), 0.55)
		out.append([Vector3(p.x, height_at(field, p), p.y), minf(size, 4.5), rng.randf() * TAU])
	return out


# --- Настоящие высоты ---

## Поле из настоящих высот карты (world.ground, метры): окно from со стороной cells
## клеток, sub точек поля на клетку. Форма — только из карты; программа добавляет к ней
## материалы по уклону. Нет у карты высот в метрах — пустой словарь.
static func from_world(world: RefCounted, from: Vector2i, cells: int, sub := 4) -> Dictionary:
	var w: int = world.width
	var h: int = world.height
	if world.ground.size() != w * h or world.cell_size <= 0.0:
		return {}
	cells = mini(cells, mini(w - from.x, h - from.y))
	var n := cells * sub + 1
	var step: float = world.cell_size / sub
	var height := PackedFloat32Array()
	height.resize(n * n)
	var family := PackedByteArray()
	family.resize(n * n)
	var wadi := PackedFloat32Array()
	wadi.resize(n * n)
	for j in n:
		for i in n:
			var gx := clampf(from.x + float(i) / sub - 0.5, 0.0, w - 1.001)
			var gy := clampf(from.y + float(j) / sub - 0.5, 0.0, h - 1.001)
			var x0 := int(gx)
			var y0 := int(gy)
			var tx := gx - x0
			var ty := gy - y0
			var g: PackedFloat32Array = world.ground
			height[j * n + i] = lerpf(lerpf(g[y0 * w + x0], g[y0 * w + x0 + 1], tx), lerpf(g[(y0 + 1) * w + x0], g[(y0 + 1) * w + x0 + 1], tx), ty)
			var cell := mini(from.y + j / sub, h - 1) * w + mini(from.x + i / sub, w - 1)
			var t: int = world.terrain[cell]
			family[j * n + i] = SEA if t == Terrain.SEA else (RIDGE if t == Terrain.ROCK else (SCREE if t == Terrain.WADI else VALLEY))
			wadi[j * n + i] = 1.0 if t == Terrain.WADI else 0.0
	var field := {"n": n, "cells": cells, "cell_m": world.cell_size, "step_m": step, "sea_level": 0.0,
		"height": height, "family": family, "source": "dem", "seed": 0, "pillars": [], "canyon": {},
		"origin": from, "map": world.map_name}
	# Что скала, а что долина, решает уклон настоящих высот (клетки правил слишком
	# крупны: по ним граница вышла бы ступеньками): круто — голая порода, положе — осыпь,
	# ровно — песок и галька. Тёмная порода — крупными участками, как на снимках.
	var none := PackedFloat32Array()
	none.resize(n * n)
	var talus := PackedFloat32Array()
	talus.resize(n * n)
	var dark := PackedFloat32Array()
	dark.resize(n * n)
	var bare := PackedFloat32Array()
	bare.resize(n * n)
	var vary := _noise(1227, step * 22.0)
	var zone := _noise(1231, step * 90.0)
	# Уклон считается по клеткам карты и размывается: иначе на стыках клеток он скачет, и
	# граница осыпи с песком выходит ломаной чертой.
	var m := cells + 1
	var coarse := PackedFloat32Array()
	coarse.resize(m * m)
	for cj in m:
		for ci in m:
			var fi := mini(ci * sub, n - 1)
			var fj := mini(cj * sub, n - 1)
			var e := height[fj * n + mini(fi + sub, n - 1)]
			var w0 := height[fj * n + maxi(fi - sub, 0)]
			var s0 := height[mini(fj + sub, n - 1) * n + fi]
			var n0 := height[maxi(fj - sub, 0) * n + fi]
			var gx := (e - w0) / ((mini(fi + sub, n - 1) - maxi(fi - sub, 0)) * step)
			var gz := (s0 - n0) / ((mini(fj + sub, n - 1) - maxi(fj - sub, 0)) * step)
			coarse[cj * m + ci] = sqrt(gx * gx + gz * gz)
	coarse = soften(coarse, m, 1)
	for j in n:
		for i in n:
			var at := j * n + i
			if family[at] == SEA or wadi[at] > 0.5:
				continue
			var ci := mini(i / sub, cells - 1)
			var cj := mini(j / sub, cells - 1)
			var fx := float(i) / sub - ci
			var fz := float(j) / sub - cj
			var slope := lerpf(lerpf(coarse[cj * m + ci], coarse[cj * m + ci + 1], fx), lerpf(coarse[(cj + 1) * m + ci], coarse[(cj + 1) * m + ci + 1], fx), fz)
			slope += 0.05 * vary.get_noise_2d(i * step, j * step)
			var rocky := smoothstep(0.14, 0.40, slope)
			var apron := smoothstep(0.05, 0.18, slope) * (1.0 - rocky)
			if rocky + apron < 0.05:
				family[at] = VALLEY
				continue
			var crumbled := 0.35 * rocky * (1.0 - smoothstep(0.34, 0.60, slope))
			bare[at] = rocky - crumbled
			talus[at] = clampf(apron + crumbled, 0.0, 1.0)
			dark[at] = smoothstep(0.18, 0.42, zone.get_noise_2d(i * step, j * step))
			family[at] = SCREE if talus[at] > bare[at] else (MASSIF if dark[at] > 0.5 else RIDGE)
	# Гармоничное сглаживание: доли породы и осыпи размыты, границы — плавные переходы.
	bare = soften(bare, n, 2)
	talus = soften(talus, n, 2)
	_paint(field, talus, dark, none, wadi, none, _noise(1227, step * 15.0), bare)
	field["flow"] = flow(field)
	return field


## Размыть числа поля (сторона n) по соседям, passes раз: резкие границы становятся
## плавными переходами.
static func soften(values: PackedFloat32Array, n: int, passes: int) -> PackedFloat32Array:
	var from := values
	for pass_at in passes:
		var to := PackedFloat32Array()
		to.resize(n * n)
		for j in n:
			var up := maxi(j - 1, 0) * n
			var down := mini(j + 1, n - 1) * n
			var row := j * n
			for i in n:
				var l := maxi(i - 1, 0)
				var r := mini(i + 1, n - 1)
				to[row + i] = (from[up + l] + from[up + i] + from[up + r] + from[row + l] + from[row + i] + from[row + r] + from[down + l] + from[down + i] + from[down + r]) / 9.0
		from = to
	return from


## Сводка поля для отчётов и проверок: размах высот, доли семейств и материалов.
static func summary(field: Dictionary) -> Dictionary:
	var height: PackedFloat32Array = field["height"]
	var lo := INF
	var hi := -INF
	for v: float in height:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var families := []
	families.resize(FAMILY_NAMES.size())
	families.fill(0)
	for k: int in field["family"]:
		families[k] += 1
	var shares := {}
	for k in FAMILY_NAMES.size():
		shares[FAMILY_NAMES[k]] = snappedf(float(families[k]) / height.size(), 0.001)
	return {"n": field["n"], "cells": field["cells"], "cell_m": field["cell_m"], "min_m": lo, "max_m": hi,
		"families": shares, "source": field["source"], "pillars": field["pillars"].size()}


# --- Вода ---

## Подогнать берег поля под поле моря (view/sea.gd), чтобы вода и суша сошлись без
## щели: где море — дно ниже уровня воды, где суша — земля выше. shore_of — функция:
## точка в клетках -> расстояние до берега в клетках (в воде больше нуля).
static func fit_shore(field: Dictionary, shore_of: Callable) -> void:
	var n: int = field["n"]
	var step: float = field["step_m"] / field["cell_m"]
	var height: PackedFloat32Array = field["height"]
	var family: PackedByteArray = field["family"]
	var level: float = field["sea_level"]
	for j in n:
		for i in n:
			var at := j * n + i
			if height[at] > level + 3.0:
				continue
			var s: float = shore_of.call(Vector2(i * step, j * step))
			if s > -0.3:
				height[at] = minf(height[at], level + lerpf(0.03, -0.45, smoothstep(-0.3, 0.6, s)))
				if s > 0.0:
					family[at] = SEA
			else:
				height[at] = maxf(height[at], level + 0.10)
				if family[at] == SEA:
					family[at] = VALLEY
	field["has_sea"] = true
