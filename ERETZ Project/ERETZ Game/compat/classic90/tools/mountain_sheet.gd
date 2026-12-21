extends SceneTree
## Служебный лист фотографий гор: все снимки из assets/mountains мелко на одном листе,
## с номерами, чтобы их можно было просмотреть разом. Оригиналы только читаются.
## Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/mountain_sheet.gd -- --out=<папка>
## Ключи: --side=<сторона миниатюры>, --cols=<в ряд>, --from=<с какого>, --count=<сколько>.

var DIR := "res://assets/mountains/"
var LIKE := ""


func _init() -> void:
	var out := "user://"
	var side := 400
	var cols := 4
	var from := 0
	var count := 1000
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--side="):
			side = int(arg.trim_prefix("--side="))
		elif arg.begins_with("--cols="):
			cols = int(arg.trim_prefix("--cols="))
		elif arg.begins_with("--from="):
			from = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--dir="):
			DIR = arg.trim_prefix("--dir=")
		elif arg.begins_with("--like="):
			LIKE = arg.trim_prefix("--like=")
		elif arg.begins_with("--count="):
			count = int(arg.trim_prefix("--count="))
	var names := []
	for name: String in DirAccess.get_files_at(ProjectSettings.globalize_path(DIR)):
		if name.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"] and (LIKE == "" or name.contains(LIKE)):
			names.append(name)
	names.sort()
	names = names.slice(from, from + count)
	var rows := ceili(names.size() / float(cols))
	var sheet := Image.create(cols * side, rows * side, false, Image.FORMAT_RGB8)
	for i in names.size():
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR.path_join(names[i])))
		if img == null:
			continue
		img.convert(Image.FORMAT_RGB8)
		print("%02d %s %d×%d" % [from + i, names[i], img.get_width(), img.get_height()])
		var k := float(side - 4) / maxi(img.get_width(), img.get_height())
		img.resize(maxi(int(img.get_width() * k), 1), maxi(int(img.get_height() * k), 1), Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % cols) * side + 2, (i / cols) * side + 2))
	var path := out.path_join("sheet_%02d.jpg" % from)
	sheet.save_jpg(path, 0.85)
	print("Лист: %s" % path)
	quit()
