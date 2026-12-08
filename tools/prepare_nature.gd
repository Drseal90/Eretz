extends SceneTree
## Инструмент «картинки природы от ChatGPT → графика объёмной карты». Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/prepare_nature.gd
## затем `--import`. Ключ `-- --only=<land|stones|bark|leaves>` — только одна часть.
##
## Читает картинки руководителя из assets/from_chatgpt (в git не хранятся, имена — как
## их сохранил ChatGPT; какая картинка чем служит, записано в таблицах ниже) и пишет:
##   камень земли      → assets/terrain/<ledge|crag|karst|scree>.png (бесшовные);
##   поверхность камней → assets/terrain/stone_<lime|flint|crust>.png;
##   кора               → assets/flora/bark/<порода>.png;
##   листва             → assets/flora/leaves.png — общий лист веточек всех пород:
##                        ряд на породу (в порядке Flora.SPECIES), в ряду 4 веточки,
##                        низ веточки (место крепления) — посередине нижнего края.
## Промпты, по которым сделаны картинки, — design/PROMPTS_3D.md.

const Art = preload("res://tools/prepare_art.gd")
const Flora = preload("res://view/flora.gd")

const SRC := "res://assets/from_chatgpt/"
const LAND := {
	"ledge": "Холмы Eretz/Стилизованный известняковый уступ в пустыне.png",
	"crag": "Холмы Eretz/Многослойная фактура известняковой скалы.png",
	"karst": "Холмы Eretz/Тёплая карстовая известняковая поверхность.png",
	"scree": "Холмы Eretz/Бесшовная текстура каменистой пустыни.png",
}
const STONES := {
	"stone_lime": "Пустынные камни/Пористая известняковая поверхность.png",
	"stone_flint": "Пустынные камни/Бесшовная мозаика тёмного кремня.png",
	"stone_crust": "Пустынные камни/Бесшовная текстура выветренного известняка.png",
}
const BARK := {
	"olive": "Деревья Eretz/Живописная кора древней оливы.png",
	"oak": "Деревья Eretz/Бесшовная текстура потрескавшейся дубовой коры.png",
	"pine": "Деревья Eretz/Бесшовная текстура сосновой коры.png",
	"cypress": "Деревья Eretz/Детальная фактура коры кипариса.png",
	"fig": "Деревья Eretz/Текстура коры инжира с мягкими складками.png",
	"pomegranate": "Деревья Eretz/Слоистая кора гранатового дерева.png",
	"acacia": "Деревья Eretz/Бесшовная текстура грубой коры.png",
	"tamarisk": "Деревья Eretz/Бесшовная текстура коры тамариска.png",
	"palm": "Деревья Eretz/Фактурный узор ствола финиковой пальмы.png",
	"bush": "Деревья Eretz/Бесшовная текстура тонких древесных стеблей.png",
}
const LEAVES := {
	"olive": "Растения Erez/Четыре живописные ветви оливы.png",
	"oak": "Растения Erez/Четыре ветви палестинского дуба.png",
	"pine": "Растения Erez/Четыре живописные веточки алеппской сосны.png",
	"cypress": "Растения Erez/Четыре живописные ветви кипариса.png",
	"fig": "Растения Erez/Четыре веточки инжира с листьями и плодом.png",
	"pomegranate": "Растения Erez/Четыре живописные ветви граната.png",
	"acacia": "Растения Erez/Листья акации с шипами — набор спрайтов.png",
	"tamarisk": "Растения Erez/Четыре веточки тамариска на прозрачном фоне.png",
	"palm": "Растения Erez/Две детализированные пальмовые ветви.png",
	"sage": "Растения Erez/Четыре веточки греческого шалфея.png",
	"burnet": "Растения Erez/Четыре колючих средиземноморских кустарника.png",
	"broom": "Растения Erez/Четыре ветви белого ракитника.png",
	"oleander": "Растения Erez/Ботанические ветви олеандра на прозрачном фоне.png",
}
## Поправка тона: яркость, контраст, насыщенность. Картинки камня вышли оранжевыми, а
## по правилам стиля известняк светлый и кремовый — поэтому цвет приглушён.
const TONE := {
	"ledge": [1.0, 1.15, 0.42], "crag": [1.0, 1.10, 0.42], "karst": [1.0, 1.0, 0.40], "scree": [1.0, 1.0, 0.60],
	"stone_lime": [1.0, 1.0, 0.55], "stone_crust": [1.0, 1.0, 0.45], "stone_flint": [1.0, 1.0, 0.80],
}
## Кора у ChatGPT вышла рыжей и у каждой породы своей яркости (дуб почти чёрный).
## Цвет приглушаем, а яркость приводим к одной: стволы в тени кроны должны читаться.
const BARK_TONE := [1.0, 1.0, 0.60]
const BARK_LIGHT := 0.50
const LAND_SIZE := 1024
const STONE_SIZE := 512
const BARK_SIZE := 512
## Сторона одной веточки на общем листе листвы.
const SPRIG := 256
## Тонкая листва (нити тамариска, прутья ракитника) издали пропадает — её веточки
## утолщаем на столько точек.
const BOLD := {"tamarisk": 2, "broom": 2, "pine": 1}


func _init() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var failed := 0
	if only == "" or only == "land":
		failed += _tiles(LAND, "res://assets/terrain/", LAND_SIZE)
	if only == "" or only == "stones":
		failed += _tiles(STONES, "res://assets/terrain/", STONE_SIZE)
	if only == "" or only == "bark":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/flora/bark/"))
		failed += _tiles(BARK, "res://assets/flora/bark/", BARK_SIZE)
	if only == "" or only == "leaves":
		failed += _leaves()
	quit(1 if failed > 0 else 0)


func _load(file: String) -> Image:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(SRC + file)) != OK:
		print("ОШИБКА: не читается %s%s" % [SRC, file])
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Бесшовные картинки: края сшиваются, размер приводится к нужному.
func _tiles(table: Dictionary, out: String, size: int) -> int:
	var failed := 0
	for key: String in table:
		var img := _load(table[key])
		if img == null:
			failed += 1
			continue
		img = Art._seamless(Art._seamless(img, true), false)
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		var tone: Array = TONE.get(key, BARK_TONE if table == BARK else [])
		if not tone.is_empty():
			img.adjust_bcs(tone[0], tone[1], tone[2])
		if table == BARK:
			var mean := img.duplicate() as Image
			mean.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			var light := mean.get_pixel(0, 0).get_luminance()
			if light > 0.01:
				img.adjust_bcs(BARK_LIGHT / light, 1.0, 1.0)
		img.save_png(out + key + ".png")
		print("%s%s.png готова" % [out, key])
	return failed


## Общий лист листвы. У каждой породы картинка 2×2 веточки (у пальмы — две ветви одна
## над другой); каждая веточка вырезается по своей четверти, обрезается по краям и
## ставится в свою ячейку: низ — к нижнему краю, середина — по середине.
func _leaves() -> int:
	var names: Array = Flora.SPECIES.keys()
	var sheet := Image.create(SPRIG * 4, SPRIG * names.size(), false, Image.FORMAT_RGBA8)
	var failed := 0
	for row in names.size():
		var species: String = names[row]
		if not LEAVES.has(species):
			print("ОШИБКА: нет картинки листвы для %s" % species)
			failed += 1
			continue
		var img := _load(LEAVES[species])
		if img == null:
			failed += 1
			continue
		_clean(img)
		var w := img.get_width()
		var h := img.get_height()
		if species == "palm":
			# Ветвь пальмы занимает весь ряд: основание слева, конец справа.
			for k in 2:
				var frond := _crop(img.get_region(Rect2i(0, k * h / 2, w, h / 2)))
				if k == 0:
					frond.resize(SPRIG * 4 - 8, mini(SPRIG - 8, int(frond.get_height() * float(SPRIG * 4 - 8) / frond.get_width())), Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(frond, Rect2i(Vector2i.ZERO, frond.get_size()), Vector2i(4, row * SPRIG + (SPRIG - frond.get_height()) / 2))
			continue
		for k in 4:
			var quarter := img.get_region(Rect2i((k % 2) * w / 2, (k / 2) * h / 2, w / 2, h / 2))
			_drop_strays(quarter)
			var part := _crop(quarter)
			var scale := minf(float(SPRIG - 8) / part.get_width(), float(SPRIG - 6) / part.get_height())
			part.resize(maxi(1, int(part.get_width() * scale)), maxi(1, int(part.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
			for pass_no in int(BOLD.get(species, 0)):
				_bold(part)
			# Место крепления — самая нижняя строка веточки: её середину ставим на середину ячейки.
			var foot := _foot(part)
			var x := clampi(k * SPRIG + SPRIG / 2 - foot, k * SPRIG + 2, (k + 1) * SPRIG - part.get_width() - 2)
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, (row + 1) * SPRIG - part.get_height() - 2))
		print("листва %s готова" % species)
	_fill(sheet, names.size())
	sheet.fix_alpha_edges()
	sheet.save_png("res://assets/flora/leaves.png")
	print("res://assets/flora/leaves.png — %d×%d" % [sheet.get_width(), sheet.get_height()])
	return failed


## Убирает полупрозрачную дымку: точка либо лист, либо пусто.
func _clean(img: Image) -> void:
	var data := img.get_data()
	for i in data.size() / 4:
		if data[i * 4 + 3] < 96:
			data[i * 4 + 3] = 0
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


## Убирает чужие куски: от соседней веточки в четверть картинки иногда заходит край
## (цветок, лист). Такой кусок касается края четверти и мал рядом с самой веточкой.
func _drop_strays(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var total := 0
	for i in w * h:
		if data[i * 4 + 3] >= 128:
			total += 1
	var seen := PackedByteArray()
	seen.resize(w * h)
	var starts := PackedInt32Array()
	for x in w:
		starts.append(x)
		starts.append((h - 1) * w + x)
	for y in h:
		starts.append(y * w)
		starts.append(y * w + w - 1)
	var changed := false
	for start in starts:
		if seen[start] == 1 or data[start * 4 + 3] < 128:
			continue
		var blob := PackedInt32Array([start])
		seen[start] = 1
		var head := 0
		while head < blob.size():
			var at := blob[head]
			head += 1
			var x := at % w
			var y := at / w
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var to := ny * w + nx
				if seen[to] == 0 and data[to * 4 + 3] >= 128:
					seen[to] = 1
					blob.append(to)
		if blob.size() * 4 < total:
			for at in blob:
				data[at * 4 + 3] = 0
			changed = true
	if changed:
		img.set_data(w, h, false, Image.FORMAT_RGBA8, data)


## Утолщает рисунок на одну точку: прозрачная точка рядом с листом сама становится листом.
func _bold(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.get_data()
	var out := src.duplicate()
	for y in h:
		for x in w:
			var at := (y * w + x) * 4
			if src[at + 3] >= 128:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var from := (ny * w + nx) * 4
				if src[from + 3] >= 128:
					out[at] = src[from]
					out[at + 1] = src[from + 1]
					out[at + 2] = src[from + 2]
					out[at + 3] = 255
					break
	img.set_data(w, h, false, Image.FORMAT_RGBA8, out)


## Обрезка по краям веточки. Одинокие точки мусора на фоне не в счёт: край — там, где
## в строке (столбце) набирается хотя бы несколько непрозрачных точек.
func _crop(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var cols := PackedInt32Array()
	var rows := PackedInt32Array()
	cols.resize(w)
	rows.resize(h)
	var data := img.get_data()
	for y in h:
		for x in w:
			if data[(y * w + x) * 4 + 3] >= 128:
				cols[x] += 1
				rows[y] += 1
	var need := 4
	var x0 := 0
	while x0 < w and cols[x0] < need:
		x0 += 1
	var x1 := w - 1
	while x1 > x0 and cols[x1] < need:
		x1 -= 1
	var y0 := 0
	while y0 < h and rows[y0] < need:
		y0 += 1
	var y1 := h - 1
	while y1 > y0 and rows[y1] < need:
		y1 -= 1
	if x0 >= x1 or y0 >= y1:
		return img
	return img.get_region(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))


## Прозрачные точки красим средним цветом листвы своего ряда: иначе издали у кроны
## появляется чужая кайма (под прозрачностью у картинок ChatGPT лежит что попало).
func _fill(sheet: Image, rows: int) -> void:
	var w := sheet.get_width()
	var data := sheet.get_data()
	for row in rows:
		var sum := Vector3.ZERO
		var count := 0
		for i in range(row * SPRIG * w, (row + 1) * SPRIG * w):
			if data[i * 4 + 3] >= 128:
				sum += Vector3(data[i * 4], data[i * 4 + 1], data[i * 4 + 2])
				count += 1
		if count == 0:
			continue
		sum /= count
		for i in range(row * SPRIG * w, (row + 1) * SPRIG * w):
			if data[i * 4 + 3] < 128:
				data[i * 4] = int(sum.x)
				data[i * 4 + 1] = int(sum.y)
				data[i * 4 + 2] = int(sum.z)
				if data[i * 4 + 3] < 40:
					data[i * 4 + 3] = 0
	sheet.set_data(w, sheet.get_height(), false, Image.FORMAT_RGBA8, data)


## Где у веточки черенок: середина непрозрачных точек в нижних строках.
func _foot(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var sum := 0
	var count := 0
	for y in range(maxi(0, h - 6), h):
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				count += 1
	return sum / count if count > 0 else w / 2
