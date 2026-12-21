extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 36: await process_frame
	var h=current_scene.road_lab
	var sky=h.game.weather
	var air=h.game.wind
	assert(h.ready_map and h.land.sea.coupled81)
	if "--sand81" in OS.get_cmdline_user_args(): assert(sky.storm.manual)
	if "--squall81" in OS.get_cmdline_user_args(): assert(sky.sea_event)
	var e=InputEventKey.new()
	e.pressed=true
	for key in [KEY_BACKSLASH,KEY_T,KEY_BRACKETRIGHT,KEY_BRACKETLEFT]:
		e.keycode=key
		assert(h.handle(e))
	assert(air.fixed_power==0. and not is_nan(air.fixed_angle))
	e.keycode=KEY_G
	assert(h.handle(e) and sky.storm.manual)
	e.keycode=KEY_T
	e.shift_pressed=true
	assert(h.handle(e) and sky.sea_event and not sky.storm.manual)
	h.weather81("reset")
	assert(not sky.sea_event and is_nan(air.fixed_angle) and is_nan(air.fixed_power))
	var s=h.land.sea
	s.amp=1.65
	var port=h.port
	port.count=2
	port.queued=0
	port.ages=[3.,5.]
	port.step(h,30.)
	assert(port.closed81 and port.ages==[12.,12.])
	var trips=port.trips.duplicate()
	s.amp=1.19
	port.step(h,3.)
	assert(port.closed81 and port.trips==trips and port.ages==[12.,12.])
	s.amp=.64
	sky._dust=0.
	port.step(h,2.)
	assert(not port.closed81 and port.ages[0]>12.)
	air.fixed_power=.94
	sky.force="dust"
	sky.soil_wet=1.
	for j in 240: sky._process(1./60.)
	var damp=sky.dust()
	sky.soil_wet=0.
	for j in 240: sky._process(1./60.)
	print("SAND WET ",damp," DRY ",sky.dust())
	assert(damp<sky.dust()*.55)
	sky.force="rain"
	for j in 300: sky._process(1./60.)
	assert(sky.dust()<.06)
	h.land.sea_paused=true
	var fixed=s.cycles81
	h.land._sync_sea(.25,0.)
	assert(s.cycles81==fixed)
	print("CONTROLS FERRIES PAUSE VERIFIED")
	quit()
