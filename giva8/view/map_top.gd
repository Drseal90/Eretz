extends RefCounted
## Вид карты сверху одной картинкой (ТЗ E4, шаг «Показ»): клетка — квадрат,
## цвет — тип клетки, чем выше — тем светлее; дороги, родники, вход и выход.

const Terrain = preload("res://giva8/sim/terrain.gd")

const ROAD_COLOR := Color(0.20, 0.16, 0.12)
const SPRING_COLOR := Color(0.88, 0.13, 0.13)
const ENTRY_COLOR := Color(1.0, 1.0, 1.0)
const EXIT_COLOR := Color(0.0, 0.0, 0.0)
const BUILDING_COLOR := Color(0.55, 0.25, 0.55)


## scale — сторона клетки в точках; grid — рисовать сетку (каждая десятая линия ярче).
static func image(world: RefCounted, scale: int, grid: bool) -> Image:
	var img := Image.create(world.width * scale, world.height * scale, false, Image.FORMAT_RGB8)
	for y in world.height:
		for x in world.width:
			var c := Vector2i(x, y)
			var color := Terrain.color(world.terrain_at(c)).darkened(0.30).lightened(world.level_at(c) * 0.09)
			if world.terrain_at(c) == Terrain.SPRING:
				color = SPRING_COLOR
			elif world.has_road(c):
				color = ROAD_COLOR
			elif world.building_at(c) != 0:
				color = BUILDING_COLOR
			img.fill_rect(Rect2i(x * scale, y * scale, scale, scale), color)
	if grid and scale >= 4:
		for i in range(0, world.width + 1):
			var line := Color(0, 0, 0, 1) if i % 10 == 0 else Color(0, 0, 0, 0.18)
			_line(img, Rect2i(mini(i * scale, img.get_width() - 1), 0, 1, img.get_height()), line)
		for i in range(0, world.height + 1):
			var line := Color(0, 0, 0, 1) if i % 10 == 0 else Color(0, 0, 0, 0.18)
			_line(img, Rect2i(0, mini(i * scale, img.get_height() - 1), img.get_width(), 1), line)
	for pair in [[world.entry, ENTRY_COLOR], [world.exit_point, EXIT_COLOR]]:
		var c: Vector2i = pair[0]
		if world.in_bounds(c):
			var r := Rect2i(c.x * scale - scale, c.y * scale - scale, scale * 3, scale * 3).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
			img.fill_rect(r, Color(0.9, 0.1, 0.6))
			img.fill_rect(Rect2i(c.x * scale, c.y * scale, scale, scale), pair[1])
	return img


static func _line(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(color.r, color.g, color.b), color.a))
