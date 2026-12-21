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

	var land=h.land
	var sky=h.game.weather
	sky.set_process(false)
	land.nature_paused=false
	land.sea_paused=false
	sky.end_demo()
	sky.force="calm"
	sky.storm.clear()
	sky.soil_wet=0.
	var fleet=h.fleet
	var port=h.port
	var s=fleet.ships[0]
	var wake=fleet.wake84
	wake.clear(h)
	h.rate=1
	var hydro=fleet.hydro
	assert(hydro.available)
	var town=fleet.ships[1]
	h.game.wind.fixed_power=0.
	for j in 230:
		sky._process(.1)
		land._sync_sea(.1,0.)
	var o=land.orbit
	s.auto=false
	fleet.pilot.place(s,Vector2(38.5,70.5))
	fleet.pilot.place(town,Vector2(45.5,68.45))
	town.yaw=PI*.5
	hydro.reset(h)
	for j in 15: fleet.step(h,1./60.)
	assert(hydro.tilt(1)==Vector3.ZERO)
	assert(fleet.pilot.route(s,Vector2(53.5,70.5)))
	var peak=Vector3.ZERO
	var captured=false
	for j in 574:
		fleet.step(h,1./60.)
		var q=hydro.tilt(1).abs()
		peak=peak.max(q)
		if j==120: print("BEFORE ",peak)
		if j==340:
			await shot("pass85",Vector3(45.5,.55,69.5),11.)
			fleet.toggle85(h)
			await shot("field85",Vector3(45.5,.55,69.5),11.)
		if j==430:
			await shot("after85",Vector3(45.5,.55,69.5),11.)
	print("PASSING SHIP heave ",peak.x," pitch ",rad_to_deg(peak.y)," roll ",rad_to_deg(peak.z))
	assert(peak.z>.001 and peak.x>.0005 and peak.y>.0001)
	var old=hydro.tilt(1)
	fleet.step(h,0.)
	assert(hydro.tilt(1)==old)
	hydro.reset(h)
	wake.clear(h)
	s.course.clear()
	fleet.pilot.place(s,Vector2(92.5,27.5))
	assert(fleet.pilot.route(s,Vector2(92.5,18.5)))
	var echo=0.
	for j in 343:
		fleet.step(h,1./48.)
		if j>170: echo=maxf(echo,absf(hydro.height(Vector2(90.65,19.5))))
	o.yaw=deg_to_rad(62.)
	await shot("cliff85",Vector3(91,.3,21),13.)
	print("CAPE ",echo)
	assert(echo>.00005)
	hydro.reset(h)
	wake.clear(h)
	port.step(h,20.)
	t.tick()
	fleet.pilot.place(town,Vector2(34.5,57.65))
	peak=Vector3.ZERO
	for j in 350:
		port.step(h,1./48.)
		port.animate(h)
		fleet.step(h,1./48.)
		peak=peak.max(hydro.tilt(1).abs())
		if j==194: await shot("ferry85",Vector3(34,.5,55.5),10.)
	print("PASSING RAFT ",peak)
	assert(peak.length()>.0005)
	print("HYDRO 85 VERIFIED")
	quit()

func shot(file,pos,width):
	var o=h.land.orbit
	o.iso=true
	o.target=pos
	o.dist=width/.535898
	o.tilt=deg_to_rad(46.)
	if file!="cliff85": o.yaw=deg_to_rad(11.)
	h.land._sync_camera()
	t.update_range(true)
	h.land.water_reflection.sync(cam,h.land._sea_level+h.land.Sea3D.LIFT,h.land.sea.quality)
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+file+".jpg",.97)
