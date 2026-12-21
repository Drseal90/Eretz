extends SceneTree
func _init(): call_deferred("run")

func state(h):
	var o=h.fleet.hydro.ocean
	var pilot=h.fleet.pilot
	var map=PackedByteArray()
	map.resize(9216)
	for i in 9216: map[i]=int(pilot.valid(h.w.cell_of(i)))
	return [h.land.relief.offsets89,h.w.shore89,h.w.change89,pilot.field.depth,map,h.homes.plots.size(),h.m.bridges.size(),h.fleet.ships.size(),o.result.slice(0,o.LEN),h.land.sea.time]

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
	var o=h.fleet.hydro.ocean
	var l=h.land
	var pilot=h.fleet.pilot
	var file="user://proof89.bin"
	h.slot="user://coast-test89.dat"
	var read_only="--read89" in OS.get_cmdline_user_args()
	var expected
	if not read_only:
		var sky=h.game.weather
		sky.force="storm"
		h.game.wind.fixed_power=1.
		h.game.wind.fixed_angle=PI
		for j in 150:
			sky._process(.1)
			l._sync_sea(.1,sky.rain())
		l.orbit.goal_target=Vector3(68,0,26)
		l.orbit.goal_dist=44.
		l.orbit.goal_tilt=deg_to_rad(61.)
		l.orbit.goal_yaw=deg_to_rad(13.)
		l.orbit.snap()
		for i in 1600:
			await process_frame
			if o.result[o.LEN]>185: break
		h.rate=0
		if not h.save():
			push_error("Save failed")
			quit(3)
			return
		if not h.save():
			push_error("Save failed")
			quit(3)
			return
		print("SAVE ",h.hint.text," ",o.result.slice(o.LEN,o.LEN+17))
		expected=state(h)
		var test=FileAccess.open(file,FileAccess.WRITE)
		test.store_var(expected)
		test.close()
		h.fleet.hydro.reset(h)
		assert(h.w.shore89.is_empty())
		h.w.treasury=0
	else:
		var test=FileAccess.open(file,FileAccess.READ)
		expected=test.get_var()
		test.close()
	if not h.restore():
		push_error("Restore failed")
		quit(3)
		return
	print("RESTORE ",h.hint.text," steps ",o.result[o.LEN]," treasury ",h.w.treasury," rate ",h.rate)
	if not expected is Array or expected.size()!=10:
		push_error("Invalid coast reference")
		quit(3)
		return
	var actual=state(h)
	for i in expected.size():
		print("EXACT ",i," ",actual[i]==expected[i])
		assert(actual[i]==expected[i])
	assert(h.homes.plots.size()>0 and h.rate==0)
	var sites=0
	var blocked=0
	var routes=0
	var cuts=0
	for i in 9216:
		var c=h.w.cell_of(i)
		if h.w.unusable89(i):
			assert(h.w.beach_blocks(c))
			assert(not pilot.valid(c))
			if not h.w.beach_cell(c,true):
				assert(h.homes.check(c,1,null).error!="")
				sites+=1
			if h.m.net.has_point(i) and i not in h.m.bridges:
				assert(h.builder.quote(h.m,i,i,6).error!="")
				blocked+=1
		if h.w.terrain[i]==pilot.T.SEA and c.x>=2 and c.x<=93 and c.y>=2 and c.y<=93:
			var old=l._sea_field.shore[i]>=1.65 and l._sea_field.depth[i]>=1.4
			if old!=pilot.valid(c): routes+=1
		if o.result[8*192*192+4*(2*c.x+384*c.y)+3]<-.00001: cuts+=1
	print("CHANGES new exclusion ",sites," wet road cells ",blocked," fairway changes ",routes," erosion samples ",cuts)
	assert(sites>0 and blocked>0 and cuts>0)
	for i in 5: await process_frame
	var after=state(h)
	for i in after.size():
		if expected[i]!=after[i]: print("PAUSE DIFF ",i)
		assert(expected[i]==after[i])
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	l.orbit.goal_target=Vector3(68,0,26)
	l.orbit.goal_dist=44.
	l.orbit.goal_tilt=deg_to_rad(61.)
	l.orbit.goal_yaw=deg_to_rad(13.)
	l.orbit.snap()
	for j in 2:
		if j==1:
			for k in 6: h.fleet.currents.pressed.emit()
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://shore89_%d.jpg"%j,.96)
	# Block one point of a real route and ensure the affected course detours.
	var ship=h.fleet.ships[0]
	var saved_ship=ship.duplicate(true)
	ship.phase="sail"
	pilot.place(ship,Vector2(38.5,70.5))
	assert(pilot.route(ship,Vector2(53.5,70.5)))
	var cell=Vector2i(ship.course[ship.course.size()/2].floor())
	var fair=pilot.fair89.duplicate()
	var depths=pilot.field.depth.duplicate()
	fair[h.w.index_of(cell)]=0.
	depths[h.w.index_of(cell)]=.04
	pilot.update89(h,depths,h.w.shore89,h.w.change89,fair)
	assert(not pilot.valid(cell) and not ship.course.is_empty())
	for q in ship.course: assert(Vector2i(q.floor())!=cell)
	print("REROUTED around ",cell," to ",ship.course.back())
	h.fleet.ships[0]=saved_ship
	o.publish89(h)
	assert(pilot.valid(cell))
	h.rate=1
	for i in 40: await process_frame
	assert(o.result[o.LEN]>180)
	print("COAST 89 VERIFIED ",read_only)
	quit()
