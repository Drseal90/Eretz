extends SceneTree
func _init(): call_deferred("test")
func test():
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://menu20.png")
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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://Znakomstvo-20.png")
	var ok=current_scene.has_method("_nature_camera") and current_scene.world3d.nature_mode and current_scene._viewing
	print("Play ",ok)
	quit(0 if ok else 1)
