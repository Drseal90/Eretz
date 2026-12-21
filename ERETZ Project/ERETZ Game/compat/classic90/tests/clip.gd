extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(22)
	var live=land.live
	for i in 250:
		if live.active or live.failed: break
		await process_frame
	print("RT ",live.active," ",live.folder," items ",live.items.size())
	if not live.active: quit(2);return
	game.weather.force="rain"
	for j in 90: await process_frame
	var failed=0
	for cam in [22,24]:
		game._nature_camera(cam)
		for j in 18: await process_frame
		for i in 96:
			await process_frame
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			if shot.save_jpg(folder.path_join("take%d_%03d.jpg"%[cam,i]),.9)!=OK: failed+=1
		print(cam," frames ",live.frames," dynamic ",live.active)
		if not live.active: failed+=1
	game.weather.force="calm"
	var previous=land.saturation
	for i in 132: await process_frame
	print("Drying ",previous," -> ",land.saturation)
	if land.saturation>=previous: failed+=1
	print("FAILURES ",failed)
	quit(failed)