extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var t=current_scene.road_lab.rain89.net.food.tour
	t.toggle()
	t.play=false
	t.select_row(0)
	t.show_step(5)
	t.stage.animate(.28)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Atlas99.png"))
	var grid=Image.create(3*492,4*315,false,Image.FORMAT_RGB8)
	var targets=["reap","mill","bake","press","pot","loom","milk","trade","catch","boil","light","build"]
	for j in targets.size():
		var key=targets[j]
		for i in t.data.rows.size():
			var a=t.data.rows[i]
			if key in a.path:
				t.select_row(i)
				t.show_step(a.path.find(key))
				break
		t.stage.animate(.79 if key=="build" else .34)
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		var img=t.screen.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(492,315,Image.INTERPOLATE_LANCZOS)
		grid.blit_rect(img,Rect2i(0,0,492,315),Vector2i(j%3*492,j/3*315))
	grid.save_png(ProjectSettings.globalize_path("res://../Stages99.png"))
	print("TEST preview done")
	quit()
