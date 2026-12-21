extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 55: await process_frame
	var h=current_scene.road_lab
	var l=h.land
	var sky=h.game.weather
	var o=l.orbit
	var ocean=h.fleet.hydro.ocean
	print("DISPLAY ",root.size," GPU ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d)
	sky.force="storm"
	h.game.wind.fixed_power=1.
	h.game.wind.fixed_angle=PI
	for j in 150:
		sky._process(.1)
		l._sync_sea(.1,sky.rain())
	o.goal_target=Vector3(91,0,21)
	o.goal_dist=17.
	o.goal_yaw=deg_to_rad(73.)
	o.goal_tilt=deg_to_rad(31.)
	o.snap()
	for i in 180: await process_frame
	var day=h.m.day
	var start=ocean.result[ocean.LEN]
	var clock=l.sea.time
	var ms=[]
	var cost=[]
	var worst=0
	var spray=0
	var prev=Time.get_ticks_usec()
	var t=prev
	var n=2400
	for i in n:
		await process_frame
		var now=Time.get_ticks_usec()
		var time=(now-prev)*.001
		ms.append(time)
		if time>16.667:
			worst+=1
			if worst<24: print("SLOW ",i," ms ",time," day ",h.elapsed," stage ",h.homes.life.stage88," pending ",h.homes.life.pending," road ",h.m.dirty)
		prev=now
		spray=maxi(spray,h.fleet.storm86.spray.size())
		cost.append(ocean.result[ocean.LEN+3])
		if i%450==449: print("STORM ",i," amplitude ",l.sea.amp," rain ",sky.rain()," ticks ",ocean.result[ocean.LEN]," area ",ocean.result[ocean.LEN+9])
	ms.sort()
	cost.sort()
	print("FRAMES ",n," FPS ",n*1000000./(prev-t)," p50/p95/p99/max ms ",ms[1199]," ",ms[2279]," ",ms[2375]," ",ms.back()," over 16.67ms ",worst)
	print("DAYS ",day," -> ",h.m.day," ocean steps ",ocean.result[ocean.LEN]-start," game seconds ",l.sea.time-clock," solver p95 ",cost[2279]," max drops ",spray)
	assert(h.m.day>day and ocean.result[ocean.LEN]>start and l.sea.amp>1.8 and spray>0)
	print("STORM 89 VERIFIED")
	quit()

