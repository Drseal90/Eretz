extends RefCounted
## Ресурсы моря (ERETZ Water Engine — Aqua Splash): проверка и загрузка картинок набора.
##
## Набор руководителя лежит в assets/water/sea/ (туда его кладёт tools/prepare_sea.gd):
## пять неподвижных карт, четыре листа по 64 кадра и metadata.json. Здесь:
##  - check: все ли файлы на месте и те ли у них размеры, разрядность и вид (читается
##    заголовок самого файла PNG, а не то, во что его превратил движок);
##  - slice: лист 8×8 кадров режется на 64 отдельных слоя, у каждого слоя свои
##    уменьшенные копии — соседние кадры друг в друга не затекают;
##  - load_set: готовые слои для шейдера моря (view/sea3d.gd).
## Чего-то нет или файл не тот — возвращается список замечаний, моря нового вида нет,
## карта рисует прежнюю воду.

const DIR := "res://assets/water/sea/"
const META := "metadata.json"
const GRID := 8
const FRAME := 256
const FRAMES := 64

## Вид точки в файле PNG: 0 — серый, 2 — цветной, 6 — цветной с прозрачностью.
const GRAY := 0
const RGB := 2

## Что должно быть в наборе: файл, сторона, разрядность, вид точки, цветовое пространство.
const FILES := {
	"aqua": {"file": "sea_aqua_1024.png", "size": 1024, "bits": 8, "kind": RGB, "space": "sRGB"},
	"normal": {"file": "sea_normal_1024.png", "size": 1024, "bits": 8, "kind": RGB, "space": "linear"},
	"micro_normal": {"file": "sea_micro_normal_1024.png", "size": 1024, "bits": 8, "kind": RGB, "space": "linear"},
	"height": {"file": "sea_height_1024.png", "size": 1024, "bits": 16, "kind": GRAY, "space": "linear"},
	"caustics": {"file": "sea_caustics_1024.png", "size": 1024, "bits": 8, "kind": GRAY, "space": "linear"},
	"color_atlas": {"file": "sea_color_atlas_8x8.png", "size": 2048, "bits": 8, "kind": RGB, "space": "sRGB"},
	"normal_atlas": {"file": "sea_normal_atlas_8x8.png", "size": 2048, "bits": 8, "kind": RGB, "space": "linear"},
	"height_atlas": {"file": "sea_height_atlas_8x8.png", "size": 2048, "bits": 8, "kind": GRAY, "space": "linear"},
	"caustics_atlas": {"file": "sea_caustics_atlas_8x8.png", "size": 2048, "bits": 8, "kind": GRAY, "space": "linear"},
}

static var _set := {}
static var _set_dir := ""


## Заголовок файла PNG: размеры, разрядность, вид точки. Нет файла или это не PNG — ok = false.
static func png_info(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "why": "нет файла"}
	var head := file.get_buffer(26)
	file.close()
	if head.size() < 26 or head[0] != 0x89 or head[1] != 0x50 or head[2] != 0x4E or head[3] != 0x47:
		return {"ok": false, "why": "это не файл PNG"}
	return {
		"ok": true,
		"width": head[16] << 24 | head[17] << 16 | head[18] << 8 | head[19],
		"height": head[20] << 24 | head[21] << 16 | head[22] << 8 | head[23],
		"bits": head[24],
		"kind": head[25],
	}


## Данные о волнах из metadata.json; пустой словарь — файла нет или он испорчен.
static func metadata(dir := DIR) -> Dictionary:
	var path := dir.path_join(META)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data


## Проверка набора: {"ok", "problems": [строки], "files": {имя: заголовок}, "meta"}.
static func check(dir := DIR) -> Dictionary:
	var problems := []
	var files := {}
	for name: String in FILES:
		var want: Dictionary = FILES[name]
		var info := png_info(dir.path_join(want["file"]))
		files[name] = info
		if not info["ok"]:
			problems.append("%s: %s" % [want["file"], info["why"]])
			continue
		if info["width"] != want["size"] or info["height"] != want["size"]:
			problems.append("%s: размер %d×%d, нужен %d×%d" % [want["file"], info["width"], info["height"], want["size"], want["size"]])
		if info["bits"] != want["bits"]:
			problems.append("%s: разрядность %d, нужна %d" % [want["file"], info["bits"], want["bits"]])
		if info["kind"] != want["kind"]:
			problems.append("%s: вид точки %d, нужен %d" % [want["file"], info["kind"], want["kind"]])
	var meta := metadata(dir)
	if meta.is_empty():
		problems.append("%s: нет файла или он испорчен" % META)
	else:
		var modes: Variant = meta.get("modes")
		if not modes is Array or modes.size() != 39:
			problems.append("%s: волн %s, нужно 39" % [META, modes.size() if modes is Array else 0])
		else:
			for m: Variant in modes:
				if not m is Array or m.size() != 5:
					problems.append("%s: волна записана не пятью числами" % META)
					break
		if int(meta.get("frames", 0)) != FRAMES or int(meta.get("frame_px", 0)) != FRAME:
			problems.append("%s: кадров %s по %s точек, нужно %d по %d" % [META, meta.get("frames"), meta.get("frame_px"), FRAMES, FRAME])
		if not is_equal_approx(float(meta.get("duration_s", 0.0)), 6.4) or not is_equal_approx(float(meta.get("tile_world_m", 0.0)), 8.0):
			problems.append("%s: круг %s с и плитка %s м, нужны 6.4 с и 8 м" % [META, meta.get("duration_s"), meta.get("tile_world_m")])
	return {"ok": problems.is_empty(), "problems": problems, "files": files, "meta": meta}


## Лист 8×8 кадров -> 64 слоя со своими уменьшенными копиями. Кадры идут слева
## направо и сверху вниз. Пустой список — лист не того размера.
static func slice(atlas: Image, format: int) -> Array[Image]:
	var result: Array[Image] = []
	if atlas == null or atlas.get_width() != GRID * FRAME or atlas.get_height() != GRID * FRAME:
		return result
	var src := atlas
	if src.is_compressed():
		src = src.duplicate()
		src.decompress()
	if src.get_format() != format or src.has_mipmaps():
		src = src.duplicate()
		src.clear_mipmaps()
		src.convert(format)
	for i in FRAMES:
		var layer := src.get_region(Rect2i(i % GRID * FRAME, i / GRID * FRAME, FRAME, FRAME))
		layer.generate_mipmaps()
		result.append(layer)
	return result


static func _image(path: String) -> Image:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	return tex.get_image() if tex != null else null


static func _layers(dir: String, name: String, format: int, problems: Array) -> Texture2DArray:
	var layers := slice(_image(dir.path_join(FILES[name]["file"])), format)
	if layers.is_empty():
		problems.append("%s: лист кадров не прочитан (после замены картинок нужен --import)" % FILES[name]["file"])
		return null
	var array := Texture2DArray.new()
	if array.create_from_images(layers) != OK:
		problems.append("%s: слои не собрались" % FILES[name]["file"])
		return null
	return array


## Слои для шейдера: {"ok", "problems", "normal", "height", "caustics", "bytes"}.
## Цветной лист (для простого качества) грузится отдельно — color_layers.
static func load_set(dir := DIR) -> Dictionary:
	if _set_dir == dir and not _set.is_empty():
		return _set
	var checked := check(dir)
	var problems: Array = checked["problems"].duplicate()
	var result := {"ok": false, "problems": problems, "bytes": 0, "dir": dir}
	if checked["ok"]:
		result["normal"] = _layers(dir, "normal_atlas", Image.FORMAT_RGB8, problems)
		result["height"] = _layers(dir, "height_atlas", Image.FORMAT_L8, problems)
		result["caustics"] = _layers(dir, "caustics_atlas", Image.FORMAT_L8, problems)
		result["ok"] = problems.is_empty()
		# Слой 256×256 с уменьшенными копиями — на треть больше самого слоя.
		result["bytes"] = FRAMES * FRAME * FRAME * (3 + 1 + 1) * 4 / 3
	_set = result
	_set_dir = dir
	return result


## Цветные запечённые кадры — только для простого качества; null — не прочитались.
static func color_layers(dir := DIR) -> Texture2DArray:
	var have := load_set(dir)
	if not have.has("color"):
		var problems := []
		have["color"] = _layers(dir, "color_atlas", Image.FORMAT_RGB8, problems)
		if have["color"] != null:
			have["bytes"] += FRAMES * FRAME * FRAME * 3 * 4 / 3
	return have["color"]


## Забыть загруженное (для проверок и после замены картинок).
static func forget() -> void:
	_set = {}
	_set_dir = ""
