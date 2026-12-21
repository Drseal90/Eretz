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
	h.rate=1
	h.rain89.selected=null
	var city=f.state.community
	f.university.choose(4)
	for j in 38: h.advance_sim109(1.)
	f.university.choose(0)
	for j in 7: h.advance_sim109(1.)
	f.street.focus(h,3)
	h.land.orbit.goal_dist=16.
	h.land.orbit.snap()
	for i in 5:
		if i==0: f.university.open()
		if i==1:
			f.university.close()
			f.street.focus(h,3)
		if i==2: f.community.open()
		if i==3:
			f.community.close()
			h.rain89.selected=f.cell_of(city.sites[3].worker)
		if i==4:
			h.rain89.selected=null
			for j in 40: h.advance_sim109(1.)
			f.university.build("guard")
			f.street.turn=1
			var c=Vector2i(36,19)
			f.input(h,c,f.index_of(c))
			f.community.close()
			f.street.focus(h,4)
		f.due=0.
		f.display109(h,.25)
		h.rain89.update(h,0.)
		h.rain89.net.tick(h,.25)
		for j in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Tech113_"+str(i)+".png"))
		print("TEST ",i," ",city.pay," ",city.spent)
	quit()
