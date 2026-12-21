extends Node2D
## Живая вода поверх карты («Год цистерн»): в дождливые месяцы по желобам бежит вода
## вниз к цистерне, в отстойнике и в устье цистерны расходятся круги, на воде водоёма
## играют блики, временами идёт дождь. Это только картинка: сколько воды собрано,
## считает sim/month.gd раз в месяц.

const Iso = preload("res://giva8/view/iso.gd")
const Balance = preload("res://giva8/data/balance.gd")
const Calendar = preload("res://giva8/sim/calendar.gd")
const Water = preload("res://sim/water.gd")
const MapView = preload("res://giva8/view/map_view.gd")

## Сколько клеток в секунду проходит вода по желобу.
const FLOW_SPEED := 0.9
const FLOW_LIGHT := Color(0.80, 0.95, 0.97, 0.85)
const RAIN_DROPS := 160
## Что ниже воды в желобе и не закрывает её, если стоит ближе к зрителю.
const FLAT := ["channel", "settling", "catchment", "field", "lentil_field", "pasture", "garden", "clay_pit"]

var world: RefCounted
var _time := 0.0
## Клетки желобов с водой: [клетка, ромб, откуда течёт (стороны), куда течёт (сторона)].
var _flows := []
## Круги на воде: [точка, фаза].
var _ripples := []
## Водоёмы: [ромб чаши, доля воды].
var _pools := []
var _rainy := false


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(_rebuild):
		world.changed.disconnect(_rebuild)
	world = new_world
	world.changed.connect(_rebuild)
	_rebuild()


func _process(delta: float) -> void:
	_time += delta
	if _rainy or not _pools.is_empty():
		queue_redraw()


## Раскладка воды пересчитывается, только когда меняется город или месяц.
func _rebuild() -> void:
	_flows.clear()
	_ripples.clear()
	_pools.clear()
	_rainy = Calendar.is_rainy(world.month)
	var nets := Water.networks(world)
	for id in nets:
		var b: Dictionary = world.buildings[id]
		var origin := Vector2i(b["x"], b["y"])
		var size: int = Balance.BUILDINGS[b["type"]]["size"]
		if b["type"] == "pool" and b["stock"] > 0:
			var top := Iso.cell_top(origin, world.level_at(origin))
			var basin := PackedVector2Array([
				top, top + Vector2(Iso.HALF_W, Iso.HALF_H) * size,
				top + Vector2(0, Iso.HALF_H * 2) * size, top + Vector2(-Iso.HALF_W, Iso.HALF_H) * size,
			])
			_pools.append([basin, float(b["stock"]) / Balance.POOL_CAPACITY])
		if not _rainy or nets[id]["gain"] == 0:
			continue
		if b["type"] == "cistern":
			# Устье цистерны на картинке — чуть левее середины площадки.
			var mid := Iso.cell_top(origin, world.level_at(origin)) + Vector2(-6, Iso.HALF_H * size - 4)
			_ripples.append([mid, 0.0])
		var down: Dictionary = nets[id]["down"]
		for c: Vector2i in down:
			var other: int = world.building_at(c)
			if other == 0:
				continue
			var top := Iso.cell_top(c, world.level_at(c))
			var diamond := PackedVector2Array([top, top + Vector2(Iso.HALF_W, Iso.HALF_H), top + Vector2(0, Iso.HALF_H * 2), top + Vector2(-Iso.HALF_W, Iso.HALF_H)])
			if world.buildings[other]["type"] == "settling":
				_ripples.append([(diamond[0] + diamond[2]) * 0.5, float((c.x * 7 + c.y * 3) % 10) / 10.0])
				continue
			if _hidden(c):
				continue
			var incoming := []
			for n: Vector2i in down:
				if down[n] == c:
					incoming.append(n - c)
			_flows.append([c, diamond, incoming, down[c] - c])
	queue_redraw()


## Закрыта ли клетка домом или постройкой, стоящей ближе к зрителю.
func _hidden(c: Vector2i) -> bool:
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var n: Vector2i = c + d
		if not world.in_bounds(n):
			continue
		if world.has_house(n) and world.houses[world.index_of(n)]["people"] > 0:
			return true
		var id: int = world.building_at(n)
		if id != 0 and not world.buildings[id]["type"] in FLAT:
			return true
	return false


func _draw() -> void:
	if world == null:
		return
	for flow in _flows:
		_draw_flow(flow)
	for ripple in _ripples:
		_draw_ripple(ripple[0], ripple[1])
	for pool in _pools:
		_draw_glints(pool[0], pool[1])
	if _rainy:
		_draw_rain()


## Светлые струйки бегут по канавке: с верхних сторон к середине клетки и дальше вниз.
func _draw_flow(flow: Array) -> void:
	var diamond: PackedVector2Array = flow[1]
	var c: Vector2i = flow[0]
	var offset := float((c.x * 13 + c.y * 7) % 10) / 10.0
	var legs := []
	for d: Vector2i in flow[2]:
		legs.append([Vector2(0.5, 0.5) + Vector2(d) * 0.5, Vector2(0.5, 0.5)])
	var out: Vector2i = flow[3]
	legs.append([Vector2(0.5, 0.5), Vector2(0.5, 0.5) + Vector2(out) * 0.5])
	for leg in legs:
		var a: Vector2 = leg[0]
		var b: Vector2 = leg[1]
		for k in 2:
			var t := fposmod(_time * FLOW_SPEED * 2.0 + offset + k * 0.5, 1.0)
			var p0 := a.lerp(b, t)
			var p1 := a.lerp(b, minf(1.0, t + 0.22))
			var side := Vector2(b - a).orthogonal().normalized() * (0.03 if k == 0 else -0.03)
			draw_line(MapView.cell_point(diamond, p0 + side), MapView.cell_point(diamond, p1 + side), FLOW_LIGHT, 1.3)


## Круги расходятся от точки и тают; в изометрии круг на воде виден сплюснутым.
func _draw_ripple(at: Vector2, phase: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	for k in 2:
		var t := fposmod(_time * 0.7 + phase + k * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 2.0 + t * 7.0, 0.0, TAU, 20, Color(0.85, 0.96, 1.0, 0.7 * (1.0 - t)), 1.2)
	draw_set_transform(Vector2.ZERO)


## Блики на воде водоёма: несколько точек загораются и гаснут по очереди.
func _draw_glints(basin: PackedVector2Array, full: float) -> void:
	var mid := (basin[0] + basin[2]) * 0.5
	var spread := 0.18 + 0.22 * clampf(full, 0.0, 1.0)
	for k in 7:
		var u := fposmod(k * 0.37 + 0.11, 1.0) - 0.5
		var v := fposmod(k * 0.61 + 0.29, 1.0) - 0.5
		var p := mid + (basin[1] - basin[3]) * u * spread + (basin[2] - basin[0]) * v * spread + Vector2(0, -6)
		var glow := maxf(0.0, sin(_time * 1.7 + k * 1.3))
		if glow > 0.05:
			var color := Color(1.0, 1.0, 1.0, 0.75 * glow)
			draw_line(p - Vector2(2.5 * glow, 0), p + Vector2(2.5 * glow, 0), color, 1.2)


## Дождь: косые светлые штрихи по всему экрану. Идёт не всё время, а полосами.
func _draw_rain() -> void:
	var strength := clampf(sin(_time * 0.21) * 1.5 + 0.6, 0.0, 1.0)
	if strength <= 0.0:
		return
	var view := get_viewport_rect()
	var to_world := get_canvas_transform().affine_inverse()
	var fall := Vector2(-90, 420)
	var count := int(RAIN_DROPS * strength)
	for k in count:
		var x := fposmod(k * 97.31, 1.0) * (view.size.x + 120)
		var y := fposmod(k * 0.6180339 + _time * 0.9 * (0.8 + fposmod(k * 0.37, 0.4)), 1.0) * (view.size.y + 60) - 30
		var a := Vector2(x + fall.x * (y / view.size.y) * 0.2, y)
		var b := a + fall.normalized() * 11.0
		draw_line(to_world * a, to_world * b, Color(0.82, 0.88, 0.95, 0.32), 1.0)
