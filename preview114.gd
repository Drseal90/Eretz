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
	f.university.choose(12)
	for j in 33: h.advance_sim109(1.)
	f.university.choose(14)
	for i in 6:
		if i<2:
			var idx=4+i
			f.street.focus(h,idx)
			h.land.orbit.goal_dist=6.25
			h.land.orbit.snap()
			for j in 100:
				h.advance_sim109(.25)
				if city.sites[idx].phase>=1.2 and city.sites[idx].phase<2.2 and f.houses.values().filter(func(p):return p.civic[3].site==idx and p.civic[3].seat>=0).size()>=2: break
		if i==2:
			f.community.open()
			f.community.scroll.set_deferred("scroll_vertical",999)
		if i>=3:
			f.community.close()
			f.street.focus(h,3)
			h.land.orbit.goal_dist=18.
			h.land.orbit.snap()
			f.university.open()
			f.university.switch_branch(i-3)
		f.due=0.
		f.display109(h,.25)
		h.rain89.update(h,0.)
		h.rain89.net.tick(h,.25)
		for j in 8: await process_frame
		f.street.update(h,f)
		f.trade.badge.hide()
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../City114_"+str(i)+".png"))
		print("TEST ",i," ",city.pay," ",city.spent)
	quit()
