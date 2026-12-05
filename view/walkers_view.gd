extends Node2D
## Люди на улицах: жительницы с кувшинами идут к воде и обратно (ТЗ C5),
## носильщики несут зерно и муку. Это только картинка: расчёт воды и товаров
## делает sim/month.gd раз в месяц, а здесь показано, кто куда ходил.

const Iso = preload("res://view/iso.gd")
const Roads = preload("res://sim/roads.gd")

const MAX_WALKERS := 40
const CELLS_PER_SECOND := 2.5
const SPAWN_SECONDS := 0.5
const WATER := 0
const GOODS := 1

var world: RefCounted
## Множитель скорости игры; 0 — пауза.
var speed := 1.0

## Каждый: path — клетки пути, at — пройдено клеток, kind — WATER или GOODS.
var _walkers := []
var _spawn_left := 0.0


func set_world(new_world: RefCounted) -> void:
	world = new_world
	_walkers.clear()
	queue_redraw()


func walker_count() -> int:
	return _walkers.size()


func _process(delta: float) -> void:
	if world == null or speed <= 0.0:
		return
	var step := delta * speed
	for walker in _walkers:
		walker["at"] += step * CELLS_PER_SECOND
	_walkers = _walkers.filter(func(walker): return walker["at"] < walker["path"].size() - 1)
	_spawn_left -= step
	if _spawn_left <= 0.0:
		_spawn_left = SPAWN_SECONDS
		if _walkers.size() < MAX_WALKERS:
			spawn()
	queue_redraw()


## Выпускает на улицу одного человека: чаще за водой, иногда с товаром.
func spawn() -> void:
	var path: Array[Vector2i] = []
	var kind := WATER
	if not world.transfers.is_empty() and randf() < 0.35:
		kind = GOODS
		var pair: Array = world.transfers.pick_random()
		if world.buildings.has(pair[0]) and world.buildings.has(pair[1]):
			path = Roads.path(world, Roads.access(world, world.building_cells(pair[0])), Roads.access(world, world.building_cells(pair[1])))
	else:
		var with_water := []
		for i in world.houses:
			if world.houses[i]["people"] > 0 and not world.houses[i]["sources"].is_empty():
				with_water.append(i)
		if not with_water.is_empty():
			var i: int = with_water.pick_random()
			path = Roads.path(world, Roads.access(world, [world.cell_of(i)]), world.houses[i]["sources"])
			# К воде и обратно домой.
			var back := path.duplicate()
			back.reverse()
			path.append_array(back)
	if path.size() >= 2:
		_walkers.append({"path": path, "at": 0.0, "kind": kind})


func _draw() -> void:
	for walker in _walkers:
		var path: Array = walker["path"]
		var k := int(walker["at"])
		if k >= path.size() - 1:
			continue
		var a := Iso.cell_center(path[k], world.level_at(path[k]))
		var b := Iso.cell_center(path[k + 1], world.level_at(path[k + 1]))
		var p := a.lerp(b, walker["at"] - k)
		if walker["kind"] == WATER:
			draw_line(p, p + Vector2(0, -9), Color(0.72, 0.30, 0.26), 4.0)
			draw_circle(p + Vector2(0, -11), 2.6, Color(0.78, 0.60, 0.46))
			# Кувшин на голове: полный на обратном пути.
			var full: bool = walker["at"] > (path.size() - 1) * 0.5
			draw_circle(p + Vector2(0, -15.5), 2.8, Color(0.30, 0.55, 0.85) if full else Color(0.70, 0.45, 0.30))
		else:
			draw_line(p, p + Vector2(0, -9), Color(0.45, 0.36, 0.24), 4.0)
			draw_circle(p + Vector2(0, -11), 2.6, Color(0.78, 0.60, 0.46))
			draw_rect(Rect2(p + Vector2(-4, -11), Vector2(4, 6)), Color(0.90, 0.80, 0.45))
