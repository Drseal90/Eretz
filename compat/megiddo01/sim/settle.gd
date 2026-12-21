extends RefCounted
## Пробное поселение на готовой карте — чтобы показать и проверить карту «в работе»:
## улицы и дома на вершине холма, службы, цистерны у стен и источники с желобами,
## колодцы в низине у дороги, поля на зелёной земле, сады и рощи на террасах,
## каменоломня у стены. Всё ставится по правилам игры (теми же проверками, что у
## игрока), даром, и в файл карты не попадает: карта остаётся пустой. Поселение
## «старое»: поля уже засеяны, цистерны полны наполовину, в амбарах прошлогодний хлеб.
##
## Это не правило игры, а пробная расстановка, как пробный город `--town`.
## Запуск: `--map=<имя> --settle` (и `--months=<N>`, чтобы поселение зажило).

const Balance = preload("res://data/balance.gd")
const Roads = preload("res://sim/roads.gd")
const Terrain = preload("res://sim/terrain.gd")
const Water = preload("res://sim/water.gd")
const World = preload("res://sim/world.gd")

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Улицы на вершине: длина луча от конца дороги, через сколько клеток переулок и его длина.
const STREET := 12
const LANE_EVERY := 5
const LANE := 5
## Сколько домов на вершине и в слободе у подножия; каждый GARDEN_EVERY-й участок — сад.
const HOUSES_TOP := 20
const HOUSES_FOOT := 20
const GARDEN_EVERY := 8
## Что стоит на вершине у конца дороги: хлеб, службы, мастерские.
const TOP_PLAN := ["granary", "quern", "quern", "quern", "bakery", "bakery", "bakery", "market", "altar", "tax_house",
	"court", "scribe_house", "healer_house", "guard_post", "warehouse", "oil_press", "winery"]
## Цистерны на вершине: кольцами вокруг конца дороги, на столько клеток друг от друга.
const CISTERNS := 12
const CISTERN_STEP := 5
## Поля вершины — на ярусах холма у дороги, не дальше стольких шагов по дороге от
## вершины (чтобы работники доходили): сколько полей и как далеко.
const TOP_FIELDS := 10
const FIELD_WALK := 26
## Что стоит у подножия, у главной дороги, рядом с зелёной землёй.
const WELLS := 5
const FOOT_PLAN := ["granary", "quern", "quern", "bakery", "bakery",
	"tax_house", "clay_pit", "pottery", "quarry", "woodcutter", "caravan_yard"]
## Хозяйство подножия на зелёной земле: вид постройки и сколько таких.
const FARM_PLAN := [["field", 6], ["lentil_field", 1], ["fig_orchard", 2], ["pasture", 1]]
## Старые рощи и виноградники на ярусах холма (плодоносят сразу).
const TERRACE_PLAN := ["olive_grove", "vineyard"]
## Полевые дороги: вдоль яруса под вершиной и в зелёную землю у подножия — длина в
## каждую сторону; искать начало не дальше стольких шагов по дороге.
const LANE_LONG := 12
const LANE_WALK := 20
## Запас прошлогоднего зерна в каждом амбаре.
const OLD_WHEAT := 400
## Зелёная земля «рядом» с подножием — не дальше стольких клеток.
const GREEN_NEAR := 6
## Как далеко от места искать, куда встанет постройка.
const SEARCH := 22


## Построить пробное поселение. Возвращает отчёт: "top" и "foot" — клетки вершины и
## подножия, "houses" — сколько участков, "built" — {вид: сколько}, "missed" — чему
## не нашлось места.
static func build(world: RefCounted) -> Dictionary:
	var report := {"top": World.NO_CELL, "foot": World.NO_CELL, "houses": 0, "built": {}, "missed": []}
	if world.entry == World.NO_CELL or not world.has_road(world.entry):
		return report
	var dist := Roads.distances(world, PackedInt32Array([world.index_of(world.entry)]))
	# Вершина — самый высокий конец дороги; подножие — низкая дорога поближе к ней.
	var top := World.NO_CELL
	var foot := World.NO_CELL
	for i in dist.size():
		if dist[i] < 0:
			continue
		var c: Vector2i = world.cell_of(i)
		if top == World.NO_CELL or world.level_at(c) > world.level_at(top) \
				or (world.level_at(c) == world.level_at(top) and dist[i] > dist[world.index_of(top)]):
			top = c
	# Подножие — место у дороги, где можно выкопать колодец и больше всего зелёной
	# земли вокруг; из равных — ближе к вершине.
	var best_green := -1
	for i in dist.size():
		if dist[i] < 0:
			continue
		var c: Vector2i = world.cell_of(i)
		if not Water.can_dig_well(world, c):
			continue
		var green := 0
		for dy in range(-GREEN_NEAR, GREEN_NEAR + 1):
			for dx in range(-GREEN_NEAR, GREEN_NEAR + 1):
				var n := c + Vector2i(dx, dy)
				if world.in_bounds(n) and Terrain.is_green(world.terrain_at(n)):
					green += 1
		if green > best_green or (green == best_green and (c - top).length_squared() < (foot - top).length_squared()):
			best_green = green
			foot = c
	if foot == World.NO_CELL:
		foot = world.entry
	report["top"] = top
	report["foot"] = foot

	var streets := _streets(world, top)
	var walk := Roads.distances(world, PackedInt32Array([world.index_of(top)]))
	var foot_walk := Roads.distances(world, PackedInt32Array([world.index_of(foot)]))
	_lane(world, walk, world.level_at(top) - 1, false)
	_lane(world, foot_walk, -1, true)
	walk = Roads.distances(world, PackedInt32Array([world.index_of(top)]))
	foot_walk = Roads.distances(world, PackedInt32Array([world.index_of(foot)]))
	var near_road := _near_road(world)
	var top_level: int = world.level_at(top)
	# Цистерны — первыми: им нужен водосбор, пока вокруг не застроено.
	var spots: Array[Vector2i] = [Vector2i.ZERO]
	for ring in [1, 2]:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring:
					spots.append(Vector2i(dx, dy))
	var cisterns := 0
	for spot in spots:
		if cisterns >= CISTERNS:
			break
		var id := _put(world, "cistern", top + spot * CISTERN_STEP, near_road, report, {"level": top_level, "reach": 3, "quiet": true})
		if id != 0:
			# Пробное поселение строится даром — и цистерны в нём уже обмазаны известью.
			world.buildings[id]["plaster"] = true
			world.buildings[id]["stock"] = Water.capacity(world, id) / 2
			cisterns += 1
	add_sources(world)
	for type: String in TOP_PLAN:
		_put(world, type, top, near_road, report, {"level": top_level})
	report["houses"] += _houses(world, streets, HOUSES_TOP)
	# Рощи и поля вершины — на ярусах под ней, в пределах пути работника. Чему на
	# ярусах места не хватило, встаёт на самой вершине.
	for type: String in TERRACE_PLAN:
		var id := _put(world, type, top, near_road, report, {"walk": walk, "walk_max": FIELD_WALK, "level": -2})
		if id != 0:
			world.buildings[id]["planted"] = world.year - Balance.OLD_GROVE_YEARS
	for n in TOP_FIELDS:
		if _put(world, "field", top, near_road, report, {"walk": walk, "walk_max": FIELD_WALK, "level": -2, "quiet": true}) == 0:
			_put(world, "field", top, near_road, report, {"walk": walk, "walk_max": FIELD_WALK})

	# Подножие: колодцы, хлеб и дворы у дороги, слобода, поля на зелёной земле.
	for n in WELLS:
		_put(world, "well", foot, near_road, report, {})
	add_sources(world)
	for type: String in FOOT_PLAN:
		_put(world, type, foot, near_road, report, {})
	var foot_road: Array[Vector2i] = []
	for i in dist.size():
		var c: Vector2i = world.cell_of(i)
		if dist[i] >= 0 and (c - foot).length_squared() <= 144:
			foot_road.append(c)
	foot_road.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - foot).length_squared() < (b - foot).length_squared())
	report["houses"] += _houses(world, foot_road, HOUSES_FOOT)
	for entry: Array in FARM_PLAN:
		for n in entry[1]:
			_put(world, entry[0], foot, near_road, report, {"walk": foot_walk, "walk_max": FIELD_WALK, "green": true})
	add_sources(world)
	for id: int in world.buildings:
		var type: String = world.buildings[id]["type"]
		# Старое поселение: поля засеяны, в амбарах прошлогоднее зерно.
		if Balance.FIELDS.has(type):
			world.buildings[id]["sown"] = 1.0
			world.buildings[id]["grown"] = 1.0
		elif type == "granary":
			world.buildings[id]["stock"] = OLD_WHEAT
		report["built"][type] = report["built"].get(type, 0) + 1
	world.changed.emit()
	return report


## Улицы на вершине: лучи от конца дороги в четыре стороны и переулки от них. Идут
## только по ровному — на той же высоте, что конец дороги. Возвращает клетки улиц
## от середины к краям.
static func _streets(world: RefCounted, top: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [top]
	var level: int = world.level_at(top)
	for dir: Vector2i in DIRS:
		for k in range(1, STREET + 1):
			var c: Vector2i = top + dir * k
			if not _pave(world, c, level):
				break
			cells.append(c)
			if k % LANE_EVERY != 0:
				continue
			for side: Vector2i in [Vector2i(dir.y, dir.x), Vector2i(-dir.y, -dir.x)]:
				for j in range(1, LANE + 1):
					var lane: Vector2i = c + side * j
					if not _pave(world, lane, level):
						break
					cells.append(lane)
	return cells


## Полевая дорога: от одной из клеток дороги (не дальше LANE_WALK шагов по карте
## расстояний walk) прямо в обе стороны, пока можно. green — искать зелёную землю
## (дорога идёт туда, где её больше вокруг); иначе — самый длинный ровный путь на
## высоте level (ярус холма).
static func _lane(world: RefCounted, walk: PackedInt32Array, level: int, green: bool) -> void:
	var best_from := World.NO_CELL
	var best_dir := Vector2i.ZERO
	var best_score := 0
	for i in walk.size():
		if walk[i] < 0 or walk[i] > LANE_WALK:
			continue
		var from: Vector2i = world.cell_of(i)
		if not green and world.level_at(from) != level:
			continue
		for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var score := 0
			for way: Vector2i in [dir, -dir]:
				for c: Vector2i in _run(world, from, way, green):
					score += _green_around(world, c) if green else 1
			if score > best_score:
				best_score = score
				best_from = from
				best_dir = dir
	if best_from == World.NO_CELL:
		return
	for way: Vector2i in [best_dir, -best_dir]:
		for c: Vector2i in _run(world, best_from, way, green):
			world.place_road(c)


## Клетки, по которым пройдёт полевая дорога от from в сторону way.
static func _run(world: RefCounted, from: Vector2i, way: Vector2i, green: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var last := from
	for k in range(1, LANE_LONG + 1):
		var c: Vector2i = from + way * k
		if world.has_road(c) or world.check_road(c) != "":
			break
		if absi(world.level_at(c) - world.level_at(last)) > (1 if green else 0):
			break
		cells.append(c)
		last = c
	return cells


static func _green_around(world: RefCounted, c: Vector2i) -> int:
	var count := 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var n := c + Vector2i(dx, dy)
			if world.in_bounds(n) and Terrain.is_green(world.terrain_at(n)):
				count += 1
	return count


static func _pave(world: RefCounted, c: Vector2i, level: int) -> bool:

	if not world.in_bounds(c) or world.level_at(c) != level:
		return false
	return world.has_road(c) or world.place_road(c) == ""


## Клетки, от которых до дороги рукой подать: только там и ищем место постройкам.
static func _near_road(world: RefCounted) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(world.width * world.height)
	var reach: int = Balance.ROAD_REACH + 3
	for i in world.roads.size():
		if world.roads[i] == 0:
			continue
		var c: Vector2i = world.cell_of(i)
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var n := c + Vector2i(dx, dy)
				if world.in_bounds(n):
					mask[world.index_of(n)] = 1
	return mask


## Поставить постройку на ближайшее к near годное место с выходом на дорогу.
## Настройки how: "level" — только эта высота (-2 — ярусы холма: выше подножия, ниже
## вершины); "green" — только на зелёной земле; "walk" и "walk_max" — мерить близость
## шагами по дороге (карта расстояний) и не дальше walk_max; "reach" — как далеко
## искать по прямой; "quiet" — не писать в отчёт, если места нет.
## Возвращает номер постройки или 0.
static func _put(world: RefCounted, type: String, near: Vector2i, near_road: PackedByteArray, report: Dictionary, how: Dictionary) -> int:
	var size: int = Balance.BUILDINGS[type]["size"]
	var level: int = how.get("level", -1)
	var green: bool = how.get("green", false)
	var walk: PackedInt32Array = how.get("walk", PackedInt32Array())
	var by_road := not walk.is_empty()
	var reach: int = how.get("reach", SEARCH)
	var far: bool = by_road or Balance.NEAR.has(type)
	var best := World.NO_CELL
	var best_d := 1 << 30
	var top_level := 0
	for lv: int in world.levels:
		top_level = maxi(top_level, lv)
	for i in near_road.size():
		if near_road[i] == 0:
			continue
		var c: Vector2i = world.cell_of(i)
		var d := (c - near).length_squared()
		if not far and d > reach * reach:
			continue
		if not by_road and d >= best_d:
			continue
		var lv: int = world.level_at(c)
		if (level >= 0 and lv != level) or (level == -2 and (lv < 1 or lv >= top_level)):
			continue
		if world.check_building(type, c) != "":
			continue
		var cells: Array[Vector2i] = World.footprint(c, size)
		if green:
			var all_green := true
			for cell in cells:
				if not Terrain.is_green(world.terrain_at(cell)):
					all_green = false
					break
			if not all_green:
				continue
		var doors := Roads.access(world, cells)
		if doors.is_empty():
			continue
		if by_road:
			var steps := Roads.nearest(walk, doors)
			if steps < 0 or steps > int(how.get("walk_max", 1 << 20)):
				continue
			d = steps * 100000 + d
			if d >= best_d:
				continue
		best = c
		best_d = d
	if best == World.NO_CELL or world.place_building(type, best) != "":
		if not how.get("quiet", false):
			report["missed"].append(type)
		return 0
	return world.building_at(best)


## Участки под дома вдоль улиц: свободные клетки вплотную к дороге. Каждый
## GARDEN_EVERY-й — сад. Возвращает, сколько участков размечено.
static func _houses(world: RefCounted, streets: Array[Vector2i], limit: int) -> int:
	var count := 0
	var tried := 0
	for road: Vector2i in streets:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c := road + Vector2i(dx, dy)
				if count >= limit or world.check_house(c) != "" or not world.house_has_road(c) \
						or world.level_at(c) != world.level_at(road):
					continue
				tried += 1
				if tried % GARDEN_EVERY == 0:
					world.place_building("garden", c)
				elif world.place_house(c) == "":
					count += 1
	return count


## На карте с климатом воду разносят от источников (ТЗ C5): у каждого колодца, водоёма
## и цистерны, от которых ещё не идёт канал, ставим «Источник» на ближайшем свободном
## месте у дороги.
static func add_sources(world: RefCounted) -> void:
	if not Water.is_on(world):
		return
	for id: int in world.buildings.keys():
		var b: Dictionary = world.buildings[id]
		if not Water.FEED_ORDER.has(b["type"]) or Water.linked(world, id):
			continue
		var from := Vector2i(b["x"], b["y"])
		var placed := false
		for r in range(1, Balance.CHANNEL_REACH + 2):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := from + Vector2i(dx, dy)
					if placed or maxi(absi(dx), absi(dy)) != r or world.check_building("source", c) != "":
						continue
					world.place_building("source", c)
					if Water.linked(world, id) and not Roads.access(world, world.building_cells(world.building_at(c))).is_empty():
						placed = true
					else:
						world.demolish(c)
