extends RefCounted
## Карта в файлах (ТЗ E3): папка миссии с terrain.png, height.png и objects.json.
## terrain.png — одна точка = одна клетка, цвет = тип клетки по палитре;
## height.png — оттенок серого = уровень 0–4; objects.json — вход и выход
## переселенцев, стартовые дороги и постройки.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")

const FORMAT := 1
const ROOT := "res://missions"
const TERRAIN_FILE := "terrain.png"
const HEIGHT_FILE := "height.png"
const OBJECTS_FILE := "objects.json"
## Настоящие высоты клеток (необязательный файл): метры над морем с точностью до 0,1 м,
## старший байт — красный, младший — зелёный. Сторона клетки в метрах — в objects.json.
const METERS_FILE := "meters.png"

## Палитра маски: тип клетки -> цвет 0xRRGGBB. Этими же цветами рисуют план.
const PALETTE := {
	Terrain.PLAIN: 0xC8B878,
	Terrain.FERTILE: 0x58B030,
	Terrain.PASTURE: 0xA8D070,
	Terrain.ROCK: 0x808080,
	Terrain.FOREST: 0x1E5A1E,
	Terrain.SCRUB: 0x808030,
	Terrain.SAND: 0xF0E0A0,
	Terrain.WATER: 0x40A0E0,
	Terrain.WADI: 0x7A4A20,
	Terrain.SPRING: 0xE02020,
	Terrain.SEA: 0x103C80,
}


static func color_of(t: int) -> Color:
	var v: int = PALETTE[t]
	return Color8((v >> 16) & 255, (v >> 8) & 255, v & 255)


## Тип клетки, чей цвет в палитре ближе всего к данному.
static func nearest_terrain(c: Color) -> int:
	return nearest_terrain_rgb(c.r8, c.g8, c.b8)


static func nearest_terrain_rgb(r: int, g: int, b: int, skip: int = -1) -> int:
	var best := Terrain.PLAIN
	var best_d := 1 << 30
	for t: int in PALETTE:
		if t == skip:
			continue
		var v: int = PALETTE[t]
		var dr := r - ((v >> 16) & 255)
		var dg := g - ((v >> 8) & 255)
		var db := b - (v & 255)
		var d := dr * dr + dg * dg + db * db
		if d < best_d:
			best_d = d
			best = t
	return best


## Оттенок серого для уровня: 0 — чёрный, MAX_LEVEL — белый.
static func gray_of(level: int) -> Color:
	var v := roundi(level * 255.0 / World.MAX_LEVEL)
	return Color8(v, v, v)


## Уровень по яркости точки от 0 до 1.
static func level_of(brightness: float) -> int:
	return clampi(roundi(brightness * World.MAX_LEVEL), 0, World.MAX_LEVEL)


static func terrain_image(world: RefCounted) -> Image:
	var img := Image.create(world.width, world.height, false, Image.FORMAT_RGB8)
	for y in world.height:
		for x in world.width:
			img.set_pixel(x, y, color_of(world.terrain[y * world.width + x]))
	return img


static func height_image(world: RefCounted) -> Image:
	var img := Image.create(world.width, world.height, false, Image.FORMAT_RGB8)
	for y in world.height:
		for x in world.width:
			img.set_pixel(x, y, gray_of(world.levels[y * world.width + x]))
	return img


## Всё, что на карте не клетки: вход, выход, дороги, постройки. Участки жилья
## и запасы в файл карты не идут: карта — это место до прихода игрока.
static func objects(world: RefCounted) -> Dictionary:
	var road_list := []
	for i in world.roads.size():
		if world.roads[i] != 0:
			road_list.append([i % world.width, i / world.width])
	var ids: Array = world.buildings.keys()
	ids.sort()
	var building_list := []
	for id in ids:
		var b: Dictionary = world.buildings[id]
		building_list.append({"type": b["type"], "x": b["x"], "y": b["y"], "old": int(b["planted"]) < world.year})
	return {
		"format": FORMAT,
		"name": world.map_name,
		"climate": world.climate,
		"cell_meters": world.cell_size,
		"entry": [world.entry.x, world.entry.y],
		"exit": [world.exit_point.x, world.exit_point.y],
		"roads": road_list,
		"buildings": building_list,
	}


## Собирает мир из двух картинок и списка объектов; null — данные не годятся.
static func build(terrain_img: Image, height_img: Image, data: Dictionary) -> RefCounted:
	if terrain_img == null or height_img == null:
		return null
	var w := terrain_img.get_width()
	var h := terrain_img.get_height()
	if w < 1 or h < 1 or w > World.MAX_SIZE or h > World.MAX_SIZE:
		return null
	if height_img.get_width() != w or height_img.get_height() != h:
		return null
	var world := World.new()
	world.setup(w, h)
	for y in h:
		for x in w:
			world.terrain[y * w + x] = nearest_terrain(terrain_img.get_pixel(x, y))
			world.levels[y * w + x] = level_of(height_img.get_pixel(x, y).get_luminance())
	if int(data.get("format", 0)) != FORMAT:
		return null
	if data.get("name") is String:
		world.map_name = data["name"]
	if data.get("climate") is String and Balance.WATER_CLIMATES.has(data["climate"]):
		world.climate = data["climate"]
	if not (data.get("roads") is Array) or not (data.get("buildings") is Array):
		return null
	for value in data["roads"]:
		var c = World._read_cell(value)
		if c == null or world.place_road(c) != "":
			return null
	for value in data["buildings"]:
		if not (value is Dictionary) or not (value.get("type") is String) or not Balance.BUILDINGS.has(value["type"]):
			return null
		var c = World._read_cell([value.get("x"), value.get("y")])
		if c == null:
			return null
		var refusal: String = world.place_old(value["type"], c) if value.get("old") == true else world.place_building(value["type"], c)
		if refusal != "":
			return null
	for pair in [["entry", "set_entry"], ["exit", "set_exit"]]:
		var c = World._read_cell(data.get(pair[0]))
		if c == null:
			return null
		if c != World.NO_CELL and world.call(pair[1], c) != "":
			return null
	return world


## Годится ли имя для папки карты: латинские буквы, цифры, «_» и «-».
static func is_valid_name(name: String) -> bool:
	if name == "" or name.length() > 40:
		return false
	for ch in name:
		if not (ch in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"):
			return false
	return true


static func save(world: RefCounted, dir: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return false
	if terrain_image(world).save_png(dir.path_join(TERRAIN_FILE)) != OK:
		return false
	if height_image(world).save_png(dir.path_join(HEIGHT_FILE)) != OK:
		return false
	var file := FileAccess.open(dir.path_join(OBJECTS_FILE), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(objects(world), "\t"))
	file.close()
	if world.ground.size() == world.width * world.height and world.cell_size > 0.0:
		if meters_image(world).save_png(dir.path_join(METERS_FILE)) != OK:
			return false
	elif FileAccess.file_exists(dir.path_join(METERS_FILE)):
		DirAccess.remove_absolute(dir.path_join(METERS_FILE))
	return true


## Возвращает мир или null, если папки нет или файлы испорчены.
static func load_map(dir: String) -> RefCounted:
	for name in [TERRAIN_FILE, HEIGHT_FILE, OBJECTS_FILE]:
		if not FileAccess.file_exists(dir.path_join(name)):
			return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(dir.path_join(OBJECTS_FILE))) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	var terrain_img := Image.new()
	var height_img := Image.new()
	if terrain_img.load(dir.path_join(TERRAIN_FILE)) != OK or height_img.load(dir.path_join(HEIGHT_FILE)) != OK:
		return null
	var world := build(terrain_img, height_img, json.data)
	var meters_img := Image.new()
	if world != null and FileAccess.file_exists(dir.path_join(METERS_FILE)) and meters_img.load(dir.path_join(METERS_FILE)) == OK:
		read_meters(world, meters_img, float(json.data.get("cell_meters", 0.0)))
	return world


## Названия карт: папки внутри root, где лежат все три файла.
static func list_maps(root: String = ROOT) -> PackedStringArray:
	var names := PackedStringArray()
	for name in DirAccess.get_directories_at(root):
		if FileAccess.file_exists(root.path_join(name).path_join(OBJECTS_FILE)):
			names.append(name)
	names.sort()
	return names


## Картинка настоящих высот: метры × 10 в двух байтах точки (красный — старший).
static func meters_image(world: RefCounted) -> Image:
	var img := Image.create(world.width, world.height, false, Image.FORMAT_RGB8)
	for y in world.height:
		for x in world.width:
			var v := clampi(roundi(world.ground[y * world.width + x] * 10.0), 0, 65535)
			img.set_pixel(x, y, Color8(v >> 8, v & 255, 0))
	return img


## Читает настоящие высоты из картинки; не тот размер или нет стороны клетки — мир
## остаётся без них (высоты картинке дадут уровни).
static func read_meters(world: RefCounted, img: Image, cell_meters: float) -> void:
	if img.get_width() != world.width or img.get_height() != world.height or cell_meters <= 0.0:
		return
	world.ground.resize(world.width * world.height)
	for y in world.height:
		for x in world.width:
			var c := img.get_pixel(x, y)
			world.ground[y * world.width + x] = (c.r8 * 256 + c.g8) / 10.0
	world.cell_size = cell_meters
