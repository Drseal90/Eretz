extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	var f=h.rain89.net.food
	f.trade.refresh(h)
	h.first90=0.
	var e=InputEventKey.new()
	e.pressed=true
	e.shift_pressed=true
	e.keycode=KEY_6
	h.handle(e)
	h.rate=1
	for i in 18: h.advance_sim109(1.)
	for i in 3:
		if i==0:
			e.keycode=KEY_7
			h.handle(e)
		if i==1:
			h.handle(e)
			h.rain89.selected=Vector2i(10,18)
			f.selected=null
			e.keycode=KEY_6
			h.handle(e)
		if i==2:
			for j in 38: h.advance_sim109(1.)
			h.handle(e)
		f.due=0.
		f.display109(h,.25)
		h.rain89.update(h,0.)
		h.rain89.net.tick(h,.25)
		for frame in 10: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Study110_"+str(i)+".png"))
		print("TEST ",i," ",f.community.visible," ",f.state.community.used)
	quit()
