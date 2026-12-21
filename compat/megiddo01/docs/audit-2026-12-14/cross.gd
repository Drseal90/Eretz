extends SceneTree
const World=preload("res://sim/world.gd")
const Save=preload("res://sim/save_game.gd")
func _init():
	var w=World.new()
	w.setup(16,16)
	var path="res://v%d.json"%w.SAVE_VERSION
	print("write ",path," ",Save.save(w,path))
	for n in [7,8]:
		var f="res://v%d.json"%n
		if FileAccess.file_exists(f):
			print("reader=",w.SAVE_VERSION," file=",n," loaded=",Save.load_world(f)!=null)
	quit()
