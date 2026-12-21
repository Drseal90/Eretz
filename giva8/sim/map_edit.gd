extends RefCounted
## Редактор карт (ТЗ E4, шаг «Правка»): кисти по типам клеток и высоте,
## вход и выход переселенцев, старые рощи, дороги. Всё бесплатно: это правка
## карты, а не игра. Правила возвращают "" или ключ перевода с причиной отказа.

const World = preload("res://giva8/sim/world.gd")
const Terrain = preload("res://giva8/sim/terrain.gd")

## Размеры кисти: сторона квадрата в клетках.
const BRUSHES := [1, 3, 5, 9]
## Постройки, которые редактор ставит как старые (плодоносят сразу).
const OLD := ["olive_grove", "vineyard"]


## Клетки квадратной кисти со стороной size вокруг c, только внутри карты.
static func brush_cells(world: RefCounted, c: Vector2i, size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var half := size / 2
	for dy in range(-half, size - half):
		for dx in range(-half, size - half):
			var n := c + Vector2i(dx, dy)
			if world.in_bounds(n):
				cells.append(n)
	return cells


## Красит клетки типом t. Под дорогой остаётся земля, годная для дороги, под
## участком и постройкой — годная для стройки; вход и выход не закрашиваются
## непроходимым. Родник ставится в одну клетку. Возвращает число изменённых клеток.
static func paint(world: RefCounted, c: Vector2i, t: int, size: int) -> int:
	if not Terrain.is_valid(t):
		return 0
	var changed := 0
	for n in brush_cells(world, c, 1 if t == Terrain.SPRING else size):
		var i: int = world.index_of(n)
		if world.terrain[i] == t:
			continue
		if (world.has_road(n) or n == world.entry or n == world.exit_point) and not Terrain.can_road(t):
			continue
		if (world.has_house(n) or world.building_at(n) != 0) and not Terrain.can_build(t):
			continue
		world.terrain[i] = t
		changed += 1
	if changed > 0:
		world.changed.emit()
	return changed


## Ставит клеткам высоту level. Клетки под постройками не трогает: постройке
## нужна ровная площадка. Возвращает число изменённых клеток.
static func set_level(world: RefCounted, c: Vector2i, level: int, size: int) -> int:
	if level < 0 or level > World.MAX_LEVEL:
		return 0
	var changed := 0
	for n in brush_cells(world, c, size):
		var i: int = world.index_of(n)
		if world.levels[i] == level or world.building_at(n) != 0:
			continue
		world.levels[i] = level
		changed += 1
	if changed > 0:
		world.changed.emit()
	return changed


## Убирает с клеток дороги, участки и постройки; вход и выход, если они под кистью.
static func erase(world: RefCounted, c: Vector2i, size: int) -> int:
	var changed := 0
	for n in brush_cells(world, c, size):
		while not world.is_free(n):
			world.demolish(n)
			changed += 1
		if n == world.entry:
			world.entry = World.NO_CELL
			changed += 1
		if n == world.exit_point:
			world.exit_point = World.NO_CELL
			changed += 1
	if changed > 0:
		world.changed.emit()
	return changed


## Одно действие редактора. tool: "t_<номер типа клетки>", "h_<уровень>", "entry",
## "exit", "road", "erase", "old_<постройка>".
static func apply(world: RefCounted, tool: String, c: Vector2i, size: int) -> String:
	if not world.in_bounds(c):
		return World.REFUSE_OUT
	if tool.begins_with("t_"):
		paint(world, c, int(tool.trim_prefix("t_")), size)
	elif tool.begins_with("h_"):
		set_level(world, c, int(tool.trim_prefix("h_")), size)
	elif tool == "entry":
		return world.set_entry(c)
	elif tool == "exit":
		return world.set_exit(c)
	elif tool == "road":
		return world.place_road(c)
	elif tool == "erase":
		erase(world, c, size)
	elif tool.begins_with("old_") and tool.trim_prefix("old_") in OLD:
		return world.place_old(tool.trim_prefix("old_"), c)
	return ""


## Пустая карта: ровная равнина.
static func blank(size: int, name: String) -> RefCounted:
	var world := World.new()
	world.setup(size, size)
	world.map_name = name
	return world
