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
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	root.get_texture().get_image().save_png("user://Start.png")
	t.contact()
	print("HOUSES ",t.plots.size()," ROADS ",h.m.cells.size())
	h.draw_map()
	t.life.choose_home(t.SITES[4])
	t.life.close_up()
	h.land.orbit.snap()
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://54-Focus.png")
	h.land.orbit.goal_dist=34.
	h.land.focus(Vector2i(22,16),true)
	h.land.orbit.snap()
	for frame in 5: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	print("LIGHT ",h.land._sun.global_transform," energy ",h.land._sun.light_energy," seed ",h.w.seed_value)
	assert(t.plots.size()==7)
	for c in t.plots:
		var l=t.plots[c]
		print(l," ",c," ",t.nodes[c].position," style ",t.nodes[c].style)
		assert(c.y+t.size(l)==18)
	var path=ProjectSettings.globalize_path("user://reel/")
	DirAccess.make_dir_recursive_absolute(path)
	cam.set_orthogonal(1.6,.1,150)
	var land=h.land
	var wind=land.wind
	wind.fixed_power=.81
	wind.fixed_angle=.24
	# Four locked cameras and a continuous, fixed-rate wind field.
	var angles=[Vector3(14,16,1.62),Vector3(-13,23,2.63),Vector3(16,21,2.77),Vector3(-12,20,2.41)]
	var points=[Vector3(19.52,1.16,16.883),Vector3(15.5,.677,16.46),Vector3(26.96,1.45,15.63),Vector3(23.5,1.33,16.39)]
	var first
	for i in 360:
		var j=i/90
		var a=deg_to_rad(angles[j].x)
		var b=deg_to_rad(angles[j].y)
		cam.size=angles[j].z
		cam.global_position=points[j]+32*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		cam.look_at(points[j])
		h.elapsed=4.+i/60.
		land.rain_clock=2.+i/30.
		wind.step(1./30.,0.,0.,false,true)
		wind.apply(land._grass_mat)
		for mat in land._flora_mats.values(): wind.apply(mat)
		t.life.tick()
		await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		if i%90==0: first=hash(img.get_data())
		if i%90==72: assert(first!=hash(img.get_data()))
		assert(img.save_jpg(path+"%04d.jpg"%i,.977)==OK)
		if i%90==89: print("MOTION ",j+1," OK")
	quit()


