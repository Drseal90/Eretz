extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	var id=f.index_of(Vector2i(24,26))
	var b=f.buildings[id]
	var e=InputEventKey.new()
	e.pressed=true
	e.shift_pressed=true
	e.keycode=KEY_0
	h.rain89.handle(h,e)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Map103.png"))
	h.set_process(false)
	h.hide()
	var layer=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=120
	var title=Label.new()
	layer.add_child(title)
	title.position=Vector2(34,32)
	title.add_theme_font_size_override("font_size",24)
	title.add_theme_color_override("font_color",Color("ffebc5"))
	var style=StyleBoxFlat.new()
	style.bg_color=Color("272022ee")
	style.set_corner_radius_all(9)
	for edge in 4: style.set_content_margin(edge,14)
	title.add_theme_stylebox_override("normal",style)
	var o=h.land.orbit
	b.processing=0.
	var folder=ProjectSettings.globalize_path("res://../../../work/loom103/")
	DirAccess.make_dir_recursive_absolute(folder)
	for i in 680:
		f.tick(h,.05,.05)
		h.rain89.update(h,.05)
		if (i+1)%300==0:
			f.advance(h)
			h.homes.life.advance()
		title.text="ТКАЦКАЯ   /   "+f.Weaver.status(b)
		if b.sent102: title.text="ТКАЦКАЯ   /   В лавку отправлено  ×  "+str(b.sent102)
		o.goal_target=f.models[id].to_global(Vector3(0,.24,.20+.28*smoothstep(445.,552.,i)))
		o.goal_yaw=f.models[id].rotation.y-1.29+.073*sin(i*.012)
		o.goal_tilt=.62
		o.goal_dist=5.82-.89*sin(PI*i/480.)
		o.snap()
		
		
		await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.save_jpg(folder+"%04d.jpg"%i,.93)
		if i%50==0: print("TEST ",i," ",title.text)
	quit()
