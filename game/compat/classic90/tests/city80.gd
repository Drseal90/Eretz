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
	tag="80F"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://59-Start.png")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=104.
	h.land.focus(Vector2i(42,29),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	print("ANIMALS + MERCHANTS ",t.life.bazaar.walkers.size()," SMOKE ",t.life.bazaar.plumes.size())
	var features={}
	for k in t.life.cached:
		if k is Array: features[k[0]]=features.get(k[0],0)+1
	for id in ["bay","vine","errand","trade"]: print("FEATURE ",id," ",features.get(id,0))
	print("UNITS ",t.life.union58.units.size()," WALLS ",t.life.union58.walls.size())
	var distribution={}
	for c in t.plots:
		var l=t.plots[c]
		var k=t.life.families[c].plan
		if not distribution.has(l): distribution[l]={}
		distribution[l][k]=distribution[l].get(k,0)+1
		assert(t.nodes[c].plan==k)
	print("DISTRIBUTION ",distribution)
	for l in range(1,8): assert(distribution[l].size()==t.Plans.NAMES[l].size())
	for j in 59:
		var c=h.visit_plan(1)
		var n=t.nodes[c]
		var l=t.plots[c]
		var k=t.life.families[c].plan
		print("VISIT ",[l,k,c.x,c.y])
		h.tour_caption.hide()
		if l<1: continue
		await shot("%d-%02d"%[l,k+1],n.position+Vector3.UP*[0.,.32,.39,.56,.86,.94,1.02,1.12][l],6.5 if l<6 else 8.5,rad_to_deg(n.rotation.y)+16,39)
		if l<=7:
			await shot("rear-%d-%02d"%[l,k+1],n.position+Vector3.UP*.912,7.95 if l>=6 else 5.37,rad_to_deg(n.rotation.y)+199,36)
	assert(h.tour_at==58)
	print("TOUR VERIFIED")
	var o=h.land.orbit
	o.dist=o.DIST_MAX
	o.iso=true
	o.target=Vector3(41.,.4,31.)
	o.tilt=deg_to_rad(36.)
	o.yaw=deg_to_rad(-60.)
	h.land._air.fog_enabled=false
	h.land._sync_camera()
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://64F-Max.png")
	h.land._sun.directional_shadow_max_distance=170.
	await shot("Headland",Vector3(85,.65,23),18.,71,39)
	await shot("Beach",Vector3(15,.45,62),17.,-18,41)
	await shot("North",Vector3(46,1,13),12.,18,38)
	await shot("South",Vector3(17,1,56),12.,165,38)
	await shot("East",Vector3(76,.65,14),13.,-68,42)
	await shot("West",Vector3(14,.6,42),16.,13,45)
	h.port.step(h,4.)
	t.life.tick()
	await shot("Palace",Vector3(19.5,.81,14.),7.3,19,29)
	await shot("Cape",Vector3(13,.79,36.),9.,21,35)
	await shot("Road",Vector3(13,.81,36),10.,164,33)
	await shot("Low",Vector3(7.62,.51,26.37),7.66,-22,33)
	await shot("Build",Vector3(28.5,.55,48.55),4.82,22,32)
	for j in 24: h.port.step(h,1.)
	t.life.tick()
	print("VOYAGES ",h.port.trips)
	print("BRIDGES ",h.m.bridges," HOMES ",t.plots.size()," COMPONENTS ",t.life.roads().values().count(t.life.roads().values()[0]))
	h.port.step(h,5.)
	t.life.tick()
	h.port.step(h,4.)
	t.life.tick()
	await shot("Raft",h.port.hulls[0][0].position+Vector3.UP*.45,4.25,-23,25)
	await shot("Map",Vector3(41,.5,31),65.,0,74)
	await shot("Dense",Vector3(45,.72,29),18.,-21,42)
	await shot("River",Vector3(68,.5,17),17.,-21,42)
	await shot("Houses",Vector3(37,.81,26),10.,15,48)
	await shot("Court",Vector3(42.5,.69,24.55),6.,-24,37)
	await shot("Crossing",Vector3(69,.5,21),8.2,-13,36)
	await shot("Bridge",Vector3(64,.35,12),6.7,18,29)
	await shot("Island",Vector3(44,.42,56),13.,-11,44)
	await shot("Yard",Vector3(29,.46,49),8.,-18,33)
	await shot("Bay",Vector3(43,.5,51),23.,-5,54)
	await shot("Hero",Vector3(40,.6,32),53.,-14,36)
	verify()
	quit()
func verify():
	var life=t.life
	var u=life.union58
	var a=Vector2i(34,23)
	var b=Vector2i(34,26)
	assert(t.plots.size()==137 and u.walls.size()==14 and u.members(a)==[a,b])
	for center in preload("res://view/city58.gd").COURTS: assert(life.cached.has(["court",center]))
	var access=life.roads()
	assert(access.size()==137 and access.values().count(access[a])==137)
	assert(h.port.count==2 and h.port.trips[0]>0 and h.port.trips[1]>0)
	assert(h.m.bridges.size()==6)
	for y in [12,21]:
		var path=h.m.route(h.w.index_of(Vector2i(60,y)),h.w.index_of(Vector2i(76,y)))
		assert(path.size()>=17)
	for c in t.plots:
		assert(h.m.level(h.w.index_of(life.entrance(c)))>=3)
		assert(t.nodes[c].basis.z.dot(Vector3(t.DIRECTIONS[life.families[c].turn].x,0,t.DIRECTIONS[life.families[c].turn].y))>.99)
	print("CONNECTED ",access.size()," ROADS ",h.m.cells.size()," BRIDGES 2 FERRIES 2")
	life.families[a].stock=0
	life.families[b].stock=4
	u.share(life)
	assert(life.families[a].stock==2 and u.summary(life,b).capacity==10)
	life.choose_home(a)
	life.toggle_supply()
	assert(life.families[b].closed)
	life.toggle_supply()
	h.slot="user://test64.dat"
	h.save()
	var state=life.snapshot()
	var fleet=h.port.snapshot()
	t.remove(a)
	t.tick()
	assert(u.members(b)==[b] and u.walls.size()==13)
	var q=t.check(a,4,null)
	assert(q.error=="")
	t.apply(q)
	t.tick()
	assert(u.members(a)==[a,b])
	print("AUTO JOIN REBUILD OK ",life.describe(a))
	h.port.step(h,4.)
	h.restore()
	t.tick()
	assert(h.port.snapshot()==fleet and life.snapshot()==state and u.members(a)==[a,b])
	assert(h.m.bridges.size()==6 and life.roads().size()==137)
	print("SAVE LOAD OK")
	t.select(10)
	life.choose_home(a)
	var first=life.families[a].plan
	var next=(first+1)%t.Plans.NAMES[t.plots[a]].size()
	t.next_plan(1)
	t.tick()
	assert(life.families[a].plan==next and t.nodes[a].plan==next and u.members(a)==[a,b])
	h.undo_build()
	t.tick()
	assert(life.families[a].plan==first and t.nodes[a].plan==first and life.snapshot()==state)
	for l in range(1,8):
		t.select(l)
		assert(t.chooser.item_count==t.Plans.NAMES[l].size()+1)
		t.next_plan(-1)
		assert(t.requested==t.Plans.NAMES[l].size()-1)
	print("CHOOSER AND UNDO OK")
	h.choose(0)
	var dock_family=Vector2i(40,54)
	for c in life.families:
		if h.port.is_island(c): life.families[c].stock=0
		var f=life.families[c]
		if c.distance_to(Vector2i(30,50))<8: f.goods=3
	h.port.deliver(h,0,true)
	var cargo=0
	for c in life.families:
		if h.port.is_island(c): cargo+=life.families[c].stock
	assert(cargo==1)
	print("LANDED ONE CARGO")
	h.w.harvested.wood+=8
	h.port.order(h)
	assert(h.port.queued==1)
	h.port.step(h,8.)
	t.tick()
	assert(h.port.count==3)
	for k in 5:
		h.m.next_day(0.)
		life.advance()
		h.port.step(h,5.)
		t.tick()
	var total=0
	for f in life.families.values():
		assert(f.has("wear"))
		if f.has("last_repair"): total+=1
	assert(total>0)
	var after=life.snapshot()
	h.save()
	life.families[a].wear=9.
	h.restore()
	t.tick()
	assert(life.snapshot()==after)
	print("WEAR SAVE VERIFIED")
	print("REPAIRS ",total)
	print("DAY 5 ",h.port.snapshot()," POOL ",u.summary(life,a))
	print("CITY VERIFIED")
func shot(id,at,span,angle,tilt):
	h.land.orbit.dist=span/.535898
	cam.set_orthogonal(span,.1,150)
	t.update_range(true)
	var a=deg_to_rad(angle)
	var b=deg_to_rad(tilt)
	cam.global_position=at+39*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
	cam.look_at(at)
	for f in 2: await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_jpg("user://"+tag+"-"+id+".jpg",.975)
	print("SHOT ",id," ",pic.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))









