extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	h.first90=0.
	var f=h.rain89.net.food
	var e=InputEventKey.new()
	e.pressed=true
	e.shift_pressed=true
	e.keycode=KEY_6
	h.set_process(false)
	h.rate=1
	f.trade.refresh(h)
	h.rain89.selected=null
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://frames109"))
	for j in 4:
		h.handle(e)
		h.rain89.net.timer=0.
		for i in 6: await process_frame
		for i in 72:
			h.advance_sim109(1./24.)
			f.display109(h,1./24.)
			h.rain89.net.tick(h,1./24.)
			await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.save_jpg(ProjectSettings.globalize_path("res://frames109/%04d.jpg"%(j*72+i)),.93)
			if i==37: im.save_png(ProjectSettings.globalize_path("res://../Street109_"+str(j)+".png"))
		print("TEST ",f.street.paths.size()," ",f.street.counts," ",h.hint.text)
	quit()
