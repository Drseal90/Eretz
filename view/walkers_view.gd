extends Node2D
## Люди на улицах: жительницы с кувшинами идут к воде и обратно, а на карте с
## климатом воду от источника разносят водоносы (ТЗ C5),
## носильщики несут зерно и муку. Это только картинка: расчёт воды и товаров
## делает sim/month.gd раз в месяц, а здесь показано, кто куда ходил.

const Iso = preload("res://view/iso.gd")
const Roads = preload("res://sim/roads.gd")

const MAX_WALKERS := 40
const CELLS_PER_SECOND := 2.5
const SPAWN_SECONDS := 0.5
const WATER := 0
const GOODS := 1
const SERVICE := 2
const CARRIER := 3
const Water = preload("res://sim/water.gd")
## Лист водоносов (готовит tools/prepare_water_art.gd): 8 направлений в ряд; верхний
## ряд — женщина с кувшином, нижний — погонщик с ослом и бурдюками.
const CARRIER_ART := "res://assets/walkers/carriers.png"
const CARRIER_FRAME := 96
## Столбец листа по шагу пути: к зрителю вправо, от зрителя влево, к зрителю влево, от зрителя вправо.
const CARRIER_COLUMN := {Vector2i(1, 0): 7, Vector2i(-1, 0): 3, Vector2i(0, 1): 1, Vector2i(0, -1): 5}
const Balance = preload("res://data/balance.gd")
const Overlay = preload("res://view/overlay_view.gd")

var world: RefCounted
## Плавные высоты карты — общие с отрисовкой земли (их даёт main).
var relief: RefCounted
## Множитель скорости игры; 0 — пауза.
var speed := 1.0

## Каждый: path — клетки пути, at — пройдено клеток, kind — WATER или GOODS.
var _walkers := []
var _spawn_left := 0.0
var _carrier_art: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(CARRIER_ART):
		_carrier_art = load(CARRIER_ART)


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
	elif Water.is_on(world):
		# Карта с климатом: водонос идёт от источника по своей округе и обратно.
		var taps := []
		for id in world.buildings:
			if world.buildings[id]["type"] == "source" and world.buildings[id]["workers"] > 0 and world.buildings[id]["stock"] > 0:
				taps.append(id)
		if not taps.is_empty():
			kind = CARRIER
			var from := Roads.access(world, world.building_cells(taps.pick_random()))
			var dist := Roads.distances(world, from, true)
			var ends := []
			for i in world.houses:
				if world.houses[i]["people"] == 0:
					continue
				var door := Roads.access(world, [world.cell_of(i)])
				var d := Roads.nearest(dist, door)
				if d > 0 and d <= Balance.CARRIER_REACH:
					ends.append(door)
			if not ends.is_empty():
				path = Roads.path(world, from, ends.pick_random(), true)
				var back := path.duplicate()
				back.reverse()
				path.append_array(back)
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
		# Каждый четвёртый водонос — погонщик с ослом: он возит воду стадам и мастерским.
		_walkers.append({"path": path, "at": 0.0, "kind": kind, "service": service, "donkey": kind == CARRIER and randi() % 4 == 0})


func _draw() -> void:
	if world == null or relief == null:
		return
	relief.update(world)
	for walker in _walkers:
		var path: Array = walker["path"]
		var k := int(walker["at"])
		if k >= path.size() - 1:
			continue
		var a: Vector2 = relief.center(path[k])
		var b: Vector2 = relief.center(path[k + 1])
		var p: Vector2 = a.lerp(b, walker["at"] - k)
		if walker["kind"] == CARRIER and _carrier_art != null:
			# Картинка водоноса: кадр по направлению шага, лёгкое покачивание на ходу.
			# Направление шага — как его видит зритель при нынешнем повороте карты.
			var seen: Vector2 = relief.spin_dir(Vector2(path[k + 1] - path[k]))
			var column: int = CARRIER_COLUMN.get(Vector2i(roundi(seen.x), roundi(seen.y)), 0)
			var side := 44.0 if walker["donkey"] else 34.0
			var bob := absf(sin(walker["at"] * PI * 2.0)) * 1.2
			draw_texture_rect_region(_carrier_art, Rect2(p.x - side * 0.5, p.y - side * 0.92 - bob, side, side), Rect2(column * CARRIER_FRAME, (1 if walker["donkey"] else 0) * CARRIER_FRAME, CARRIER_FRAME, CARRIER_FRAME))
		elif walker["kind"] == WATER or walker["kind"] == CARRIER:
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
