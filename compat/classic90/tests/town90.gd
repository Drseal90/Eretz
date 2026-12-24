extends SceneTree
func _init(): call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	for flag in ["--sea-stand","--nature","--view","--quarter"]:
		if not args.has(flag):
			push_error("Missing scene flag "+flag+" / use CHECK-P0-04.cmd")
			quit(2)
			return
	if DisplayServer.get_name()=="headless" or not OS.is_debug_build():
		push_error("Graphics and debug assertions required")
		quit(2)
		return
	change_scene_to_file("res://main.tscn")
	for i in 52: await process_frame
	var h=current_scene.road_lab
	while not h.ready_map or not h.fleet.hydro.available: await process_frame
	var net=h.rain89.net
	var c=Vector2i(15,20)
	var road=h.w.index_of(c+Vector2i(0,2))
	print("CHECK start ",net.reach.size())
	assert(net.reach.size()==12)
	h.choose(6)
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=h.land.camera.unproject_position(h.ground(road))
	h.handle(e)
	print("CHECK cut ",net.reach.size())
	assert(net.reach.size()==0)
	h.material(3)
	h.handle(e)
	h.handle(e)
	assert(net.reach.size()==12)
	h.choose(6)
	e.position=h.land.camera.unproject_position(h.ground(h.w.index_of(c)))
	h.handle(e)
	assert(net.units.is_empty())
	h.choose(8)
	h.handle(e)
	print("CHECK rebuild ",net.units.keys(),h.hint.text)
	assert(c in net.units)
	var home=Vector2i(10,18)
	e.position=h.land.camera.unproject_position(h.ground(h.w.index_of(home+Vector2i.ONE)))
	h.choose(6)
	h.handle(e)
	assert(h.homes.plots.size()==11)
	h.homes.select(3)
	h.handle(e)
	assert(h.homes.plots.size()==12)
	var second=Vector2i(10,14)
	for x in range(5,26):
		for y in range(11,31):
			var p=Vector2i(x,y)
			if not net.flood(h,p).is_empty() and net.plan(h,p).error=='' : second=p
	net.preview(h,c)
	assert(net.ghost.error!="" and net.projected.is_empty())
	net.preview(h,second)
	assert(net.ghost.error=="" and net.ghost.served>0 and not second in net.units)
	var prediction=net.projected.duplicate(true)
	for cell in prediction:
		assert(prediction[cell][0]<=net.LIMIT)
	print("PREVIEW ",second," homes=",net.ghost.served," cells=",prediction.size())
	net.change(h,second,false)
	assert(net.maps[second].size()==prediction.size())
	for cell in prediction:
		assert(cell in net.maps[second] and net.maps[second][cell][0]==prediction[cell][0])
	print("CHECK second ",net.units.keys(),h.hint.text)
	assert(second in net.units)
	h.homes.life.shared89.basins[second].stock=65.
	h.homes.life.shared89.basins[c].stock=90.
	h.slot="user://play90.dat"
	if not h.save():
		push_error("Save failed")
		quit(3)
		return
	net.change(h,c,true)
	if not h.restore():
		push_error("Restore failed")
		quit(3)
		return
	print("CHECK restored ",net.units.keys(),h.hint.text)
	assert(net.units.size()==2)
	net.show=true
	for i in 10: await process_frame
	for i in 650: h.rain89.update(h,.1)
	assert(h.homes.life.shared89.basins[c].stock<90. and h.homes.life.shared89.basins[second].stock<65.)
	print("CHECK DONE",net.reach.size()," ",h.homes.life.shared89.basins)
	quit()
