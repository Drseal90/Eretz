extends SceneTree
## Готовит ресурсы моря (ERETZ Water Engine — Aqua Splash) из набора руководителя.
## Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/prepare_sea.gd
## затем --import.
##
## Набор ищется в assets/from_chatgpt/water/aqua_splash/, а если его там нет — в папке
## ERETZ_Water_Claude_Code_Developer_Kit/ (как его прислал руководитель). Исходные файлы
## не меняются: девять картинок и metadata.json копируются как есть в assets/water/sea/,
## после чего набор проверяется (размеры, разрядность, вид точки, число волн).

const SeaAssets = preload("res://view/sea_assets.gd")

const SOURCES := [
	"res://assets/from_chatgpt/water/aqua_splash/",
	"res://ERETZ_Water_Claude_Code_Developer_Kit/assets/from_chatgpt/water/aqua_splash/",
]
## В наборе картинки лежат по подпапкам.
const FOLDERS := ["textures", "animation", ""]


func _init() -> void:
	var from := ""
	for dir: String in SOURCES:
		if FileAccess.file_exists(dir.path_join(SeaAssets.META)):
			from = dir
			break
	if from == "":
		print("МОРЕ: набор не найден. Искал: %s" % ", ".join(SOURCES))
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SeaAssets.DIR))
	var names := [SeaAssets.META]
	for key: String in SeaAssets.FILES:
		names.append(SeaAssets.FILES[key]["file"])
	var copied := 0
	for name: String in names:
		for folder: String in FOLDERS:
			var src: String = from.path_join(folder).path_join(name)
			if FileAccess.file_exists(src):
				if DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(SeaAssets.DIR.path_join(name))) == OK:
					copied += 1
				break
	var checked: Dictionary = SeaAssets.check()
	print("МОРЕ: набор из %s, скопировано файлов: %d из %d" % [from, copied, names.size()])
	for key: String in checked["files"]:
		var info: Dictionary = checked["files"][key]
		if info["ok"]:
			print("  %s: %d×%d, %d разрядов, вид точки %d, %s" % [SeaAssets.FILES[key]["file"], info["width"], info["height"], info["bits"], info["kind"], SeaAssets.FILES[key]["space"]])
	if checked["ok"]:
		print("МОРЕ: набор в порядке (волн в metadata.json: %d). Теперь выполните --import." % checked["meta"]["modes"].size())
	else:
		print("МОРЕ: замечания:\n  " + "\n  ".join(checked["problems"]))
	quit(0 if checked["ok"] else 1)
