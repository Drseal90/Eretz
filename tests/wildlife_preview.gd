extends SceneTree
func _init(): call_deferred("run")
func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game._view_hint.visible=false
	var t=game.world3d.motion.time
	for shot in [12,10]:
		if shot==12: game.animal_camera()
		else: game.bird_camera()
		game.wind.fixed_power=.64
		for i in 45: await process_frame
		var initial=game.wind.flow
		for j in 96:
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			if img.save_jpg(folder.path_join("wind%d_%03d.jpg"%[shot,j]),.89)!=OK:
				quit(1)
				return
		print("WILDLIFE ",shot," ",game.wind.power," FLOW ",initial," -> ",game.wind.flow)
		if game.wind.flow==initial or game.world3d.motion.time<=t:
			quit(1)
			return
		game.pause_nature()
		for i in 3: await process_frame
		var state=[game.world3d.motion.time,game.wind.flow]
		for i in 10: await process_frame
		if state!=[game.world3d.motion.time,game.wind.flow]:
			print("PAUSE FAILED")
			quit(1)
			return
		game.pause_nature()
	print("WILDLIFE OK")
	quit()
