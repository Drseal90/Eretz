extends Node2D
## Рисует карту: рельеф, покров, дороги и жильё. Всё — заглушки из простых фигур,
## настоящие спрайты заменят их позже (ТЗ F2).
## Перерисовывается только когда мир изменился.

const Terrain = preload("res://giva8/sim/terrain.gd")
const Iso = preload("res://giva8/view/iso.gd")
const Balance = preload("res://giva8/data/balance.gd")
const TerrainArt = preload("res://giva8/view/terrain_art.gd")
const HouseInfo = preload("res://giva8/sim/house_info.gd")
const HouseArt = preload("res://giva8/view/house_art.gd")
const WaterArt = preload("res://giva8/view/water_art.gd")
const Water = preload("res://sim/water.gd")
const Calendar = preload("res://giva8/sim/calendar.gd")

const ROAD_COLOR := Color(0.80, 0.72, 0.55)
const CLIFF_LEFT := Color(0.50, 0.44, 0.36)
const CLIFF_RIGHT := Color(0.40, 0.35, 0.29)
const GRID_COLOR := Color(0, 0, 0, 0.16)
const SELECTED_COLOR := Color(1.0, 0.85, 0.35)
## Ширина картинки дома на карте на одну клетку участка, в точках (клетка — 64).
const HOUSE_ART_WIDTH := 68.0
## Дом под указателем чуть светлее.
const HOVER_TINT := Color(1.15, 1.12, 1.05)
## Раскладка дождевой воды на этот кадр: приёмник -> сеть (sim/water.gd) и желоб -> приёмник.
var _nets := {}
var _paths_to := {}

var world: RefCounted
## Подписи построек, собранные за одну перерисовку: [точка, текст].
var _labels := []
## Дом под указателем и дом, открытый в окне: оба рисуются открытыми.
var _hover_house := Iso.NO_CELL
var _selected_house := Iso.NO_CELL
## Выставка домов: клетка -> [вид дома, дальний угол участка]. Только для просмотра.
var showcase := {}
var show_grid := false:
	set(value):
		show_grid = value
		queue_redraw()


func _ready() -> void:
	# Картинки земли повторяются по карте без швов.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Поставить дома выставки: вид дома -> дальний угол участка.
func set_showcase(houses: Dictionary) -> void:
	showcase.clear()
	for kind in houses:
		var origin: Vector2i = houses[kind]
		var size: int = HouseInfo.CATALOG[kind]["size"]
		for dy in size:
			for dx in size:
				showcase[origin + Vector2i(dx, dy)] = [kind, origin]
	queue_redraw()


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(queue_redraw):
		world.changed.disconnect(queue_redraw)
	world = new_world
	world.changed.connect(queue_redraw)
	queue_redraw()


## Какие дома показать открытыми. Перерисовка — только если что-то изменилось.
func set_open_houses(hover: Vector2i, selected: Vector2i) -> void:
	if hover == _hover_house and selected == _selected_house:
		return
	_hover_house = hover
	_selected_house = selected
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var w: int = world.width
	var h: int = world.height
	# Дождевая вода: какие желоба куда ведут (одна раскладка на кадр).
	_nets = Water.networks(world)
	_paths_to = {}
	for r in _nets:
		for p in _nets[r]["paths"]:
			_paths_to[p] = r
	# От дальних клеток к ближним, чтобы ближние перекрывали дальние.
	for s in range(w + h - 1):
		for x in range(maxi(0, s - (h - 1)), mini(w - 1, s) + 1):
			_draw_cell(Vector2i(x, s - x))
	# Вход и выход переселенцев: флажки с подписью.
	for pair in [[world.entry, "MARK_ENTRY", Color(0.35, 0.90, 0.40)], [world.exit_point, "MARK_EXIT", Color(0.95, 0.45, 0.30)]]:
		var gate: Vector2i = pair[0]
		if not world.in_bounds(gate):
			continue
		var foot := Iso.cell_center(gate, world.level_at(gate))
		draw_line(foot, foot + Vector2(0, -40), Color(0.15, 0.12, 0.10), 3.0)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -40), foot + Vector2(22, -33), foot + Vector2(0, -26)]), pair[2])
		_labels.append([foot + Vector2(0, -46), tr(pair[1])])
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

	# Верх клетки: картинка земли из Blender, а если её нет — цвет покрова.
	# Чем выше клетка, тем чуть светлее.
	var noise := _cell_noise(c)
	var diamond := PackedVector2Array([top, right, bottom, left])
	var tex: Texture2D = TerrainArt.ground(t)
	if tex != null:
		var k := 1.0 / TerrainArt.TILE_CELLS
		var uv := PackedVector2Array([
			Vector2(c.x, c.y) * k, Vector2(c.x + 1, c.y) * k, Vector2(c.x + 1, c.y + 1) * k, Vector2(c.x, c.y + 1) * k
		])
		var tint := Color(1, 1, 1).lightened(lv * 0.03)
		draw_colored_polygon(diamond, tint, uv, tex)
		_blend_edges(c, t, lv, diamond, uv, tint)
		if road:
			_draw_road_path(c, lv, diamond, uv, tint)
		_draw_road_bends(c, lv, tint)
	else:
		var color := ROAD_COLOR if road else Terrain.color(t)
		color = color.lightened(lv * 0.05).darkened(noise * 0.06)
		draw_colored_polygon(diamond, color)
	if show_grid:
		draw_polyline(PackedVector2Array([top, right, bottom, left, top]), GRID_COLOR, 1.0)

	var center := top + Vector2(0, Iso.HALF_H)
	if road:
		if world.has_roadblock(c):
			_draw_roadblock(center)
		return
	if world.has_house(c):
		var hs: Dictionary = world.houses[world.index_of(c)]
		if hs["people"] == 0:
			_draw_plot(top, right, bottom, left)
		else:
			if c == _selected_house:
				draw_polyline(PackedVector2Array([top, right, bottom, left, top]), SELECTED_COLOR, 2.0)
			_draw_house(HouseInfo.kind(hs["level"]), center, bottom, 1, c == _hover_house or c == _selected_house)
		if hs["people"] > 0 and (hs["thirst"] > 0 or hs["hunger"] > 0):
			_draw_alarm(center + Vector2(0, -52), hs["thirst"] > 0, hs["hunger"] > 0)
		return
	if showcase.has(c):
		_draw_showcase_cell(c, diamond)
		return
	var id: int = world.building_at(c)
	if id != 0:
		_draw_building_cell(id, c, diamond)
		return
	if _draw_props(c, t, center):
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


## Мягкий переход к соседней земле другого вида: у общей стороны клетки
## проступает картинка соседа и тает к середине клетки.
const BLEND_SIDES := [[Vector2i(0, -1), 0, 1], [Vector2i(1, 0), 1, 2], [Vector2i(0, 1), 2, 3], [Vector2i(-1, 0), 3, 0]]


func _blend_edges(c: Vector2i, t: int, lv: int, diamond: PackedVector2Array, uv: PackedVector2Array, tint: Color) -> void:
	var mid := (diamond[0] + diamond[2]) * 0.5
	var uv_mid := (uv[0] + uv[2]) * 0.5
	for side in BLEND_SIDES:
		var n: Vector2i = c + side[0]
		if not world.in_bounds(n) or world.level_at(n) != lv:
			continue
		var nt: int = world.terrain_at(n)
		if nt == t:
			continue
		var tex := TerrainArt.ground(nt)
		if tex == null or tex == TerrainArt.ground(t):
			continue
		var a: int = side[1]
		var b: int = side[2]
		var edge := Color(tint, 0.6)
		var inner := Color(tint, 0.0)
		draw_polygon(
			PackedVector2Array([diamond[a], diamond[b], diamond[b].lerp(mid, 0.85), diamond[a].lerp(mid, 0.85)]),
			PackedColorArray([edge, edge, inner, inner]),
			PackedVector2Array([uv[a], uv[b], uv[b].lerp(uv_mid, 0.85), uv[a].lerp(uv_mid, 0.85)]),
			tex)


## Дорога — утоптанная тропа поверх земли: пятно в середине клетки и полосы
## к соседним клеткам дороги, поэтому путь идёт сплошной лентой.
const ROAD_HALF := 0.36


func _draw_road_path(c: Vector2i, lv: int, diamond: PackedVector2Array, uv: PackedVector2Array, tint: Color) -> void:
	var tex := TerrainArt.road()
	var mid := (diamond[0] + diamond[2]) * 0.5
	var uv_mid := (uv[0] + uv[2]) * 0.5
	var core := PackedVector2Array()
	var core_uv := PackedVector2Array()
	for i in 4:
		core.append(mid.lerp(diamond[i], ROAD_HALF * 2.0))
		core_uv.append(uv_mid.lerp(uv[i], ROAD_HALF * 2.0))
	draw_colored_polygon(core, tint, core_uv, tex)
	for side in BLEND_SIDES:
		var n: Vector2i = c + side[0]
		if not world.in_bounds(n) or not world.has_road(n) or absi(world.level_at(n) - lv) > 1:
			continue
		var a: int = side[1]
		var b: int = side[2]
		var edge_mid: Vector2 = (diamond[a] + diamond[b]) * 0.5
		var edge_uv: Vector2 = (uv[a] + uv[b]) * 0.5
		var half_v: Vector2 = (diamond[b] - diamond[a]) * ROAD_HALF
		var half_uv: Vector2 = (uv[b] - uv[a]) * ROAD_HALF
		draw_colored_polygon(
			PackedVector2Array([edge_mid - half_v, edge_mid + half_v, core[b].lerp(core[a], 0.0), core[a]]),
			tint,
			PackedVector2Array([edge_uv - half_uv, edge_uv + half_uv, core_uv[b], core_uv[a]]),
			tex)


## Повороты дороги лесенкой срезаются наискось: полоса между центрами двух
## клеток, стоящих углом друг к другу. Рисуется вместе с клеткой c — последней
## из четырёх клеток вокруг её дальнего угла, чтобы полосу ничто не закрыло.
func _draw_road_bends(c: Vector2i, lv: int, tint: Color) -> void:
	var quad := [c + Vector2i(-1, -1), c + Vector2i(0, -1), c + Vector2i(-1, 0), c]
	for q: Vector2i in quad:
		if not world.in_bounds(q) or world.level_at(q) != lv:
			return
	var tex := TerrainArt.road()
	for pair in [[quad[0], quad[3], quad[1], quad[2]], [quad[1], quad[2], quad[0], quad[3]]]:
		var a: Vector2i = pair[0]
		var b: Vector2i = pair[1]
		if not (world.has_road(a) and world.has_road(b)):
			continue
		if not (world.has_road(pair[2]) or world.has_road(pair[3])):
			continue
		var pa := Vector2(a) + Vector2(0.5, 0.5)
		var pb := Vector2(b) + Vector2(0.5, 0.5)
		var side := (pb - pa).normalized().orthogonal() * ROAD_HALF
		var pts := [pa - side, pa + side, pb + side, pb - side]
		var screen := PackedVector2Array()
		var uv := PackedVector2Array()
		for g: Vector2 in pts:
			screen.append(Vector2((g.x - g.y) * Iso.HALF_W, (g.x + g.y) * Iso.HALF_H - lv * Iso.LEVEL_H))
			uv.append(g / TerrainArt.TILE_CELLS)
		draw_colored_polygon(screen, tint, uv, tex)


## Деревья, кусты, камни и родник из картинок. false — картинок нет, рисуем заглушки.
## Каждый предмет: [вид, сдвиг от центра клетки, ширина в точках].
func _draw_props(c: Vector2i, t: int, center: Vector2) -> bool:
	var h := ((c.x * 73856093) ^ (c.y * 19349663)) & 0x7fffffff
	var jitter := Vector2((h >> 8) % 13 - 6, (h >> 12) % 7 - 3)
	var spots: Array = []
	match t:
		Terrain.FOREST:
			spots = [["oak", jitter, 68.0 + (h >> 16) % 12]]
		Terrain.SCRUB:
			spots = [["bush", jitter + Vector2(-8, -3), 26.0]]
			if h % 3 != 0:
				spots.append(["bush", -jitter + Vector2(10, 4), 22.0])
		Terrain.ROCK:
			spots = [["boulder", jitter, 30.0 + (h >> 16) % 10]] if h % 3 == 0 else []
		Terrain.SPRING:
			spots = [["spring", Vector2(0, 6), 58.0]]
		_:
			return TerrainArt.ground(t) != null
	for i in spots.size():
		var kind: String = spots[i][0]
		var pick := h >> (i * 3)
		var tex := TerrainArt.prop(kind, pick)
		if tex == null:
			return false
		var width: float = spots[i][2]
		var height := width * tex.get_height() / tex.get_width()
		var foot: Vector2 = center + spots[i][1]
		var rect := Rect2(foot.x - width * 0.5, foot.y - height * 0.88, width, height)
		# Каждый второй предмет отражён, чтобы лес не повторялся.
		if (pick >> 5) % 2 == 1:
			rect = Rect2(rect.position.x + width, rect.position.y, -width, height)
		draw_texture_rect(tex, rect, false)
	return true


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
	var quad := PackedVector2Array([a, b, b + drop, a + drop])
	var tex := TerrainArt.cliff()
	if tex != null and color == base_color:
		# Камень обрыва: та же картинка, затенённая по стороне.
		# Полоса обрыва 768×256: на сторону клетки — 64 точки по ширине, на уровень — 64 по высоте.
		var u0 := float((c.x + c.y) % 12) / 12.0
		var v1 := (lv - n_level) * 0.25
		var uv := PackedVector2Array([Vector2(u0, 0), Vector2(u0 + 1.0 / 12.0, 0), Vector2(u0 + 1.0 / 12.0, v1), Vector2(u0, v1)])
		var shade := Color(1, 1, 1) if dir == Vector2i(0, 1) else Color(0.72, 0.72, 0.72)
		draw_colored_polygon(quad, shade, uv, tex)
	else:
		draw_colored_polygon(quad, color)


func _draw_tree(base: Vector2, scale_factor: float) -> void:
	draw_rect(Rect2(base + Vector2(-1.5, -4) * scale_factor, Vector2(3, 6) * scale_factor), Color(0.36, 0.26, 0.18))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-8, -3) * scale_factor, base + Vector2(0, -24) * scale_factor, base + Vector2(8, -3) * scale_factor
	]), Color(0.22, 0.38, 0.20))


## Застава на дороге: два столба и красная перекладина.
func _draw_roadblock(center: Vector2) -> void:
	var post := Color(0.36, 0.26, 0.18)
	for dx in [-13.0, 13.0]:
		draw_line(center + Vector2(dx, 4), center + Vector2(dx, -18), post, 3.0)
	draw_line(center + Vector2(-15, -13), center + Vector2(15, -13), Color(0.82, 0.22, 0.18), 4.0)
	draw_line(center + Vector2(-15, -6), center + Vector2(15, -6), Color(0.92, 0.88, 0.80), 2.0)


## Клетка дома с выставки: утоптанная земля, а на ближней клетке — сам дом.
func _draw_showcase_cell(c: Vector2i, diamond: PackedVector2Array) -> void:
	var kind: String = showcase[c][0]
	var origin: Vector2i = showcase[c][1]
	var size: int = HouseInfo.CATALOG[kind]["size"]
	var ground := TerrainArt.road()
	if ground != null:
		var k := 1.0 / TerrainArt.TILE_CELLS
		draw_colored_polygon(diamond, Color.WHITE, PackedVector2Array([
			Vector2(c.x, c.y) * k, Vector2(c.x + 1, c.y) * k, Vector2(c.x + 1, c.y + 1) * k, Vector2(c.x, c.y + 1) * k
		]), ground)
	else:
		draw_colored_polygon(diamond, Color(0.74, 0.66, 0.50))
	if c != origin + Vector2i(size - 1, size - 1):
		return
	var lv: int = world.level_at(origin)
	var top := Iso.cell_top(origin, lv)
	var open := origin == _hover_house or origin == _selected_house
	if origin == _selected_house:
		draw_polyline(_footprint_diamond(top, size) + PackedVector2Array([top]), SELECTED_COLOR, 2.0)
	var bottom := top + Vector2(0, Iso.HALF_H * 2 * size)
	_draw_house(kind, top + Vector2(0, Iso.HALF_H * size), bottom, size, open)
	_labels.append([bottom + Vector2(0, 14), tr("HOUSE_" + kind.to_upper())])


## Дом закрытый или открытый: картинка из assets/houses/, а пока её нет — заглушка.
## Если есть только одна картинка дома, она показывается всегда, под указателем — светлее.
func _draw_house(kind: String, center: Vector2, bottom: Vector2, size: int, open: bool) -> void:
	var tex := HouseArt.texture(kind, open)
	if tex != null:
		_draw_house_texture(tex, bottom, size, HOVER_TINT if open else Color.WHITE)
		return
	if kind == "hut":
		if open:
			_draw_hut_open(center)
		else:
			_draw_house_stub(center, 2)
	elif kind != "tent":
		var level: int = HouseInfo.CATALOG[kind]["level"]
		_draw_house_stub(center, level if level > 0 else 4)
	elif open:
		_draw_tent_open(center)
	else:
		_draw_tent(center)


## Картинка дома: по ширине участка, низом к нижнему углу участка.
func _draw_house_texture(tex: Texture2D, bottom: Vector2, cells: int, modulate_color: Color) -> void:
	var size := tex.get_size() * (HOUSE_ART_WIDTH * cells / tex.get_size().x)
	draw_texture_rect(tex, Rect2(bottom - Vector2(size.x * 0.5, size.y - 4.0 * cells), size), false, modulate_color)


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
func _draw_house_stub(center: Vector2, level: int) -> void:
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


## Открытый шатёр: переднее полотнище поднято, внутри циновка и кувшин.
func _draw_tent_open(center: Vector2) -> void:
	var apex := center + Vector2(0, -24)
	var l := center + Vector2(-17, 3)
	var r := center + Vector2(17, 3)
	var f := center + Vector2(0, 11)
	# Задняя стенка и тёмное нутро.
	draw_colored_polygon(PackedVector2Array([l, apex, r, center + Vector2(0, -4)]), Color(0.52, 0.45, 0.34))
	draw_colored_polygon(PackedVector2Array([l, center + Vector2(0, -4), r, f]), Color(0.30, 0.24, 0.18))
	# Циновка, кувшин, мешок.
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-10, 3), center + Vector2(-1, -1), center + Vector2(6, 3), center + Vector2(-3, 7)
	]), Color(0.78, 0.62, 0.36))
	draw_circle(center + Vector2(8, 0), 3.5, Color(0.72, 0.42, 0.26))
	draw_rect(Rect2(center + Vector2(6.5, -5), Vector2(3, 3)), Color(0.72, 0.42, 0.26))
	draw_circle(center + Vector2(-9, -2), 3.0, Color(0.86, 0.80, 0.62))
	# Поднятое полотнище — навес над входом.
	draw_colored_polygon(PackedVector2Array([l, apex, center + Vector2(-6, -30), l + Vector2(-8, -14)]), Color(0.86, 0.78, 0.62))
	draw_line(l, l + Vector2(-8, -14), Color(0.36, 0.26, 0.18), 1.5)
	draw_line(r, apex, Color(0.68, 0.60, 0.46), 2.0)


## Хижина в разрезе: крыши нет, ближние стены срезаны, видно очаг, кувшины, постель.
func _draw_hut_open(center: Vector2) -> void:
	var wall := Color(0.80, 0.66, 0.48)
	var top := center + Vector2(0, -Iso.HALF_H)
	var base := _inset(_footprint_diamond(top, 1.0), 0.62)
	var up := Vector2(0, -18)
	var low := Vector2(0, -6)
	# Дальние стены целиком, изнутри.
	draw_colored_polygon(PackedVector2Array([base[3], base[0], base[0] + up, base[3] + up]), wall.darkened(0.30))
	draw_colored_polygon(PackedVector2Array([base[0], base[1], base[1] + up, base[0] + up]), wall.darkened(0.20))
	# Пол.
	draw_colored_polygon(base, Color(0.62, 0.52, 0.40))
	# Очаг, кувшины, постель.
	var mid := (base[0] + base[2]) * 0.5
	draw_circle(mid + Vector2(-6, -2), 3.5, Color(0.45, 0.30, 0.22))
	draw_circle(mid + Vector2(-6, -2), 1.8, Color(0.95, 0.55, 0.20))
	draw_circle(mid + Vector2(7, -4), 3.0, Color(0.72, 0.42, 0.26))
	draw_circle(mid + Vector2(10, -1), 2.5, Color(0.72, 0.42, 0.26))
	draw_colored_polygon(PackedVector2Array([
		mid + Vector2(-2, 3), mid + Vector2(4, 0), mid + Vector2(9, 3), mid + Vector2(3, 6)
	]), Color(0.86, 0.80, 0.62))
	# Ближние стены, срезанные по пояс.
	draw_colored_polygon(PackedVector2Array([base[3], base[2], base[2] + low, base[3] + low]), wall.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], base[1] + low, base[2] + low]), wall.darkened(0.32))
	draw_polyline(PackedVector2Array([base[3] + low, base[2] + low, base[1] + low]), wall.lightened(0.15), 1.5)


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
	if _draw_water_cell(id, b, c, diamond, size, origin, top):
		return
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
		"lentil_field":
			var color := Color(0.50, 0.38, 0.30)
			if b["stock"] > 0:
				color = Color(0.72, 0.50, 0.30)
			elif b["sown"] > 0.0:
				color = Color(0.50, 0.62, 0.36)
			draw_colored_polygon(_inset(diamond, 0.92), color)
			for k in 4:
				var a := diamond[0].lerp(diamond[1], (k + 0.5) / 4.0)
				draw_line(a, a + (diamond[3] - diamond[0]), color.darkened(0.2), 1.0)
		"fig_orchard", "olive_grove", "vineyard":
			var cell_mid := (diamond[0] + diamond[2]) * 0.5
			var young: bool = world.years_to_bear(id) > 0
			var fruit: bool = b["stock"] > 0
			draw_colored_polygon(_inset(diamond, 0.92), Color(0.58, 0.56, 0.38))
			if type == "vineyard":
				# Ряды лоз на кольях.
				for k in 3:
					var a := diamond[3].lerp(diamond[0], (k + 0.5) / 3.0)
					var e: Vector2 = a + (diamond[2] - diamond[3])
					draw_line(a, e, Color(0.30, 0.50, 0.24) if not young else Color(0.52, 0.60, 0.36), 3.0 if not young else 1.5)
					if fruit:
						draw_circle(a.lerp(e, 0.5), 2.0, Color(0.45, 0.20, 0.50))
			else:
				var olive := TerrainArt.prop("olive", c.x * 7 + c.y * 3) if type == "olive_grove" else null
				if olive != null:
					# Маслина из картинки: молодая — вдвое меньше.
					var width := 30.0 if young else 56.0
					var height := width * olive.get_height() / olive.get_width()
					draw_texture_rect(olive, Rect2(cell_mid.x - width * 0.5, cell_mid.y - height * 0.88, width, height), false)
				else:
					_draw_fruit_tree(type, cell_mid, young, fruit)
		"pasture":
			var cell_mid := (diamond[0] + diamond[2]) * 0.5
			draw_colored_polygon(_inset(diamond, 0.94), Color(0.66, 0.74, 0.44))
			# Овцы — по одной на клетку, в шахматном порядке.
			if (c.x + c.y) % 2 == 0:
				draw_circle(cell_mid + Vector2(0, -3), 4.5, Color(0.95, 0.94, 0.90))
				draw_circle(cell_mid + Vector2(5, -5), 2.2, Color(0.25, 0.22, 0.20))
		"clay_pit":
			draw_colored_polygon(diamond, Color(0.66, 0.50, 0.38))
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
		"quarry":
			# Каменоломня: уступы серого камня.
			var cut := _inset(_footprint_diamond(top, size), 0.78)
			draw_colored_polygon(cut, Color(0.66, 0.64, 0.60))
			draw_colored_polygon(_inset(cut, 0.62), Color(0.52, 0.50, 0.47))
			_draw_box(top + Vector2(-14, Iso.HALF_H * 1.1), 0.34, 10.0, Color(0.80, 0.78, 0.74))
		"woodcutter":
			_draw_box(top, 0.56, 14.0, Color(0.56, 0.42, 0.28))
			for dy in [0.0, 5.0, 10.0]:
				draw_line(mid + Vector2(-16, 8 + dy), mid + Vector2(-2, 14 + dy), Color(0.72, 0.56, 0.36), 3.0)
		"brickyard":
			# Кирпичный двор: площадка с рядами кирпича на просушке.
			_draw_box(top, size * 0.86, 3.0, Color(0.74, 0.62, 0.46))
			for k in range(-2, 3):
				draw_line(mid + Vector2(-18 + k * 6, k * 5 - 4), mid + Vector2(10 + k * 6, k * 5 + 10), Color(0.72, 0.42, 0.28), 3.0)
		"smithy":
			_draw_box(top, 0.66, 18.0, Color(0.36, 0.34, 0.34))
			draw_circle(mid + Vector2(0, -6), 4.0, Color(1.0, 0.55, 0.15))
		"caravan_yard":
			# Караванный двор: обнесённая стеной площадь с навесами.
			_draw_box(top, size * 0.94, 6.0, Color(0.80, 0.72, 0.56))
			_draw_box(top + Vector2(0, 5), size * 0.80, 2.0, Color(0.70, 0.63, 0.50))
			for offset in [Vector2(-30, 14), Vector2(30, 14), Vector2(0, 30)]:
				_draw_box(top + offset + Vector2(0, Iso.HALF_H * 0.5), 0.6, 12.0, Color(0.62, 0.36, 0.30))
		"tax_house":
			# Дом сборщика: невысокий дом с весами-монетой над входом.
			_draw_box(top, 0.66, 18.0, Color(0.80, 0.62, 0.34))
			draw_circle(mid + Vector2(0, -22), 5.0, Color(0.96, 0.82, 0.30))
			draw_circle(mid + Vector2(0, -22), 2.5, Color(0.70, 0.52, 0.16))
		"garden":
			_draw_tree(mid + Vector2(-10, 4), 0.8)
			_draw_tree(mid + Vector2(9, 0), 0.9)
			draw_circle(mid + Vector2(0, 8), 2.5, Color(0.90, 0.40, 0.50))
		"warehouse":
			# Длинный склад с кувшинами у стены.
			_draw_box(top, size * 0.84, 22.0, Color(0.74, 0.66, 0.52))
			for dx in [-14.0, 0.0, 14.0]:
				draw_circle(mid + Vector2(dx, 18), 4.0, Color(0.70, 0.42, 0.28))
		"clay_pit":
			var pit := _inset(_footprint_diamond(top, size), 0.70)
			draw_colored_polygon(pit, Color(0.46, 0.32, 0.24))
			draw_colored_polygon(_inset(pit, 0.55), Color(0.36, 0.24, 0.18))
		"pottery":
			_draw_box(top, 0.66, 16.0, Color(0.78, 0.52, 0.36))
			draw_circle(mid + Vector2(-9, 4), 3.5, Color(0.70, 0.40, 0.26))
			draw_circle(mid + Vector2(9, 4), 3.5, Color(0.70, 0.40, 0.26))
		"oil_press":
			_draw_box(top, 0.66, 14.0, Color(0.62, 0.64, 0.46))
			draw_circle(mid + Vector2(0, -14), 6.0, Color(0.52, 0.50, 0.46))
			draw_circle(mid + Vector2(0, -14), 2.5, Color(0.80, 0.74, 0.30))
		"winery":
			_draw_box(top, size * 0.80, 16.0, Color(0.60, 0.42, 0.50))
			draw_circle(mid + Vector2(0, 14), 8.0, Color(0.40, 0.16, 0.36))
		"spinnery":
			_draw_box(top, 0.66, 18.0, Color(0.86, 0.84, 0.76))
			draw_circle(mid + Vector2(0, -18), 4.0, Color(0.96, 0.95, 0.92))
		"weaver":
			_draw_box(top, 0.66, 18.0, Color(0.56, 0.50, 0.74))
			for dx in [-6.0, 0.0, 6.0]:
				draw_line(mid + Vector2(dx, -30), mid + Vector2(dx, -18), Color(0.90, 0.86, 0.60), 1.5)
	if type == "garden":
		return
	if not (type in ["field", "pool", "lentil_field", "fig_orchard", "olive_grove", "vineyard", "pasture"]):
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0 and b["workers"] == 0:
			draw_circle(mid + Vector2(0, -44), 5.0, Color(0.95, 0.80, 0.20))
	_labels.append([mid + Vector2(0, Iso.HALF_H * size + 4), tr("TOOL_" + type.to_upper())])


## Дерево сада без картинки: ствол и круглая крона, с плодами после сбора.
func _draw_fruit_tree(type: String, cell_mid: Vector2, young: bool, fruit: bool) -> void:
	var leaf := Color(0.45, 0.55, 0.40) if type == "olive_grove" else Color(0.30, 0.52, 0.26)
	var r := 4.0 if young else 9.0
	draw_line(cell_mid, cell_mid + Vector2(0, -r), Color(0.36, 0.26, 0.18), 2.0)
	draw_circle(cell_mid + Vector2(0, -r - 3), r, leaf)
	if fruit:
		draw_circle(cell_mid + Vector2(-3, -r - 2), 1.8, Color(0.25, 0.25, 0.20) if type == "olive_grove" else Color(0.55, 0.25, 0.45))
		draw_circle(cell_mid + Vector2(3, -r - 5), 1.8, Color(0.25, 0.25, 0.20) if type == "olive_grove" else Color(0.55, 0.25, 0.45))


## Вода «Года цистерн»: картинки из assets/water/. Возвращает true, если клетка
## нарисована здесь (пока картинки нет — рисует обычная заглушка).
func _draw_water_cell(id: int, b: Dictionary, c: Vector2i, diamond: PackedVector2Array, size: int, origin: Vector2i, top: Vector2) -> bool:
	var type: String = b["type"]
	var rainy: bool = Calendar.is_rainy(world.month)
	match type:
		"channel":
			var to: int = _paths_to.get(id, 0)
			_draw_channel(c, diamond, _water_links(c), rainy and to != 0 and _nets[to]["gain"] > 0)
			return true
		"catchment":
			return _draw_water_tile("catchment_wet" if rainy else "catchment_dry", diamond)
		"settling":
			var wet_tank: bool = rainy and _paths_to.get(id, 0) != 0
			return _draw_water_tile("settling_wet" if wet_tank else "settling_dry", diamond)
		"cistern", "pool", "well":
			var name := ""
			if type == "well":
				name = "well_open"
			elif type == "pool":
				var full: float = float(b["stock"]) / Balance.POOL_CAPACITY
				name = "pool_full" if full > 0.6 else ("pool_half" if full > 0.12 else "pool_dry")
			else:
				var net: Dictionary = _nets.get(id, {"gain": 0})
				name = "cistern_rain" if rainy and net["gain"] > 0 else ("cistern_empty" if b["stock"] == 0 else "cistern_summer")
			var tex := WaterArt.texture(name)
			if tex == null:
				return false
			if c == origin + Vector2i(size - 1, size - 1):
				var bottom := top + Vector2(0, Iso.HALF_H * 2 * size)
				_draw_house_texture(tex, bottom, size, Color.WHITE)
				_labels.append([bottom + Vector2(0, 14), tr("TOOL_" + type.to_upper())])
			return true
	return false


## Соседи клетки, с которыми соединён желоб: другие желоба, отстойники, цистерны,
## водоёмы (площадки стекают в желоб сбоку и форму желоба не меняют). По порядку: x-1, x+1, y-1, y+1.
func _water_links(c: Vector2i) -> Array:
	var links := []
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var other: int = world.building_at(c + d)
		if other != 0 and world.buildings[other]["type"] in ["channel", "settling", "cistern", "pool"]:
			links.append(d)
	return links


## Плитка-ромб из картинки, натянутая на ромб клетки (без боковых стенок плитки).
func _draw_water_tile(name: String, diamond: PackedVector2Array) -> bool:
	var tex := WaterArt.texture(name)
	if tex == null:
		return false
	var uv := PackedVector2Array()
	for p in WaterArt.diamond(name):
		uv.append(p / tex.get_size())
	draw_colored_polygon(diamond, Color.WHITE, uv, tex)
	return true


## Ширина каменного бортика желоба и канавки в долях клетки.
const KERB_HALF := 0.24
const GROOVE_HALF := 0.09
const GROOVE_DRY := Color(0.42, 0.34, 0.26)
const GROOVE_WET := Color(0.22, 0.40, 0.40)


## Желоб любой формы: прямой, поворот, развилка, крест или конец. Бортик — камень с
## картинки водосборной площадки, канавка идёт от середины клетки к серединам сторон,
## поэтому соседние клетки стыкуются точно. Текущую воду поверх рисует view/water_fx.gd.
func _draw_channel(c: Vector2i, diamond: PackedVector2Array, links: Array, wet: bool) -> void:
	if links.is_empty():
		links = [Vector2i(1, 0)]
	var stone := WaterArt.texture("catchment_dry")
	var stone_d := WaterArt.diamond("catchment_dry")
	for half in [KERB_HALF, GROOVE_HALF]:
		var parts := channel_parts(links, half)
		for part in parts:
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for q: Vector2 in part:
				pts.append(cell_point(diamond, q))
				if stone != null:
					uv.append((stone_d[0] + q.x * (stone_d[1] - stone_d[0]) + q.y * (stone_d[3] - stone_d[0])) / stone.get_size())
			if half == KERB_HALF:
				if stone != null:
					draw_colored_polygon(pts, Color(0.88, 0.84, 0.78), uv, stone)
				else:
					draw_colored_polygon(pts, Color(0.78, 0.70, 0.57))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.30, 0.24, 0.18, 0.55), 1.0)
			else:
				draw_colored_polygon(pts, GROOVE_WET if wet else GROOVE_DRY)


## Части желоба в долях клетки (0..1 по x и y): квадрат в середине и полоса к каждой
## стороне из links. half — полуширина полосы.
static func channel_parts(links: Array, half: float) -> Array:
	var parts := []
	var lo := 0.5 - half
	var hi := 0.5 + half
	parts.append([Vector2(lo, lo), Vector2(hi, lo), Vector2(hi, hi), Vector2(lo, hi)])
	for d: Vector2i in links:
		if d.x != 0:
			var e := 0.0 if d.x < 0 else 1.0
			parts.append([Vector2(0.5, lo), Vector2(e, lo), Vector2(e, hi), Vector2(0.5, hi)])
		else:
			var e := 0.0 if d.y < 0 else 1.0
			parts.append([Vector2(lo, 0.5), Vector2(lo, e), Vector2(hi, e), Vector2(hi, 0.5)])
	return parts


## Точка внутри ромба клетки по долям клетки: (0,0) — верхний угол, x — к правому,
## y — к левому.
static func cell_point(diamond: PackedVector2Array, q: Vector2) -> Vector2:
	return diamond[0] + q.x * (diamond[1] - diamond[0]) + q.y * (diamond[3] - diamond[0])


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
