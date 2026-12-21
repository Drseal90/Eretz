extends SceneTree
var h
var t
var cam
func _init(): call_deferred("run")
func key(code):
	var k=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	k.ctrl_pressed=true
	assert(h.handle(k))
func run():
	change_scene_to_file("res://main.tscn")
	for f in 33: await process_frame
	h=current_scene.road_lab
	h.rate=0
	t=h.homes
	assert(t.modern and t.plots.size()==7)
	h.land.nature_paused=true
	h.land.sea_paused=true
	await snap("Launch")
	var snapshot=[t.plots.duplicate(),t.taken.duplicate(),h.w.roads.duplicate(),h.w.levels.duplicate(),h.w.terrain.duplicate(),h.w.seed_value,h.m.net.get_point_count()]
	var original={}
	for c in t.nodes:
		var n=t.nodes[c]
		original[c]=[n.style,n.tris]
		var half=t.size(t.plots[c])*.5
		for mesh in n.get_children():
			var b=mesh.get_aabb()
			assert(b.position.x>=-half and b.end.x<=half and b.position.z>=-half and b.end.z<=half)
	key(KEY_F8)
	assert(t.previous)
	key(KEY_F8)
	key(KEY_F6)
	key(KEY_F6)
	assert(snapshot==[t.plots,t.taken,h.w.roads,h.w.levels,h.w.terrain,h.w.seed_value,h.m.net.get_point_count()])
	h.slot="user://qa54perf.dat"
	h.save()
	t.restore({})
	h.restore()
	for c in t.nodes:
		assert(original[c]==[t.nodes[c].style,t.nodes[c].tris])
	assert(snapshot==[t.plots,t.taken,h.w.roads,h.w.levels,h.w.terrain,h.w.seed_value,h.m.net.get_point_count()])
	print("STATE OK")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	cam=h.land.camera
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	key(KEY_F7)
	for l in [4,5,6]:
		var n=t.nodes[t.SITES[l]]
		assert(n.get_node("Structure").visible and not n.get_node("Roofs").visible)
		var at=n.position+Vector3.UP*.6
		cam.set_orthogonal(6.,.1,140)
		cam.global_position=at+Vector3(4,24,7)
		cam.look_at(at)
		await snap("Open"+str(l))
	key(KEY_F7)
	for dense in [false,true]:
		if dense:
			for l in [5,4,3]:
				for y in range(8,24):
					for x in range(5,37):
						var q=t.check(Vector2i(x,y),l,null)
						if q.error=="" and t.plots.size()<30: t.put(q)
		cam.set_orthogonal(22.,.1,140)
		var focus=Vector3(20,.5,14)
		cam.global_position=focus+Vector3(6,21,24)
		cam.look_at(focus)
		for mode in [false,true]:
			key(KEY_F8)
			assert(t.previous!=mode)
			for f in 8: await process_frame
			var frames=[]
			var calls=[]
			var cpu=[]
			var gpu=[]
			var vp=root.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(vp,true)
			var start=Time.get_ticks_usec()
			for f in 35:
				await process_frame
				var now=Time.get_ticks_usec()
				frames.append((now-start)*.001)
				start=now
				calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			print("BENCH ",t.plots.size()," modern=",mode," ms ",stats(frames)," cpu ",stats(cpu)," gpu ",stats(gpu)," calls ",stats(calls)," video MiB ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
		if dense: await snap("Dense")
	print("VERIFIED")
	quit()
func stats(a):
	a.sort()
	return [snappedf(a[17],.01),snappedf(a[33],.01)]
func snap(id):
	for f in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://"+id+".png")











