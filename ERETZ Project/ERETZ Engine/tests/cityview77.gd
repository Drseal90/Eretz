extends SceneTree
var h
var t
var cam
var tag="53"
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 26: await process_frame
	h=current_scene.road_lab
	h.rate=0
	print("RUN START ",h.port.snapshot())
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	tag="59"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	pass
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=104.
	h.land.focus(Vector2i(42,29),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	h.set_process(false)

	var o=h.land.orbit
	o.dist=o.DIST_MAX
	o.iso=true
	h.land._air.fog_enabled=false
	o.target=Vector3(41.,.4,31.)
	var path=ProjectSettings.globalize_path("user://overview77/")
	DirAccess.make_dir_recursive_absolute(path)
	var report=FileAccess.open(path+"positions.csv",FileAccess.WRITE)
	report.store_line("view,id,x,y,height")
	for a in 3:
		o.yaw=deg_to_rad([-60,52,168][a])
		o.tilt=deg_to_rad([36,58,32][a])
		if a==2:
			h.land._sun.rotation_degrees=Vector3(-25,117,0)
			h.land._sun.light_color=Color("ffcc95")
			h.land._sun.light_energy=.38
		h.land._sync_camera()
		t.update_range(true)
		for j in 4: await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		var start=Vector2i(frame.get_width()/2-446,frame.get_height()/2-310)
		frame.get_region(Rect2i(start,Vector2i(892,620))).save_png(path+"map%d.png"%a)
		frame.save_png(path+"full%d.png"%a)
		var low=10.
		var high=0.
		for c in t.nodes:
			var n=t.nodes[c]
			if n.rank<6: continue
			assert(n.lod==3 and n.reduced[1].visible)
			var height=n.reduced[1].mesh.get_aabb().end.y
			if n.rank==6: high=maxf(height,high)
			else: low=minf(height,low)
			var at=Vector2i(cam.unproject_position(n.global_position+Vector3.UP*height*.5).round())-start
			report.store_line("%d,%d,%d,%d,%.4f"%[a,100*n.rank+n.plan+1,at.x,at.y,height])
		assert(low>high)
	report.close()
	print("CITYVIEW DONE")
	quit()
