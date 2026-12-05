extends Node2D
## Рисует карту: рельеф, покров, дороги и жильё. Всё — заглушки из простых фигур,
## настоящие спрайты заменят их позже (ТЗ F2).
## Перерисовывается только когда мир изменился.

const Terrain = preload("res://sim/terrain.gd")
const Iso = preload("res://view/iso.gd")

const ROAD_COLOR := Color(0.80, 0.72, 0.55)
const CLIFF_LEFT := Color(0.50, 0.44, 0.36)
const CLIFF_RIGHT := Color(0.40, 0.35, 0.29)
const GRID_COLOR := Color(0, 0, 0, 0.16)

var world: RefCounted
var show_grid := false:
	set(value):
		show_grid = value
		queue_redraw()


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(queue_redraw):
		world.changed.disconnect(queue_redraw)
	world = new_world
	world.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var w: int = world.width
	var h: int = world.height
	# От дальних клеток к ближним, чтобы ближние перекрывали дальние.
	for s in range(w + h - 1):
		for x in range(maxi(0, s - (h - 1)), mini(w - 1, s) + 1):
			_draw_cell(Vector2i(x, s - x))


func _draw_cell(c: Vector2i) -> void:
	var lv: int = world.level_at(c)
	var t: int = world.terrain_at(c)
	var top := Iso.cell_top(c, lv)
	var right := top + Vector2(Iso.HALF_W, Iso.HALF_H)
	var bottom := top + Vector2(0, Iso.HALF_H * 2)
	var left := top + Vector2(-Iso.HALF_W, Iso.HALF_H)
	var road: bool = world.has_road(c)

	# Обрывы к двум ближним соседям.
	_draw_cliff(c, lv, road, Vector2i(0, 1), left, bottom, CLIFF_LEFT)
	_draw_cliff(c, lv, road, Vector2i(1, 0), bottom, right, CLIFF_RIGHT)

	# Верх клетки: цвет покрова, чуть светлее на высоте, с лёгкой пестротой.
	var noise := _cell_noise(c)
	var color := ROAD_COLOR if road else Terrain.color(t)
	color = color.lightened(lv * 0.05).darkened(noise * 0.06)
	var diamond := PackedVector2Array([top, right, bottom, left])
	draw_colored_polygon(diamond, color)
	if show_grid:
		draw_polyline(PackedVector2Array([top, right, bottom, left, top]), GRID_COLOR, 1.0)

	var center := top + Vector2(0, Iso.HALF_H)
	if road:
		return
	if world.has_house(c):
		if world.house_has_road(c):
			_draw_tent(center)
		else:
			_draw_plot(top, right, bottom, left)
		return
	match t:
		Terrain.FOREST:
			_draw_tree(center + Vector2(-9, 2), 1.0)
			_draw_tree(center + Vector2(9, -2), 0.85)
		Terrain.SCRUB:
			draw_circle(center + Vector2(-8, 1), 4.0, Color(0.42, 0.50, 0.28))
			draw_circle(center + Vector2(7, -2), 3.0, Color(0.46, 0.53, 0.30))
		Terrain.ROCK:
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-10, 3), center + Vector2(-4, -7), center + Vector2(5, -4), center + Vector2(8, 4), center + Vector2(-2, 7)
			]), Color(0.52, 0.50, 0.47))
		Terrain.WADI:
			draw_circle(center + Vector2(-7, 2), 2.0, Color(0.62, 0.59, 0.50))
			draw_circle(center + Vector2(6, -3), 1.6, Color(0.66, 0.62, 0.53))
		Terrain.SPRING:
			draw_circle(center, 9.0, Color(0.45, 0.43, 0.38))
			draw_circle(center, 6.5, Color(0.32, 0.58, 0.78))


func _draw_cliff(c: Vector2i, lv: int, road: bool, dir: Vector2i, a: Vector2, b: Vector2, base_color: Color) -> void:
	var n := c + dir
	var n_level := -1
	if world.in_bounds(n):
		n_level = world.level_at(n)
	if n_level >= lv:
		return
	var drop := Vector2(0, (lv - n_level) * Iso.LEVEL_H)
	var color := base_color
	# Дорога, идущая с уровня на уровень, показана как ступени.
	if road and lv - n_level == 1 and world.has_road(n):
		color = ROAD_COLOR.darkened(0.25)
	draw_colored_polygon(PackedVector2Array([a, b, b + drop, a + drop]), color)


func _draw_tree(base: Vector2, scale_factor: float) -> void:
	draw_rect(Rect2(base + Vector2(-1.5, -4) * scale_factor, Vector2(3, 6) * scale_factor), Color(0.36, 0.26, 0.18))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-8, -3) * scale_factor, base + Vector2(0, -24) * scale_factor, base + Vector2(8, -3) * scale_factor
	]), Color(0.22, 0.38, 0.20))


## Шатёр — жильё первого уровня.
func _draw_tent(center: Vector2) -> void:
	var apex := center + Vector2(0, -24)
	var l := center + Vector2(-17, 3)
	var r := center + Vector2(17, 3)
	var f := center + Vector2(0, 11)
	draw_colored_polygon(PackedVector2Array([l, apex, f]), Color(0.86, 0.78, 0.62))
	draw_colored_polygon(PackedVector2Array([f, apex, r]), Color(0.68, 0.60, 0.46))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-9, 6), center + Vector2(-5, -6), center + Vector2(-2, 9)
	]), Color(0.25, 0.20, 0.16))


## Размеченный участок, на котором пока никто не поселился.
func _draw_plot(top: Vector2, right: Vector2, bottom: Vector2, left: Vector2) -> void:
	var mid := (top + bottom) * 0.5
	var pts := PackedVector2Array()
	for p in [top, right, bottom, left, top]:
		pts.append(mid + (p - mid) * 0.78)
	draw_polyline(pts, Color(0.95, 0.93, 0.85, 0.9), 1.5)
	for i in 4:
		draw_line(pts[i], pts[i] + Vector2(0, -7), Color(0.40, 0.30, 0.20), 2.0)


func _cell_noise(c: Vector2i) -> float:
	return float(((c.x * 73856093) ^ (c.y * 19349663)) & 0xff) / 255.0
