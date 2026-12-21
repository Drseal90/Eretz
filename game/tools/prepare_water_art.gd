extends SceneTree
## Инструмент «картинки воды → графика построек и водоносов». Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/prepare_water_art.gd
## Читает картинки из assets/source/water (их в игру не берём): постройка стоит на
## ромбе земли, фон чёрный. Убирает фон, находит ромб основания, подгоняет его под
## клетки игры (ромб 2:1) и пишет в assets/buildings/<имя>.png. Лист водоносов
## (8 направлений в ряд, два ряда) режет на кадры и пишет в assets/walkers/carriers.png.
## Ключ `-- --sheet=<файл.png>` дополнительно пишет сводный лист для просмотра.

const SRC := "res://assets/source/water/"
const OUT := "res://assets/buildings/"
const OUT_WALKERS := "res://assets/walkers/"
## Картинка -> размер постройки в клетках. Имя с «_empty» — хранилище без воды,
## с «_work» — постройка за работой.
const BUILDINGS := {
	"well": 1, "cistern": 1, "cistern_empty": 1,
	"pool": 2, "pool_empty": 2, "source": 2, "flood_store": 2,
	"lime_kiln": 2, "lime_kiln_work": 2,
}
## Точек готовой картинки на ширину одной клетки (вдвое крупнее, чем на экране).
const CELL_PX := 128
## Темнее этого — фон (если связан с краем картинки).
const DARK := 30
## Лист водоносов: кадров в ряду, рядов, сторона готового кадра.
const WALK_COLS := 8
const WALK_ROWS := 2
const WALK_FRAME := 96


func _init() -> void:
	var sheet := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sheet="):
			sheet = arg.trim_prefix("--sheet=")
	quit(_run(sheet))


func _run(sheet_path: String) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_WALKERS))
	var made := []
	for file: String in BUILDINGS:
		var img := _load(file)
		if img == null:
			return 1
		var tile := _tile(_cut_background(img), BUILDINGS[file], file)
		tile.save_png(OUT + file + ".png")
		made.append(tile)
	var walkers := _load("carriers")
	if walkers == null:
		return 1
	var frames := _frames(_cut_background(walkers))
	frames.save_png(OUT_WALKERS + "carriers.png")
	made.append(frames)
	print("водоносы: лист %d×%d" % [frames.get_width(), frames.get_height()])
	if sheet_path != "":
		_contact_sheet(made).save_png(sheet_path)
	return 0


func _load(file: String) -> Image:
	var img := Image.new()
	if img.load(SRC + file + ".jpg") != OK:
		print("ОШИБКА: не читается %s%s.jpg" % [SRC, file])
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Убирает чёрный фон: заливка от краёв картинки по тёмным точкам. Тёмное внутри
## постройки (устье цистерны, вход в пещеру) остаётся. Кромка смягчается.
static func _cut_background(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var back := PackedByteArray()
	back.resize(w * h)
	var stack := PackedInt32Array()
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		if back[i] != 0 or maxi(data[i * 4], maxi(data[i * 4 + 1], data[i * 4 + 2])) > DARK:
			continue
		back[i] = 1
		var x := i % w
		if x > 0:
			stack.append(i - 1)
		if x < w - 1:
			stack.append(i + 1)
		if i >= w:
			stack.append(i - w)
		if i < (h - 1) * w:
			stack.append(i + w)
	for i in w * h:
		if back[i] != 0:
			data[i * 4 + 3] = 0
			continue
		var x := i % w
		var edge := (x > 0 and back[i - 1] != 0) or (x < w - 1 and back[i + 1] != 0) or (i >= w and back[i - w] != 0) or (i < (h - 1) * w and back[i + w] != 0)
		if edge:
			var bright := maxi(data[i * 4], maxi(data[i * 4 + 1], data[i * 4 + 2]))
			data[i * 4 + 3] = clampi((bright - DARK) * 6, 0, 255)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)


## Подгоняет картинку постройки под клетки: ромб её основания ложится на участок
## size×size клеток, середина основания — в середину квадратной картинки.
static func _tile(img: Image, size: int, file: String) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var left := PackedInt32Array()
	var right := PackedInt32Array()
	left.resize(h)
	right.resize(h)
	var min_x := w
	var max_x := -1
	var top := -1
	var bottom := -1
	for y in h:
		left[y] = w
		right[y] = -1
		for x in w:
			if data[(y * w + x) * 4 + 3] > 128:
				left[y] = x
				break
		for x in range(w - 1, -1, -1):
			if data[(y * w + x) * 4 + 3] > 128:
				right[y] = x
				break
		if right[y] >= 0:
			if top < 0:
				top = y
			bottom = y
			min_x = mini(min_x, left[y])
			max_x = maxi(max_x, right[y])
	# Боковые углы ромба — самые нижние строки, где картинка доходит до своего края.
	var slack := int(w * 0.015)
	var y_left := top
	var y_right := top
	for y in range(top, bottom + 1):
		if right[y] < 0:
			continue
		if left[y] <= min_x + slack:
			y_left = y
		if right[y] >= max_x - slack:
			y_right = y
	var mid_y := (y_left + y_right) / 2
	var mid_x := (min_x + max_x) / 2
	var half_w := (max_x - min_x) * 0.5
	var half_h := float(bottom - mid_y)
	var scale_x := size * CELL_PX * 0.5 / half_w
	# Картинки нарисованы круче, чем клетки игры: по высоте сжимаем, но не больше чем на треть.
	var scale_y := clampf(size * CELL_PX * 0.25 / half_h, scale_x * 0.66, scale_x)
	var box := Rect2i(min_x, top, max_x - min_x + 1, bottom - top + 1)
	var part := img.get_region(box)
	part.premultiply_alpha()
	part.resize(maxi(1, roundi(box.size.x * scale_x)), maxi(1, roundi(box.size.y * scale_y)), Image.INTERPOLATE_LANCZOS)
	part = _unpremultiply(part)
	var side := (size + 1) * CELL_PX
	var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var at := Vector2i(roundi(side * 0.5 - (mid_x - min_x) * scale_x), roundi(side * 0.5 - (mid_y - top) * scale_y))
	out.blit_rect(part, Rect2i(0, 0, part.get_width(), part.get_height()), at)
	print("%s: основание %d×%d точек (стороны %.2f к 1), сжатие по высоте %.2f%s" % [file, int(half_w * 2), int(half_h * 2), half_w / half_h, scale_y / scale_x, "; ВЕРХ ОБРЕЗАН" if at.y < 0 else ""])
	return out


static func _unpremultiply(img: Image) -> Image:
	var data := img.get_data()
	for i in data.size() / 4:
		var a := data[i * 4 + 3]
		if a > 0 and a < 255:
			for k in 3:
				data[i * 4 + k] = mini(255, data[i * 4 + k] * 255 / a)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## Режет лист водоносов на кадры: каждая фигура — в свой квадрат, ноги внизу по середине.
static func _frames(img: Image) -> Image:
	var cell_w := img.get_width() / WALK_COLS
	var cell_h := img.get_height() / WALK_ROWS
	var out := Image.create(WALK_COLS * WALK_FRAME, WALK_ROWS * WALK_FRAME, false, Image.FORMAT_RGBA8)
	for row in WALK_ROWS:
		var boxes := []
		var tallest := 1
		var widest := 1
		for col in WALK_COLS:
			var box := img.get_region(Rect2i(col * cell_w, row * cell_h, cell_w, cell_h)).get_used_rect()
			box.position += Vector2i(col * cell_w, row * cell_h)
			boxes.append(box)
			tallest = maxi(tallest, box.size.y)
			widest = maxi(widest, box.size.x)
		# Один масштаб на весь ряд — фигуры одного роста во всех направлениях.
		var scale := minf(float(WALK_FRAME - 6) / tallest, float(WALK_FRAME - 4) / widest)
		for col in WALK_COLS:
			var box: Rect2i = boxes[col]
			if box.size.x <= 0:
				continue
			var part := img.get_region(box)
			part.premultiply_alpha()
			part.resize(maxi(1, roundi(box.size.x * scale)), maxi(1, roundi(box.size.y * scale)), Image.INTERPOLATE_LANCZOS)
			part = _unpremultiply(part)
			var at := Vector2i(col * WALK_FRAME + (WALK_FRAME - part.get_width()) / 2, (row + 1) * WALK_FRAME - 3 - part.get_height())
			out.blit_rect(part, Rect2i(0, 0, part.get_width(), part.get_height()), at)
	return out


## Сводный лист для просмотра: все готовые картинки на фоне цвета земли.
static func _contact_sheet(images: Array) -> Image:
	var cell := 3 * CELL_PX
	var cols := 5
	var rows := ceili(images.size() / float(cols))
	var sheet := Image.create(cols * cell, rows * cell, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.72, 0.62, 0.42))
	for i in images.size():
		var img: Image = images[i]
		if img.get_width() > cell:
			img = img.duplicate()
			img.resize(cell, img.get_height() * cell / img.get_width(), Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i((i % cols) * cell + (cell - img.get_width()) / 2, (i / cols) * cell + (cell - img.get_height()) / 2))
	return sheet
