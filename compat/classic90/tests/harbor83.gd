extends SceneTree
var h
var f
var cam
func _init(): call_deferred("run")
func click(p,mb=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=mb
	e.position=cam.unproject_position(p)
	root.push_input(e,true)
func shot(file,p):
	var o=h.land.orbit
	o.target=p+Vector3.UP*.65
	o.dist=13.
	o.tilt=deg_to_rad(30.)
	o.yaw=deg_to_rad(17.)
	o.iso=true
	h.land._sync_camera()
	h.homes.update_range(true)
	h.land.water_reflection.sync(cam,h.land._sea_level+h.land.Sea3D.LIFT,h.land.sea.quality)
	for j in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+file+".jpg",.97)
func run():
	change_scene_to_file("res://main.tscn")
	for i in 32: await process_frame
	h=current_scene.road_lab
	f=h.fleet
	cam=h.land.camera
	h.slot="user://test83.dat"
	h.set_process(false)
	current_scene.set_process(false)
	h.game.weather.set_process(false)
	h.land.set_process(false)
	h.weather81("reset")
	h.game.weather.force="calm"
	h.land.sea.amp=.15
	h.port.closed81=false
	var s=f.ships[0]
	var t=f.ships[1]
	var money=h.w.treasury
	var wood=h.w.harvested.wood
	var stone=h.w.harvested.stone
	await shot("piloting",s.pos)
	click(s.pos+Vector3.UP)
	assert(f.chosen==0)
	var destination=s.pos+Vector3(2.,0.,1.)
	destination.y=h.land._sea_level
	click(destination,MOUSE_BUTTON_RIGHT)
	print("ROUTE ",s.course)
	assert(s.course.size()>0)
	assert(not f.pilot.route(s,Vector2(44,56)))
	for j in 60: f.step(h,.1)
	assert(f.pilot.xy(s).distance_to(Vector2(destination.x,destination.z))<.25)
	assert(f.pilot.route(s,Vector2(34.5,53.5)))
	for p in s.course: assert(f.pilot.valid(Vector2i(p)))
	print("CLICK ROUTING VERIFIED")
	s.course.clear()
	f.pilot.place(s,Vector2(44.5,65.5))
	f.pilot.place(t,Vector2(44.5,68.5))
	h.land.sea.heading=-PI*.5-.65
	h.land.sea.heading_to=h.land.sea.heading
	h.land.sea.amp=1.69
	h.game.weather.force="storm"
	h.land.sea.cycles81=.5
	for j in 70: f.step(h,.1)
	print("SHOAL ",s.phase," ",s.pos)
	assert(s.phase=="shoal")
	h.land.sea.amp=1.96
	h.land.sea.cycles81=.75
	for j in 140: f.step(h,.1)
	print("SHORE ",s.phase," ",t.phase," ",s.requested)
	assert(s.phase=="beach" and t.phase=="beach" and s.requested)
	h.port.closed81=true
	f.act(h,"float")
	assert(s.phase=="beach" and h.w.treasury==money)
	h.game.weather.force="calm"
	h.land.sea.amp=.3
	h.port.closed81=false
	h.save()
	var snapshot=f.ships.duplicate(true)
	f.act(h,"leave")
	assert(s.phase=="beach" and f.chosen==-1)
	f.chosen=0
	f.act(h,"float")
	assert(h.w.treasury==money+40 and s.phase=="launch")
	for i in 50: f.step(h,.1)
	assert(s.phase=="sail" and s.course.size()>0)
	f.restore(h,snapshot)
	h.w.treasury=money
	h.w.harvested={"wood":wood,"stone":stone}
	f.chosen=0
	f.act(h,"give")
	assert(f.ships[0].hp==100. and h.w.treasury==money+95)
	f.act(h,"give")
	assert(h.w.treasury==money+95)
	f.restore(h,snapshot)
	h.w.treasury=money
	h.w.harvested={"wood":wood,"stone":stone}
	f.chosen=0
	f.act(h,"loot")
	assert(h.w.treasury==money+75 and h.w.harvested.wood==wood+10 and h.w.harvested.stone==stone+6)
	f.chosen=1
	f.act(h,"wood")
	assert(h.w.harvested.wood==wood+30)
	f.restore(h,snapshot)
	h.w.treasury=money
	h.w.harvested={"wood":wood,"stone":stone}
	f.chosen=1
	h.w.treasury=0
	f.act(h,"repair")
	assert(f.ships[1].phase=="beach")
	h.w.treasury=money
	f.act(h,"repair")
	assert(f.ships[1].hp==100. and h.w.treasury==money-35)
	f.restore(h,snapshot)
	h.w.treasury=money
	h.w.harvested={"wood":wood,"stone":stone}
	f.chosen=0
	f.act(h,"loot")
	f.chosen=1
	f.act(h,"post")
	h.save()
	h.restore()
	f.step(h,.1)
	assert(f.ships[1].phase=="post" and f.visuals[1].get_child(3).visible)
	assert(not f.visuals[1].get_child(1).get_node("Furnishings").visible)
	await shot("post83",f.ships[1].pos)
	print("SHIP OPTIONS VERIFIED")
	var wreck=f.spawn(h,"Сидон",{"oil":4})
	f.pilot.place(wreck,Vector2(67.5,79.5))
	wreck.auto=false
	h.land.sea.amp=1.95
	h.land.sea.gust81=1.
	h.game.weather.force="storm"
	for j in 210: f.step(h,.1)
	assert(wreck.phase=="wreck")
	h.land.sea.amp=.25
	h.game.weather.force="calm"
	for j in 750: f.step(h,.1)
	print("LANDING ",wreck.pos," ",wreck.landed)
	assert(wreck.landed)
	await shot("drift83",wreck.pos)
	click(wreck.pos)
	assert(wreck.phase=="taken" and h.w.harvested.oil==4)
	h.save()
	h.restore()
	assert(h.w.harvested.oil==4 and f.ships[2].phase=="taken")
	print("HARBOR 83 VERIFIED")
	quit()
