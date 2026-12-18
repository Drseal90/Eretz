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
	var shelter=h.shelter
	h.slot="user://wreck-test.dat"
	port.step(h,20.)
	t.tick()
	for i in 30: advance(.1)
	assert(fleet.mesh.get_surface_count()==1 and s.hp==100.)
	await shot("ship",s.pos+Vector3.UP,7.)
	var stall=t.life.cached[["stall",0]]
	await shot("market",stall.position+Vector3.UP*.72,6.)
	h.weather81("sand")
	for i in 165: advance(.1)
	print("SAND ",shelter.sheltered," / ",shelter.total," stalls ",stall.get_node("Roofs").scale," HP ",s.hp)
	await shot("closed",stall.position+Vector3.UP*.72,6.)
	assert(shelter.sheltered==shelter.total and shelter.total>0 and shelter.folded==1. and s.hp==100.)
	h.weather81("reset")
	sky.force="calm"
	h.game.wind.fixed_power=0.
	for i in 250: advance(.1)
	assert(not shelter.active and shelter.folded==0. and stall.get_node("Furnishings").visible)
	var own=fleet.ships[1]
	var foreign=fleet.spawn(h,"Сидон",{"wood":4,"oil":5},s.angle+2.1)
	for pair in [[s,Vector2(66,80)],[own,Vector2(38,87)],[foreign,Vector2(86,80)]]:
		pair[0].auto=false
		fleet.pilot.place(pair[0],pair[1])
	var ages=port.ages.duplicate()
	var trips=port.trips.duplicate()
	h.weather81("sea")
	var captured=false
	for i in 360:
		advance(.1)
		if i%60==0: print("SEA ",i," amp ",land.sea.amp," hp ",s.hp," phase ",s.phase," shelter ",shelter.sheltered)
		if s.phase=="split" and s.timer>1.52 and not captured:
			captured=true
			await shot("break",s.pos+Vector3.UP*.48,7.)
		assert(port.closed81 and ages==port.ages and trips==port.trips)
	assert(captured and s.phase=="wreck" and own.phase=="wreck" and foreign.phase=="wreck")
	for i in 210: advance(.1)
	assert(not port.closed81 and port.ages!=ages)
	await shot("cargo",s.pos,5.)
	var wood=h.w.harvested.wood
	var stone=h.w.harvested.stone
	var money=h.w.treasury
	h.save()
	h.restore()
	t.tick()
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=cam.unproject_position(s.pos)
	print("CLICK ",click.position," visible ",h.visible)
	assert(h.handle(click))
	assert(not fleet.collect(h,click.position))
	assert(h.w.harvested.wood==wood+10 and h.w.harvested.stone==stone+6 and h.w.treasury==money+75)
	h.save()
	h.restore()
	assert(not fleet.collect(h,click.position) and h.w.harvested.wood==wood+10 and h.w.treasury==money+75)
	await shot("empty",own.pos,5.)
	assert(fleet.collect(h,cam.unproject_position(own.pos)))
	assert(h.w.harvested.wood==wood+20 and h.w.treasury==money+75)
	await shot("trade",foreign.pos,5.)
	assert(fleet.collect(h,cam.unproject_position(foreign.pos)))
	h.save()
	h.restore()
	assert(h.w.harvested.wood==wood+34 and h.w.harvested.oil==5)
	print("SETTLEMENT WRECK SALVAGE VERIFIED")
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
	o.tilt=deg_to_rad(29.)
	o.yaw=deg_to_rad(33.)
	h.land._sync_camera()
	t.update_range(true)
	h.land.water_reflection.sync(cam,h.land._sea_level+h.land.Sea3D.LIFT,h.land.sea.quality)
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+file+".jpg",.97)
