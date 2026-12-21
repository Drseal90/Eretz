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
	h.game.wind.fixed_power=.28
	for j in 260:
		sky._process(.1)
		land._sync_sea(.1,0.)
	port.step(h,20.)
	t.tick()
	s.auto=false
	fleet.pilot.place(s,Vector2(47,76))
	fleet.pilot.route(s,Vector2(74.5,76.5))
	var o=land.orbit
	o.iso=true
	o.yaw=deg_to_rad(-29.)
	o.tilt=deg_to_rad(37.)
	o.dist=9.6/.535898
	for i in 315: advance(1./60.)
	var dt=1./60.
	for frame in 720:
		if frame==120: fleet.pilot.route(s,Vector2(61.5,87.5))
		if frame==278: s.course.clear()
		if frame==390:
			port.ages[0]=2.2
			wake.clear(h)
			o.dist=6.5/.535898
			o.yaw=deg_to_rad(-33.)
			o.tilt=deg_to_rad(41.)
			for i in 76: advance(dt)
		advance(dt)
		if frame<390:
			o.target=s.pos+Vector3(-1.65,.49,-smoothstep(119.,237.,frame)*1.18)
			o.target.y=.5
		else:
			o.target=port.hulls[0][0].position+Vector3(-.6,0.,-.22)
			o.target.y=.28
		land._sync_camera()
		if frame%30==0: t.update_range(true)
		land.water_reflection.sync(cam,land._sea_level+land.Sea3D.LIFT,land.sea.quality)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://water%04d.jpg"%frame,.966)
		if frame%120==0: print("FRAME ",frame)
	print("FILM VERIFIED")
	quit()

func advance(dt):
	h.game.weather._process(dt)
	h.land._sync_sea(dt,h.game.weather.rain())
	h.shelter.warning(h,dt)
	h.port.step(h,dt)
	h.homes.life.tick()
	h.shelter.update(h,dt)
	h.fleet.step(h,dt)


