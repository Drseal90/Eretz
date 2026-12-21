extends RefCounted
## Приёмы сборки карт по настоящим высотам (общая программа tools/make_land.gd):
## читает сетку высот участка (source/dem.json, спутниковая
## модель SRTM 30 м), растягивает её на клетки карты, раскладывает высоты по уровням
## 0–4, ищет лёгкий путь для дороги, ставит родник и водоём, рисует макет местности.
## Места из источников задаются широтой и долготой — в клетку их переводит cell().

const Terrain = preload("res://sim/terrain.gd")

const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Сторона карты в клетках.
var size := 140
var north := 0.0
var south := 0.0
var west := 0.0
var east := 0.0
## Высота центра каждой клетки, метры над морем.
var meters := PackedFloat32Array()


## Читает сетку высот и растягивает её на клетки карты; мелкие неровности (дома
## нынешнего города на спутниковой модели) сглаживает.
func read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("elevation"):
		return false
	north = data["north"]
	south = data["south"]
	west = data["west"]
	east = data["east"]
	var n := int(data["size"])
	var grid: Array = data["elevation"]
	if grid.size() != n * n:
		return false
	meters.resize(size * size)
	for y in size:
		for x in size:
			var fx := (x + 0.5) / size * (n - 1)
			var fy := (y + 0.5) / size * (n - 1)
			var x0 := mini(int(fx), n - 2)
			var y0 := mini(int(fy), n - 2)
			var tx := fx - x0
			var ty := fy - y0
			var top := lerpf(grid[y0 * n + x0], grid[y0 * n + x0 + 1], tx)
			var bottom := lerpf(grid[(y0 + 1) * n + x0], grid[(y0 + 1) * n + x0 + 1], tx)
			meters[y * size + x] = lerpf(top, bottom, ty)
	smooth(3)
	return true


## Сглаживает высоты: каждый проход — среднее по девяти соседним клеткам.
func smooth(passes: int) -> void:
	for pass_number in passes:
		var smooth := meters.duplicate()
		for y in size:
			for x in size:
				var sum := 0.0
				var count := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := x + dx
						var ny := y + dy
						if nx >= 0 and ny >= 0 and nx < size and ny < size:
							sum += meters[ny * size + nx]
							count += 1
				smooth[y * size + x] = sum / count
		meters = smooth


## Сторона клетки в метрах (по широте).
func cell_meters() -> float:
	return (north - south) * 111000.0 / size


## Клетка карты по широте и долготе (север вверху).
func cell(place: Vector2) -> Vector2i:
	var p := _spot(place)
	return Vector2i(clampi(int(p.x), 0, size - 1), clampi(int(p.y), 0, size - 1))


## Точка карты (в клетках, дробная) по широте и долготе.
func spot(place: Vector2) -> Vector2:
	return _spot(place)


## Море: всё, что не выше below метров и соединено с краем карты, становится морем
## (уровень 0, высота 0 м). Низкие места внутри суши (нынешние пруды и каналы на
## спутниковой модели) морем не становятся; суша не ниже shore метров. Возвращает
## число клеток моря.
func put_sea(world: RefCounted, cfg: Dictionary) -> int:
	var below := float(cfg.get("below", 0.5))
	var shore := float(cfg.get("shore", 0.6))
	var sea := PackedByteArray()
	sea.resize(size * size)
	var queue: Array[int] = []
	for k in size:
		for i: int in [k, (size - 1) * size + k, k * size, k * size + size - 1]:
			if meters[i] <= below and sea[i] == 0:
				sea[i] = 1
				queue.append(i)
	var index := 0
	while index < queue.size():
		var i := queue[index]
		index += 1
		for side: Vector2i in SIDES:
			var n := Vector2i(i % size, i / size) + side
			if n.x < 0 or n.y < 0 or n.x >= size or n.y >= size:
				continue
			var j := n.y * size + n.x
			if sea[j] == 0 and meters[j] <= below:
				sea[j] = 1
				queue.append(j)
	for i in size * size:
		if sea[i] == 1:
			world.terrain[i] = Terrain.SEA
	# Древний берег: море заходит на сушу на advance метров дальше нынешнего.
	# Поправка действует только у места at (широта, долгота): в полную силу ближе
	# 0,6 reach метров, дальше сходит на нет к reach (скалистые берега и острова не трогает).
	var near := PackedFloat32Array()
	near.resize(size * size)
	near.fill(1.0)
	if cfg.has("at"):
		var centre := _spot(Vector2(cfg["at"][0], cfg["at"][1]))
		var reach := float(cfg.get("reach", 2000.0)) / cell_meters()
		for i in size * size:
			var d := Vector2(i % size + 0.5, i / size + 0.5).distance_to(centre)
			near[i] = 1.0 - smoothstep(reach * 0.6, reach, d)
	var advance := float(cfg.get("advance", 0.0)) / cell_meters()
	if advance > 0.0:
		var far := sea_distance(world)
		for i in size * size:
			if near[i] > 0.0 and far[i] <= advance * near[i]:
				world.terrain[i] = Terrain.SEA
	# Суша у воды: не ниже shore и не выше, чем даёт настоящий уклон берега rise (метров
	# на километр) — спутник у берега завышает высоты (дома, деревья, насыпи).
	var rise := float(cfg.get("rise", 0.0)) * cell_meters() / 1000.0
	var from_sea := sea_distance(world)
	var total := 0
	for i in size * size:
		if world.terrain[i] == Terrain.SEA:
			world.levels[i] = 0
			meters[i] = 0.0
			total += 1
		else:
			if rise > 0.0 and near[i] > 0.0:
				meters[i] = lerpf(meters[i], minf(meters[i], shore + from_sea[i] * rise), near[i])
			meters[i] = maxf(meters[i], shore)
	return total


## Сколько клеток от каждой клетки до моря по прямой (0 — само море; моря нет — везде
## очень много).
func sea_distance(world: RefCounted) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	far.resize(size * size)
	for i in size * size:
		far[i] = 0.0 if world.terrain[i] == Terrain.SEA else 1.0e6
	for y in size:
		for x in size:
			var i := y * size + x
			if x > 0:
				far[i] = minf(far[i], far[i - 1] + 1.0)
			if y > 0:
				far[i] = minf(far[i], far[i - size] + 1.0)
				if x > 0:
					far[i] = minf(far[i], far[i - size - 1] + 1.414)
				if x < size - 1:
					far[i] = minf(far[i], far[i - size + 1] + 1.414)
	for y in range(size - 1, -1, -1):
		for x in range(size - 1, -1, -1):
			var i := y * size + x
			if x < size - 1:
				far[i] = minf(far[i], far[i + 1] + 1.0)
			if y < size - 1:
				far[i] = minf(far[i], far[i + size] + 1.0)
				if x < size - 1:
					far[i] = minf(far[i], far[i + size + 1] + 1.414)
				if x > 0:
					far[i] = minf(far[i], far[i + size - 1] + 1.414)
	return far


func _spot(place: Vector2) -> Vector2:
	return Vector2((place.y - west) / (east - west) * size, (north - place.x) / (north - south) * size)


## Высота клетки, метры над морем.
func at(c: Vector2i) -> float:
	return meters[c.y * size + c.x]


## Самая низкая и самая высокая точка участка.
func low_high() -> Vector2:
	var low := 9999.0
	var high := 0.0
	for m in meters:
		low = minf(low, m)
		high = maxf(high, m)
	return Vector2(low, high)


## Самая высокая клетка не дальше r клеток от данной (макушка холма рядом с местом).
func top_near(c: Vector2i, r: int) -> Vector2i:
	var best := c
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if n.x >= 0 and n.y >= 0 and n.x < size and n.y < size and at(n) > at(best):
				best = n
	return best


## Углубляет долину вдоль линии: нынешние долины старых городов засыпаны мусором
## веков, древнее дно лежало ниже. Точки линии — широта, долгота и глубина в метрах;
## width — полуширина долины в клетках (дальше неё углубление сходит на нет).
func carve(line: Array, width: float) -> void:
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var cut := 0.0
			for k in line.size() - 1:
				var a3: Vector3 = line[k]
				var b3: Vector3 = line[k + 1]
				var a := _spot(Vector2(a3.x, a3.y))
				var b := _spot(Vector2(b3.x, b3.y))
				var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
				var d := p.distance_to(a.lerp(b, t)) / width
				cut = maxf(cut, lerpf(a3.z, b3.z, t) * exp(-d * d))
			meters[y * size + x] -= cut


## Поднимает площадку холма: спутник с шагом 30 м срезает небольшой крутой холм, а
## обмеры раскопок дают его настоящие размеры. Овал с центром at (широта, долгота),
## поперечники east_west и north_south в метрах, подъём height метров; за краем овала
## подъём сходит на нет на edge метров (склон).
func lift(at_place: Vector2, east_west: float, north_south: float, height: float, edge: float) -> void:
	var centre := _spot(at_place)
	var cell_m := cell_meters()
	var rx := maxf(east_west * 0.5 / cell_m, 0.5)
	var ry := maxf(north_south * 0.5 / cell_m, 0.5)
	for y in size:
		for x in size:
			var d := Vector2((x + 0.5 - centre.x) / rx, (y + 0.5 - centre.y) / ry).length()
			var out := maxf(d - 1.0, 0.0) * minf(rx, ry) * cell_m
			meters[y * size + x] += height * (1.0 - smoothstep(0.0, edge, out))


## Выкапывает прямоугольник до высоты to метров (бассейн гавани). Размеры в метрах.
func dig(at_place: Vector2, east_west: float, north_south: float, to: float) -> void:
	var centre := _spot(at_place)
	var cell_m := cell_meters()
	var rx := maxf(east_west * 0.5 / cell_m, 0.5)
	var ry := maxf(north_south * 0.5 / cell_m, 0.5)
	for y in size:
		for x in size:
			if absf(x + 0.5 - centre.x) <= rx and absf(y + 0.5 - centre.y) <= ry:
				meters[y * size + x] = minf(meters[y * size + x], to)

## Выравнивает овал до высоты to метров (например, убирает расплывшийся на спутнике
## островок до уровня моря, чтобы насыпать его заново по обмерам). Размеры — как у lift.
func flatten(at_place: Vector2, east_west: float, north_south: float, to: float, edge: float) -> void:
	var centre := _spot(at_place)
	var cell_m := cell_meters()
	var rx := maxf(east_west * 0.5 / cell_m, 0.5)
	var ry := maxf(north_south * 0.5 / cell_m, 0.5)
	for y in size:
		for x in size:
			var d := Vector2((x + 0.5 - centre.x) / rx, (y + 0.5 - centre.y) / ry).length()
			var out := maxf(d - 1.0, 0.0) * minf(rx, ry) * cell_m
			meters[y * size + x] = lerpf(meters[y * size + x], to, 1.0 - smoothstep(0.0, edge, out))


## Уровни 0–4 по высоте над морем (bands — четыре границы в метрах); клочки меньше
## шести клеток сливаются с соседями.
func set_levels(world: RefCounted, bands: Array) -> void:
	for i in size * size:
		var lv := 0
		for band: float in bands:
			if meters[i] >= band:
				lv += 1
		world.levels[i] = lv
	for pass_number in 2:
		var seen := PackedByteArray()
		seen.resize(size * size)
		for start in size * size:
			if seen[start] == 1:
				continue
			var patch: Array[int] = [start]
			var around := {}
			seen[start] = 1
			var index := 0
			while index < patch.size():
				var i := patch[index]
				index += 1
				for side: Vector2i in SIDES:
					var n := Vector2i(i % size, i / size) + side
					if not world.in_bounds(n):
						continue
					var j := n.y * size + n.x
					if world.levels[j] != world.levels[start]:
						around[world.levels[j]] = int(around.get(world.levels[j], 0)) + 1
					elif seen[j] == 0:
						seen[j] = 1
						patch.append(j)
			if patch.size() < 6 and not around.is_empty():
				var best: int = around.keys()[0]
				for lv: int in around:
					if around[lv] > around[best]:
						best = lv
				for i in patch:
					world.levels[i] = best


## Крутизна склона в клетке, метров на клетку.
func slope(x: int, y: int) -> float:
	var x0 := maxi(x - 1, 0)
	var x1 := mini(x + 1, size - 1)
	var y0 := maxi(y - 1, 0)
	var y1 := mini(y + 1, size - 1)
	var gx := (meters[y * size + x1] - meters[y * size + x0]) / (x1 - x0)
	var gy := (meters[y1 * size + x] - meters[y0 * size + x]) / (y1 - y0)
	return sqrt(gx * gx + gy * gy)


## Самая низкая клетка в строке карты, по которой можно пройти.
func lowest_on_row(world: RefCounted, y: int) -> Vector2i:
	var best := Vector2i(size / 2, y)
	var low := 99999.0
	for x in range(4, size - 4):
		if Terrain.can_road(world.terrain[y * size + x]) and meters[y * size + x] < low:
			low = meters[y * size + x]
			best = Vector2i(x, y)
	return best


## Самый лёгкий путь от клетки к клетке: ровное — дёшево, подъём и скала — дорого
## (под дорогой скала и лес расчищаются), обрыв выше одного уровня — нельзя.
func path(world: RefCounted, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cost := PackedInt32Array()
	cost.resize(size * size)
	cost.fill(1 << 30)
	var prev := PackedInt32Array()
	prev.resize(size * size)
	prev.fill(-1)
	var start := from.y * size + from.x
	var goal := to.y * size + to.x
	cost[start] = 0
	var buckets := {0: [start]}
	var now := 0
	var left := 1
	while left > 0:
		if not buckets.has(now):
			now += 1
			continue
		var list: Array = buckets[now]
		buckets.erase(now)
		for i: int in list:
			left -= 1
			if cost[i] != now:
				continue
			if i == goal:
				left = 0
				break
			for side: Vector2i in SIDES:
				var n := Vector2i(i % size, i / size) + side
				if not world.in_bounds(n):
					continue
				var j := n.y * size + n.x
				var rise := absi(int(world.levels[j]) - int(world.levels[i]))
				if rise > 1 or world.terrain[j] in [Terrain.WATER, Terrain.SPRING, Terrain.SEA]:
					continue
				var step := 2 + rise * 10 + int(absf(meters[j] - meters[i]) * 2.0)
				if not Terrain.can_road(world.terrain[j]):
					step += 8
				# Тропа не идёт по линейке: где-то идти чуть легче, где-то труднее.
				step += (n.x * 7 + n.y * 13 + (n.x * n.y) % 5) % 4
				if cost[i] + step < cost[j]:
					cost[j] = cost[i] + step
					prev[j] = i
					if not buckets.has(cost[j]):
						buckets[cost[j]] = []
					buckets[cost[j]].append(j)
					left += 1
	var result: Array[Vector2i] = []
	var index := goal
	while index >= 0 and cost[goal] < (1 << 30):
		var c := Vector2i(index % size, index / size)
		if not Terrain.can_road(world.terrain[index]):
			world.terrain[index] = Terrain.PLAIN
		result.append(c)
		index = prev[index]
	result.reverse()
	return result


## Родник у подножия склона: ближайшая к месту из источников свободная клетка, у
## которой сосед выше её (под склоном). reach — на сколько клеток можно отойти от
## места; если под склоном места нет, родник встаёт на ближайшую свободную клетку.
func put_spring(world: RefCounted, want: Vector2i, reach: int = 8) -> Vector2i:
	var best := want
	var best_d := 99999
	var spare := want
	var spare_d := 99999
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := want + Vector2i(dx, dy)
			if not world.in_bounds(c) or world.has_road(c) or c == world.entry or c == world.exit_point:
				continue
			var d := dx * dx + dy * dy
			if d < spare_d and world.terrain_at(c) in [Terrain.PLAIN, Terrain.FERTILE, Terrain.PASTURE, Terrain.FOREST, Terrain.SCRUB] and world.is_free(c):
				spare_d = d
				spare = c
			if world.terrain_at(c) not in [Terrain.PLAIN, Terrain.FERTILE]:
				continue
			var under := false
			var open := false
			for side: Vector2i in SIDES:
				var n: Vector2i = c + side
				if not world.in_bounds(n):
					continue
				if world.level_at(n) > world.level_at(c) or world.terrain_at(n) == Terrain.ROCK:
					under = true
				if Terrain.can_build(world.terrain_at(n)) and world.level_at(n) == world.level_at(c):
					open = true
			if under and open and d < best_d:
				best_d = d
				best = c
	if best_d == 99999 and spare_d == 99999 and reach < 8:
		return put_spring(world, want, reach + 1)
	if best_d == 99999:
		best = spare
	world.terrain[best.y * size + best.x] = Terrain.SPRING
	return best


## Водоём: открытая вода 3×2 клетки на ровном месте рядом с местом из источников.
func put_pool(world: RefCounted, want: Vector2i) -> Vector2i:
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := want + Vector2i(dx, dy)
				var fits := true
				for py in 2:
					for px in 3:
						var n := c + Vector2i(px, py)
						if not world.in_bounds(n) or world.has_road(n) or world.level_at(n) != world.level_at(c) \
								or world.terrain_at(n) not in [Terrain.PLAIN, Terrain.FERTILE]:
							fits = false
				if fits:
					for py in 2:
						for px in 3:
							world.terrain[(c.y + py) * size + c.x + px] = Terrain.WATER
					return c
	return Vector2i(-1, -1)


## Физико-географический макет: высоты цветом (зелёная долина — охра — светлый
## камень вершин), горизонтали через 10 м, дороги, вода и места из источников.
## marks — список пар [клетка, цвет метки]; клетка с x < 0 пропускается.
func maket(world: RefCounted, marks: Array) -> Image:
	var k := 6
	var img := Image.create(size * k, size * k, false, Image.FORMAT_RGB8)
	var range_m := low_high()
	var low := range_m.x
	var high := range_m.y
	var ramp := [Color("5f8f4a"), Color("a9b86a"), Color("dcc98a"), Color("c9a268"), Color("a9825a"), Color("efe6d6")]
	for py in size * k:
		for px in size * k:
			var m := meters_at((px + 0.5) / k, (py + 0.5) / k)
			var t := clampf((m - low) / maxf(high - low, 1.0), 0.0, 0.999) * (ramp.size() - 1)
			var color: Color = ramp[int(t)].lerp(ramp[int(t) + 1], t - int(t))
			# Тень склона: свет с северо-запада.
			var shade := (meters_at((px + 0.5) / k + 1.0, (py + 0.5) / k + 1.0) - meters_at((px + 0.5) / k - 1.0, (py + 0.5) / k - 1.0)) * 0.035
			color = color.lightened(clampf(-shade, 0.0, 0.35)) if shade < 0.0 else color.darkened(clampf(shade, 0.0, 0.35))
			# Горизонталь: высота переходит через кратное 10 м.
			var right := meters_at((px + 1.5) / k, (py + 0.5) / k)
			var down := meters_at((px + 0.5) / k, (py + 1.5) / k)
			if floorf(m / 10.0) != floorf(right / 10.0) or floorf(m / 10.0) != floorf(down / 10.0):
				color = color.darkened(0.45 if int(floorf(maxf(m, maxf(right, down)) / 10.0)) % 5 == 0 else 0.25)
			img.set_pixel(px, py, color)
	for i in size * size:
		if world.roads[i] != 0:
			img.fill_rect(Rect2i((i % size) * k + 1, (i / size) * k + 1, k - 2, k - 2), Color("5a3a22"))
		elif world.terrain[i] == Terrain.WATER:
			img.fill_rect(Rect2i((i % size) * k, (i / size) * k, k, k), Color("58b8e8"))
		elif world.terrain[i] == Terrain.SEA:
			img.fill_rect(Rect2i((i % size) * k, (i / size) * k, k, k), Color("3f7fb0"))
		elif world.terrain[i] == Terrain.FOREST:
			img.fill_rect(Rect2i((i % size) * k + 1, (i / size) * k + 1, 3, 3), Color("2f6a2a"))
		elif world.terrain[i] == Terrain.FERTILE and world.climate == "aravah":
			img.fill_rect(Rect2i((i % size) * k, (i / size) * k, k, k), Color("86b85a"))
		elif world.terrain[i] == Terrain.SAND:
			img.fill_rect(Rect2i((i % size) * k + 2, (i / size) * k + 2, 1, 1), Color("f4ecd0"))
	for mark: Array in marks:
		var c: Vector2i = mark[0]
		if c.x < 0:
			continue
		img.fill_rect(Rect2i(c.x * k - 5, c.y * k - 5, 16, 16), Color.BLACK)
		img.fill_rect(Rect2i(c.x * k - 3, c.y * k - 3, 12, 12), mark[1])
	return img


## Высота в точке карты (в клетках, дробная) — между центрами клеток плавно.
func meters_at(x: float, y: float) -> float:
	var fx := clampf(x - 0.5, 0.0, size - 1.001)
	var fy := clampf(y - 0.5, 0.0, size - 1.001)
	var x0 := int(fx)
	var y0 := int(fy)
	var top := lerpf(meters[y0 * size + x0], meters[y0 * size + x0 + 1], fx - x0)
	var bottom := lerpf(meters[(y0 + 1) * size + x0], meters[(y0 + 1) * size + x0 + 1], fx - x0)
	return lerpf(top, bottom, fy - y0)
