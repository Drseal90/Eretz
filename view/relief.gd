extends RefCounted
## Плавный рельеф для картинки. Правила игры знают только целые уровни клеток
## (0…4), а на экране холмы должны быть покатыми, без ступенек. Здесь из уровней
## получаются высоты углов клеток: уровни сглаживаются, и соседние клетки сходятся
## в общих углах. На правила это не влияет — только на то, где что нарисовано
## и в какую клетку попадает указатель.
##
## Горы — тоже часть земли, а не картинки поверх неё: каменные клетки поднимаются
## над землёй тем выше, чем дальше они от края камня. Широкая полоса камня даёт
## хребет с гребнем посередине, одинокая клетка — невысокий останец. У края камня
## высота нулевая, поэтому гора вырастает из земли без шва.
## Камень на склоне холма — не гора, а уступы: склон идёт ступенями-террасами с
## каменными стенками по линиям равной высоты и нигде не поднимается выше земли над
## собой, так что вершина холма остаётся вершиной.

const Iso = preload("res://view/iso.gd")
const Terrain = preload("res://sim/terrain.gd")

## Во сколько раз холм на экране выше, чем дала бы «ступенька» правил.
const RISE := 1.5
## Сколько раз сглаживать: больше — склоны шире и положе.
const SMOOTH_PASSES := 1
const PICK_STEP := 0.125

## На сколько частей делится сторона каменной клетки (у горы своя мелкая сетка высот).
const ROCK_SUB := 5
## Гора в разрезе: у подножия отвесная стена высотой ROCK_WALL уровней (набирается
## тем быстрее, чем больше ROCK_WALL_RATE), выше — склон к гребню, ROCK_SLOPE уровней
## на клетку.
const ROCK_WALL := 1.1
const ROCK_WALL_RATE := 3.0
const ROCK_SLOPE := 1.3
## Дальше этого числа клеток от края камня гора уже не растёт.
const ROCK_REACH := 4
const ROCK_WARP := 0.30
const ROCK_TALUS := 0.45
const ROCK_TALUS_RISE := 0.35
const ROCK_BED := 0.62
const ROCK_BED_EDGE := 0.22
const ROCK_BEDS := 0.75
const ROCK_BED_TILT := 0.03
const ROCK_GULLY := 0.30
## Подножие: контур горы скруглён (без «кирпичиков» по клеткам) и слегка гуляет;
## на этой доле клетки гора набирает полную высоту от нуля.
const FOOT_WIDTH := 0.34
const FOOT_WOBBLE := 0.12
## Уступы на склоне холма: на каком расстоянии (в клетках) смотрим перепад высот
## вокруг камня; при каком перепаде камень считается склоном холма (до CLIFF_FLAT —
## ещё гора, с CLIFF_HILL — уже уступы); высота одной террасы в уровнях; ширина
## стенки в клетках (на пологом склоне площадка широкая, а стенка всё равно крутая);
## насколько неровен её верх.
const CLIFF_REACH := 6
const CLIFF_FLAT := 0.15
const CLIFF_HILL := 0.9
const TERRACE_STEP := RISE
const TERRACE_WALL := 0.35
const TERRACE_CRAGS := 0.22
## Природный уступ: во сколько раз шире стенка там, где уступ осыпался в откос; на
## какую долю террасы линия уступа гуляет вверх по склону.
const LEDGE_FALLEN := 3.0
const LEDGE_WANDER := 0.16
## Самая высокая гора над землёй, в уровнях (для раскраски от подножия к вершине).
const ROCK_TOP := ROCK_WALL + ROCK_SLOPE * ROCK_REACH

## Поворот карты: 0…3 четверти оборота. Меняет только то, как карта ложится на
## экран; высоты и правила от него не зависят.
var turn := 0
## Camera of the 3D view (view/orbit.gd): when set, map points go to the screen through it.
var lens: RefCounted
var lens_view := Vector2(1600, 900)
const LENS_RISE := 0.41

var _w := 0
var _h := 0
## Высоты углов клеток без гор и с горами.
var _base := PackedFloat32Array()
var _corners := PackedFloat32Array()
## Самая высокая и самая низкая земля (без гор) в пределах CLIFF_REACH от угла.
var _up := PackedFloat32Array()
var _low := PackedFloat32Array()
var _old_levels := PackedByteArray()
## Номер каменной клетки -> высоты горы над землёй в узлах её мелкой сетки.
# 0 normal, 1 miniature coast, 2 bare stand. The simulation is unchanged.
var coast_style := 0
var strata=preload("res://view/strata_engine.gd").new()
var _rock := {}
var _rock_mask := PackedByteArray()
var _rock_w := 0
var _key := 0
var _terrain_key := 0
var _built := false
## Земля построена по настоящим высотам карты (world.ground), а не по уровням.
var real := false
var _top := 0.0
var _massif := FastNoiseLite.new()
var _crags := FastNoiseLite.new()
var _foot := FastNoiseLite.new()
var _gully := FastNoiseLite.new()


func _init() -> void:
	# Крупные вершины и седловины, гребни и расщелины.
	_massif.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_massif.seed = 4071
	_massif.frequency = 0.13
	_massif.fractal_type = FastNoiseLite.FRACTAL_NONE
	_crags.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_crags.seed = 977
	_crags.frequency = 0.27
	_crags.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_crags.fractal_octaves = 2
	_foot.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_foot.seed = 31
	_foot.frequency = 0.8
	_foot.fractal_type = FastNoiseLite.FRACTAL_NONE
	_gully.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_gully.seed = 613
	_gully.frequency = 0.85
	_gully.fractal_type = FastNoiseLite.FRACTAL_NONE


## Пересчитывает высоты, если изменились уровни клеток или камень на карте.
## Возвращает true, если пересчитал.
func update(world: RefCounted) -> bool:
	var key := hash([world.width, world.height, world.levels, world.ground, world.cell_size, coast_style, strata.revision if coast_style==1 else 0])
	var terrain_key := hash(world.terrain)
	if _built and key == _key and terrain_key == _terrain_key:
		return false
	var levels_changed := not _built or key != _key
	_key = key
	_terrain_key = terrain_key
	_built = true
	_w = world.width
	_h = world.height
	# Покров мог измениться и без камня (трава, лес) — тогда горы те же.
	var mask := PackedByteArray()
	mask.resize(_w * _h)
	for i in _w * _h:
		mask[i] = 1 if coast_style!=2 and world.terrain[i] == Terrain.ROCK else 0
	if not levels_changed and mask == _rock_mask:
		return false
	if levels_changed:
		_build_base(world)
	var same_grid := not levels_changed and _rock_w == _w and _rock_mask.size() == mask.size() and _old_levels.size() == mask.size()
	var old_mask := _rock_mask if same_grid else PackedByteArray()
	var old_levels := _old_levels
	_rock_mask = mask
	_rock_w = _w
	_old_levels = world.levels.duplicate()
	_build_rock(old_mask, old_levels)
	_build_apron(world)
	_corners = _base.duplicate()
	_top = 0.0
	var n := ROCK_SUB + 1
	for cell: int in _rock:
		var vals: PackedFloat32Array = _rock[cell]
		var row: int = (cell / _w) * (_w + 1) + cell % _w
		_corners[row] = _base[row] + vals[0]
		_corners[row + 1] = _base[row + 1] + vals[ROCK_SUB]
		_corners[row + _w + 1] = _base[row + _w + 1] + vals[ROCK_SUB * n]
		_corners[row + _w + 2] = _base[row + _w + 2] + vals[n * n - 1]
		var cell_top := 0.0
		for v in vals:
			cell_top = maxf(cell_top, v)
		_top = maxf(_top, cell_top + maxf(maxf(_base[row], _base[row + 1]), maxf(_base[row + _w + 1], _base[row + _w + 2])))
	for v in _base:
		_top = maxf(_top, v)
	return true


func _build_base(world: RefCounted) -> void:
	var cells := PackedFloat32Array()
	cells.resize(_w * _h)
	for i in _w * _h:
		cells[i] = world.levels[i] * RISE
	# Карта с настоящими высотами: земля на экране повторяет местность в её настоящих
	# пропорциях (метры делятся на сторону клетки); уровни остаются правилам.
	real = world.ground.size() == _w * _h and world.cell_size > 0.0
	if real:
		var lowest: float = world.ground[0]
		for m: float in world.ground:
			lowest = minf(lowest, m)
		for i in _w * _h:
			cells[i] = (world.ground[i] - lowest) / world.cell_size / LENS_RISE
	for pass_no in SMOOTH_PASSES:
		cells = _blur(_blur(cells, 1, 0), 0, 1)
	_base.resize((_w + 1) * (_h + 1))
	for y in _h + 1:
		var y0 := maxi(y - 1, 0) * _w
		var y1 := mini(y, _h - 1) * _w
		for x in _w + 1:
			var x0 := maxi(x - 1, 0)
			var x1 := mini(x, _w - 1)
			_base[y * (_w + 1) + x] = (cells[y0 + x0] + cells[y0 + x1] + cells[y1 + x0] + cells[y1 + x1]) * 0.25
	_up = _spread(_spread(_base, 1, 0, true), 0, 1, true)
	_low = _spread(_spread(_base, 1, 0, false), 0, 1, false)


## Наибольшее (или наименьшее) значение среди углов на расстоянии до CLIFF_REACH
## вдоль одной оси.
func _spread(src: PackedFloat32Array, dx: int, dy: int, highest: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size())
	var row := _w + 1
	for y in _h + 1:
		for x in _w + 1:
			var best := src[y * row + x]
			for k in range(-CLIFF_REACH, CLIFF_REACH + 1):
				var v := src[clampi(y + dy * k, 0, _h) * row + clampi(x + dx * k, 0, _w)]
				best = maxf(best, v) if highest else minf(best, v)
			out[y * row + x] = best
	return out


## Среднее из трёх соседних клеток вдоль одной оси; за краем карты — крайняя клетка.
func _blur(src: PackedFloat32Array, dx: int, dy: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size())
	for y in _h:
		for x in _w:
			var a := clampi(y - dy, 0, _h - 1) * _w + clampi(x - dx, 0, _w - 1)
			var b := clampi(y + dy, 0, _h - 1) * _w + clampi(x + dx, 0, _w - 1)
			out[y * _w + x] = (src[a] + src[y * _w + x] + src[b]) / 3.0
	return out


## Горы: для каждого узла мелкой сетки каменной клетки — насколько он в глубине
## камня, и по этому высота. old — каким камень был раньше (пусто — считать всё):
## пересчитываются только клетки рядом с изменением, чтобы редактор не дёргался.
## old_levels — какими были уровни клеток: от них зависит, где гора, а где обрыв.
func _build_rock(old: PackedByteArray, old_levels: PackedByteArray) -> void:
	var n := ROCK_SUB + 1
	var reach := ROCK_REACH + 3
	var level_reach := CLIFF_REACH + SMOOTH_PASSES + 2
	var dirty := PackedByteArray()
	if old.is_empty():
		_rock.clear()
	else:
		dirty.resize(_w * _h)
		for i in _w * _h:
			var around := 0
			if old[i] != _rock_mask[i]:
				_rock.erase(i)
				around = reach
			elif old_levels[i] != _old_levels[i]:
				around = level_reach
			if around == 0:
				continue
			var cx := i % _w
			var cy := i / _w
			for y in range(maxi(0, cy - around), mini(_h - 1, cy + around) + 1):
				for x in range(maxi(0, cx - around), mini(_w - 1, cx + around) + 1):
					dirty[y * _w + x] = 1
	for y in _h:
		for x in _w:
			var at := y * _w + x
			if _rock_mask[at] == 0 or (not dirty.is_empty() and dirty[at] == 0 and _rock.has(at)):
				continue
			# Ближние некаменные клетки: кольцо, где встретилась первая, и два следующих.
			var edge := PackedVector2Array()
			var found := -1
			for r in range(1, reach + 1):
				if found >= 0 and r > found + 2:
					break
				for k in range(-r, r + 1):
					for side in 4:
						if (side >= 2) and (k == -r or k == r):
							continue
						var cx := x + (k if side < 2 else (-r if side == 2 else r))
						var cy := y + ((-r if side == 0 else r) if side < 2 else k)
						if cx < 0 or cy < 0 or cx >= _w or cy >= _h or _rock_mask[cy * _w + cx] == 0:
							edge.append(Vector2(cx, cy))
							if found < 0:
								found = r
			var vals := PackedFloat32Array()
			vals.resize(n * n)
			for j in n:
				for i in n:
					var g := Vector2(x + float(i) / ROCK_SUB, y + float(j) / ROCK_SUB)
					# До края ближайшей некаменной клетки и до её середины (в квадрате).
					var to_side := 1000.0
					var to_mid := 1000.0
					for cell in edge:
						var dx := maxf(maxf(cell.x - g.x, g.x - cell.x - 1.0), 0.0)
						var dy := maxf(maxf(cell.y - g.y, g.y - cell.y - 1.0), 0.0)
						to_side = minf(to_side, dx * dx + dy * dy)
						to_mid = minf(to_mid, (cell.x + 0.5 - g.x) * (cell.x + 0.5 - g.x) + (cell.y + 0.5 - g.y) * (cell.y + 0.5 - g.y))
					# Глубина в камне: по серединам соседей — тогда косой край хребта
					# выходит ровной линией, а не лесенкой.
					var deep := minf(sqrt(to_mid) - 0.5, ROCK_REACH)
					# Подножие: скруглённый контур камня (плавная доля камня вокруг точки)
					# и ноль ровно на границе с соседней клеткой.
					var share := _rock_share(g) - 0.5 - FOOT_WOBBLE * (_foot.get_noise_2d(g.x, g.y) * 0.5 + 0.5)
					var foot := smoothstep(0.0, FOOT_WIDTH, share) * minf(sqrt(to_side) * 3.0, 1.0)
					# На ровном месте — гора; на склоне холма — уступы-террасы.
					var hill := hill_at(g)
					vals[j * n + i] = lerpf(rock_rise(g, deep * foot), terrace_rise(g) * foot, hill)
			_rock[at] = vals


## Насколько точка карты — склон холма: 0 — ровное место (камень там — гора),
## 1 — склон (камень там — стена террасы).
func hill_at(g: Vector2) -> float:
	var span := _field_at(_up, g) - _field_at(_low, g)
	return clampf((span - CLIFF_FLAT) / (CLIFF_HILL - CLIFF_FLAT), 0.0, 1.0)


## Доля камня вокруг точки: 1 в середине каменной клетки, 0 в середине некаменной,
## между ними плавно. Линия «половина» — скруглённый контур камня.
func _rock_share(g: Vector2) -> float:
	var fx := g.x - 0.5
	var fy := g.y - 0.5
	var x := floori(fx)
	var y := floori(fy)
	var tx := fx - x
	var ty := fy - y
	return lerpf(lerpf(_mask_at(x, y), _mask_at(x + 1, y), tx), lerpf(_mask_at(x, y + 1), _mask_at(x + 1, y + 1), tx), ty)


func _mask_at(x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return 0.0
	return float(_rock_mask[y * _w + x])


## Высота горы над землёй в точке карты g, если она на d клеток в глубине камня.
## У самого края — ноль; дальше отвесная стена и склон к гребню. Сверху — вершины
## и седловины, гребни и расщелины.
func rock_rise(g: Vector2, d: float) -> float:
	if d <= 0.0:
		return 0.0
	# Контур горы не повторяет клетки: глубина в камне «гуляет» плавной волной.
	d *= 1.0 + (.135 if coast_style==1 else ROCK_WARP) * _massif.get_noise_2d(g.x * 1.7 + 31.0, g.y * 1.7 - 17.0)
	# Осыпь: пологий откос из щебня у самого подножия.
	var talus := ROCK_TALUS_RISE * smoothstep(0.0, ROCK_TALUS, d)
	var inner := maxf(d - ROCK_TALUS * 0.6, 0.0)
	if coast_style==1:
		return strata.height_at(g,inner,talus,_massif,_crags)
	var body := ROCK_WALL * (1.0 - exp(-inner * ROCK_WALL_RATE)) + ROCK_SLOPE * minf(inner, ROCK_REACH)
	var massif := 0.50 + 0.66 * (_massif.get_noise_2d(g.x, g.y) * 0.5 + 0.5)
	# Гребни: острые хребты и седловины между ними.
	var crags := 0.74 + 0.40 * (_crags.get_noise_2d(g.x, g.y) * 0.5 + 0.5)
	var h := body * massif * crags
	# Промоины: узкие борозды, которые вода прорезала в склоне.
	var cut := 1.0 - absf(_gully.get_noise_2d(g.x, g.y))
	h -= ROCK_GULLY * cut * cut * cut * cut * smoothstep(0.2, 1.4, inner) * minf(h, 1.0)
	# Пласты породы: склон идёт уступами — отвесная стенка пласта и полка над ней.
	# Границы пластов волнистые и чуть наклонены, местами слоистость стёрта.
	var k := h / ROCK_BED + 0.35 * _massif.get_noise_2d(g.x * 0.6 - 50.0, g.y * 0.6 + 80.0) + g.x * ROCK_BED_TILT
	var part := k - floorf(k)
	var stepped := floorf(k) + smoothstep(0.5 - ROCK_BED_EDGE * 0.5, 0.5 + ROCK_BED_EDGE * 0.5, part)
	var worn := 0.55 + 0.45 * (_foot.get_noise_2d(g.x * 0.25 + 9.0, g.y * 0.25 - 4.0) * 0.5 + 0.5)
	h += (stepped - k) * ROCK_BED * ROCK_BEDS * worn * smoothstep(0.0, 0.6, h)
	return maxf(talus + h, 0.0)


## Каменная ли клетка (гора): у неё своя мелкая сетка высот.
func is_rock(c: Vector2i) -> bool:
	return _rock.has(c.y * _w + c.x)


## Высота горы над землёй в узле мелкой сетки каменной клетки (i, j: 0…ROCK_SUB).
func rock_node(c: Vector2i, i: int, j: int) -> float:
	return _rock[c.y * _w + c.x][j * (ROCK_SUB + 1) + i]


## Насколько уступ поднят над покатым склоном в точке карты g: склон режется на
## террасы высотой TERRACE_STEP — короткий крутой уступ и ровная площадка за ним.
## Уступ природный: два пласта породы с полкой между ними, линия уступа гуляет, а
## местами он осыпался в пологий откос.
func terrace_rise(g: Vector2) -> float:
	var low := _field_at(_base, g)
	var e := 0.25
	var grade := Vector2(
		_field_at(_base, g + Vector2(e, 0)) - _field_at(_base, g - Vector2(e, 0)),
		_field_at(_base, g + Vector2(0, e)) - _field_at(_base, g - Vector2(0, e))).length() / (2.0 * e)
	# Где уступ осыпался: там он шире и без полки.
	var fallen := smoothstep(0.55, 0.85, _foot.get_noise_2d(g.x * 0.45 + 40.0, g.y * 0.45 - 12.0) * 0.5 + 0.5)
	# Какую долю террасы занимает стенка: чем положе склон, тем меньше.
	var riser := clampf(TERRACE_WALL * lerpf(1.0, LEDGE_FALLEN, fallen) * grade / TERRACE_STEP, 0.02, 0.8)
	var band := low / TERRACE_STEP
	var part := band - floorf(band)
	# Линия уступа гуляет: он начинается чуть выше или ниже по склону.
	var wander := LEDGE_WANDER * (_massif.get_noise_2d(g.x * 0.9 + 7.0, g.y * 0.9 + 3.0) * 0.5 + 0.5)
	var t := clampf((part - wander) / riser, 0.0, 1.0)
	var beds := 0.5 * smoothstep(0.0, 0.40, t) + 0.5 * smoothstep(0.60, 1.0, t)
	var climb := lerpf(beds, smoothstep(0.0, 1.0, t), fallen)
	# До начала уступа земля идёт по склону, дальше поднимается до площадки; ниже
	# склона камень не опускается нигде.
	var start := minf(part, wander)
	var tread := maxf((floorf(band) + start + (1.0 - start) * climb) * TERRACE_STEP, low)
	return tread - low + TERRACE_CRAGS * (_crags.get_noise_2d(g.x, g.y) * 0.5 + 0.5) * lerpf(1.0, 0.5, fallen)


## Высота земли без горы в точке карты.
func base_at(g: Vector2) -> float:
	return _field_at(_base, g)


## Значение поля, заданного в углах клеток, в произвольной точке карты.
func _field_at(field: PackedFloat32Array, g: Vector2) -> float:
	var x := clampi(floori(g.x), 0, _w - 1)
	var y := clampi(floori(g.y), 0, _h - 1)
	var tx := clampf(g.x - x, 0.0, 1.0)
	var ty := clampf(g.y - y, 0.0, 1.0)
	var row := y * (_w + 1) + x
	var near: float = lerp(field[row], field[row + 1], tx)
	var far: float = lerp(field[row + _w + 1], field[row + _w + 2], tx)
	return lerp(near, far, ty)


## Высота угла сетки (x: 0…ширина, y: 0…высота); за краем — как на краю.
func corner(x: int, y: int) -> float:
	return _corners[clampi(y, 0, _h) * (_w + 1) + clampi(x, 0, _w)]


## Высота земли в произвольной точке карты (в клетках), вместе с горой.
# A half-cell field shared by terrain, plants, fallen blocks and picking.
var _apron := PackedFloat32Array()
func _build_apron(world: RefCounted):
	_apron.clear()
	if coast_style!=1: return
	var stride:=2*_w+1
	_apron.resize(stride*(2*_h+1))
	for y in _h:
		for x in _w:
			if _rock_mask[y*_w+x]==0: continue
			var p:=Vector2(x+.5,y+.5)
			var reach:=3.4+.64*sin(x*1.71+y*.97)+.44*sin(y*2.2-x*.83)
			for j in range(maxi(0,2*y-8),mini(2*_h+1,2*y+11)):
				for i in range(maxi(0,2*x-8),mini(2*_w+1,2*x+11)):
					var idx:=j*stride+i
					var dist:=p.distance_to(Vector2(i,j)*.5)
					_apron[idx]=maxf(_apron[idx],1.-smoothstep(.42,reach,dist))
	# Keep water and the entire shoreline at their original heights.
	for y in _h:
		for x in _w:
			if world.terrain[y*_w+x] not in [Terrain.SEA,Terrain.WATER,Terrain.WADI]: continue
			for j in 3:
				for i in 3: _apron[(2*y+j)*stride+2*x+i]=0.

func apron(g:Vector2)->float:
	if _apron.is_empty(): return 0.
	var p:Vector2=(g*2.).clamp(Vector2.ZERO,Vector2(_w*2,_h*2))
	var x:=mini(int(p.x),2*_w-1)
	var y:=mini(int(p.y),2*_h-1)
	var stride:=2*_w+1
	var k:=y*stride+x
	return lerpf(lerpf(_apron[k],_apron[k+1],p.x-x),lerpf(_apron[k+stride],_apron[k+stride+1],p.x-x),p.y-y)

var offsets89=PackedFloat32Array()
func height_at(g: Vector2) -> float:
	var baseline=original89(g)
	if offsets89.is_empty(): return baseline
	var x=clampf(g.x-.5,0.,94.99999)
	var y=clampf(g.y-.5,0.,94.99999)
	var j=int(y)*96+int(x)
	return baseline+lerpf(lerpf(offsets89[j],offsets89[j+1],x-int(x)),lerpf(offsets89[j+96],offsets89[j+97],x-int(x)),y-int(y))/.41

func original89(g:Vector2)->float:
	var h:=bedrock_at(g)
	if _apron.is_empty(): return h
	var fan:=apron(g)
	return h+.64*fan*fan*(1.-smoothstep(.0,.85,h))

func bedrock_at(g: Vector2) -> float:
	var x := clampi(floori(g.x), 0, _w - 1)
	var y := clampi(floori(g.y), 0, _h - 1)
	var tx := clampf(g.x - x, 0.0, 1.0)
	var ty := clampf(g.y - y, 0.0, 1.0)
	var row := y * (_w + 1) + x
	if not _rock.has(y * _w + x):
		var near: float = lerp(_corners[row], _corners[row + 1], tx)
		var far: float = lerp(_corners[row + _w + 1], _corners[row + _w + 2], tx)
		return lerp(near, far, ty)
	var low: float = lerp(lerp(_base[row], _base[row + 1], tx), lerp(_base[row + _w + 1], _base[row + _w + 2], tx), ty)
	var vals: PackedFloat32Array = _rock[y * _w + x]
	var n := ROCK_SUB + 1
	var fx := tx * ROCK_SUB
	var fy := ty * ROCK_SUB
	var i := mini(int(fx), ROCK_SUB - 1)
	var j := mini(int(fy), ROCK_SUB - 1)
	var at := j * n + i
	var a: float = lerp(vals[at], vals[at + 1], fx - i)
	var b: float = lerp(vals[at + n], vals[at + n + 1], fx - i)
	return low + lerp(a, b, fy - j)


## Самая высокая точка карты (вместе с горами).
func top_height() -> float:
	return _top


## Высота середины клетки.
func cell_height(c: Vector2i) -> float:
	if _rock.has(c.y * _w + c.x):
		return height_at(Vector2(c) + Vector2(0.5, 0.5))
	var row := c.y * (_w + 1) + c.x
	return (_corners[row] + _corners[row + 1] + _corners[row + _w + 1] + _corners[row + _w + 2]) * 0.25


## Уклон в углу сетки: на сколько растёт высота на одну клетку по x и по y.
func slope(x: int, y: int) -> Vector2:
	return Vector2(corner(x + 1, y) - corner(x - 1, y), corner(x, y + 1) - corner(x, y - 1)) * 0.5


## Уклон одной только горы в углу сетки (без холмов под ней).
func rock_slope(x: int, y: int) -> Vector2:
	return Vector2(_rock_corner(x + 1, y) - _rock_corner(x - 1, y), _rock_corner(x, y + 1) - _rock_corner(x, y - 1)) * 0.5


func _rock_corner(x: int, y: int) -> float:
	var at := clampi(y, 0, _h) * (_w + 1) + clampi(x, 0, _w)
	return _corners[at] - _base[at]


## Уклон в произвольной точке карты (по малому шагу) — для света на горах.
func slope_at(g: Vector2, step: float) -> Vector2:
	return Vector2(
		height_at(g + Vector2(step, 0)) - height_at(g - Vector2(step, 0)),
		height_at(g + Vector2(0, step)) - height_at(g - Vector2(0, step))) / (2.0 * step)


## Крутизна клетки: наибольший перепад между её углами.
func cell_steep(c: Vector2i) -> float:
	var row := c.y * (_w + 1) + c.x
	var a := _corners[row]
	var b := _corners[row + 1]
	var d := _corners[row + _w + 1]
	var e := _corners[row + _w + 2]
	return maxf(maxf(a, b), maxf(d, e)) - minf(minf(a, b), minf(d, e))


## Точка карты в повёрнутой сетке — той, что видит зритель: её дальний угол вверху экрана.
func spin(g: Vector2) -> Vector2:
	match turn:
		1: return Vector2(_h - g.y, g.x)
		2: return Vector2(_w - g.x, _h - g.y)
		3: return Vector2(g.y, _w - g.x)
	return g


## Обратно: из повёрнутой сетки в точку карты.
func unspin(v: Vector2) -> Vector2:
	match turn:
		1: return Vector2(v.y, _h - v.x)
		2: return Vector2(_w - v.x, _h - v.y)
		3: return Vector2(_w - v.y, v.x)
	return v


## Направление (уклон, ветер) в повёрнутой сетке.
func spin_dir(d: Vector2) -> Vector2:
	match turn:
		1: return Vector2(-d.y, d.x)
		2: return -d
		3: return Vector2(d.y, -d.x)
	return d


## Клетка сетки w×h по её месту в повёрнутой сетке (годится и для мелкой сетки горы).
func unspin_cell(v: Vector2i, w: int, h: int) -> Vector2i:
	match turn:
		1: return Vector2i(v.y, h - 1 - v.x)
		2: return Vector2i(w - 1 - v.x, h - 1 - v.y)
		3: return Vector2i(w - 1 - v.y, v.x)
	return v


## Ряд глубины клетки: чем больше, тем ближе к зрителю (рисуется позже).
func row_of(c: Vector2i) -> int:
	match turn:
		1: return _h - 1 - c.y + c.x
		2: return _w - 1 - c.x + _h - 1 - c.y
		3: return c.y + _w - 1 - c.x
	return c.x + c.y


## Ближняя к зрителю клетка квадрата size×size с дальним углом origin (при повороте 0).
func near_cell(origin: Vector2i, size: int) -> Vector2i:
	match turn:
		1: return origin + Vector2i(size - 1, 0)
		2: return origin
		3: return origin + Vector2i(0, size - 1)
	return origin + Vector2i(size - 1, size - 1)


## Дальняя от зрителя клетка квадрата size×size с углом origin: от неё постройка
## «растёт» к зрителю.
func far_cell(origin: Vector2i, size: int) -> Vector2i:
	match turn:
		1: return origin + Vector2i(0, size - 1)
		2: return origin + Vector2i(size - 1, size - 1)
		3: return origin + Vector2i(size - 1, 0)
	return origin


## Точка экрана для точки карты g (в клетках) на высоте lv.
func project(g: Vector2, lv: float) -> Vector2:
	if lens != null:
		var on_screen: Vector2 = lens.screen_of(Vector3(g.x, lv * LENS_RISE, g.y), lens_view)
		return on_screen if is_finite(on_screen.x) else Vector2(-100000, -100000)
	var v := spin(g)
	return Vector2((v.x - v.y) * Iso.HALF_W, (v.x + v.y) * Iso.HALF_H - lv * Iso.LEVEL_H)


## Точка экрана для точки карты (в клетках), лежащей на земле.
func ground(g: Vector2) -> Vector2:
	return project(g, height_at(g))


## Середина клетки на экране.
func center(c: Vector2i) -> Vector2:
	return project(Vector2(c) + Vector2(0.5, 0.5), cell_height(c))


## Клетка под точкой экрана: луч от зрителя опускается, пока не коснётся земли, —
## ближний склон заслоняет то, что за ним.
func pick(world: RefCounted, p: Vector2) -> Vector2i:
	update(world)
	var a := p.x / Iso.HALF_W
	for k in range(ceili(_top / PICK_STEP) + 1, -1, -1):
		var lv := k * PICK_STEP
		var b := (p.y + lv * Iso.LEVEL_H) / Iso.HALF_H
		var g := unspin(Vector2((a + b) * 0.5, (b - a) * 0.5))
		if g.x >= 0.0 and g.y >= 0.0 and g.x < _w and g.y < _h and height_at(g) >= lv - 0.0001:
			return Vector2i(floori(g.x), floori(g.y))
	return Iso.NO_CELL
