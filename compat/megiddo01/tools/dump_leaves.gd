extends SceneTree
## Сохраняет картинку листвы игры (view/flora.gd: лист веточек руководителя, а нет его —
## нарисованную программой) в файл
## blender/flora_leaves.png — её берёт питомник tools/blender/flora.py, чтобы модели
## деревьев в Blender были с той же листвой, что и в игре.
##
## Godot_Console.exe --headless --path . --script res://tools/dump_leaves.gd

func _init() -> void:
	var Flora = load("res://view/flora.gd")
	var sheet: Image = Flora.leaf_sheet()
	var path := "res://blender/flora_leaves.png"
	var result := sheet.save_png(path)
	print("Листва: %s — %d×%d, %s" % [path, sheet.get_width(), sheet.get_height(), error_string(result)])
	quit()
