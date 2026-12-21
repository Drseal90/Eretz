extends SceneTree
## Инструмент «картинки → графика местности». Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/prepare_art.gd
## Читает исходные картинки из assets/source (их в игру не берём):
##   текстуры земли — делает бесшовными и пишет в assets/terrain/<имя>.png;
##   листы объектов (несколько предметов в ряд на прозрачном фоне) — режет на
##   отдельные картинки, чистит края и пишет в assets/objects/<имя>_<номер>.png.
## Ключ `-- --sheet=<файл.png>` дополнительно пишет сводный лист для просмотра.

const SRC := "res://assets/source/"
const OUT_GROUND := "res://assets/terrain/"
const OUT_OBJECTS := "res://assets/objects/"
## Земли две: песок и зелёная трава; ещё камень гор, вода и дорога.
const GROUND := ["sand", "grass", "rock", "water", "road"]
## Поправка тона: яркость, контраст, насыщенность. Камень гор светлее и серее
## исходной картинки — иначе рядом с песком он выглядит грязным.
const TONE := {"rock": [1.22, 1.05, 0.70], "cliff": [1.12, 1.08, 0.72]}
const GROUND_SIZE := 1024
const CLIFF_SIZE := Vector2i(768, 256)
## Лист объектов -> наибольшая сторона готовой картинки в точках.
const SHEETS := {"oak": 160, "olive": 128, "spring": 128}
## Листы, которых может не быть: появятся — будут взяты (породы деревьев для леса).
const OPTIONAL_SHEETS := {"pine": 160, "cypress": 160, "terebinth": 160, "flowers": 64, "tuft": 64}
const BLEND_MARGIN := 0.18
const GAP := 12


func _init() -> void:
	var sheet := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sheet="):
			sheet = arg.trim_prefix("--sheet=")
	quit(_run(sheet))


func _run(sheet_path: String) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_GROUND))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_OBJECTS))
	var grounds := []
	var objects := []
	for ground_name in GROUND:
		var img := _load(ground_name)
		if img == null:
			return 1
		img = _seamless(_seamless(img, true), false)
		img.resize(GROUND_SIZE, GROUND_SIZE, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		if TONE.has(ground_name):
			img.adjust_bcs(TONE[ground_name][0], TONE[ground_name][1], TONE[ground_name][2])
		img.save_png(OUT_GROUND + ground_name + ".png")
		grounds.append(img)
		print("текстура %s готова" % ground_name)
	var cliff := _load("cliff")
	if cliff == null:
		return 1
	cliff = _seamless(_seamless(cliff, true), false)
	cliff.resize(CLIFF_SIZE.x, CLIFF_SIZE.y, Image.INTERPOLATE_LANCZOS)
	cliff.convert(Image.FORMAT_RGB8)
	cliff.adjust_bcs(TONE["cliff"][0], TONE["cliff"][1], TONE["cliff"][2])
	cliff.save_png(OUT_GROUND + "cliff.png")
	print("текстура cliff готова")
	for sheet_name in SHEETS:
		var img := _load(sheet_name)
		if img == null:
			return 1
		var parts := _cut(img, SHEETS[sheet_name])
		for i in parts.size():
			parts[i].save_png("%s%s_%d.png" % [OUT_OBJECTS, sheet_name, i])
			objects.append(parts[i])
		print("объект %s: %d шт." % [sheet_name, parts.size()])
	for sheet_name in OPTIONAL_SHEETS:
		if not FileAccess.file_exists(SRC + sheet_name + ".png"):
			continue
		var img := _load(sheet_name)
		if img == null:
			return 1
		var parts := _cut(img, OPTIONAL_SHEETS[sheet_name])
		for i in parts.size():
			parts[i].save_png("%s%s_%d.png" % [OUT_OBJECTS, sheet_name, i])
			objects.append(parts[i])
		print("объект %s: %d шт." % [sheet_name, parts.size()])
	if sheet_path != "":
		_contact_sheet(grounds, cliff, objects).save_png(sheet_path)
	return 0


func _load(file: String) -> Image:
	var img := Image.new()
	if img.load(SRC + file + ".png") != OK:
		print("ОШИБКА: не читается %s%s.png" % [SRC, file])
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Делает картинку бесшовной по одной оси: у краёв подмешивает её же, сдвинутую
## на половину, — тогда левый край продолжает правый (или верх — низ).
static func _seamless(img: Image, horizontal: bool) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var shifted := Image.create(w, h, false, Image.FORMAT_RGBA8)
	if horizontal:
		var half := w / 2
		shifted.blit_rect(img, Rect2i(half, 0, w - half, h), Vector2i.ZERO)
		shifted.blit_rect(img, Rect2i(0, 0, half, h), Vector2i(w - half, 0))
	else:
		var half := h / 2
		shifted.blit_rect(img, Rect2i(0, half, w, h - half), Vector2i.ZERO)
		shifted.blit_rect(img, Rect2i(0, 0, w, half), Vector2i(0, h - half))
	var n := w if horizontal else h
	var ramp := PackedByteArray()
	ramp.resize(n)
	for i in n:
		var d := float(mini(i, n - 1 - i))
		ramp[i] = int(255.0 * (1.0 - smoothstep(0.0, n * BLEND_MARGIN, d)))
	var data := shifted.get_data()
	for y in h:
		for x in w:
			data[(y * w + x) * 4 + 3] = ramp[x if horizontal else y]
	shifted = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	var out: Image = img.duplicate()
	out.blend_rect(shifted, Rect2i(0, 0, w, h), Vector2i.ZERO)
	return out


## Режет лист на отдельные предметы по пустым столбцам, чистит кромку от цветного
## мусора, обрезает поля и уменьшает до нужного размера.
static func _cut(img: Image, target: int) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	# Кромка после удаления фона бывает ярко-жёлтой или красной — убираем.
	for i in w * h:
		var r := data[i * 4]
		var g := data[i * 4 + 1]
		var b := data[i * 4 + 2]
		var a := data[i * 4 + 3]
		if a < 24 or (r > 200 and g > 200 and b < 90 and r - b > 150) or (r > 190 and g < 70 and b < 70):
			data[i * 4 + 3] = 0
	var clean := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	var busy := PackedByteArray()
	busy.resize(w)
	for x in w:
		var count := 0
		for y in h:
			if data[(y * w + x) * 4 + 3] > 60:
				count += 1
		busy[x] = 1 if count > 2 else 0
	var runs := []
	var start := -1
	var empty := 0
	for x in w + 1:
		if x < w and busy[x] == 1:
			if start < 0:
				start = x
			empty = 0
		elif start >= 0:
			empty += 1
			if empty >= GAP or x == w:
				runs.append(Vector2i(start, x - empty + 1))
				start = -1
	var parts := []
	for run in runs:
		if run.y - run.x < 40:
			continue
		var piece := clean.get_region(Rect2i(run.x, 0, run.y - run.x, h))
		piece = piece.get_region(piece.get_used_rect())
		var k := float(target) / maxi(piece.get_width(), piece.get_height())
		piece.resize(maxi(1, int(piece.get_width() * k)), maxi(1, int(piece.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		# Прозрачная рамка в одну точку — чтобы края не «текли» при сглаживании.
		var framed := Image.create(piece.get_width() + 2, piece.get_height() + 2, false, Image.FORMAT_RGBA8)
		framed.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i.ONE)
		framed.fix_alpha_edges()
		parts.append(framed)
	return parts


## Сводный лист: каждая текстура уложена 2×2 (видно, есть ли швы), ниже — объекты.
static func _contact_sheet(grounds: Array, cliff: Image, objects: Array) -> Image:
	var tile := 150
	var sheet := Image.create(tile * 2 * 5, tile * 4 + 130 + 180 * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.45, 0.45, 0.50))
	for i in grounds.size():
		var small: Image = grounds[i].duplicate()
		small.convert(Image.FORMAT_RGBA8)
		small.resize(tile, tile, Image.INTERPOLATE_LANCZOS)
		for k in 4:
			sheet.blit_rect(small, Rect2i(0, 0, tile, tile), Vector2i((i % 5) * tile * 2 + (k % 2) * tile, (i / 5) * tile * 2 + (k / 2) * tile))
	var strip: Image = cliff.duplicate()
	strip.convert(Image.FORMAT_RGBA8)
	strip.resize(360, 120, Image.INTERPOLATE_LANCZOS)
	for k in 4:
		sheet.blit_rect(strip, Rect2i(0, 0, 360, 120), Vector2i(k * 360, tile * 4 + 5))
	var at := Vector2i(4, tile * 4 + 134)
	for obj in objects:
		if at.x + obj.get_width() > sheet.get_width():
			at = Vector2i(4, at.y + 180)
		sheet.blend_rect(obj, Rect2i(Vector2i.ZERO, obj.get_size()), at)
		at.x += obj.get_width() + 6
	return sheet
