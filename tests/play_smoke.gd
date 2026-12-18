extends SceneTree
func _init(): call_deferred("test")
func test():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://menu36.png")
	var play=root.gui_get_focus_owner()
	if not play or play.name!="Play":
		quit(1)
		return
	for down in [true,false]:
		var click=InputEventMouseButton.new()
		click.position=play.get_global_rect().get_center()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		root.push_input(click,true)
	for i in 40: await process_frame
	if "--path-full" in OS.get_cmdline_user_args():
		var rt=current_scene.world3d.live
		for i in 950:
			if rt.output_mode==3 and rt.frames>20: break
			await process_frame
		print("Menu PT ",rt.output_mode," frames ",rt.frames," visible ",rt.display.visible," ",rt.folder)
		if rt.output_mode!=3 or not rt.display.visible: quit(2);return
	elif not ("--path-dlss" in OS.get_cmdline_user_args() or "--rt-gi" in OS.get_cmdline_user_args()):
		var land=current_scene.world3d
		current_scene._view_hint.visible=false
		for cam in [24,22,14]:
			current_scene._nature_camera(cam)
			for i in 50: await process_frame
			await RenderingServer.frame_post_draw
			if land.live.enabled or land.live.frames or land.rtx.enabled or land.rtx.ready or land.camera.cull_mask==0 or land.live.display.visible:
				quit(3)
				return
			if root.get_texture().get_image().save_png("user://base%d.png"%cam)!=OK: quit(4);return
			print("Nature ",cam," live frames ",land.live.frames," RTX ",land.rtx.enabled)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://Znakomstvo-36.png")
	var ok=current_scene.has_method("_nature_camera") and current_scene.world3d.nature_mode and current_scene._viewing
	print("Play ",ok)
	quit(0 if ok else 1)