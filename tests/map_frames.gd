extends SceneTree

func _init():
	call_deferred("run")

func run():
	change_scene_to_file("res://main.tscn")
	for i in 120: await process_frame
	var atlas=get_first_node_in_group("atlas129")
	var orbit=current_scene.road_lab.land.orbit
	print("GPU ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d," size ",root.size)
	var modes=["city","pan","far","atlas","map_pan","return"]
	if "--long-test" in OS.get_cmdline_user_args(): modes.append("month")
	for mode in modes:
		if mode=="far": orbit.goal_dist=200.
		if mode=="atlas": atlas.open_map()
		if mode=="map_pan": atlas.magnify(3.,atlas.viewport_box.get_center())
		if mode=="return": atlas.close_map()
		for i in 60: await process_frame
		while atlas.direction: await process_frame
		assert(root.disable_3d==(mode in ["atlas","map_pan"]))
		assert(paused==root.disable_3d)
		var samples=1200 if mode=="month" else 200
		var times=[]
		var start=Time.get_ticks_usec()
		var last=start
		for i in samples:
			if mode=="pan": orbit.goal_yaw+=.004
			if mode=="map_pan": atlas.center.x+=1.
			await process_frame
			var now=Time.get_ticks_usec()
			times.append((now-last)*.001)
			last=now
		times.sort()
		print(mode," FPS ",samples*1000000./(last-start)," p50/p95/p99/max ms ",
			times[samples/2-1]," ",times[samples*95/100-1]," ",times[samples*99/100-1]," ",times.back(),
			" draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("MAP FRAMES OK")
	quit()
