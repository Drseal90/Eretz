extends SceneTree
func _init(): call_deferred("start")
func start():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 24: await process_frame
	for aa in [Viewport.MSAA_8X,Viewport.MSAA_4X]:
		root.msaa_3d=aa
		for i in [1,12,13,2]:
			game._nature_camera(i)
			for j in 18: await process_frame
			var start_us=Time.get_ticks_usec()
			for j in 100: await RenderingServer.frame_post_draw
			print("AA ",aa," view ",i," FPS ",roundi(100000000./(Time.get_ticks_usec()-start_us)))
	quit()
