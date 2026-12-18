extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 30: await process_frame
	var h=current_scene.road_lab
	var t=h.homes
	print("SIZE ",h.w.width," ",h.w.height)
	for y in range(6,mini(39,h.w.height-1)):
		var line=""
		for x in range(mini(60,h.w.width)):
			var i=h.w.index_of(Vector2i(x,y))
			line+=("#" if h.w.terrain[i] in [t.T.SEA,t.T.WATER,t.T.SPRING,t.T.ROCK] or not h.w.is_free(Vector2i(x,y)) else ("T" if i in h.trees else "."))
		print(y," ",line)
	quit()
