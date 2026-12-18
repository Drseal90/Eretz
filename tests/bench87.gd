extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 42: await process_frame
	var h=current_scene.road_lab
	var l=h.land
	var sky=h.game.weather
	var o=l.orbit
	print("DISPLAY ",root.size," GPU ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d)
	sky.force="calm"
	h.game.wind.fixed_power=0.
	for scene in ["town","calm","storm"]:
		if scene!="town":
			o.goal_target=Vector3(91,0,21)
			o.goal_dist=17.
			o.goal_yaw=deg_to_rad(73.)
			o.goal_tilt=deg_to_rad(31.)
			o.snap()
		if scene=="storm":
			sky.force="storm"
			h.game.wind.fixed_power=.99
			h.game.wind.fixed_angle=PI
			for j in 150:
				sky._process(.1)
				l._sync_sea(.1,sky.rain())
		if scene=="calm":
			for j in 280: l._sync_sea(.1,0.)
		for i in 90: await process_frame
		var samples=[]
		var ocean=h.fleet.hydro.ocean
		var start=ocean.result[ocean.LEN]
		var clock=l.sea.time
		var ms=[]
		var prev=Time.get_ticks_usec()
		for i in 360:
			await process_frame
			var now=Time.get_ticks_usec()
			if now-prev>20000: print("spike ",(now-prev)*.001," day ",h.elapsed," rate ",h.rate," dirty ",h.m.dirty)
			samples.append((now-prev)/1000.)
			prev=now
			ms.append(ocean.result[ocean.LEN+3])
		samples.sort()
		print("MEASURE ",scene," fps ",snappedf(360000./samples.reduce(func(a,b):return a+b),.1)," median/p95 ms ",samples[180]," ",samples[341]," p99/max ",samples[356]," ",samples[359]," over budget ",samples.filter(func(t): return t>16.667).size()," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," wave ",l.sea.amp," spray ",h.fleet.storm86.spray.size()," scale ",root.scaling_3d_scale)
		ms.sort()
		print("OCEAN ",scene," ticks ",ocean.result[ocean.LEN]-start," sea seconds ",l.sea.time-clock," grid ",ocean.result.slice(ocean.LEN,ocean.LEN+6)," worker ms p95 ",ms[341])
		assert(ocean.result[ocean.LEN]>start)
	if "--day87" in OS.get_cmdline_user_args():
		var day=h.m.day
		var worst=0.
		var prev=Time.get_ticks_usec()
		for j in 850:
			await process_frame
			var now=Time.get_ticks_usec()
			worst=maxf(worst,(now-prev)*.001)
			if now-prev>20000: print("DAY SPIKE ",(now-prev)*.001," elapsed ",h.elapsed)
			prev=now
		print("ROLLOVER ",day," -> ",h.m.day," worst ",worst)
		assert(h.m.day>day)
	print("BENCH VERIFIED")
	quit()
