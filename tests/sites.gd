extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 25: await process_frame
	var h=current_scene.road_lab
	print("SITE ",h.w.width," ",h.w.height)
	for y in range(40):
		var line=""
		for x in range(60):
			var c=Vector2i(x,y)
			var q=h.homes.check(c,1,null)
			line+=("X" if q.error!="" else ("t" if h.w.index_of(c) in h.trees else "."))
		print("%02d " % y,line)
	quit()
