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
	var path=ProjectSettings.globalize_path("user://surf80/")
	DirAccess.make_dir_recursive_absolute(path)
	var movie="--movie" in OS.get_cmdline_user_args()
	var sea=h.land.sea
	print("SURF ",h.land.surf80.impacts.size()," amp ",sea.amp)
	assert(h.land.surf80.impacts.size()>0)
	for k in 2:
		var count=(576 if k==0 else 614) if movie else 5
		o.target=Vector3(88.8,.23,22.5) if k==0 else Vector3(11,.3,64.7)
		o.dist=(9.6 if k==0 else 12.6)/.535898
		o.tilt=deg_to_rad(33. if k==0 else 45.)
		o.yaw=deg_to_rad(69. if k==0 else -18.)
		h.land._sync_camera()
		t.update_range(true)
		for j in 4: await process_frame
		var maximum=0
		for i in count:
			sea.time=(i/60. if k==0 else i*51.2/count) if movie else ([0.,.45,1.03,1.61,2.25] if k==0 else [0.,12.8,25.6,38.4,51.2])[i]
			h.land._sync_sea(0.,0.)
			maximum=maxi(maximum,h.land.surf80.multimesh.visible_instance_count)
			await process_frame
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			if movie: frame.save_jpg(path+"shot%04d.jpg"%(i+576*k),.96)
			else: frame.save_png(path+"surf%d-%d.png"%[k,i])
			if i%120==0: print("SHOT ",k," ",i)
		print("SPRAY ",maximum)
		assert(maximum>0)
	if not movie:
		sea.quality=0
		h.land._sync_sea(0.,0.)
		for f in 4: await process_frame
	print("SURF DONE")
	quit()
