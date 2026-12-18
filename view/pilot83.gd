extends RefCounted
const Sea=preload("res://view/sea.gd")
const T=preload("res://sim/terrain.gd")
var grid=AStarGrid2D.new()
var field
var coast=[]
var fair89=PackedFloat32Array()
var docks89=[]
var mask89=PackedFloat32Array()
var coast_dirty89=false
func update89(h,depths,distances,water,open):
	field.depth=depths
	field.shore=distances
	if mask89!=water:
		mask89=water
		coast_dirty89=true
	if fair89==open: return
	var first=fair89.is_empty()
	for i in 9216:
		if not first and fair89[i]==open[i]: continue
		var c=h.w.cell_of(i)
		if c.x<2 or c.y<2 or c.x>=94 or c.y>=94: continue
		if h.w.terrain[i]==T.SEA: grid.set_point_solid(c,open[i]<.5)
	fair89=open
	for s in h.fleet.ships:
		if s.phase!="sail" or s.course.is_empty(): continue
		for q in s.course:
			if not valid(Vector2i(q.floor())):
				var dest=s.course.back()
				s.course.clear()
				s.auto=false
				if not route(s,dest): h.hint.text="Фарватер обмелел · выберите новый курс"
				break

func refresh_coast89():
	coast_dirty89=false
	coast.clear()
	for i in field.shore.size():
		if field.shore[i]<=0. or field.shore[i]>.6: continue
		var c=Vector2i(i%96,i/96)
		if c in docks89: continue
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q=c+d
			if q.x<0 or q.x>=96 or q.y<0 or q.y>=96 or q in docks89: continue
			var b=q.y*96+q.x
			if field.shore[b]<0. and field.rock[b]<.75:
				coast.append(Vector2(c)+Vector2(.5,.5)+Vector2(d)*.5)
var size=Vector2i.ZERO

func build(h):
	field=h.land._sea_field.duplicate()
	fair89=PackedFloat32Array()
	mask89=PackedFloat32Array()
	docks89=h.port.DOCKS
	coast_dirty89=false
	size=Vector2i(h.w.width,h.w.height)
	grid.region=Rect2i(Vector2i.ZERO,size)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	coast.clear()
	for i in h.w.terrain.size():
		var c=h.w.cell_of(i)
		var sea=h.w.terrain[i]==T.SEA
		var margin=mini(mini(c.x,c.y),mini(size.x-1-c.x,size.y-1-c.y))
		grid.set_point_solid(c,not sea or field.shore[i]<1.65 or field.depth[i]<1.4 or margin<2)
		if not sea or field.shore[i]>.6: continue
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var land=c+offset
			if not h.w.in_bounds(land) or h.w.terrain_at(land) in [T.SEA,T.WATER,T.ROCK,T.SPRING]: continue
			if land in h.port.DOCKS or c in h.port.DOCKS: continue
			coast.append(Vector2(c)+Vector2(.5,.5)+Vector2(offset)*.5)

func xy(s): return Vector2(s.pos.x,s.pos.z)
func place(s,p):
	s.pos.x=p.x
	s.pos.z=p.y
func wave(sea):
	return Vector2.from_angle(sea.heading+Sea.WAVE_ANGLE).lerp(Vector2.from_angle(sea.heading_to+Sea.WAVE_ANGLE),sea.turn_share()).normalized()
func normal(p):
	var x=Vector2(.85,0)
	var z=Vector2(0,.85)
	return Vector2(Sea.at(field,p+x)[0]-Sea.at(field,p-x)[0],Sea.at(field,p+z)[0]-Sea.at(field,p-z)[0]).normalized()
func beach(p,wind):
	if coast_dirty89: refresh_coast89()
	var best=INF
	var target=p
	for q in coast:
		var v=q-p
		var score=v.length()-.39*v.dot(wind)
		if score<best:
			best=score
			target=q
	return target
func valid(c):
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)
func nearby(p):
	var best=INF
	var result=Vector2i(-1,-1)
	for y in range(-6,7):
		for x in range(-6,7):
			var c=Vector2i(p.floor())+Vector2i(x,y)
			if not valid(c): continue
			var d=(Vector2(c)+Vector2(.5,.5)).distance_squared_to(p)
			if d<best:
				best=d
				result=c
	return result
func route(s,dest):
	var end=Vector2i(dest.floor())
	if not valid(end): return false
	var start=nearby(xy(s))
	if not valid(start): return false
	var path=grid.get_id_path(start,end)
	if path.is_empty(): return false
	s.course=[]
	for c in path:
		var q=Vector2(c)+Vector2(.5,.5)
		if q.distance_to(xy(s))>.6: s.course.append(q)
	if Sea.at(field,dest)[0]>1.55: s.course.append(dest)
	elif s.course.is_empty(): s.course.append(Vector2(end)+Vector2(.5,.5))
	s.auto=false
	return true

func move_ship(h,s,dt,danger):
	if dt<=0.: return
	var sea=h.land.sea
	var wind=wave(sea)
	var p=xy(s)
	var depth=Sea.at(field,p)
	var power=smoothstep(1.38,1.9,sea.amp) if danger else 0.
	var surge=(.82+.34*sin(sea.cycles81*TAU+p.x*.21))*power
	if s.phase in ["shoal","beach","post"]:
		s.waited+=dt
		if s.phase=="shoal" and surge>.82 and s.waited>1. and wind.dot(normal(p))<-.52 and depth[2]<.35:
			start_surf(s,p,wind)
		if s.phase in ["shoal","beach"] and not s.own and s.waited>=5. and not s.serviced: s.requested=true
		return
	if s.phase=="surf":
		s.waited+=dt
		var u=smoothstep(0.,2.65,s.waited)
		place(s,s.start.lerp(s.end,u))
		s.yaw=lerp_angle(s.heading,s.along,u)
		if u>=1.:
			s.phase="beach"
			s.waited=0.
		return
	if s.phase in ["split","wreck"]:
		s.timer+=dt
		if s.timer>=4.3: s.phase="wreck"
		if s.phase=="wreck" and not s.landed:
			if s.end==Vector2.ZERO: s.end=beach(p,wind)
			var toward=(s.end-p).normalized()
			var flow=(toward+h.fleet.hydro.ocean.flow(p)*.58+wind*.35*toward.distance_to(-wind)*.5).normalized()
			var speed=(.49+.48*sea.amp)*(.84+.26*sin(sea.cycles81*TAU))
			var next=p+flow*minf(p.distance_to(s.end),speed*dt)
			if Sea.at(field,next)[0]<.08 or p.distance_to(s.end)<.13:
				s.landed=true
				next=p.lerp(next,.5)
			place(s,next)
			s.yaw+=dt*.23
		return
	if s.phase=="launch":
		s.waited+=dt
		var u=smoothstep(0.,3.,s.waited)
		place(s,s.start.lerp(s.end,u))
		s.yaw=lerp_angle(s.heading,s.along,u)
		if u>=1.:
			s.phase="sail"
			s.end=Vector2.ZERO
			if not s.own: route(s,Vector2(69.5,91.5))
		return
	if s.phase!="sail": return
	if not fair89.is_empty() and depth[1]<1.19:
		s.phase="shoal"
		s.waited=0.
		s.course.clear()
		s.auto=false
		s.serviced=false
		return
	var velocity=Vector2.ZERO
	if s.auto and not danger:
		s.angle+=dt*.18*(1.-.46*sea.gust81)
		var desired=Vector2(49.+7.*sin(s.angle),68.+3.*cos(s.angle))
		velocity=(desired-p).limit_length(dt*1.32)/dt
	elif not s.course.is_empty():
		var to=s.course.front()-p
		velocity=to.limit_length(dt*1.76)/dt
		if to.length()<.13: s.course.pop_front()
	if velocity.length()>.01: s.yaw=lerp_angle(s.yaw,atan2(velocity.x,velocity.y),minf(1.,3.3*dt))
	if danger:
		s.auto=false
		s.hp=maxf(0.,s.hp-dt*(4.+5.*sea.gust81))
		if s.hp<=0.:
			s.phase="split"
			s.course.clear()
			return
	var drift=wind*surge*1.49
	if danger or velocity.length()>.01: drift+=h.fleet.hydro.ocean.flow(p)*.65
	var next=p+dt*(velocity*(1.-.71*power)+drift)
	next=next.clamp(Vector2(1.65,1.65),Vector2(size)-Vector2(1.65,1.65))
	var sample=Sea.at(field,next)
	if sample[1]<1.19 or sample[0]<1.18:
		if danger and power>.12:
			s.course.clear()
			s.serviced=false
			s.phase="shoal"
			s.waited=0.
			s.hp=maxf(1.,s.hp-12.)
			if surge>.76 and wind.dot(normal(p))<-.55 and sample[2]<.35: start_surf(s,p,wind)
		else:
			s.course.clear()
			s.auto=false
		return
	place(s,next)
	if s.serviced and not s.own and next.y>90. and s.course.is_empty(): s.phase="taken"

func start_surf(s,p,wind):
	var edge=beach(p,wind)
	if edge.distance_to(p)>3.1: return
	var n=normal(edge)
	if n.length()<.5: return
	s.phase="surf"
	s.start=p
	s.end=edge-n*.56
	s.heading=s.yaw
	s.along=atan2(n.y,-n.x)
	if cos(s.along-s.yaw)<0.: s.along+=PI
	s.waited=0.

func launch(s):
	var dest=nearby(xy(s)+normal(xy(s))*3.4)
	if not valid(dest): return false
	s.phase="launch"
	s.start=xy(s)
	s.end=Vector2(dest)+Vector2(.5,.5)
	s.heading=s.yaw
	s.along=atan2(s.end.x-s.start.x,s.end.y-s.start.y)
	s.waited=0.
	s.requested=false
	s.serviced=true
	s.auto=false
	return true
