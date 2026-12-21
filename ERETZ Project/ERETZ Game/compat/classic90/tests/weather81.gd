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
	var path=ProjectSettings.globalize_path("user://weather81/")
	DirAccess.make_dir_recursive_absolute(path)
	var movie="--movie" in OS.get_cmdline_user_args()
	var land=h.land
	var sea=land.sea
	var air=land.wind
	var sky=h.game.weather
	assert(air==h.game.wind and sky.air==air)
	sky.set_process(false)
	land.nature_paused=false
	land.sea_paused=false
	sky.end_demo()
	sky.force="calm"
	sky.storm.clear()
	sky.soil_wet=0.
	var table=FileAccess.open(path+"weather.csv",FileAccess.WRITE)
	table.store_line("stage,seconds,power,direction,wave,foam,rain,dust,closed,travel")
	var frames=0
	for phase in ["calm","breeze","reverse","sand","clear","storm","swell","rest"]:
		var seconds={"calm":32,"breeze":15,"reverse":17,"sand":24,"clear":17,"storm":26,"swell":14,"rest":28}[phase]
		match phase:
			"calm": air.fixed_angle=0.;air.fixed_power=0.
			"breeze": air.fixed_power=.51
			"reverse": air.fixed_angle=PI
			"sand": air.fixed_angle=NAN;h.weather81("sand")
			"clear": h.weather81("sand")
			"storm": h.weather81("sea")
		var inland=phase in ["sand","clear"]
		o.target=Vector3(34.,.65,29.) if inland else Vector3(89.25,.24,22.5)
		o.dist=(33. if inland else 12.)/.535898
		o.tilt=deg_to_rad(36.)
		o.yaw=deg_to_rad(-61. if inland else 69.)
		land._sync_camera()
		t.update_range(true)
		land.water_reflection.sync(cam,land._sea_level+land.Sea3D.LIFT,sea.quality)
		var at_dock=false
		var fps=60 if movie else 30
		for i in seconds*fps:
			var dt=1./fps
			sky._process(dt)
			land._sync_sea(dt,sky.rain())
			h.port.step(h,dt)
			if h.port.closed81 and h.port.count>0:
				at_dock=true
				for age in h.port.ages: at_dock=at_dock and is_zero_approx(fposmod(age,h.port.LEG))
			if i%fps==fps-1:
				table.store_line(str(phase,",",i/fps+1,",",air.power,",",rad_to_deg(air.angle),",",sea.amp,",",sea.foam,",",sky.rain(),",",sky.dust(),",",int(h.port.closed81),",",sky.storm.front))
			var capture=i==seconds*fps-1 or (phase=="sand" and i==13*fps)
			var live=movie and ((phase=="calm" and i>=29*fps) or (phase=="breeze" and i>=12*fps) or (phase=="sand" and i>=8*fps and i<18*fps) or (phase=="storm" and i>=14*fps and i<21*fps))
			if not capture and not live: continue
			land._sync_mountains(dt,sky.rain())
			land.rain_clock+=dt
			land._sea_mats[land._sea_low].set_shader_parameter("rain_event",Vector2(land.rain_clock,sky.rain()))
			land._sun.light_energy*=.86
			land._sync_sea(0.,sky.rain())
			for mat in land._flora_mats.values(): air.apply(mat)
			for f in (1 if live else 3): await process_frame
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			if capture: frame.save_jpg(path+("front" if phase=="sand" and i==13*fps else phase)+".jpg",.97)
			if live:
				frame.save_jpg(path+"movie%04d.jpg"%frames,.95)
				frames+=1
				if frames%180==0: print("MOVIE ",frames)
		print("STATE ",phase," wind ",air.power," wave ",sea.amp," rain ",sky.rain()," sand ",sky.dust()," closed ",h.port.closed81," spray ",land.surf80.multimesh.visible_instance_count)
		if phase=="calm": assert(sea.amp<.05 and land.surf80.multimesh.visible_instance_count==0)
		if phase=="reverse": assert(cos(sea.heading+sea.WAVE_ANGLE)<-.9)
		if phase=="sand": assert(sky.dust()>.56 and h.port.closed81)
		if phase=="clear": assert(sky.dust()<.04 and not h.port.closed81)
		if phase=="storm": assert(sky.rain()>.9 and sea.amp>1.45 and h.port.closed81)
		if phase=="swell": print("IN PORT ",h.port.ages)
		if phase=="rest": assert(h.port.ages[0]>h.port.LEG and sea.amp<.08 and not h.port.closed81 and not sky.sea_event)
	table.close()
	print("WEATHER VERIFIED ",frames)
	quit()
