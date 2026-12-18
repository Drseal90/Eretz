extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(24)
	var live=land.live
	for j in 750:
		if live.active or live.failed: break
		await process_frame
	print("RT ",live.active," ",live.folder)
	if not live.active: quit(2);return
	var failed=0
	for mode in [0,1,2,3,0]:
		if mode!=live.requested_mode:
			var e=InputEventKey.new()
			e.pressed=true
			e.keycode=KEY_F6
			e.ctrl_pressed=true
			root.push_input(e,true)
		for j in 550:
			if live.output_mode==mode or live.failed: break
			await process_frame
		if live.output_mode!=mode:
			print("wrong mode ",mode," got ",live.output_mode," failed ",live.failed)
			failed+=1
			break
		for i in 10: await process_frame
		for cam in ([24,22,2,14] if mode==3 else [24]):
			game._nature_camera(cam)
			var n=live.frames
			var stamp=Time.get_ticks_msec()
			var drawn=0
			while drawn<64 or (live.frames-n<(75 if mode==3 else 18) and drawn<850):
				drawn+=1
				await process_frame
			var elapsed=(Time.get_ticks_msec()-stamp)/1000.
			print("mode ",mode," cam ",cam," seconds ",elapsed," path hz ",(live.frames-n)/elapsed," screen fps ",drawn/elapsed)
			if mode==3 and (land.camera.cull_mask!=0 or live.display.material!=null or live.display.texture.get_size()!=Vector2(1920,1080)): failed+=1
			if mode!=3 and land.camera.cull_mask==0: failed+=1
			if live.frames-n<2: failed+=1
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			shot.save_png(folder.path_join("pt%d_%d.png"%[mode,cam]))
			if mode: live.display.texture.get_image().save_png(folder.path_join("raw%d_%d.png"%[mode,cam]))
			else: live.indirect.get_image().save_png(folder.path_join("gi.png"))
	print(FileAccess.get_file_as_string(live.folder+".log").right(750))
	print("FAILURES ",failed)
	quit(failed)