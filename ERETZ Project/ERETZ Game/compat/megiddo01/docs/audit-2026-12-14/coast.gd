extends SceneTree
func _init():
	var w=load("res://sim/map_file.gd").load_map("res://missions/etzion_gever")
	print(w.map_name," ",w.cell_size," ",w.ground.size()," ",w.climate)
	print(load("res://sim/save_game.gd").save(w,"res://coast.json"))
	quit()
