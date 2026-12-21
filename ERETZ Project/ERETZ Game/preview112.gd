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
	for i in 21: h.advance_sim109(1.)
	for i in 3:
		if i==0:
			f.street.focus(h,1)
			f.community.open()
		if i==1:
			f.community.close()
			h.rain89.selected=f.cell_of(city.sites[1].worker)
			var o=h.land.orbit
			o.goal_target=Vector3(36,0,20)
			o.goal_dist=12.
			o.snap()
		if i==2:
			h.rain89.selected=null
			f.market.expanded=true
		f.due=0.
		f.display109(h,.25)
		h.rain89.update(h,0.)
		h.rain89.net.tick(h,.25)
		for j in 12: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Staff112_"+str(i)+".png"))
		print("TEST ",i," ",city.pay," ",city.spent)
	quit()
