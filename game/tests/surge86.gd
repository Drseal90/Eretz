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
	var st=fleet.storm86
	var o=land.orbit
	var movie="--movie86" in OS.get_cmdline_user_args()
	var frame=0
	o.iso=true
	s.auto=false
	fleet.pilot.place(fleet.ships[1],Vector2(41.,80.))
	var max_spray=0
	var apex=0.
	for view in 2:
		h.weather81("reset")
		h.weather81("sea")
		h.game.wind.fixed_angle=PI
		o.yaw=deg_to_rad(-58. if view==0 else 80.)
		o.tilt=deg_to_rad(17. if view==0 else 34.)
		o.dist=(6.8 if view==0 else 9.)/.535898
		o.target=Vector3(70,.4,75) if view==0 else Vector3(91,.37,20.5)
		hydro.reset(h)
		st.reset(h)
		wake.clear(h)
		s.phase="sail"
		s.yaw=PI
		s.hp=100.
		s.timer=0.
		s.waited=0.
		fleet.pilot.place(s,Vector2(73.,75.) if view==0 else Vector2(93.4,20.5))
		for j in 101:
			sky._process(.1)
			land._sync_sea(.1,sky.rain())
		var dt=1./60.
		for j in 420:
			sky._process(dt)
			land._sync_sea(dt,sky.rain())
			fleet.step(h,dt)
			max_spray=maxi(max_spray,st.spray.size())
			apex=maxf(apex,absf(fleet.visuals[0].rotation.z))
			if view==0: o.target=Vector3(s.pos.x,.6,s.pos.z)
			if j%60==0: print("STEP ",view," ",j," ",s.phase," ",s.pos," ",st.peak," ",st.hits," ",st.rock_hits," ",st.spray.size())
			var still=j in [60,79,91,110,221,235,254,292]
			if not movie and not still: continue
			land._sync_camera()
			if still or j%30==0: t.update_range(true)
			land.water_reflection.sync(cam,land._sea_level+land.Sea3D.LIFT,land.sea.quality)
			for k in (1 if movie else 3): await process_frame
			await RenderingServer.frame_post_draw
			var image=root.get_texture().get_image()
			if still: image.save_jpg("user://surf%d-%d.jpg"%[view,j],.97)
			if movie:
				image.save_jpg("user://roll%04d.jpg"%frame,.965)
				frame+=1
		var stopped=st.time
		fleet.step(h,0.)
		assert(stopped==st.time)
	print("METRICS ",st.peak," hits ",st.hits," rocks ",st.rock_hits," drops ",max_spray," roll ",rad_to_deg(apex))
	assert(st.hits>0 and st.rock_hits>0 and st.peak.y>.02 and st.peak.z>.1 and st.peak.w>.05 and max_spray>100)
	h.weather81("reset")
	land.sea.amp=0.
	for j in 48: fleet.step(h,.1)
	assert(st.zones.count(null)==8 and st.spray.is_empty())
	print("SURGE 86 VERIFIED ",frame)
	quit()
