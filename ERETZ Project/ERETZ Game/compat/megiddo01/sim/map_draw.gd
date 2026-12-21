extends RefCounted
## Перевод рисунка в сетку клеток (ТЗ E4): план сверху с ровной заливкой
## по палитре и карта высот в оттенках серого превращаются в мир.
## Клетка получает цвет большинства своих точек; тонкие линии (вади, дно оврага,
## дорога) не теряются; дорога делается непрерывной; «соринки» убираются.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const MapFile = preload("res://sim/map_file.gd")
const TerraceGen = preload("res://sim/terrace_gen.gd")

## Точка темнее этого (по самой яркой из трёх красок) — чёрная линия дороги.
const ROAD_DARK := 60
## Доля чёрных точек в клетке, с которой клетка — дорога.
const ROAD_SHARE := 0.10
## Доля точек вади (и дна оврага на карте высот), с которой клетка — вади (уровень 0).
const LINE_SHARE := 0.30
## Доля красных точек, с которой в клетке может быть родник.
const SPRING_SHARE := 0.10
## Ближе этого числа клеток второй родник из одного пятна не ставится.
const SPRING_GAP := 3

## Террасы: как близко к камню модели ставится стена и на каком расстоянии от
## перепада высот камень ещё считается склоном (а не отдельной скалой на ровном месте).
const TERRACE_NEAR := 2
const TERRACE_FLAT := 4
## Каменное пятно на ровном месте меньше этого числа клеток убирается.
const TERRACE_SPOT := 24
const DIRS8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
const ROAD := Terrain.COUNT
const CLASSES := Terrain.COUNT + 1


## Что за точка на плане: тип клетки, Terrain.SPRING (красная) или ROAD (чёрная).
static func classify(r: int, g: int, b: int) -> int:
	if maxi(r, maxi(g, b)) < ROAD_DARK:
		return ROAD
	if r > 170 and g < 90 and b < 90:
		return Terrain.SPRING
	return MapFile.nearest_terrain_rgb(r, g, b, Terrain.SPRING)


## options: flip_plan, flip_height — отразить рисунок слева направо;
## no_water — убрать с карты родники и пресную воду (на их месте равнина);
## two_grounds — оставить два вида земли: зелёной остаётся только плодородная земля,
## а пастбище, кустарник, песок и вади становятся равниной (скала и лес остаются);
## green_zones — сколько зелёных зон оставить на карте (самые большие), остальные
## становятся равниной.
## Возвращает мир size×size с дорогами, родниками, входом и выходом; null — рисунки не годятся.
static func convert(plan: Image, heights: Image, size: int, options: Dictionary = {}) -> RefCounted:
	if plan == null or heights == null or size < 1 or size > World.MAX_SIZE:
		return null
	if plan.get_width() < size or plan.get_height() < size or heights.get_width() < size or heights.get_height() < size:
		return null
	var counts := _count(plan, size, CLASSES, options.get("flip_plan", false), true)
	var grays := _count(heights, size, World.MAX_LEVEL + 1, options.get("flip_height", false), false)

	var world := World.new()
	world.setup(size, size)
	var road := PackedByteArray()
	road.resize(size * size)
	var black := PackedInt32Array()
	black.resize(size * size)
	var springs := []
	for i in size * size:
		var total := 0
		for k in CLASSES:
			total += counts[i * CLASSES + k]
		black[i] = counts[i * CLASSES + ROAD]
		road[i] = 1 if black[i] >= total * ROAD_SHARE else 0
		if counts[i * CLASSES + Terrain.SPRING] >= total * SPRING_SHARE:
			springs.append([counts[i * CLASSES + Terrain.SPRING], i])
		var best := Terrain.PLAIN
		var best_n := 0
		for t in Terrain.COUNT:
			if t != Terrain.SPRING and counts[i * CLASSES + t] > best_n:
				best_n = counts[i * CLASSES + t]
				best = t
		if counts[i * CLASSES + Terrain.WADI] >= total * LINE_SHARE:
			best = Terrain.WADI
		world.terrain[i] = best

		var g_total := 0
		var level := 0
		var level_n := 0
		for k in World.MAX_LEVEL + 1:
			g_total += grays[i * (World.MAX_LEVEL + 1) + k]
			if grays[i * (World.MAX_LEVEL + 1) + k] > level_n:
				level_n = grays[i * (World.MAX_LEVEL + 1) + k]
				level = k
		if grays[i * (World.MAX_LEVEL + 1)] >= g_total * LINE_SHARE:
			level = 0
		world.levels[i] = level

	despeckle(world)
	connect_roads(road, black, size)
	for i in size * size:
		if road[i] != 0:
			# Дорога — расчищенная полоса: под ней земля, по которой можно идти.
			if not Terrain.can_road(world.terrain[i]):
				world.terrain[i] = Terrain.PLAIN
			world.roads[i] = 1

	# Родники: из каждого красного пятна — одна клетка, где красного больше всего.
	springs.sort()
	springs.reverse()
	var placed: Array[Vector2i] = []
	for entry in springs:
		var c: Vector2i = world.cell_of(entry[1])
		var far := true
		for other in placed:
			if maxi(absi(other.x - c.x), absi(other.y - c.y)) < SPRING_GAP:
				far = false
		if far:
			placed.append(c)
			world.terrain[entry[1]] = Terrain.SPRING
			world.roads[entry[1]] = 0

	# Вход — там, где дорога уходит за южный край карты, выход — за северный;
	# если дорога края не касается — на её самой южной и самой северной клетке.
	var south := World.NO_CELL
	var north := World.NO_CELL
	for i in size * size:
		if world.roads[i] == 0:
			continue
		var c: Vector2i = world.cell_of(i)
		if south == World.NO_CELL or c.y > south.y:
			south = c
		if north == World.NO_CELL or c.y < north.y:
			north = c
	if south != World.NO_CELL and south != north:
		world.entry = south
		world.exit_point = north
	simplify(world, options)
	return world


## Приводит готовую карту к принятому виду (те же настройки, что у convert):
## no_water, two_grounds, green_zones. Годится и для карты, снятой с 3D-модели
## местности. Дороги, вход и выход не трогает.
static func simplify(world: RefCounted, options: Dictionary) -> void:
	if options.get("no_water", false):
		for i in world.terrain.size():
			if world.terrain[i] == Terrain.SPRING or world.terrain[i] == Terrain.WATER:
				world.terrain[i] = Terrain.PLAIN
	if options.get("two_grounds", false):
		for i in world.terrain.size():
			var t: int = world.terrain[i]
			if t == Terrain.PASTURE or t == Terrain.SCRUB or t == Terrain.SAND or t == Terrain.WADI:
				world.terrain[i] = Terrain.PLAIN
	if options.has("green_zones"):
		keep_green_zones(world, int(options["green_zones"]))
	if options.get("terraces", false):
		terrace_walls(world)
	if options.has("farm_terraces"):
		var farm: Variant = options["farm_terraces"]
		if typeof(farm) == TYPE_DICTIONARY:
			TerraceGen.build(world, farm)
		elif farm:
			TerraceGen.build(world)


## Каменные склоны холма становятся террасами: камень остаётся только полосой вдоль
## границы уровней (это подпорная стена), а сами площадки между стенами — обычная
## земля, где можно строить и вести дорогу. Стена ставится там, где у модели рядом
## (не дальше TERRACE_NEAR клеток) был камень; под дорогой стены нет — там проход.
## Камень на ровном месте, вдали от перепада высот, остаётся как был.
## Возвращает, сколько клеток стало стеной.
static func terrace_walls(world: RefCounted) -> int:
	var w: int = world.width
	var h: int = world.height
	var rock := PackedByteArray()
	rock.resize(w * h)
	for i in w * h:
		rock[i] = 1 if world.terrain[i] == Terrain.ROCK else 0
	var walls := 0
	for y in h:
		for x in w:
			var i := y * w + x
			var level: int = world.levels[i]
			# Есть ли рядом камень модели и перепад высот.
			var near_rock := false
			var on_slope := false
			var edge := false
			for dy in range(-TERRACE_FLAT, TERRACE_FLAT + 1):
				for dx in range(-TERRACE_FLAT, TERRACE_FLAT + 1):
					var nx := x + dx
					var ny := y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var n := ny * w + nx
					if world.levels[n] != level:
						on_slope = true
						if absi(dx) + absi(dy) == 1:
							edge = true
					if rock[n] == 1 and absi(dx) <= TERRACE_NEAR and absi(dy) <= TERRACE_NEAR:
						near_rock = true
			var free: bool = world.roads[i] == 0 and Vector2i(x, y) != world.entry and Vector2i(x, y) != world.exit_point and not Terrain.is_green(world.terrain[i])
			if edge and near_rock and free:
				world.terrain[i] = Terrain.ROCK
				walls += 1
			elif rock[i] == 1 and on_slope:
				world.terrain[i] = Terrain.PLAIN
			elif rock[i] == 1:
				rock[i] = 2
	# Камень на ровном месте остаётся скалой, только если пятно не совсем мелкое.
	for start in w * h:
		if rock[start] != 2:
			continue
		var spot := PackedInt32Array([start])
		rock[start] = 3
		var at := 0
		while at < spot.size():
			var i := spot[at]
			at += 1
			for step in [1, -1, w, -w]:
				var n: int = i + step
				if n < 0 or n >= w * h or (absi(step) == 1 and n / w != i / w):
					continue
				if rock[n] == 2:
					rock[n] = 3
					spot.append(n)
		if spot.size() < TERRACE_SPOT:
			for i in spot:
				world.terrain[i] = Terrain.PLAIN
	return walls


## Оставляет на карте не больше count зелёных зон — самые большие; остальная зелёная
## земля становится равниной. Зона — зелёные клетки, соединённые сторонами.
## Возвращает, сколько клеток перестало быть зелёными.
static func keep_green_zones(world: RefCounted, count: int) -> int:
	var zones := green_zones(world)
	var removed := 0
	for k in range(maxi(count, 0), zones.size()):
		for i: int in zones[k]:
			world.terrain[i] = Terrain.PLAIN
			removed += 1
	return removed


## Зелёные зоны карты, от большой к малой: у каждой — номера её клеток.
static func green_zones(world: RefCounted) -> Array:
	var w: int = world.width
	var total: int = world.terrain.size()
	var seen := PackedByteArray()
	seen.resize(total)
	var zones := []
	for start in total:
		if seen[start] != 0 or not Terrain.is_green(world.terrain[start]):
			continue
		var zone := PackedInt32Array([start])
		seen[start] = 1
		var at := 0
		while at < zone.size():
			var i := zone[at]
			at += 1
			for step in [1, -1, w, -w]:
				var n: int = i + step
				if n < 0 or n >= total or (absi(step) == 1 and n / w != i / w):
					continue
				if seen[n] == 0 and Terrain.is_green(world.terrain[n]):
					seen[n] = 1
					zone.append(n)
		zones.append(zone)
	zones.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() > b.size())
	return zones


## Считает по клеткам, сколько точек какого вида в неё попало.
static func _count(source: Image, size: int, classes: int, flip: bool, is_plan: bool) -> PackedInt32Array:
	var img: Image = source.duplicate()
	img.convert(Image.FORMAT_RGB8)
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var counts := PackedInt32Array()
	counts.resize(size * size * classes)
	var cache := {}
	for py in h:
		var cy := py * size / h
		for px in w:
			var at := (py * w + px) * 3
			var r := data[at]
			var g := data[at + 1]
			var b := data[at + 2]
			var key := (r << 16) | (g << 8) | b
			var kind: int
			if cache.has(key):
				kind = cache[key]
			else:
				kind = classify(r, g, b) if is_plan else MapFile.level_of((r + g + b) / 765.0)
				cache[key] = kind
			var cx := px * size / w
			if flip:
				cx = size - 1 - cx
			counts[(cy * size + cx) * classes + kind] += 1
	return counts


## Убирает «соринки»: клетку, у которой нет ни одного соседа того же типа,
## заменяет самым частым типом среди восьми соседей. Возвращает число замен.
static func despeckle(world: RefCounted) -> int:
	var source: PackedByteArray = world.terrain.duplicate()
	var changed := 0
	for i in source.size():
		var c: Vector2i = world.cell_of(i)
		var around := {}
		for dir: Vector2i in DIRS8:
			var n := c + dir
			if world.in_bounds(n):
				var t := source[world.index_of(n)]
				around[t] = around.get(t, 0) + 1
		if around.has(source[i]) or around.is_empty():
			continue
		var best := source[i]
		var best_n := 0
		for t in around:
			if around[t] > best_n or (around[t] == best_n and t < best):
				best_n = around[t]
				best = t
		world.terrain[i] = best
		changed += 1
	return changed


## Делает дорогу непрерывной: там, где две клетки дороги касаются только углом,
## добавляет между ними клетку (ту, где на рисунке больше чёрного).
static func connect_roads(road: PackedByteArray, black: PackedInt32Array, size: int) -> int:
	var added := 0
	for y in size - 1:
		for x in size:
			for dx in [-1, 1]:
				var nx: int = x + dx
				if nx < 0 or nx >= size:
					continue
				var a := y * size + x
				var b := (y + 1) * size + nx
				if road[a] == 0 or road[b] == 0:
					continue
				var side := y * size + nx
				var below := (y + 1) * size + x
				if road[side] != 0 or road[below] != 0:
					continue
				road[side if black[side] >= black[below] else below] = 1
				added += 1
	return added
