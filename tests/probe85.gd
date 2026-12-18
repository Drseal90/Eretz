extends SceneTree
func _init():
	if not ClassDB.class_exists("EretzBasin85"): print(GDExtensionManager.load_extension("res://hydro85/basin85.gdextension"))
	var data=PackedFloat32Array()
	data.resize(576*576)
	var result=ClassDB.class_call_static("EretzBasin85","solve",data)
	print("PROBE ",result[0]," original ",data[0])
	quit()
