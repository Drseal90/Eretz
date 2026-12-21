extends RefCounted
## Библиотека материалов гор (ERETZ Mountain Engine): что в ней есть, проверка и загрузка.
##
## Материалы сделаны из фотографий руководителя (assets/mountains/, оригиналы только
## читаются) программой tools/prepare_mountains.gd и лежат в assets/generated/mountain/.
## Имена материалов — это классы вида («рыжая трещиноватая скала»), а не определение
## породы: состав пород по фотографиям не установлен.
##
## Для шейдера гор (view/mountain3d.gd) у каждого материала три упакованных картинки:
##   _pack_a — цвет камня (RGB, sRGB) и высота мелкого рельефа (A);
##   _pack_b — наклон мелкого рельефа (RG), шероховатость (B), затенение впадин (A);
##   _pack_c — где ложится пыль (R), где держится влага (G), трещины (B).
## Всё, кроме цвета, выведено из одной фотографии расчётом — это оценка, а не замер.
## Нет библиотеки — горы рисуются ровным цветом из палитры (fallback), игра не падает.

const DIR := "res://assets/generated/mountain/"
const PHOTOS := "res://assets/mountains/"
const CATALOG := "catalog.json"
const LIBRARY := "materials.json"
const SIZE := 1024
const MASK_SIZE := 512

## Материалы в порядке слоёв шейдера. photo — имя файла без расширения; rect — где на
## снимке искать образец [x, y, ширина, высота]; crop — сторона образца в точках снимка;
## tile — сколько клеток карты покрывает одна плитка; rough — шероховатость;
## layered — у материала есть слои (направление слоёв при сшивке сохраняется);
## tone — запасной цвет, если библиотеки нет (замеры из каталога руководителя).
const MATERIALS := [
	{"name": "rock_rust_fractured", "ref": "REF-07", "photo": "photo_2026-12-12_11-48-48 (5)", "rect": [600, 215, 560, 520], "crop": 500, "tile": 6.0, "rough": 0.92, "layered": false, "tone": "a67a66"},
	{"name": "rock_dark_zone", "ref": "REF-07", "photo": "photo_2026-12-12_11-48-48 (5)", "rect": [275, 404, 420, 388], "crop": 300, "tile": 5.0, "rough": 0.88, "layered": false, "tone": "443030"},
	{"name": "rock_red_layered", "ref": "REF-10", "photo": "photo_2026-12-12_11-48-49 (3)", "rect": [0, 110, 560, 330], "crop": 300, "tile": 6.0, "rough": 0.90, "layered": true, "tone": "bc9074"},
	{"name": "rock_pale_layered", "ref": "REF-11", "photo": "photo_2026-12-12_11-48-49 (4)", "rect": [226, 226, 404, 744], "crop": 384, "tile": 6.0, "rough": 0.90, "layered": true, "tone": "e3c3a4"},
	{"name": "rock_ochre_pitted", "ref": "REF-12", "photo": "photo_2026-12-12_11-48-49 (5)", "rect": [727, 194, 533, 1066], "crop": 448, "tile": 5.0, "rough": 0.86, "layered": false, "tone": "9b6133"},
	{"name": "talus_angular", "ref": "REF-01", "photo": "photo_2026-12-12_11-48-47 (2)", "rect": [388, 808, 872, 468], "crop": 420, "tile": 4.0, "rough": 0.95, "layered": false, "tone": "8a6a5c"},
	{"name": "wadi_gravel", "ref": "REF-19", "photo": "photo_2026-12-12_11-48-50 (3)", "rect": [0, 873, 1276, 400], "crop": 380, "tile": 4.0, "rough": 0.96, "layered": false, "tone": "b09a86"},
	{"name": "desert_sand", "ref": "REF-05", "photo": "photo_2026-12-12_11-48-48 (3)", "rect": [0, 970, 1276, 306], "crop": 300, "tile": 4.0, "rough": 0.97, "layered": false, "tone": "c0a383"},
]
const RUST := 0
const DARK := 1
const RED := 2
const PALE := 3
const OCHRE := 4
const TALUS := 5
const GRAVEL := 6
const SAND := 7

## Карты одного материала в библиотеке (кроме упакованных) и их цветовое пространство.
const MAPS := {
	"albedo": "sRGB", "normal": "linear", "roughness": "linear", "ao": "linear",
	"height": "linear", "dust": "linear", "wetness": "linear", "fracture": "linear",
}
const PACKS := ["pack_a", "pack_b", "pack_c"]

static var _set := {}
static var _set_dir := ""


static func names() -> PackedStringArray:
	var out := PackedStringArray()
	for m: Dictionary in MATERIALS:
		out.append(m["name"])
	return out


static func index_of(name: String) -> int:
	for i in MATERIALS.size():
		if MATERIALS[i]["name"] == name:
			return i
	return -1


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data


## Каталог фотографий (опись, классификация, дубликаты); пустой — описи ещё нет.
static func catalog(dir := DIR) -> Dictionary:
	return _json(dir.path_join(CATALOG))


## Паспорт библиотеки материалов: откуда взят каждый, что с ним делали, что оценено.
static func library(dir := DIR) -> Dictionary:
	return _json(dir.path_join(LIBRARY))


## Заголовок PNG: стороны, разрядность, вид точки; ok = false — файла нет или он не PNG.
static func png_info(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "why": "нет файла"}
	var head := file.get_buffer(26)
	file.close()
	if head.size() < 26 or head[0] != 0x89 or head[1] != 0x50 or head[2] != 0x4E or head[3] != 0x47:
		return {"ok": false, "why": "это не файл PNG"}
	return {"ok": true, "width": head[16] << 24 | head[17] << 16 | head[18] << 8 | head[19],
		"height": head[20] << 24 | head[21] << 16 | head[22] << 8 | head[23], "bits": head[24], "kind": head[25]}


## Проверка библиотеки: {"ok", "problems": [строки], "materials": число готовых}.
static func check(dir := DIR) -> Dictionary:
	var problems := []
	var ready := 0
	for m: Dictionary in MATERIALS:
		var whole := true
		for pack: String in PACKS:
			var want := MASK_SIZE if pack == "pack_c" else SIZE
			var info := png_info(dir.path_join("%s_%s.png" % [m["name"], pack]))
			if not info["ok"]:
				problems.append("%s_%s.png: %s" % [m["name"], pack, info["why"]])
				whole = false
			elif info["width"] != want or info["height"] != want:
				problems.append("%s_%s.png: размер %d×%d, нужен %d×%d" % [m["name"], pack, info["width"], info["height"], want, want])
				whole = false
		ready += 1 if whole else 0
	if library(dir).is_empty():
		problems.append("%s: нет файла или он испорчен" % LIBRARY)
	return {"ok": problems.is_empty(), "problems": problems, "materials": ready}


static func _layer(path: String, format: int, side: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.get_width() != side or img.get_height() != side:
		return null
	img.convert(format)
	img.generate_mipmaps()
	return img


static func _flat(color: Color, format: int) -> Image:
	var img := Image.create(4, 4, false, format)
	img.fill(color)
	img.generate_mipmaps()
	return img


static func _array(layers: Array[Image]) -> Texture2DArray:
	var tex := Texture2DArray.new()
	return tex if tex.create_from_images(layers) == OK else null


## Слои для шейдера гор: {"ok", "fallback", "problems", "a", "b", "c", "bytes", "tiles",
## "rough"}. Библиотеки нет или она неполная — fallback = true: ровные цвета палитры.
static func load_set(dir := DIR) -> Dictionary:
	if _set_dir == dir and not _set.is_empty():
		return _set
	var checked := check(dir)
	var result := {"ok": checked["ok"], "fallback": not checked["ok"], "problems": checked["problems"], "bytes": 0, "dir": dir}
	var a: Array[Image] = []
	var b: Array[Image] = []
	var c: Array[Image] = []
	for m: Dictionary in MATERIALS:
		if checked["ok"]:
			a.append(_layer(dir.path_join(m["name"] + "_pack_a.png"), Image.FORMAT_RGBA8, SIZE))
			b.append(_layer(dir.path_join(m["name"] + "_pack_b.png"), Image.FORMAT_RGBA8, SIZE))
			c.append(_layer(dir.path_join(m["name"] + "_pack_c.png"), Image.FORMAT_RGB8, MASK_SIZE))
		if not checked["ok"] or a.back() == null or b.back() == null or c.back() == null:
			result["fallback"] = true
			break
	if result["fallback"]:
		a.clear()
		b.clear()
		c.clear()
		for m: Dictionary in MATERIALS:
			var tone := Color(m["tone"])
			a.append(_flat(Color(tone.r, tone.g, tone.b, 0.5), Image.FORMAT_RGBA8))
			b.append(_flat(Color(0.5, 0.5, m["rough"], 1.0), Image.FORMAT_RGBA8))
			c.append(_flat(Color(0.3, 0.5, 0.0), Image.FORMAT_RGB8))
		if result["ok"]:
			result["ok"] = false
			result["problems"].append("картинки библиотеки не прочитались")
	else:
		result["bytes"] = MATERIALS.size() * (SIZE * SIZE * 8 + MASK_SIZE * MASK_SIZE * 3) * 4 / 3
	result["a"] = _array(a)
	result["b"] = _array(b)
	result["c"] = _array(c)
	var tiles := PackedFloat32Array()
	for m: Dictionary in MATERIALS:
		tiles.append(m["tile"])
	result["tiles"] = tiles
	_set = result
	_set_dir = dir
	return result


## Забыть загруженное (для проверок и после новой подготовки материалов).
static func forget() -> void:
	_set = {}
	_set_dir = ""


## Камень гор для карты игры: три слоя цвета (рыжая порода, тёмная зона, осыпь) —
## {"ok", "tex", "means"}. Библиотеки нет — ok = false, игра рисует прежний камень.
const GAME_ROCK := [RUST, DARK, TALUS]
static var _rock := {}

static func rock_set(dir := DIR) -> Dictionary:
	if not _rock.is_empty() and _rock.get("dir", "") == dir:
		return _rock
	var layers: Array[Image] = []
	var means := PackedVector3Array()
	var lib: Dictionary = library(dir).get("materials", {})
	for k: int in GAME_ROCK:
		var m: Dictionary = MATERIALS[k]
		var img := _layer(dir.path_join(m["name"] + "_pack_a.png"), Image.FORMAT_RGBA8, SIZE)
		if img == null:
			_rock = {"ok": false, "dir": dir}
			return _rock
		layers.append(img)
		var tone := Color(str(lib.get(m["name"], {}).get("mean_color_srgb", "#" + m["tone"])))
		means.append(Vector3(tone.r, tone.g, tone.b))
	var tex := _array(layers)
	_rock = {"ok": tex != null, "tex": tex, "means": means, "dir": dir}
	return _rock


## Камень гор одной картинкой — для плоской карты (view/map_view.gd): рыжая порода с
## фотографии, края сшиты. Библиотеки нет — null, карта рисует прежнюю скалу.
static var _flat_rock: ImageTexture
static var _flat_tried := false

static func flat_rock(dir := DIR) -> ImageTexture:
	if _flat_tried and dir == DIR:
		return _flat_rock
	var img := _layer(dir.path_join(MATERIALS[RUST]["name"] + "_pack_a.png"), Image.FORMAT_RGB8, SIZE)
	var tex: ImageTexture = ImageTexture.create_from_image(img) if img != null else null
	if dir == DIR:
		_flat_tried = true
		_flat_rock = tex
	return tex
