extends Node2D
## Люди на улицах: жительницы с кувшинами идут к воде и обратно (ТЗ C5),
## носильщики несут зерно и муку. Это только картинка: расчёт воды и товаров
## делает sim/month.gd раз в месяц, а здесь показано, кто куда ходил.

const Iso = preload("res://giva8/view/iso.gd")
const Roads = preload("res://giva8/sim/roads.gd")

const MAX_WALKERS := 40
const CELLS_PER_SECOND := 2.5
const SPAWN_SECONDS := 0.5
const WATER := 0
const GOODS := 1
const SERVICE := 2
const Balance = preload("res://giva8/data/balance.gd")
const Overlay = preload("res://giva8/view/overlay_view.gd")
const WaterArt = preload("res://giva8/view/water_art.gd")
## Высота кадра жительницы с кувшином на экране, в точках.
const WOMAN_HEIGHT := 30.0
## Сколько шагов делает жительница на одну клетку пути.
const STEPS_PER_CELL := 2.0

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


## Выпускает на улицу одного человека: за водой, с товаром или ходока службы.
func spawn() -> void:
	var path: Array[Vector2i] = []
	var kind := WATER
	var service := ""
	var staffed := []
	for id in world.buildings:
		if Balance.BUILDINGS[world.buildings[id]["type"]].has("service") and world.buildings[id]["workers"] > 0:
			staffed.append(id)
	if not staffed.is_empty() and randf() < 0.4:
		# Ходок идёт от своей постройки до дальнего края своей зоны и обратно.
		kind = SERVICE
		var id: int = staffed.pick_random()
		service = Balance.BUILDINGS[world.buildings[id]["type"]]["service"]
		var from := Roads.access(world, world.building_cells(id))
		var dist := Roads.distances(world, from, true)
		var far := []
		var farthest := 0
		for i in dist.size():
			if dist[i] <= Balance.SERVICE_REACH:
				farthest = maxi(farthest, dist[i])
		for i in dist.size():
			if dist[i] <= Balance.SERVICE_REACH and dist[i] >= farthest * 0.6 and dist[i] > 0:
				far.append(i)
		if not far.is_empty():
			path = Roads.path(world, from, PackedInt32Array([far.pick_random()]), true)
			var back := path.duplicate()
			back.reverse()
			path.append_array(back)
	elif not world.transfers.is_empty() and randf() < 0.35:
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
		_walkers.append({"path": path, "at": 0.0, "kind": kind, "service": service})


func _draw() -> void:
	for walker in _walkers:
		var path: Array = walker["path"]
		var k := int(walker["at"])
		if k >= path.size() - 1:
			continue
		var a := Iso.cell_center(path[k], world.level_at(path[k]))
		var b := Iso.cell_center(path[k + 1], world.level_at(path[k + 1]))
		var p := a.lerp(b, walker["at"] - k)
		if walker["kind"] == WATER and _draw_woman(p, b - a, walker["at"]):
			pass
		elif walker["kind"] == WATER:
			draw_line(p, p + Vector2(0, -9), Color(0.72, 0.30, 0.26), 4.0)
			draw_circle(p + Vector2(0, -11), 2.6, Color(0.78, 0.60, 0.46))
			# Кувшин на голове: полный на обратном пути.
			var full: bool = walker["at"] > (path.size() - 1) * 0.5
			draw_circle(p + Vector2(0, -15.5), 2.8, Color(0.30, 0.55, 0.85) if full else Color(0.70, 0.45, 0.30))
		elif walker["kind"] == SERVICE:
			# Ходок службы: цвет одежды — как у его услуги на слое «услуги».
			var color: Color = Overlay.SERVICE_COLORS[walker["service"]]
			draw_line(p, p + Vector2(0, -11), color, 5.0)
			draw_circle(p + Vector2(0, -13.5), 3.0, Color(0.78, 0.60, 0.46))
			draw_line(p + Vector2(5, 0), p + Vector2(5, -15), Color(0.30, 0.22, 0.14), 1.5)
		else:
			draw_line(p, p + Vector2(0, -9), Color(0.45, 0.36, 0.24), 4.0)
			draw_circle(p + Vector2(0, -11), 2.6, Color(0.78, 0.60, 0.46))
			draw_rect(Rect2(p + Vector2(-4, -11), Vector2(4, 6)), Color(0.90, 0.80, 0.45))


## Жительница с кувшином из листа assets/water/walker_water_woman.png: 8 кадров по
## направлениям (вниз, вниз-влево, влево, вверх-влево, вверх, вверх-вправо, вправо,
## вниз-вправо). Возвращает false, если картинки нет.
func _draw_woman(p: Vector2, move: Vector2, walked: float) -> bool:
	var tex := WaterArt.texture("walker_water_woman")
	if tex == null:
		return false
	# Угол от направления «вниз» по часовой стрелке экрана -> номер кадра.
	var angle := fposmod(atan2(-move.x, move.y), TAU)
	var frame := int(round(angle / (TAU / 8.0))) % 8
	var fw := tex.get_width() / 8.0
	var fh := float(tex.get_height())
	var size := Vector2(fw, fh) * (WOMAN_HEIGHT / fh)
	# Шаг: на каждую клетку пути два шага — фигура чуть приподнимается и
	# покачивается с ноги на ногу, тень под ногами остаётся на месте.
	var step := walked * TAU * STEPS_PER_CELL
	var lift := absf(sin(step)) * 1.6
	var sway := sin(step) * 0.05
	draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, size.x * 0.18, Color(0, 0, 0, 0.25))
	draw_set_transform(p + Vector2(0, -lift), sway, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(Vector2(-size.x * 0.5, -(size.y - 2.0)), size), Rect2(frame * fw, 0, fw, fh))
	draw_set_transform(Vector2.ZERO)
	return true
