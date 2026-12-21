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
	f.community.open()
	h.rain89.update(h,0.)
	h.rain89.net.tick(h,.25)
	f.street.focus(h,1)
	f.display109(h,.25)
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Build111.png"))
	f.community.close()
	f.label.hide()
	h.rain89.label.hide()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://frames111"))
	var frame=0
	for site in [1,0]:
		f.street.focus(h,site)
		for j in 320:
			h.advance_sim109(.125)
			var n=0
			for p in f.houses.values():
				var v=p.civic[1-site]
				if v.site==site and v.seat>=0: n+=1
			if n>=2 and city.sites[site].phase==.125: break
		h.land.orbit.goal_dist=4.8
		h.land.orbit.goal_target.y+=.19
		h.land.orbit.snap()
		for i in 8: await process_frame
		print("TEST start ",site," ",city.sites[site])
		for i in (156 if site==1 else 138):
			h.advance_sim109(1./40.)
			f.display109(h,1./40.)
			h.rain89.net.tick(h,.05)
			await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.save_jpg(ProjectSettings.globalize_path("res://frames111/%04d.jpg"%frame),.95)
			if i==44 or i==85: im.save_png(ProjectSettings.globalize_path("res://../Scene111_"+str(site)+"_"+str(i)+".png"))
			frame+=1
	print("TEST captured ",frame)
	quit()
