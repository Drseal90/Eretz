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
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	tag="58"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://58-Intro.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=98.
	h.land.focus(Vector2i(42,29),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	var path=ProjectSettings.globalize_path("user://tour/")
	DirAccess.make_dir_recursive_absolute(path)
	var land=h.land
	var wind=land.wind
	land.sea_paused=false
	wind.fixed_power=.52
	wind.fixed_angle=.24
	cam.set_orthogonal(22.,.1,160)
	# View height, yaw, tilt. Ease each glide in and out.
	var shots=[
		[Vector3(40,.61,31),Vector3(44,.65,29),Vector3(54,-17,37),Vector3(31,-10,39)],
		[Vector3(38,.68,27),Vector3(43,.78,25),Vector3(13,23,43),Vector3(9.4,14,34)],
		[Vector3(67,.47,16),Vector3(69,.47,21),Vector3(16,-20,41),Vector3(7.8,-11,30)],
		[Vector3(28,.45,48.3),Vector3(29.34,.42,49.5),Vector3(5.36,25,31),Vector3(6.51,5,31)],
		[Vector3.ZERO,Vector3.ZERO,Vector3(5.4,-39,24),Vector3(4.4,-11,32)],
		[Vector3(45,.38,56.),Vector3(44,.53,56.),Vector3(9.3,21,36),Vector3(14.5,7,41)],
		[Vector3(43,.5,51),Vector3(41,.61,31),Vector3(23,-4,54),Vector3(57,-16,41)]]
	for i in 630:
		var j=i/90
		var u=(i%90)/89.
		var shot=shots[j]
		var blend=.43*u+.57*smoothstep(0.,1.,u)
		var center=shot[0].lerp(shot[1],blend)
		var pose=shot[2].lerp(shot[3],blend)
		h.port.step(h,1./30.)
		h.m.day=floori((.5+i/30.)/15.)
		h.elapsed=fmod(.5+i/30.,15.)
		land.rain_clock=2.+i/30.
		wind.step(1./30.,0.,0.,false,true)
		land._sync_sea(1./30.,0.)
		wind.apply(land._grass_mat)
		for mat in land._flora_mats.values(): wind.apply(mat)
		t.life.tick()
		if j==4: center=h.port.hulls[0][0].position+Vector3.UP*.42
		var a=deg_to_rad(pose.y)
		var b=deg_to_rad(pose.z)
		cam.size=pose.x
		cam.global_position=center+39*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		cam.look_at(center)
		await process_frame
		await RenderingServer.frame_post_draw
		var pic=root.get_texture().get_image()
		assert(pic.save_jpg(path+"%04d.jpg"%i,.968)==OK)
		if i%90==89: print("SCENE ",j+1)
	quit()
