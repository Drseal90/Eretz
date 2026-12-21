extends SceneTree
func _init():
	var io=load("res://sim/save_game.gd")
	var w=io.load_world("res://coast.json")
	print("loaded=",w!=null)
	if w!=null:
		print("resaved=",io.save(w,"res://back.json"))
		for k in ["climate","ground","cell_size","map_name"]:
			print(k," persisted ",w.to_dict().has(k))
	quit()
