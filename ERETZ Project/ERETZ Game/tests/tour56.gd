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
	tag="56"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://56-Start.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=51.
	h.land.focus(Vector2i(17,22),true)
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
		[Vector3(16.9,.67,23.2),Vector3(17.5,.65,21.4),Vector3(25,-23,39),Vector3(20.4,-11,34)],
		[Vector3(8.51,.51,27.41),Vector3(11.24,.44,28.38),Vector3(4.54,-10,28),Vector3(4.06,-5,34)],
		[Vector3(6.15,.49,23.73),Vector3(6.41,.45,23.32),Vector3(3.72,-32,26),Vector3(3.05,-22,23)],
		[Vector3(28.31,.44,25.59),Vector3(28.61,.55,25.32),Vector3(3.87,26,31),Vector3(3.21,11,24)],
		[Vector3(15.2,.69,20.5),Vector3(15.85,.56,19.84),Vector3(6.7,-18,31),Vector3(6.,8,26)],
		[Vector3(19.9,.61,16.09),Vector3(17.1,.68,21.64),Vector3(10.5,4,25),Vector3(22.9,20,39)]]
	for i in 540:
		var shot=shots[i/90]
		var u=(i%90)/89.
		var blend=.43*u+.57*smoothstep(0.,1.,u)
		var center=shot[0].lerp(shot[1],blend)
		var pose=shot[2].lerp(shot[3],blend)
		var a=deg_to_rad(pose.y)
		var b=deg_to_rad(pose.z)
		cam.size=pose.x
		cam.global_position=center+43*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		cam.look_at(center)
		h.m.day=floori((.5+i/30.)/15.)
		h.elapsed=fmod(.5+i/30.,15.)
		land.rain_clock=2.+i/30.
		wind.step(1./30.,0.,0.,false,true)
		land._sync_sea(1./30.,0.)
		wind.apply(land._grass_mat)
		for mat in land._flora_mats.values(): wind.apply(mat)
		t.life.tick()
		await process_frame
		await RenderingServer.frame_post_draw
		var pic=root.get_texture().get_image()
		assert(pic.save_jpg(path+"%04d.jpg"%i,.977)==OK)
		if i%90==89: print("SCENE ",i/90+1)
	quit()
