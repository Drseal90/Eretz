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
	root.get_texture().get_image().save_png("user://YT-Intro.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=98.
	h.land.focus(Vector2i(42,29),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	var path=ProjectSettings.globalize_path("user://yt/")
	DirAccess.make_dir_recursive_absolute(path)
	var land=h.land
	var wind=land.wind
	land.sea_paused=false
	wind.fixed_power=.52
	wind.fixed_angle=.24
	cam.set_orthogonal(22.,.1,160)
	# View height, yaw, tilt. Ease each glide in and out.
	var shots=[
		[Vector3(18.7,.84,16.4),Vector3(19.72,1.,14.86),Vector3(10.4,21,30),Vector3(7.6,8,26)],
		[Vector3(6.1,.47,23.83),Vector3(6.4,.45,23.38),Vector3(4.12,-32,26),Vector3(3.08,-22,23)],
		[Vector3(11.12,.46,28.3),Vector3(14.12,.55,27.67),Vector3(5.12,-13,31),Vector3(4.65,-5,26)],
		[Vector3(13,.84,36),Vector3(13,.83,36),Vector3(8.52,12,38),Vector3(9.35,45,57)],
		[Vector3(42.03,.61,24.79),Vector3(42.78,.6,24.38),Vector3(6.45,-26,37),Vector3(4.72,-13,29)],
		[Vector3(68,.46,21.3),Vector3(69.63,.44,20.94),Vector3(7.83,19,32),Vector3(6.46,8,26)],
		[Vector3(43,.37,52),Vector3(44,.37,55.4),Vector3(21,-9,49),Vector3(15,-17,42)]]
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
		if j==2: center=t.life.bazaar.walkers[0][0].position+Vector3(.24,.39,0.)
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


