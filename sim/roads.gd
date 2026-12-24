extends RefCounted
## Расстояния по дорогам. Идти можно по соседним клеткам дороги (4 стороны),
## если перепад высоты не больше одного уровня.

const Balance = preload("res://data/balance.gd")

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Клетки дороги, с которых можно войти на участок или в постройку: не дальше
## ROAD_REACH клеток и без обрыва выше одного уровня. Возвращает номера клеток.
static func access(world: RefCounted, cells: Array) -> PackedInt32Array:
	var found := {}
	var reach: int = Balance.ROAD_REACH
	for c: Vector2i in cells:
		var lv: int = world.level_at(c)
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var n := c + Vector2i(dx, dy)
				if world.has_road(n) and absi(world.level_at(n) - lv) <= 1:
					found[world.index_of(n)] = true
	var list := PackedInt32Array(found.keys())
	list.sort()
	return list


## Расстояние по дороге от клеток sources до каждой клетки карты; -1 — не дойти.
## stop_at_blocks — путь ходока службы: на клетку с заставой он не ступает и с неё
## не выходит.
static func distances(world: RefCounted, sources: PackedInt32Array, stop_at_blocks: bool = false) -> PackedInt32Array:
	if not stop_at_blocks and world.has_method("district_distances") and world.routing_depth>0:
		if world.can_route(sources): return world.district_distances(sources)
	var dist := PackedInt32Array()
	dist.resize(world.width * world.height)
	dist.fill(-1)
	var queue := PackedInt32Array()
	for i in sources:
		if stop_at_blocks and world.roads[i] == world.ROADBLOCK:
			continue
		dist[i] = 0
		queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var c: Vector2i = world.cell_of(i)
		var lv: int = world.level_at(c)
		for dir: Vector2i in DIRS:
			var n := c + dir
			if not world.has_road(n) or absi(world.level_at(n) - lv) > 1:
				continue
			var ni: int = world.index_of(n)
			if stop_at_blocks and world.roads[ni] == world.ROADBLOCK:
				continue
			if dist[ni] == -1:
				dist[ni] = dist[i] + 1
				queue.append(ni)
	return dist


## Наименьшее расстояние до любой из клеток cells по готовой карте расстояний; -1 — не дойти.
static func nearest(dist: PackedInt32Array, cells: PackedInt32Array) -> int:
	var best := -1
	for i in cells:
		if dist[i] >= 0 and (best == -1 or dist[i] < best):
			best = dist[i]
	return best


## Кратчайший путь по дороге от любой клетки from до любой клетки to.
## Пустой массив — пути нет.
static func path(world: RefCounted, from: PackedInt32Array, to: PackedInt32Array, stop_at_blocks: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from.is_empty() or to.is_empty():
		return result
	var dist := distances(world, to, stop_at_blocks)
	var at := -1
	for i in from:
		if dist[i] >= 0 and (at == -1 or dist[i] < dist[at]):
			at = i
	if at == -1:
		return result
	result.append(world.cell_of(at))
	while dist[at] > 0:
		var previous := at
		var c: Vector2i = world.cell_of(at)
		var lv: int = world.level_at(c)
		for dir: Vector2i in DIRS:
			var n := c + dir
			if not world.has_road(n) or absi(world.level_at(n) - lv) > 1:
				continue
			var ni: int = world.index_of(n)
			if dist[ni] >= 0 and dist[ni] == dist[at] - 1:
				at = ni
				break
		# Цель могла потерять дорогу между отправлением и возвратом.
		if at == previous:
			result.clear()
			return result
		result.append(world.cell_of(at))
	return result
