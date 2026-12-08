extends SceneTree
## Карта «Хеврон» по физико-географическому макету (missions/hevron/README.md).
## Высоты настоящие: спутниковая модель SRTM 30 м, сетка точек вокруг Тель-Хеврона
## (Тель-Румейда) лежит в missions/hevron/source/dem.json. Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/make_hevron.gd
## Необязательно: -- --mission=<имя, hevron> --seed=<зерно, 7> --soil=<почва террас в %, 50>.
## Пишет карту в missions/<имя>, вид сверху preview.png и макет местности
## source/maket.png (высоты цветом, горизонтали через 10 м, места из источников).
## Места из источников заданы ниже широтой и долготой — программа сама переводит их
## в клетки. Террасы строит sim/terrace_gen.gd.

const TerraceGen = preload("res://sim/terrace_gen.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapCheck = preload("res://sim/map_check.gd")
const MapTop = preload("res://view/map_top.gd")
const Terrain = preload("res://sim/terrain.gd")

const SIZE := 140
## Границы уровней высоты, метры над морем: ниже первой — уровень 0 (дно долины),
## выше последней — уровень 4 (гребень Джебель-Румейды).
const BANDS := [886.0, 906.0, 926.0, 946.0]
## Места из источников: широта, долгота.
const TEL := Vector2(31.5242, 35.1017)       # Тель-Хеврон (Тель-Румейда)
const SPRING := Vector2(31.5246, 35.1034)    # Эйн-Джудейда, восточное подножие теля
const CAVE := Vector2(31.5247, 35.1108)      # пещера Махпела
const POOL := Vector2(31.5229, 35.1090)      # водоём Хеврона (2 Цар. 4:12), место по преданию
## Склон круче стольких метров на клетку — голая скала.
const STEEP := 5.5
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _north := 0.0
var _south := 0.0
var _west := 0.0
var _east := 0.0
var _meters := PackedFloat32Array()


func _init() -> void:
	var mission := "hevron"
	var seed_value := 7
	var soil := 50
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mission="):
			mission = arg.trim_prefix("--mission=")
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--soil="):
			soil = clampi(int(arg.trim_prefix("--soil=")), 0, 100)
	var dir := MapFile.ROOT.path_join(mission)
	if not MapFile.is_valid_name(mission) or not _load_dem(dir.path_join("source/dem.json")):
		print("ОШИБКА: нет файла высот %s/source/dem.json" % dir)
		quit(1)
		return
	var world: RefCounted = MapEdit.blank(SIZE, mission)
	world.climate = "hills"
	_set_levels(world)
	_ground(world, seed_value)
	var tel := cell(TEL)
	var cave := cell(CAVE)
	var road := _roads(world, tel, cave)
	var result := TerraceGen.build(world, {"soil": soil / 100.0, "seed": seed_value})
	var spring := _put_spring(world, cell(SPRING))
	var pool := _put_pool(world, cell(POOL))
	_machpelah(world, cave)
	var old := _old_groves(world, tel, seed_value)
	if not MapFile.save(world, dir):
		print("ОШИБКА: не удалось записать карту в %s" % dir)
		quit(1)
		return
	MapTop.image(world, 6, true).save_png(dir.path_join("preview.png"))
	_maket(world, {"tel": tel, "spring": spring, "cave": cave, "pool": pool}).save_png(dir.path_join("source/maket.png"))
	var low := 9999.0
	var high := 0.0
	for m in _meters:
		low = minf(low, m)
		high = maxf(high, m)
	print("Хеврон готов: карта %s, %d×%d клеток, клетка %.1f м; высоты от %d до %d м" % [mission, SIZE, SIZE, _cell_meters(), int(low), int(high)])
	print("Тель — клетка %s (%d м, уровень %d); родник — %s; Махпела — %s (%d м, уровень %d); водоём — %s" % [tel, int(_meters[tel.y * SIZE + tel.x]), world.level_at(tel), spring, cave, int(_meters[cave.y * SIZE + cave.x]), world.level_at(cave), pool])
	print("Дороги — %d клеток; старых виноградников и рощ — %d" % [road, old])
	var counts := {}
	for t in world.terrain:
		counts[t] = int(counts.get(t, 0)) + 1
	print("Земля: равнина %d, зелёная %d, скала %d, лес %d, вода %d, родник %d" % [counts.get(Terrain.PLAIN, 0), counts.get(Terrain.FERTILE, 0), counts.get(Terrain.ROCK, 0), counts.get(Terrain.FOREST, 0), counts.get(Terrain.WATER, 0), counts.get(Terrain.SPRING, 0)])
	var by_level := [0, 0, 0, 0, 0]
	for lv in world.levels:
		by_level[lv] += 1
	print("Клеток по уровням 0–4: %s" % str(by_level))
	var final := TerraceGen.report(world)
	for key in ["walls", "gaps", "soil"]:
		final[key] = result[key]
	print(TerraceGen.text(final))
	var problems := MapCheck.check(world)
	print("Проверка карты: " + ("замечаний нет" if problems.is_empty() else "%d замечаний" % problems.size()))
	for problem in problems:
		print("  - " + str(problem))
	quit(0)


## Сторона клетки в метрах (по широте).
func _cell_meters() -> float:
	return (_north - _south) * 111000.0 / SIZE


## Клетка карты по широте и долготе (север вверху).
func cell(place: Vector2) -> Vector2i:
	var x := int((place.y - _west) / (_east - _west) * SIZE)
	var y := int((_north - place.x) / (_north - _south) * SIZE)
	return Vector2i(clampi(x, 0, SIZE - 1), clampi(y, 0, SIZE - 1))


## Читает сетку высот и растягивает её на клетки карты; мелкие неровности (дома
## нынешнего города на спутниковой модели) сглаживает.
func _load_dem(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("elevation"):
		return false
	_north = data["north"]
	_south = data["south"]
	_west = data["west"]
	_east = data["east"]
	var n := int(data["size"])
	var grid: Array = data["elevation"]
	if grid.size() != n * n:
		return false
	_meters.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var fx := (x + 0.5) / SIZE * (n - 1)
			var fy := (y + 0.5) / SIZE * (n - 1)
			var x0 := mini(int(fx), n - 2)
			var y0 := mini(int(fy), n - 2)
			var tx := fx - x0
			var ty := fy - y0
			var top := lerpf(grid[y0 * n + x0], grid[y0 * n + x0 + 1], tx)
			var bottom := lerpf(grid[(y0 + 1) * n + x0], grid[(y0 + 1) * n + x0 + 1], tx)
			_meters[y * SIZE + x] = lerpf(top, bottom, ty)
	for pass_number in 3:
		var smooth := _meters.duplicate()
		for y in SIZE:
			for x in SIZE:
				var sum := 0.0
				var count := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := x + dx
						var ny := y + dy
						if nx >= 0 and ny >= 0 and nx < SIZE and ny < SIZE:
							sum += _meters[ny * SIZE + nx]
							count += 1
				smooth[y * SIZE + x] = sum / count
		_meters = smooth
	return true


## Уровни 0–4 по высоте над морем; клочки меньше шести клеток сливаются с соседями.
func _set_levels(world: RefCounted) -> void:
	for i in SIZE * SIZE:
		var lv := 0
		for band: float in BANDS:
			if _meters[i] >= band:
				lv += 1
		world.levels[i] = lv
	for pass_number in 2:
		var seen := PackedByteArray()
		seen.resize(SIZE * SIZE)
		for start in SIZE * SIZE:
			if seen[start] == 1:
				continue
			var patch: Array[int] = [start]
			var around := {}
			seen[start] = 1
			var at := 0
			while at < patch.size():
				var i := patch[at]
				at += 1
				for side: Vector2i in SIDES:
					var n := Vector2i(i % SIZE, i / SIZE) + side
					if not world.in_bounds(n):
						continue
					var j := n.y * SIZE + n.x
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
func _slope(x: int, y: int) -> float:
	var x0 := maxi(x - 1, 0)
	var x1 := mini(x + 1, SIZE - 1)
	var y0 := maxi(y - 1, 0)
	var y1 := mini(y + 1, SIZE - 1)
	var gx := (_meters[y * SIZE + x1] - _meters[y * SIZE + x0]) / (x1 - x0)
	var gy := (_meters[y1 * SIZE + x] - _meters[y0 * SIZE + x]) / (y1 - y0)
	return sqrt(gx * gx + gy * gy)


## Покров: дно долины — возделанная земля (терра-росса); самые крутые склоны и гребни
## — голый известняк; на верхних склонах пятнами — дубовое и фисташковое редколесье.
func _ground(world: RefCounted, seed_value: int) -> void:
	var woods := FastNoiseLite.new()
	woods.seed = seed_value + 11
	woods.frequency = 0.045
	var crags := FastNoiseLite.new()
	crags.seed = seed_value + 23
	crags.frequency = 0.08
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var lv: int = world.levels[i]
			var steep := _slope(x, y)
			if lv == 0:
				world.terrain[i] = Terrain.FERTILE
			elif steep > STEEP or (lv == 4 and crags.get_noise_2d(x, y) > 0.25):
				world.terrain[i] = Terrain.ROCK
			elif lv >= 2 and woods.get_noise_2d(x, y) > 0.3 - 0.06 * lv:
				world.terrain[i] = Terrain.FOREST


## Дороги: путь по долине с юга на север (водораздельная «дорога отцов»: Беэр-Шева —
## Хеврон — Вифлеем — Иерусалим), подъём на тель и ветка к полю Махпела.
## Вход переселенцев — с юга (Давид пришёл в Хеврон из Циклага, 2 Цар. 2:1–3).
func _roads(world: RefCounted, tel: Vector2i, cave: Vector2i) -> int:
	var south := _lowest_on_row(world, SIZE - 1)
	var north := _lowest_on_row(world, 0)
	var main := _path(world, south, north)
	for c in main:
		world.place_road(c)
	world.set_entry(south)
	world.set_exit(north)
	var total := main.size()
	for goal: Vector2i in [tel, cave]:
		var best: Array[Vector2i] = []
		# Ветка идёт к ближайшей клетке главной дороги.
		var from := south
		var near := 99999
		for c in main:
			var d := absi(c.x - goal.x) + absi(c.y - goal.y)
			if d < near:
				near = d
				from = c
		best = _path(world, from, goal)
		for c in best:
			if world.place_road(c) == "":
				total += 1
	return total


## Самая низкая клетка в строке карты, по которой можно пройти.
func _lowest_on_row(world: RefCounted, y: int) -> Vector2i:
	var best := Vector2i(SIZE / 2, y)
	var low := 99999.0
	for x in range(4, SIZE - 4):
		if Terrain.can_road(world.terrain[y * SIZE + x]) and _meters[y * SIZE + x] < low:
			low = _meters[y * SIZE + x]
			best = Vector2i(x, y)
	return best


## Самый лёгкий путь от клетки к клетке: ровное — дёшево, подъём и скала — дорого
## (под дорогой скала и лес расчищаются), обрыв выше одного уровня — нельзя.
func _path(world: RefCounted, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cost := PackedInt32Array()
	cost.resize(SIZE * SIZE)
	cost.fill(1 << 30)
	var prev := PackedInt32Array()
	prev.resize(SIZE * SIZE)
	prev.fill(-1)
	var start := from.y * SIZE + from.x
	var goal := to.y * SIZE + to.x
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
				var n := Vector2i(i % SIZE, i / SIZE) + side
				if not world.in_bounds(n):
					continue
				var j := n.y * SIZE + n.x
				var rise := absi(int(world.levels[j]) - int(world.levels[i]))
				if rise > 1 or world.terrain[j] in [Terrain.WATER, Terrain.SPRING]:
					continue
				var step := 2 + rise * 10 + int(absf(_meters[j] - _meters[i]) * 2.0)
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
	var path: Array[Vector2i] = []
	var at := goal
	while at >= 0 and cost[goal] < (1 << 30):
		var c := Vector2i(at % SIZE, at / SIZE)
		if not Terrain.can_road(world.terrain[at]):
			world.terrain[at] = Terrain.PLAIN
		path.append(c)
		at = prev[at]
	path.reverse()
	return path


## Родник Эйн-Джудейда: бьёт у подножия теля — ближайшая к месту из источников
## свободная клетка, у которой сосед выше её (под склоном).
func _put_spring(world: RefCounted, want: Vector2i) -> Vector2i:
	var best := want
	var best_d := 99999
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var c := want + Vector2i(dx, dy)
			if not world.in_bounds(c) or world.has_road(c) or c == world.entry or c == world.exit_point:
				continue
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
			var d := dx * dx + dy * dy
			if under and open and d < best_d:
				best_d = d
				best = c
	world.terrain[best.y * SIZE + best.x] = Terrain.SPRING
	return best


## Водоём Хеврона: открытая вода 3×2 клетки на дне долины рядом с местом по преданию.
func _put_pool(world: RefCounted, want: Vector2i) -> Vector2i:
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
							world.terrain[(c.y + py) * SIZE + c.x + px] = Terrain.WATER
					return c
	return Vector2i(-1, -1)


## Поле Махпела: скальный выход с пещерой и деревья вокруг («поле и пещера, и все
## деревья, которые на поле», Быт. 23:17). Дорога к нему остаётся свободной.
func _machpelah(world: RefCounted, cave: Vector2i) -> void:
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var c := cave + Vector2i(dx, dy)
			if not world.in_bounds(c) or world.has_road(c) or world.terrain_at(c) in [Terrain.WATER, Terrain.SPRING]:
				continue
			var d := dx * dx + dy * dy
			# Скала пещеры — выше дороги по склону, деревья — кольцом вокруг.
			if d <= 3 and dy < 0:
				world.terrain[c.y * SIZE + c.x] = Terrain.ROCK
			elif d >= 5 and d <= 16 and (dx * 3 + dy * 5 + 40) % 3 != 0:
				world.terrain[c.y * SIZE + c.x] = Terrain.FOREST


## Старые виноградники и масличные рощи на террасах вокруг теля: Хеврон славился
## виноградом («долина Эшкол», Числ. 13:22–24) задолго до Давида. Плодоносят сразу.
func _old_groves(world: RefCounted, tel: Vector2i, seed_value: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed := 0
	var want := ["vineyard", "vineyard", "vineyard", "olive_grove", "olive_grove"]
	var spots: Array[Vector2i] = []
	for attempt in 4000:
		if placed >= want.size():
			break
		var c := tel + Vector2i(rng.randi_range(-34, 34), rng.randi_range(-34, 34))
		if not world.in_bounds(c) or world.level_at(c) == 0:
			continue
		# Не на самом теле (там встанет город) и не вплотную друг к другу.
		if absi(c.x - tel.x) < 12 and absi(c.y - tel.y) < 12:
			continue
		var far := true
		for s in spots:
			if absi(s.x - c.x) + absi(s.y - c.y) < 14:
				far = false
		if far and world.place_old(want[placed], c) == "":
			spots.append(c)
			placed += 1
	return placed


## Физико-географический макет: высоты цветом (зелёная долина — охра — светлый
## камень вершин), горизонтали через 10 м, дороги и места из источников.
## Метки: красная — тель, синяя — родник, голубая — водоём, белая — Махпела.
func _maket(world: RefCounted, places: Dictionary) -> Image:
	var k := 6
	var img := Image.create(SIZE * k, SIZE * k, false, Image.FORMAT_RGB8)
	var low := 9999.0
	var high := 0.0
	for m in _meters:
		low = minf(low, m)
		high = maxf(high, m)
	var ramp := [Color("5f8f4a"), Color("a9b86a"), Color("dcc98a"), Color("c9a268"), Color("a9825a"), Color("efe6d6")]
	for py in SIZE * k:
		for px in SIZE * k:
			var m := _meters_at((px + 0.5) / k, (py + 0.5) / k)
			var t := clampf((m - low) / maxf(high - low, 1.0), 0.0, 0.999) * (ramp.size() - 1)
			var color: Color = ramp[int(t)].lerp(ramp[int(t) + 1], t - int(t))
			# Тень склона: свет с северо-запада.
			var shade := (_meters_at((px + 0.5) / k + 1.0, (py + 0.5) / k + 1.0) - _meters_at((px + 0.5) / k - 1.0, (py + 0.5) / k - 1.0)) * 0.035
			color = color.lightened(clampf(-shade, 0.0, 0.35)) if shade < 0.0 else color.darkened(clampf(shade, 0.0, 0.35))
			# Горизонталь: высота переходит через кратное 10 м.
			var right := _meters_at((px + 1.5) / k, (py + 0.5) / k)
			var down := _meters_at((px + 0.5) / k, (py + 1.5) / k)
			if floorf(m / 10.0) != floorf(right / 10.0) or floorf(m / 10.0) != floorf(down / 10.0):
				color = color.darkened(0.45 if int(floorf(maxf(m, maxf(right, down)) / 10.0)) % 5 == 0 else 0.25)
			img.set_pixel(px, py, color)
	for i in SIZE * SIZE:
		if world.roads[i] != 0:
			img.fill_rect(Rect2i((i % SIZE) * k + 1, (i / SIZE) * k + 1, k - 2, k - 2), Color("5a3a22"))
		elif world.terrain[i] == Terrain.WATER:
			img.fill_rect(Rect2i((i % SIZE) * k, (i / SIZE) * k, k, k), Color("58b8e8"))
	var marks := {"tel": Color("d02020"), "spring": Color("1848d0"), "pool": Color("58b8e8"), "cave": Color("ffffff")}
	for key: String in marks:
		var c: Vector2i = places[key]
		if c.x < 0:
			continue
		img.fill_rect(Rect2i(c.x * k - 5, c.y * k - 5, 16, 16), Color.BLACK)
		img.fill_rect(Rect2i(c.x * k - 3, c.y * k - 3, 12, 12), marks[key])
	return img


## Высота в точке карты (в клетках, дробная) — между центрами клеток плавно.
func _meters_at(x: float, y: float) -> float:
	var fx := clampf(x - 0.5, 0.0, SIZE - 1.001)
	var fy := clampf(y - 0.5, 0.0, SIZE - 1.001)
	var x0 := int(fx)
	var y0 := int(fy)
	var top := lerpf(_meters[y0 * SIZE + x0], _meters[y0 * SIZE + x0 + 1], fx - x0)
	var bottom := lerpf(_meters[(y0 + 1) * SIZE + x0], _meters[(y0 + 1) * SIZE + x0 + 1], fx - x0)
	return lerpf(top, bottom, fy - y0)
