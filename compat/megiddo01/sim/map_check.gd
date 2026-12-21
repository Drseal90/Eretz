extends RefCounted
## Проверка карты (ТЗ E4, шаг 6): можно ли на ней играть.
## Идём от точки входа переселенцев по клеткам, где можно вести дорогу, без
## обрывов выше одного уровня, и смотрим, до чего удаётся дойти.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const Water = preload("res://sim/water.gd")
const Balance = preload("res://data/balance.gd")
const Roads = preload("res://sim/roads.gd")

const SIZE := "MAPCHECK_SIZE"
const NO_ENTRY := "MAPCHECK_NO_ENTRY"
const NO_EXIT := "MAPCHECK_NO_EXIT"
const EXIT_CUT := "MAPCHECK_EXIT_CUT"
const NO_WATER := "MAPCHECK_NO_WATER"
const WATER_CUT := "MAPCHECK_WATER_CUT"
const FERTILE := "MAPCHECK_FERTILE"
const BUILDABLE := "MAPCHECK_BUILDABLE"
const NO_ROCK := "MAPCHECK_NO_ROCK"
const NO_FOREST := "MAPCHECK_NO_FOREST"
const NO_CLIMATE := "MAPCHECK_NO_CLIMATE"


## Клетки, до которых можно дойти от from: 1 — можно, 0 — нет.
static func reach(world: RefCounted, from: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(world.width * world.height)
	if not world.in_bounds(from) or not Terrain.can_road(world.terrain_at(from)):
		return seen
	var queue := PackedInt32Array([world.index_of(from)])
	seen[queue[0]] = 1
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var c: Vector2i = world.cell_of(i)
		for dir: Vector2i in Roads.DIRS:
			var n := c + dir
			if not world.in_bounds(n):
				continue
			var ni: int = world.index_of(n)
			if seen[ni] != 0 or not Terrain.can_road(world.terrain[ni]):
				continue
			if absi(int(world.levels[ni]) - int(world.levels[i])) > 1:
				continue
			seen[ni] = 1
			queue.append(ni)
	return seen


## Что на карте доступно от входа: buildable (клеток под застройку), fertile
## (клеток пашни), springs (родников, до которых доходит дорога), springs_all
## (родников всего), wells (клеток, где можно выкопать колодец), wells_all,
## rock и forest (есть ли место для каменоломни и лесоруба), exit (дойти ли до выхода).
static func stats(world: RefCounted) -> Dictionary:
	var seen := reach(world, world.entry)
	var s := {"buildable": 0, "fertile": 0, "springs": 0, "springs_all": 0, "wells": 0, "wells_all": 0, "rock": false, "forest": false, "exit": false}
	s["exit"] = world.in_bounds(world.exit_point) and seen[world.index_of(world.exit_point)] != 0
	var near: int = Balance.NEAR_REACH
	var reach_road: int = Balance.ROAD_REACH
	for i in seen.size():
		var c: Vector2i = world.cell_of(i)
		var t: int = world.terrain[i]
		var can_well: bool = Terrain.can_build(t) and Water.can_dig_well(world, world.cell_of(i))
		if can_well:
			s["wells_all"] += 1
		if t == Terrain.SPRING:
			s["springs_all"] += 1
			if _seen_near(world, seen, c, reach_road, true):
				s["springs"] += 1
		elif (t == Terrain.ROCK and not s["rock"]) or (t == Terrain.FOREST and not s["forest"]):
			if _seen_near(world, seen, c, near, false):
				s["rock" if t == Terrain.ROCK else "forest"] = true
		if seen[i] == 0:
			continue
		if Terrain.can_build(t):
			s["buildable"] += 1
		if Terrain.is_green(t):
			s["fertile"] += 1
		if can_well:
			s["wells"] += 1
	return s


## Есть ли рядом с клеткой c (не дальше r клеток) достижимая клетка под застройку;
## same_level — без обрыва выше одного уровня (так берут воду у родника).
static func _seen_near(world: RefCounted, seen: PackedByteArray, c: Vector2i, r: int, same_level: bool) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if not world.in_bounds(n) or seen[world.index_of(n)] == 0:
				continue
			if same_level and absi(world.level_at(n) - world.level_at(c)) > 1:
				continue
			if same_level or Terrain.can_build(world.terrain_at(n)):
				return true
	return false


## Замечания к карте: список [ключ перевода, числа для подстановки...].
## Пустой список — карта годится.
static func check(world: RefCounted) -> Array:
	var problems := []
	if mini(world.width, world.height) < Balance.MAP_MIN_SIZE or maxi(world.width, world.height) > Balance.MAP_MAX_SIZE:
		problems.append([SIZE, world.width, world.height, Balance.MAP_MIN_SIZE, Balance.MAP_MAX_SIZE])
	if world.entry == World.NO_CELL:
		problems.append([NO_ENTRY])
		return problems
	var s := stats(world)
	if world.exit_point == World.NO_CELL:
		problems.append([NO_EXIT])
	elif not s["exit"]:
		problems.append([EXIT_CUT])
	if s["springs"] == 0 and s["wells"] == 0:
		problems.append([NO_WATER] if s["springs_all"] == 0 and s["wells_all"] == 0 else [WATER_CUT])
	if s["fertile"] < Balance.MAP_MIN_FERTILE:
		problems.append([FERTILE, s["fertile"], Balance.MAP_MIN_FERTILE])
	if s["buildable"] < Balance.MAP_MIN_BUILDABLE:
		problems.append([BUILDABLE, s["buildable"], Balance.MAP_MIN_BUILDABLE])
	if not s["rock"]:
		problems.append([NO_ROCK])
	if not s["forest"]:
		problems.append([NO_FOREST])
	if not Water.is_on(world):
		problems.append([NO_CLIMATE])
	return problems
