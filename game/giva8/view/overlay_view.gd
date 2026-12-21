extends Node2D
## Слои-подсказки (ТЗ C16) и зона будущей постройки. Рисуется поверх карты.
## Слои: water — вода, bread — хлеб, services — услуги, troubles — беды.
## Зона: когда выбрана постройка с дальностью (колодец, водоём, пекарня, служба),
## видно, до каких дорог и домов она достанет, ещё до постройки. У склада зона
## показывает постройки с товаром и рынки, до которых дойдут носильщики и торговцы.

const Iso = preload("res://giva8/view/iso.gd")
const Balance = preload("res://giva8/data/balance.gd")
const Roads = preload("res://giva8/sim/roads.gd")
const Terrain = preload("res://giva8/sim/terrain.gd")
const World = preload("res://giva8/sim/world.gd")
const Month = preload("res://giva8/sim/month.gd")
const Water = preload("res://sim/water.gd")
const WaterArt = preload("res://giva8/view/water_art.gd")

const LAYERS := ["water", "bread", "services", "troubles"]
const SERVICES := ["trader", "priest", "judge", "scribe", "healer", "guard"]
const SERVICE_COLORS := {
	"trader": Color(0.95, 0.75, 0.20), "priest": Color(0.95, 0.95, 0.95), "judge": Color(0.70, 0.45, 0.90),
	"scribe": Color(0.40, 0.70, 0.95), "healer": Color(0.45, 0.90, 0.50), "guard": Color(0.90, 0.35, 0.30),
	"tax": Color(0.82, 0.52, 0.24),
}
const GOOD := Color(0.35, 0.90, 0.40)
const WARN := Color(1.0, 0.85, 0.25)
const BAD := Color(1.0, 0.30, 0.25)

var world: RefCounted
var layer := ""
var _preview_type := ""
var _preview_cell := Iso.NO_CELL


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(queue_redraw):
		world.changed.disconnect(queue_redraw)
	world = new_world
	world.changed.connect(queue_redraw)
	queue_redraw()


func set_layer(value: String) -> void:
	layer = value
	queue_redraw()


## Показать зону постройки type, если её поставить в клетку c. Пустой type убирает зону.
func set_preview(type: String, c: Vector2i) -> void:
	if reach_of(type) == 0:
		type = ""
	if type == _preview_type and (c == _preview_cell or type == ""):
		return
	_preview_type = type
	_preview_cell = c
	queue_redraw()


## Дальность постройки по дороге; 0 — у постройки нет зоны.
static func reach_of(type: String) -> int:
	if type in ["well", "pool", "cistern"]:
		return Balance.WATER_FAR
	if type == "bakery":
		return Balance.BREAD_REACH
	if type == "warehouse":
		return Balance.GOODS_REACH
	if Balance.BUILDINGS.has(type) and Balance.BUILDINGS[type].has("service"):
		return Balance.SERVICE_REACH
	return 0


func _draw() -> void:
	if world == null:
		return
	match layer:
		"water": _draw_water()
		"bread": _draw_bread()
		"services": _draw_services()
		"troubles": _draw_troubles()
	if _preview_type != "" and _preview_cell != Iso.NO_CELL:
		_draw_preview()


func _draw_water() -> void:
	var from := PackedInt32Array()
	for i in world.terrain.size():
		if world.terrain[i] == Terrain.SPRING:
			from.append_array(Roads.access(world, [world.cell_of(i)]))
	from.append_array(_access_of(["well", "pool", "cistern"], false))
	var dist := Roads.distances(world, from)
	_tint_roads(dist, Balance.WATER_FAR, Color(0.55, 0.80, 1.0, 0.45))
	_tint_roads(dist, Balance.WATER_NEAR, Color(0.15, 0.45, 1.0, 0.60))
	# Дождевая вода: клетки водосбора и желоба каждой цистерны, над ней — кувшин.
	var nets := Water.networks(world)
	for id in nets:
		for c in nets[id]["sources"]:
			draw_colored_polygon(_diamond(c, 0.6), Color(0.55, 0.85, 1.0, 0.35))
		for p in nets[id]["paths"]:
			for c in world.building_cells(p):
				_frame(c, Color(0.25, 0.70, 0.95))
		var b: Dictionary = world.buildings[id]
		var share: float = float(b["stock"]) / Water.capacity(b)
		var icon := WaterArt.texture("icon_jar_full" if share > 0.6 else ("icon_jar_half" if share > 0.1 else "icon_jar_empty"))
		var size: int = Balance.BUILDINGS[b["type"]]["size"]
		var o := Vector2i(b["x"], b["y"])
		var at := Iso.cell_top(o, world.level_at(o)) + Vector2(0, Iso.HALF_H * size - 46)
		if icon != null:
			draw_texture_rect(icon, Rect2(at - Vector2(16, 16), Vector2(32, 32)), false)
		if b["type"] == "cistern" and b["silt"] > 0:
			var silt := WaterArt.texture("icon_silt")
			if silt != null:
				draw_texture_rect(silt, Rect2(at + Vector2(18, -12), Vector2(24, 24)), false)
	for i in world.houses:
		var hs: Dictionary = world.houses[i]
		if hs["people"] > 0:
			_frame(world.cell_of(i), [BAD, WARN, Color(0.25, 0.55, 1.0)][hs["water"]])
		elif world.report.has("arrived") and world.house_has_road(world.cell_of(i)):
			_frame(world.cell_of(i), GOOD if hs["water_ok"] else BAD)


func _draw_bread() -> void:
	var dist := Roads.distances(world, _access_of(["bakery"], false))
	_tint_roads(dist, Balance.BREAD_REACH, Color(1.0, 0.60, 0.15, 0.55))
	for i in world.houses:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0:
			continue
		var color := GOOD
		if hs["hunger"] > 0:
			color = BAD
		elif not hs["bakery"]:
			color = WARN
		_frame(world.cell_of(i), color)


func _draw_services() -> void:
	var types := []
	for type in Balance.BUILDINGS:
		if Balance.BUILDINGS[type].has("service"):
			types.append(type)
	_tint_roads(Roads.distances(world, _access_of(types, true), true), Balance.SERVICE_REACH, Color(0.70, 0.40, 0.95, 0.50))
	for i in world.houses:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0:
			continue
		var c: Vector2i = world.cell_of(i)
		var at := Iso.cell_center(c, world.level_at(c)) + Vector2(-17.5, -44)
		draw_rect(Rect2(at + Vector2(-4, -5), Vector2(43, 10)), Color(0, 0, 0, 0.55))
		for k in SERVICES.size():
			var has: bool = hs["status"].get(SERVICES[k], false)
			draw_circle(at + Vector2(k * 7, 0), 3.0, SERVICE_COLORS[SERVICES[k]] if has else Color(0.25, 0.25, 0.25))


func _draw_troubles() -> void:
	for i in world.houses:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0:
			continue
		if hs["thirst"] > 0 or hs["hunger"] > 0:
			_frame(world.cell_of(i), BAD)
		elif not Month.fading(hs).is_empty():
			_frame(world.cell_of(i), Color(1.0, 0.55, 0.15))
	for id in world.buildings:
		var b: Dictionary = world.buildings[id]
		if Balance.BUILDINGS[b["type"]]["workers"] > 0 and b["workers"] == 0:
			for c in world.building_cells(id):
				_frame(c, WARN)


func _draw_preview() -> void:
	var size: int = Balance.BUILDINGS[_preview_type]["size"]
	var cells := World.footprint(_preview_cell, size)
	for c in cells:
		if not world.in_bounds(c):
			return
	var access := Roads.access(world, cells)
	# Зона службы обрывается на заставах, как и путь её ходока.
	var dist := Roads.distances(world, access, Balance.BUILDINGS[_preview_type].has("service"))
	var reach := reach_of(_preview_type)
	_tint_roads(dist, reach, Color(0.30, 1.0, 0.45, 0.40))
	if _preview_type in ["well", "pool", "cistern"]:
		_tint_roads(dist, Balance.WATER_NEAR, Color(0.30, 1.0, 0.45, 0.45))
	# Склад обслуживает не дома, а постройки с товаром и рынки.
	if _preview_type == "warehouse":
		for id in world.buildings:
			var type: String = world.buildings[id]["type"]
			if not (World.product_of(type) in Balance.STORED) and Balance.BUILDINGS[type].get("service", "") != "trader" and not type in ["caravan_yard", "smithy"]:
				continue
			var d := Roads.nearest(dist, Roads.access(world, world.building_cells(id)))
			if d >= 0 and d <= reach:
				for c in world.building_cells(id):
					_frame(c, GOOD)
		return
	for i in world.houses:
		var d := Roads.nearest(dist, Roads.access(world, [world.cell_of(i)]))
		if d >= 0 and d <= reach:
			_frame(world.cell_of(i), GOOD)


## Клетки дороги у всех построек перечисленных видов; staffed — только с работниками.
func _access_of(types: Array, staffed: bool) -> PackedInt32Array:
	var from := PackedInt32Array()
	for id in world.buildings:
		var b: Dictionary = world.buildings[id]
		if b["type"] in types and (not staffed or b["workers"] > 0):
			from.append_array(Roads.access(world, world.building_cells(id)))
	return from


func _diamond(c: Vector2i, factor: float) -> PackedVector2Array:
	var top := Iso.cell_top(c, world.level_at(c))
	var mid := top + Vector2(0, Iso.HALF_H)
	var pts := PackedVector2Array()
	for p in [top, top + Vector2(Iso.HALF_W, Iso.HALF_H), top + Vector2(0, Iso.HALF_H * 2), top + Vector2(-Iso.HALF_W, Iso.HALF_H)]:
		pts.append(mid + (p - mid) * factor)
	return pts


func _tint_roads(dist: PackedInt32Array, reach: int, color: Color) -> void:
	for i in dist.size():
		if dist[i] >= 0 and dist[i] <= reach:
			draw_colored_polygon(_diamond(world.cell_of(i), 0.9), color)


func _frame(c: Vector2i, color: Color) -> void:
	var pts := _diamond(c, 0.95)
	pts.append(pts[0])
	draw_polyline(pts, color, 3.0)
