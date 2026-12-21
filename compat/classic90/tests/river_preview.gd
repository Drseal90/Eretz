extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	game._nature_camera(14)
	for i in 8: await process_frame
	for j in 420:
		if j==60: game.weather.toggle_sandstorm()
		await RenderingServer.frame_post_draw
		if j%2==0:
			if root.get_texture().get_image().save_jpg(folder.path_join("valley%03d.jpg"%(j/2)),.87)!=OK:
				quit(1)
				return
	print("CLIP OK")
	quit()