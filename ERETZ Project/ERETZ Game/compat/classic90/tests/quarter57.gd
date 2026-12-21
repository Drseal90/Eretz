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
	tag="57"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://57-Start.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=51.
	h.land.focus(Vector2i(17,22),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	print("ANIMALS + MERCHANTS ",t.life.bazaar.walkers.size()," SMOKE ",t.life.bazaar.plumes.size())
	h.elapsed=6.85
	t.life.tick()
	await shot("Pairs",Vector3(13,.87,36),8.6,23,39)
	await shot("Reverse",Vector3(13,.87,36),8.6,157,40)
	await shot("Roof",Vector3(13,.87,36),10.,0,87)
	await shot("Spine",Vector3(13,.87,36),7.4,-74,48)
	await shot("South",Vector3(15,.72,36),16.,-27,35)
	await shot("Market",Vector3(6.34,.48,23.55),3.47,-27,25)
	await shot("Oven",Vector3(28.55,.49,25.5),3.83,19,28)
	h.elapsed=3.75
	t.life.tick()
	await shot("Caravan",Vector3(7.8,.396,27.42),3.51,-7,24)
	await shot("Walk",Vector3(9.5,.53,27.6),8.6,-31,37)
	await shot("Front",Vector3(17.5,.65,21.5),22.,17,37)
	await shot("Harbor",Vector3(17.5,.68,22.),23.,-29,33)
	await shot("Square",Vector3(16.3,.55,19.8),10.,-16,33)
	await shot("Coast",Vector3(15.,.35,27.),12.,24,29)
	await shot("Plan",Vector3(19,.3,28),42.,0,76)
	await shot("Hero",Vector3(18.4,.64,27.47),30.5,-15,36)
	await shot("Gate",Vector3(19.7,.73,16.2),11.,14,28)
	await shot("Well",Vector3(15.5,.63,20.35),6.27,22,28)
	await shot("Lane",Vector3(20,.69,22.),13.,-29,31)
	await shot("Sea",Vector3(32,.1,29.),53.,6,58)
	assert(t.life.cached.has("well") and t.life.links.size()>=4)
	assert(t.plots.size()==40 and t.life.roads().size()==40)
	var access=t.life.roads()
	assert(t.life.bazaar.walkers.size()==9 and t.life.bazaar.plumes.size()>14)
	for x in [10,13]:
		assert(t.life.cached.has(["party_wall",x]))
		assert(t.life.entrance(Vector2i(x,33))==Vector2i(x+1,32))
		assert(t.life.entrance(Vector2i(x,36))==Vector2i(x+1,39))
	var turns=[0,0,0,0]
	for c in t.plots:
		var d=t.life.families[c].turn
		turns[d]+=1
		assert(h.m.level(h.w.index_of(t.life.entrance(c)))>=3)
		assert(t.nodes[c].basis.z.dot(Vector3(t.DIRECTIONS[d].x,0,t.DIRECTIONS[d].y))>.999)
	print("FACADES S E N W ",turns)
	var occupied=0
	var hist=[0,0,0,0,0,0,0,0]
	for c in t.plots:
		hist[t.plots[c]]+=1
		assert(access[c]==access.values()[0])
		occupied+=t.size(t.plots[c])**2
	assert(t.taken.size()==occupied)
	print("LEVELS ",hist," FOOTPRINT ",occupied," ROADS ",h.m.cells.size())
	h.slot="user://qa57.dat"
	h.save()
	var plots=t.plots.duplicate()
	var state=t.life.snapshot()
	t.remove(Vector2i(10,33))
	t.tick()
	assert(not t.life.cached.has(["party_wall",10]) and t.life.cached.has(["party_wall",13]))
	t.restore({})
	h.restore()
	t.tick()
	assert(t.life.cached.has(["party_wall",10]) and t.life.cached.has(["party_wall",13]))
	print("PARTY WALL REMOVAL AND RESTORE OK")
	assert(plots==t.plots and t.life.snapshot()==state and t.life.roads().size()==40)
	for j in 5:
		h.m.next_day(0.)
		t.life.advance()
		t.life.tick()
	assert(t.life.cached.has("well") and t.life.links.size()>=4)
	var market=t.check(Vector2i(5,22),2,null)
	assert(market.error=="")
	t.put(market)
	t.tick()
	assert(not t.life.cached.has("apron"))
	t.remove(market.origin)
	t.tick()
	assert(t.life.cached.has("apron"))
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
