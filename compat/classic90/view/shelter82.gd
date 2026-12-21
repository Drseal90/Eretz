extends RefCounted
var active=false
var folded=0.
var sheltered=0
var total=0
var doors=[]
var returning=false

func warning(h,dt):
	var sky=h.game.weather
	var dust=sky.dust()
	if dust>.33 or (h.land.sea.amp>=1.38 and sky.rain()>.25) or sky.sea_event or sky.storm.manual or sky.force=="storm":
		active=true
	elif dust<.14 and (h.land.sea.amp<1.05 or sky.rain()<.16) and sky.rain()<.54:
		active=false
	folded=move_toward(folded,1. if active else 0.,dt/1.46)

func route(h,pos):
	var life=h.homes.life
	if doors.is_empty():
		for c in life.families:
			if not h.homes.plots.has(c): continue
			var e=life.entrance(c)
			if not h.w.in_bounds(e): continue
			var i=h.w.index_of(e)
			if not h.m.net.has_point(i): continue
			var p=h.ground(i)
			var turn=life.families[c].get("turn",0)
			doors.append([i,p,p-Vector3(0,0,.91).rotated(Vector3.UP,turn*PI*.5)])
	var best=null
	var distance=INF
	for d in doors:
		var cost=pos.distance_squared_to(d[1])
		if cost<distance:
			best=d
			distance=cost
	var points=PackedVector3Array([pos])
	if best!=null:
		var cell=Vector2i(floori(pos.x),floori(pos.z))
		if h.w.in_bounds(cell):
			for i in h.m.route(h.w.index_of(cell),best[0]): points.append(h.ground(i))
		points.append(best[1])
		points.append(best[2])
	var curve=Curve3D.new()
	curve.up_vector_enabled=false
	for p in points:
		if curve.point_count==0 or curve.get_point_position(curve.point_count-1).distance_to(p)>.01: curve.add_point(p)
	return curve

func person(h,n,dt,seller):
	total+=1
	if not n.has_meta("escape82"):
		if not active: return
		n.set_meta("escape82",{path=route(h,n.position),at=0.,delay=1.42 if seller else .04*(total%12),yaw=n.rotation.y})
	var state=n.get_meta("escape82")
	var length=state.path.get_baked_length()
	state.delay-=dt
	if not active or state.delay<=0.:
		state.at=move_toward(state.at,length if active else 0.,dt*2.48)
	n.visible=not (active and state.at>=length)
	if not n.visible: sheltered+=1
	n.position=state.path.sample_baked(state.at)
	if state.at>0.:
		var v=n.position-state.path.sample_baked(maxf(0.,state.at-.08))
		n.rotation.y=atan2(v.x,v.z)+(0. if active else PI)
		n.position.y+=.024*absf(sin(state.at*9.))
	else:
		n.rotation.y=state.yaw
		if not active: n.remove_meta("escape82")
	if not active and state.at>0.: returning=true

func update(h,dt):
	if not active and not returning and folded==0.: return
	doors.clear()
	sheltered=0
	total=0
	returning=active
	var life=h.homes.life
	for key in life.cached:
		var node=life.cached[key]
		match node.get_meta("role82",""):
			"visitor","carrier61":
				if key is Array and key[0]=="pilot": continue
				person(h,node,dt,key is Array and key[0]=="seller")
			"stall":
				var roof=node.get_node("Roofs")
				roof.scale.z=1.-.925*folded
				roof.position.z=-.34*folded
				var goods=node.get_node("Furnishings")
				goods.visible=folded<.68
				goods.position.y=-.23*folded
			"local_trade":
				node.scale.y=1.-.84*folded
				node.visible=folded<.96
	for n in h.actors: person(h,n,dt,false)
