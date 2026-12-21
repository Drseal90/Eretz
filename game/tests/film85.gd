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
	o.iso=true
	o.target=Vector3(45.5,.53,69.5)
	o.dist=10.6/.535898
	o.tilt=deg_to_rad(41.)
	o.yaw=deg_to_rad(-24.)
	var dt=1./60.
	for j in 93: fleet.step(h,dt)
	for frame in 1020:
		if frame==150: fleet.toggle85(h)
		if frame==416:
			hydro.reset(h)
			wake.clear(h)
			fleet.pilot.place(s,Vector2(92.5,27.5))
			s.yaw=PI
			fleet.pilot.route(s,Vector2(92.5,18.5))
			o.yaw=deg_to_rad(78.)
			o.target=Vector3(91.4,.33,21.5)
			o.tilt=deg_to_rad(48.)
			o.dist=11.8/.535898
			for j in 130: fleet.step(h,dt)
		if frame==718:
			hydro.reset(h)
			wake.clear(h)
			fleet.pilot.place(town,Vector2(34.5,57.65))
			town.yaw=PI*.5
			port.step(h,20.)
			t.tick()
			port.ages[0]=2.8
			o.target=Vector3(34,.45,55.5)
			o.yaw=deg_to_rad(-24.)
			o.tilt=deg_to_rad(46.)
			o.dist=10./.535898
		if frame>=718:
			port.step(h,dt)
			port.animate(h)
		fleet.step(h,dt)
		land._sync_sea(dt,0.)
		land._sync_camera()
		if frame%20==0 or frame in [416,718]: t.update_range(true)
		land.water_reflection.sync(cam,land._sea_level+land.Sea3D.LIFT,land.sea.quality)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://hydro%04d.jpg"%frame,.966)
		if frame%150==0: print("FRAME ",frame)
	print("FILM 85 VERIFIED")
	quit()
