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
	var stamp=Time.get_ticks_msec()
	var count=live.frames
	var first=live.atlas.get_image().get_data()
	for i in 62: await process_frame
	var sec=(Time.get_ticks_msec()-stamp)/1000.
	var last=live.atlas.get_image().get_data()
	var shadow=0
	var mirror=0
	for i in range(0,last.size(),4):
		if last[i]!=first[i]: mirror+=1
		if last[i+3]!=first[i+3]: shadow+=1
	print("seconds ",sec," frames ",live.frames-count," rt_hz ",(live.frames-count)/sec," fps ",62/sec," changed ",shadow," ",mirror)
	print(FileAccess.get_file_as_string(live.folder+".log").right(550))
	print("Gravel ",land.gravel_material!=null)
	for mode in ["calm","rain"]:
		game.weather.force=mode
		for i in (107 if mode=="rain" else 4): await process_frame
		print("weather ",mode," wet ",land.saturation," rain ",game.weather.rain())
		for cam in [22,24,2,14,23,0]:
			game._nature_camera(cam)
			for i in 14: await process_frame
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			img.save_png(folder.path_join(mode+str(cam)+".png"))
			print(cam," dynamic ",live.active)
	quit(0 if shadow and mirror else 1)