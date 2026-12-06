extends Node2D
## Рисует карту: рельеф, покров, дороги и жильё. Всё — заглушки из простых фигур,
## настоящие спрайты заменят их позже (ТЗ F2).
## Перерисовывается только когда мир изменился.

const Terrain = preload("res://sim/terrain.gd")
const Iso = preload("res://view/iso.gd")
const Balance = preload("res://data/balance.gd")

const ROAD_COLOR := Color(0.80, 0.72, 0.55)
const CLIFF_LEFT := Color(0.50, 0.44, 0.36)
const CLIFF_RIGHT := Color(0.40, 0.35, 0.29)
const GRID_COLOR := Color(0, 0, 0, 0.16)

var world: RefCounted
## Подписи построек, собранные за одну перерисовку: [точка, текст].
var _labels := []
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
	# Подписи построек — поверх всего, чтобы их не закрывали ближние клетки.
	var font := ThemeDB.fallback_font
	for entry in _labels:
		var size: Vector2 = font.get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var at: Vector2 = entry[0] - Vector2(size.x * 0.5, 0)
		draw_string_outline(font, at, entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.8))
		draw_string(font, at, entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1))
	_labels.clear()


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
		var hs: Dictionary = world.houses[world.index_of(c)]
		if hs["people"] == 0:
			_draw_plot(top, right, bottom, left)
		else:
			_draw_house(center, hs["level"])
		if hs["people"] > 0 and (hs["thirst"] > 0 or hs["hunger"] > 0):
			_draw_alarm(center + Vector2(0, -52), hs["thirst"] > 0, hs["hunger"] > 0)
		return
	var id: int = world.building_at(c)
	if id != 0:
		_draw_building_cell(id, c, diamond)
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


## Дом по уровню: шатёр, хижина, дом с двором, четырёхкомнатный, двухэтажный, дом знати.
## Чем выше уровень, тем крупнее, выше и светлее заглушка.
func _draw_house(center: Vector2, level: int) -> void:
	var top := center + Vector2(0, -Iso.HALF_H)
	var door := Color(0.25, 0.20, 0.16)
	match level:
		1:
			_draw_tent(center)
		2:
			_draw_box(top, 0.62, 18.0, Color(0.80, 0.66, 0.48))
			draw_rect(Rect2(center + Vector2(-9, -8), Vector2(5, 11)), door)
		3:
			# Дом с двором: низкая ограда и дом в глубине.
			_draw_box(top, 0.92, 5.0, Color(0.70, 0.60, 0.46))
			_draw_box(top + Vector2(0, -4), 0.60, 20.0, Color(0.84, 0.72, 0.54))
			draw_rect(Rect2(center + Vector2(-8, -12), Vector2(5, 11)), door)
		4:
			_draw_box(top, 0.86, 24.0, Color(0.88, 0.78, 0.60))
			draw_rect(Rect2(center + Vector2(-13, -10), Vector2(5, 12)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))
		5:
			_draw_box(top, 0.86, 22.0, Color(0.88, 0.78, 0.60))
			_draw_box(top + Vector2(0, -22), 0.74, 18.0, Color(0.92, 0.84, 0.68))
			draw_rect(Rect2(center + Vector2(-13, -10), Vector2(5, 12)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))
		_:
			_draw_box(top, 0.92, 24.0, Color(0.93, 0.89, 0.80))
			_draw_box(top + Vector2(0, -24), 0.78, 20.0, Color(0.96, 0.93, 0.86))
			_draw_box(top + Vector2(0, -44), 0.30, 8.0, Color(0.62, 0.30, 0.50))
			draw_rect(Rect2(center + Vector2(-14, -10), Vector2(6, 13)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))


## Знак беды над домом: синяя капля — нет воды, бурый кружок — нет хлеба.
func _draw_alarm(at: Vector2, thirst: bool, hunger: bool) -> void:
	if thirst:
		draw_circle(at + Vector2(-6 if hunger else 0, 0), 5.0, Color(0.20, 0.45, 0.95))
	if hunger:
		draw_circle(at + Vector2(6 if thirst else 0, 0), 5.0, Color(0.85, 0.35, 0.15))


## Клетка постройки: земля под ней, а на ближней к зрителю клетке — сама постройка.
func _draw_building_cell(id: int, c: Vector2i, diamond: PackedVector2Array) -> void:
	var b: Dictionary = world.buildings[id]
	var type: String = b["type"]
	var size: int = Balance.BUILDINGS[type]["size"]
	var origin := Vector2i(b["x"], b["y"])
	var lv: int = world.level_at(origin)
	var top := Iso.cell_top(origin, lv)
	var mid := top + Vector2(0, Iso.HALF_H * size)
	match type:
		"field":
			var color := Color(0.55, 0.42, 0.28)
			if b["stock"] > 0:
				color = Color(0.86, 0.74, 0.36)
			elif b["sown"] > 0.0:
				color = Color(0.42, 0.66, 0.28) if world.month != Balance.HARVEST_MONTH else Color(0.90, 0.78, 0.30)
			draw_colored_polygon(_inset(diamond, 0.92), color)
			for k in 3:
				var a := diamond[3].lerp(diamond[0], (k + 0.5) / 3.0)
				draw_line(a, a + (diamond[2] - diamond[3]), color.darkened(0.18), 1.0)
		"pool":
			draw_colored_polygon(diamond, Color(0.62, 0.60, 0.56))
		"garden":
			draw_colored_polygon(_inset(diamond, 0.92), Color(0.40, 0.62, 0.30))
		_:
			draw_colored_polygon(diamond, Color(0.66, 0.60, 0.48))
	if c != origin + Vector2i(size - 1, size - 1):
		return
	match type:
		"well":
			draw_circle(mid, 10.0, Color(0.50, 0.48, 0.44))
			draw_circle(mid, 6.5, Color(0.16, 0.30, 0.46))
			draw_line(mid + Vector2(-11, 0), mid + Vector2(-11, -18), Color(0.36, 0.26, 0.18), 2.0)
			draw_line(mid + Vector2(11, 0), mid + Vector2(11, -18), Color(0.36, 0.26, 0.18), 2.0)
			draw_line(mid + Vector2(-11, -18), mid + Vector2(11, -18), Color(0.36, 0.26, 0.18), 2.0)
		"pool":
			var full: float = float(b["stock"]) / Balance.POOL_CAPACITY
			var basin := _inset(_footprint_diamond(top, size), 0.82)
			draw_colored_polygon(basin, Color(0.34, 0.30, 0.26))
			if full > 0.0:
				draw_colored_polygon(_inset(basin, 0.25 + 0.75 * full), Color(0.30, 0.56, 0.78))
		"granary":
			_draw_box(top, size * 0.80, 30.0, Color(0.78, 0.70, 0.52))
			draw_circle(mid + Vector2(0, 14), 9.0, Color(0.88, 0.78, 0.44))
		"quern":
			_draw_box(top, 0.70, 14.0, Color(0.60, 0.58, 0.55))
			draw_circle(mid + Vector2(0, -14), 5.0, Color(0.40, 0.38, 0.36))
		"bakery":
			_draw_box(top, 0.70, 20.0, Color(0.74, 0.46, 0.32))
			draw_circle(mid + Vector2(6, -30), 4.0, Color(0.9, 0.9, 0.9, 0.7))
			draw_circle(mid + Vector2(10, -38), 3.0, Color(0.9, 0.9, 0.9, 0.5))
		"market":
			# Площадь с тремя навесами.
			_draw_box(top, size * 0.92, 3.0, Color(0.72, 0.66, 0.54))
			for offset in [Vector2(-20, 0), Vector2(20, 0), Vector2(0, 14)]:
				_draw_box(top + offset + Vector2(0, Iso.HALF_H * 0.5), 0.5, 14.0, Color(0.95, 0.75, 0.20))
		"altar":
			_draw_box(top, 0.60, 14.0, Color(0.86, 0.84, 0.78))
			for dx in [-11.0, 11.0]:
				draw_colored_polygon(PackedVector2Array([mid + Vector2(dx - 3, -14), mid + Vector2(dx, -22), mid + Vector2(dx + 3, -14)]), Color(0.95, 0.94, 0.90))
		"court":
			# Ворота: две башни и проём между ними.
			_draw_box(top, size * 0.92, 4.0, Color(0.66, 0.60, 0.50))
			_draw_box(top + Vector2(-24, Iso.HALF_H * 0.75), 0.6, 34.0, Color(0.70, 0.52, 0.72))
			_draw_box(top + Vector2(24, Iso.HALF_H * 0.75), 0.6, 34.0, Color(0.70, 0.52, 0.72))
		"scribe_house":
			_draw_box(top, 0.66, 20.0, Color(0.52, 0.70, 0.88))
		"healer_house":
			_draw_box(top, 0.66, 20.0, Color(0.56, 0.84, 0.60))
		"guard_post":
			_draw_box(top, 0.46, 40.0, Color(0.74, 0.40, 0.36))
		"garden":
			_draw_tree(mid + Vector2(-10, 4), 0.8)
			_draw_tree(mid + Vector2(9, 0), 0.9)
			draw_circle(mid + Vector2(0, 8), 2.5, Color(0.90, 0.40, 0.50))
	if type == "garden":
		return
	if type != "field" and type != "pool":
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0 and b["workers"] == 0:
			draw_circle(mid + Vector2(0, -44), 5.0, Color(0.95, 0.80, 0.20))
	_labels.append([mid + Vector2(0, Iso.HALF_H * size + 4), tr("TOOL_" + type.to_upper())])


## Ромб квадрата size×size клеток, top — его дальний угол.
func _footprint_diamond(top: Vector2, size: float) -> PackedVector2Array:
	return PackedVector2Array([
		top, top + Vector2(Iso.HALF_W, Iso.HALF_H) * size,
		top + Vector2(0, Iso.HALF_H * 2) * size, top + Vector2(-Iso.HALF_W, Iso.HALF_H) * size,
	])


func _inset(pts: PackedVector2Array, factor: float) -> PackedVector2Array:
	var mid := (pts[0] + pts[2]) * 0.5
	var result := PackedVector2Array()
	for p in pts:
		result.append(mid + (p - mid) * factor)
	return result


## Простой объём-заглушка: коробка на ромбе со стороной size клеток (может быть дробной),
## выровненная по центру квадрата, дальний угол которого — top.
func _draw_box(top: Vector2, size: float, box_height: float, color: Color) -> void:
	var cells := ceilf(size)
	var base := _inset(_footprint_diamond(top, cells), size / cells)
	var up := Vector2(0, -box_height)
	draw_colored_polygon(PackedVector2Array([base[3], base[2], base[2] + up, base[3] + up]), color.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], base[1] + up, base[2] + up]), color.darkened(0.32))
	draw_colored_polygon(PackedVector2Array([base[0] + up, base[1] + up, base[2] + up, base[3] + up]), color)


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
