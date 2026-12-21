extends RefCounted
## «Год цистерн»: откуда цистерны и водоёмы собирают дождь (art-prompts/water-system.md).
## Вода течёт только вниз или по ровному. Цистерна (или водоём) собирает дождь с
## клеток водосбора, которые лежат рядом с ней или рядом с желобом, ведущим к ней:
## дорог, крыш жилых домов и водосборных площадок. Водоём набирает свой дождь и
## так (POOL_RAIN_GAIN), поэтому сверх него собирает только с клеток у своих желобов. Желоб ведёт воду к цистерне,
## только если каждая его клетка не ниже следующей по пути к цистерне.
## Каждый желоб и каждая клетка водосбора отдают воду одному приёмнику — тому, до
## которого вода дошла первой (приёмники по порядку номеров).

const Balance = preload("res://giva8/data/balance.gd")

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Номер приёмника -> {gain: кувшинов за дождливый месяц, settled: есть ли отстойник
## на пути воды, paths: номера желобов и отстойников, sources: клетки водосбора,
## down: клетка желоба -> соседняя клетка, куда из неё течёт вода}.
static func networks(world: RefCounted) -> Dictionary:
	var result := {}
	var claimed_paths := {}
	var claimed_cells := {}
	var ids: Array = world.buildings.keys()
	ids.sort()
	for id: int in ids:
		if not world.buildings[id]["type"] in Balance.WATER_RECEIVERS:
			continue
		var net := {"gain": 0, "settled": false, "paths": [], "sources": [], "down": {}}
		# Клетки, по которым течёт вода к приёмнику: сам приёмник и желоба.
		var wet: Array[Vector2i] = world.building_cells(id)
		var k := 0
		while k < wet.size():
			var c: Vector2i = wet[k]
			k += 1
			for d in SIDES:
				var n: Vector2i = c + d
				if not world.in_bounds(n) or world.level_at(n) < world.level_at(c):
					continue
				var other: int = world.building_at(n)
				if other == 0 or claimed_paths.has(other) or not world.buildings[other]["type"] in Balance.WATER_PATHS:
					continue
				claimed_paths[other] = id
				net["paths"].append(other)
				net["down"][n] = c
				if world.buildings[other]["type"] == "settling":
					net["settled"] = true
				wet.append(n)
		# Водоём уже набирает свой дождь (POOL_RAIN_GAIN): сверх него — только по желобам.
		var own: int = world.building_cells(id).size()
		for k2 in wet.size():
			if k2 < own and world.buildings[id]["type"] == "pool":
				continue
			var c: Vector2i = wet[k2]
			for d in SIDES:
				var n: Vector2i = c + d
				if not world.in_bounds(n) or world.level_at(n) < world.level_at(c):
					continue
				var i: int = world.index_of(n)
				if claimed_cells.has(i):
					continue
				var jugs := catch_of(world, n)
				if jugs > 0:
					claimed_cells[i] = id
					net["gain"] += jugs
					net["sources"].append(n)
		result[id] = net
	return result


## Сколько кувшинов за дождливый месяц даёт клетка как водосбор.
static func catch_of(world: RefCounted, c: Vector2i) -> int:
	if world.has_road(c):
		return Balance.CATCH_JUGS["road"]
	if world.has_house(c):
		return Balance.CATCH_JUGS["roof"] if world.houses[world.index_of(c)]["people"] > 0 else 0
	var id: int = world.building_at(c)
	if id != 0 and world.buildings[id]["type"] == "catchment":
		return Balance.CATCH_JUGS["catchment"]
	return 0


## Сколько кувшинов сейчас вмещает цистерна: полная вместимость за вычетом ила.
static func capacity(b: Dictionary) -> int:
	if b["type"] == "pool":
		return Balance.POOL_CAPACITY
	return Balance.CISTERN_CAPACITY - b["silt"]


static func max_silt() -> int:
	return int(Balance.CISTERN_CAPACITY * Balance.SILT_MAX_SHARE)


## Номер цистерны или водоёма, к которому ведёт желоб или отстойник id; 0 — никуда.
static func receiver_of(world: RefCounted, id: int) -> int:
	var nets := networks(world)
	for r in nets:
		if id in nets[r]["paths"]:
			return r
	return 0


## Номер цистерны или водоёма, который собирает дождь с клетки c; 0 — никто.
static func source_of(world: RefCounted, c: Vector2i) -> int:
	var nets := networks(world)
	for r in nets:
		if c in nets[r]["sources"]:
			return r
	return 0
