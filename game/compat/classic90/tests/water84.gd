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
	for j in 68: advance(.1)
	print("PACKETS ",wake.packets.size()," ",s.pos," ",port.ages)
	await shot("ship84",s.pos-Vector3(2,0,0),11.)
	var im=wake.target.get_texture().get_image()
	im.save_png("user://wavefield.png")
	var crest=0.
	var trough=0.
	var bubbles=0.
	for y in range(1470,1590):
		for x in range(930,1190):
			var pix=im.get_pixel(x,y)
			crest=maxf(crest,pix.r-pix.g)
			trough=maxf(trough,pix.g-pix.r)
			bubbles=maxf(bubbles,pix.b)
	print("FIELD ",crest," ",trough," ",bubbles)
	assert(crest>.07 and trough>.07 and bubbles>.1)
	assert(wake.packets.any(func(a):return a[5]==2.))
	assert(wake.packets.any(func(a):return a[5]==1.))
	land.sea.quality=0
	land._sync_sea(0.,0.)
	await shot("simple84",s.pos-Vector3(2,0,0),11.)
	assert(land._sea_mats[true].get_shader_parameter("wake_live84"))
	land.sea.quality=2
	land._sync_sea(0.,0.)
	await shot("raft84",port.hulls[0][0].position,8.)
	fleet.pilot.route(s,Vector2(60.5,88.5))
	for j in 25: advance(.1)
	await shot("turn84",s.pos-Vector3(1,0,2),12.)
	s.course.clear()
	port.closed81=true
	var fixed=wake.packets[0][2]
	fleet.step(h,0.)
	assert(wake.packets[0][2]==fixed)
	for j in 14: fleet.step(h,.1)
	await shot("stopped84",s.pos-Vector3(1,0,2),12.)
	for j in 65: fleet.step(h,.1)
	assert(wake.packets.is_empty() and not wake.active)
	await shot("calm84",s.pos-Vector3(1,0,2),12.)
	# Vertical bobbing, a save/load jump and a stationary hull must not add energy.
	wake.clear(h)
	wake.trace(0,Vector3.ZERO,.016,false)
	wake.trace(0,Vector3.UP,.016,false)
	wake.trace(0,Vector3(48,0,75),.016,false)
	assert(wake.packets.is_empty())
	var results=[]
	for fps in [30,60,120]:
		wake.clear(h)
		for j in range(fps*3+1): wake.trace(0,Vector3(1.7*j/fps,0,0),1./fps,false)
		results.append(wake.packets.size())
	var fast=wake.packets[0][4]
	wake.clear(h)
	for j in 181: wake.trace(0,Vector3(.46*j/60.,0,0),1./60.,false)
	print("SAMPLE COUNT ",results," SPEED RESPONSE ",fast," / ",wake.packets[0][4])
	assert(results==[33,33,33] and fast>wake.packets[0][4])
	wake.clear(h)
	print("WATER 84 VERIFIED")
	quit()

func advance(dt):
	h.game.weather._process(dt)
	h.land._sync_sea(dt,h.game.weather.rain())
	h.shelter.warning(h,dt)
	h.port.step(h,dt)
	h.homes.life.tick()
	h.shelter.update(h,dt)
	h.fleet.step(h,dt)

func shot(file,pos,width):
	var o=h.land.orbit
	o.iso=true
	o.target=pos
	o.dist=width/.535898
	o.tilt=deg_to_rad(46.)
	o.yaw=deg_to_rad(-22.)
	h.land._sync_camera()
	t.update_range(true)
	h.land.water_reflection.sync(cam,h.land._sea_level+h.land.Sea3D.LIFT,h.land.sea.quality)
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+file+".jpg",.97)
