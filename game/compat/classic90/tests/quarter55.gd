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
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	tag="55"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://55-Start.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=51.
	h.land.focus(Vector2i(17,22),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	await shot("Front",Vector3(17.5,.65,21.5),22.,17,37)
	await shot("Harbor",Vector3(17.5,.68,22.),23.,-29,33)
	await shot("Square",Vector3(16.3,.55,19.8),10.,-16,33)
	await shot("Coast",Vector3(15.,.35,27.),12.,24,29)
	await shot("Plan",Vector3(17,.3,21),28.,0,76)
	await shot("Hero",Vector3(17.4,.64,21.47),20.8,-15,36)
	await shot("Gate",Vector3(19.7,.73,16.2),11.,14,28)
	await shot("Well",Vector3(15.5,.63,20.35),6.27,22,28)
	await shot("Lane",Vector3(20,.69,22.),13.,-29,31)
	await shot("Sea",Vector3(32,.1,24.),49.,6,58)
	assert(t.life.cached.has("well") and t.life.links.size()>=4)
	assert(t.plots.size()==22 and t.life.roads().size()==22)
	var access=t.life.roads()
	var occupied=0
	var hist=[0,0,0,0,0,0,0,0]
	for c in t.plots:
		hist[t.plots[c]]+=1
		assert(access[c]==access.values()[0])
		occupied+=t.size(t.plots[c])**2
	assert(t.taken.size()==occupied)
	print("LEVELS ",hist," FOOTPRINT ",occupied," ROADS ",h.m.cells.size())
	h.slot="user://qa55.dat"
	h.save()
	var plots=t.plots.duplicate()
	var state=t.life.snapshot()
	t.restore({})
	h.restore()
	t.tick()
	assert(plots==t.plots and t.life.snapshot()==state and t.life.roads().size()==22)
	for j in 5:
		h.m.next_day(0.)
		t.life.advance()
		t.life.tick()
	assert(t.life.cached.has("well") and t.life.links.size()>=4)
	print("DISTRICT VERIFIED")
	quit()
func shot(id,at,span,angle,tilt):
	cam.set_orthogonal(span,.1,150)
	var a=deg_to_rad(angle)
	var b=deg_to_rad(tilt)
	cam.global_position=at+32*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
	cam.look_at(at)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png("user://"+tag+"-"+id+".png")
	print("SHOT ",id," ",pic.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
























