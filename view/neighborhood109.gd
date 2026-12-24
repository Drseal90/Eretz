extends RefCounted
const Court=preload("res://view/court109.gd")
const Person=preload("res://view/citizen109.gd")
const DEFAULTS=[Vector2i(22,21),Vector2i(35,22),Vector2i(8,30)]
var cells={}
var turn=0
var places=[]
var paths=[]
var people=[]

# Limbs keep their animated Node3D joints. Only their immutable geometry
# is shared. The buckets belong to this district, never to another save.
class CrowdBatch:
	var node=MultiMeshInstance3D.new()
	var data=MultiMesh.new()
	var count:=0
	var capacity:=0
	func _init(land,source):
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=source.mesh
		node.multimesh=data
		node.material_override=source.material_override
		land.add_child(node)
	func submit(pose:Transform3D):
		data.set_instance_transform(count,pose)
		count+=1

var crowd={}
func bind_citizen(land,person):
	if crowd.is_empty(): land.tree_exiting.connect(clear_crowd,CONNECT_ONE_SHOT)
	var joints=[]
	for i in 2:
		joints.append([person.feet[i],"foot"])
		joints.append([person.arms[i][0],person.cloth])
		joints.append([person.arms[i][1],"forearm"])
	if person.jug: joints.append([person.jug,"jug"])
	for pair in joints:
		var joint=pair[0]
		for child in joint.get_children():
			var key=[pair[1],child.get_index()]
			if not crowd.has(key): crowd[key]=CrowdBatch.new(land,child)
			person.render_parts.append([joint,crowd[key]])
		for child in joint.get_children(): child.free()

func clear_crowd():
	crowd.clear()

func size_crowd():
	for batch in crowd.values(): batch.capacity=0
	for person in people:
		for piece in person.render_parts: piece[1].capacity+=1
	for batch in crowd.values():
		if batch.capacity>batch.data.instance_count:
			batch.data.instance_count=ceili(batch.capacity/32.)*32
			batch.data.visible_instance_count=0

func draw_crowd(camera):
	var eye:Vector3=camera.global_position
	for batch in crowd.values(): batch.count=0
	for person in people:
		if not person.visible: continue
		var world:Transform3D=person.global_transform
		if world.origin.distance_squared_to(eye)>3600.: continue
		var pose:Transform3D=person.transform
		for piece in person.render_parts:
			var joint:Node3D=piece[0]
			if joint.visible and (world*joint.position).distance_squared_to(eye)<58.*58.:
				piece[1].submit(pose*joint.transform)
	for batch in crowd.values():
		if batch.data.visible_instance_count!=batch.count:
			batch.data.visible_instance_count=batch.count

var dirty=true
var stop=-1
var walking=0
var pose_group=0
var counts=[0,0,0,0,0,0,0,0,0,0]
const VISIT=[0,-1,1,-1,2,3,4,5,6,7]
const TIMES=[2.4,1.3,1.6,4.,3.6,3.,2.5,2.2,2.8,3.]
var ghost
func preview_site(h,f):
	if ghost: ghost.hide()
	if h.mode!=9 or f.kind not in f.Civic.TYPES or not f.preview or f.preview.error!="": return
	var c=f.preview.start+Vector2i.ONE
	if not ghost or ghost.category!=f.Civic.KEYS.find(f.kind):
		if ghost: ghost.queue_free()
		ghost=Court.new()
		h.land.add_child(ghost)
		ghost.build(f.kind=="prayer",f.Civic.KEYS.find(f.kind))
		ghost.leader.hide()
		for mat in ghost.mats.values():
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a=.62
	ghost.rotation.y=turn*PI*.5
	ghost.position=Vector3(c.x,h.land.relief.height_at(Vector2(c))*h.land.RISE,c.y)
	ghost.show()

func release(h):
	for i in cells:
		h.homes.life.reserved.erase(i)
		if i not in h.clearing.cleared: h.clearing.show_cell(i,true)
		if not h.m.net.has_point(i): h.m.open_cell(i)
	cells.clear()
	for node in places: node.queue_free()
	places.clear()

func reserve(h,f):
	var city=f.state.community
	if places.size()==city.sites.size() and cells.size()==4*places.size(): return
	release(h)
	for i in city.sites.size():
		var b=city.sites[i]
		var c=b.center
		var model=Court.new()
		h.land.add_child(model)
		model.position=Vector3(c.x,h.land.relief.height_at(Vector2(c))*h.land.RISE,c.y)
		model.rotation.y=b.turn*PI*.5
		model.build(b.prayer,b.kind)
		if model.canopy:
			var roof=model.group(0,0,0)
			for part in model.canopy: part.reparent(roof,false)
			model.canopy=[roof]
			model.batch_static([],roof)
		model.batch_static(model.glow+model.beverage)
		places.append(model)
		for x in [-1,0]:
			for y in [-1,0]:
				var cell=f.index_of(c+Vector2i(x,y))
				cells[cell]=i
				h.homes.life.reserved[cell]=Vector2i(-2,-2)
				h.clearing.show_cell(cell,false)
				if h.m.net.has_point(cell): h.m.net.remove_point(cell)
				h.m.cells.erase(cell)
	dirty=true

func entrance(c,d):
	return [[c+Vector2i(-1,1),c+Vector2i.DOWN],[c+Vector2i(1,-1),c+Vector2i.RIGHT],[c+Vector2i(-1,-2),c+Vector2i(0,-2)],[c+Vector2i(-2,-1),c+Vector2i(-2,0)]][d]

func doors(f,c,d=0):
	var ids=PackedInt32Array()
	for p in entrance(c,d):
		if f.has_road(p): ids.append(f.index_of(p))
	return ids

func change(h,f,i,add,undoing=false):
	var city=f.state.community
	var edit={court111=true,index=i,removed=add==null}
	if add==null:
		edit.data={building=city.sites[i],extra=city.extra[i],used=city.used[i],previous=city.previous[i],month=city.month}
		for a in [city.sites,city.extra,city.used,city.previous]: a.remove_at(i)
	else:
		city.sites.insert(i,add.building)
		city.extra.insert(i,add.extra)
		city.used.insert(i,add.used if add.month==city.month else 0)
		city.previous.insert(i,add.previous if add.month==city.month else 0)
	for p in f.houses.values():
		for v in p.civic:
			if add!=null and v.time<=0.: v.route=[]
			if add==null and v.site==i:
				v.route=[]
				v.site=-1
				v.wait=-1.
				v.seat=-1
				v.time=0.
			elif v.site>=i: v.site+=1 if add!=null else -1
	if not undoing:
		h.builder.history.append(edit)
		if h.builder.history.size()>32: h.builder.history.pop_front()
	reserve(h,f)
	h.rain89.net.refresh(h)
	f.trade.refresh(h)
	f.preview={}
	f.due=0.
	h.m.dirty=true

func build(h,f,c,k):
	var city=f.state.community
	var site=f.Civic.record(c,k=="prayer",turn,f.names[k]+" (%d, %d)"%[c.x,c.y],f.Civic.KEYS.find(k))
	change(h,f,city.sites.size(),{building=site,extra=0,used=0,previous=0,month=city.month})
	f.community.open()
	f.community.scroll.set_deferred("scroll_vertical",99999)
	h.hint.text=site.title+" · построено"

func undo(h,f,e):
	if e.removed:
		var k=f.Civic.KEYS[e.data.building.kind]
		var q=f.plan(h,e.data.building.center,k)
		if q.error:
			h.builder.history.append(e)
			h.hint.text=q.error
			return
		change(h,f,e.index,e.data,true)
	else:
		var city=f.state.community
		var k=f.Civic.KEYS[city.sites[e.index].kind]
		for n in range(city.extra[e.index]/6): f.yard.undo(f.Civic.COST,f.Civic.BILL)
		f.yard.undo(f.market.PRICES94[k],e.get("materials",f.yard.SITES[k]))
		change(h,f,e.index,null,true)
	h.hint.text="Изменение отменено"

func refresh(h,f,budget=null):
	dirty=false
	f.begin_routes(h)
	# Удаление одного маршрута не должно менять одежду всех следующих жителей.
	var ground_points={}
	var previous={}
	for actor in people: previous[actor.get_meta("outfit")]=actor
	people.clear()
	paths.clear()
	for id in f.houses:
		if budget and budget.due(): await budget.resume
		var c=f.cell_of(id)
		var start=h.homes.life.entrance(c)
		if not f.has_road(start): continue
		var market=PackedInt32Array()
		var shop_id=-1
		var work_id=-1
		for shop in f.trade.clients:
			if id in f.trade.clients[shop]:
				market=f.trade.dock(shop)
				shop_id=shop
		var work=PackedInt32Array()
		for site in f.buildings:
			if id in f.buildings[site].team:
				work=f.trade.dock(site)
				work_id=site
				break
		var prior=-1
		for kind in [0,2,1,3,4,5,6,7,8,9]:
			if kind==3 and (c.x+c.y)%3!=0: continue
			var visit=f.houses[id].civic[VISIT[kind]] if VISIT[kind]>=0 else null
			var route=visit.route if visit else f.Roads.path(f,PackedInt32Array([f.index_of(start)]),market if kind==1 else work)
			if route.is_empty(): continue
			var points=PackedVector3Array()
			for p in route:
				if not ground_points.has(p): ground_points[p]=h.ground(f.index_of(p))+Vector3.UP*.026
				points.append(ground_points[p])
			var key=id*7+kind*13
			var n=paths.size()
			var outfit=key+kind*100000
			var actor=previous.get(outfit)
			if actor:
				previous.erase(outfit)
			else:
				actor=Person.new()
				h.land.add_child(actor)
				actor.dress(7 if kind==4 else 2 if kind>=5 else kind,key)
				actor.set_meta("outfit",outfit)
				bind_citizen(h.land,actor)
			people.append(actor)
			var offset=fposmod(key*.618034,1.)
			var turn=h.homes.life.families[c].get("turn",0)
			var origin=points[0]-[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][turn]*.59
			var goal=points[-1]
			if VISIT[kind]>=0:
				var site=places[visit.site]
				var side=signf(site.to_local(goal).x)
				goal=site.to_global(Vector3(side*(.2+offset*.32),.10,.86))
			else:
				var building=f.models[shop_id if kind==1 else work_id]
				var diff=building.position-goal
				diff.y=0.
				goal+=diff.normalized()*.53
			points.insert(0,origin)
			points.append(goal)
			var lanes=PackedVector3Array()
			for j in points.size():
				var d=points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]
				lanes.append(Vector3(-d.z,0,d.x).normalized()*(.25+offset*.11) if j>0 and j<points.size()-1 else Vector3.ZERO)
			var speed=1.35+.09*(key%6)
			var duration=2.*(points.size()-1)/speed+TIMES[kind]+2.4
			paths.append({points=points,lanes=lanes,kind=kind,offset=offset,speed=speed,visit=visit,period=duration,delay=0.})
			if kind==1: prior=n
			if kind==3 and prior>=0:
				paths[n].delay=paths[prior].period
				paths[n].period+=paths[prior].period
				paths[n].offset=paths[prior].offset
				paths[prior].period=paths[n].period
	for actor in previous.values(): actor.queue_free()
	size_crowd()
	f.end_routes()

func update(h,f):
	var now=h.m.day*15.+h.elapsed+minf(h.carry109,h.STEP109)
	var city=f.state.community
	# Детали фигур уже скрыты на расстоянии 58. Сохраняем учёт движения.
	var camera=h.land.camera
	var far=camera.global_position.y>70. and not h.land.orbit.level()
	pose_group=(pose_group+1)%3
	var phases=[]
	for i in places.size():
		var b=city.sites[i]
		var phase=(b.phase+(minf(h.carry109,h.STEP109) if b.phase>0. else 0.))/f.Civic.STAY[f.Civic.CHANNEL[b.kind]]
		phases.append(minf(phase,1.))
		var close=h.land.camera.global_position.distance_to(places[i].global_position)<10.
		places[i].conduct(b,phases[i],now,close)
	if dirty: refresh(h,f)
	counts.fill(0)
	walking=0
	for i in paths.size():
		var r=paths[i]
		var actor=people[i]
		var pts=r.points
		var length=pts.size()-1
		var speed=r.speed
		var stay=TIMES[r.kind]
		var t=fposmod(now+r.period*r.offset,r.period)-r.delay
		if r.visit and r.visit.seat>=0:
			if far: continue
			actor.show()
			var site=r.visit.site
			places[site].participate(actor,r.visit,phases[site],pts[-1])
			continue
		if r.visit:
			var k=VISIT[r.kind]
			speed=length/f.Civic.travel(r.visit,k)
			if r.visit.time<=0. and r.visit.month==city.month:
				actor.hide()
				continue
			stay=f.Civic.STAY[k]
			t=r.visit.time
			if r.visit.wait<0. and h.rate>0: t+=minf(h.carry109,h.STEP109)
		var travel=f.Civic.travel(r.visit,VISIT[r.kind]) if r.visit else length/speed
		var back=t>=travel+stay and (not r.visit or r.visit.wait<0.)
		var dist=(t-travel-stay if back else t)*speed
		actor.visible=t>=0. and (dist<length or (not back and r.kind!=3))
		if not actor.visible: continue
		var motion=1. if dist<length else 0.
		if r.visit and r.visit.wait>=0.:
			if far: continue
			var court=places[r.visit.site]
			actor.position=court.to_global(Vector3((r.offset-.5)*1.5,.045,1.09+.27*fposmod(r.offset*8.,1.)))
			actor.rotation.y=court.rotation.y+PI
			actor.body.rotation.x=.05
			actor.stride(0.,0.)
			continue
		if motion:
			walking+=1
			counts[r.kind]+=1
		if far: continue
		var at=clampf(length-dist if back else dist,0.,length)
		var j=mini(length-1,floori(at))
		var forward=-1. if back else 1.
		var a=pts[j]+r.lanes[j]*forward
		var b=pts[j+1]+r.lanes[j+1]*forward
		var dir=(b-a)*forward
		actor.position=a.lerp(b,at-j)
		actor.rotation.y=atan2(dir.x,dir.z) if motion or r.kind==1 else PI
		# Движение по улице плавное. В общем плане реже меняем позу конечностей.
		if h.land.fast_view and (i%3)!=pose_group and camera.global_position.distance_squared_to(actor.global_position)>625.: continue
		actor.stride(dist*10.,motion)
		if not motion: actor.body.rotation.x=.15+.14*sin(t*4.)
		else: actor.body.rotation.x=0.

	draw_crowd(camera)

func focus(h,idx=-1):
	var sites=h.rain89.net.food.state.community.sites
	stop=(stop+1)%(sites.size()+1) if idx<0 else idx
	var civic=stop<sites.size()
	var c=sites[stop].center if civic else Vector2i(19,29)
	var o=h.land.orbit
	h.land.follow_bird=false
	o.goal_target=places[stop].position+Vector3.UP*.22 if civic else Vector3(c.x,0,c.y+.7)
	o.goal_dist=5.3 if civic else 9.8
	o.goal_tilt=deg_to_rad(37.)
	o.goal_yaw=-.32+sites[stop].turn*PI*.5 if civic else -.39
	h.land.offset89=0.
	o.snap()
	h.hint.text=(sites[stop].title if civic else "Рынок")+"   ·   Shift+6 далее"
