extends RefCounted
const Rain=preload("res://sim/rain89.gd")
const Cart=preload("res://view/cart92.gd")
const WELLS=[Vector2i(4,29),Vector2i(4,33),Vector2i(41,29),Vector2i(26,14),Vector2i(28,36)]
const WELL_RATE=36.
const LOAD=24.
const ENTRY=Vector2i(0,2)
var actors={}
var routes={}
var reservations={}
var busy={}

# Сеть обновляется при изменении дорог. Рейсы и объёмы входят в сохранение города.
func reset(h):
	routes.clear()
	var shared=h.homes.life.shared89
	if not shared.has("water108"):
		shared.water108={fleet=[],serial=0,review=0.,pumped=0.,delivered=0.,lost=0.}
	book(h)

func book(h):
	reservations.clear()
	busy.clear()
	for family in h.homes.life.families.values():
		var s=family.get("rain89",{})
		var t=s.get("trip",{})
		if not t.has("site") or t.get("domestic",false): continue
		if not t.drawn: reservations[t.site]=reservations.get(t.site,0.)+s.lack
		if t.get("index",0)<=t.get("exit",0)+1: busy[t.site]=busy.get(t.site,0)+1

func choose(h,doors,amount,queue_limit=0):
	var net=h.rain89.net
	var tanks=h.homes.life.shared89.basins
	var result=null
	var score=INF
	for site in net.maps:
		if queue_limit>0 and busy.get(site,0)>=queue_limit: continue
		var free=tanks[site].stock-reservations.get(site,0.)
		if free+.000001<amount: continue
		for p in doors:
			if p not in net.maps[site]: continue
			var cost=net.maps[site][p][0]+busy.get(site,0)*2.5+maxf(0.,78.-free)*.14
			if cost<score:
				score=cost
				result=site
	return result

func path(f,a,b):
	if not f.has_road(a+ENTRY) or not f.has_road(b+ENTRY): return []
	if not routes.has(a): routes[a]={}
	if not routes[a].has(b):
		routes[a][b]=f.Roads.path(f,PackedInt32Array([f.index_of(a+ENTRY)]),PackedInt32Array([f.index_of(b+ENTRY)]))
	return routes[a][b]

func schedule(h,s,tanks):
	var f=h.rain89.net.food
	var projected={}
	for c in tanks:
		projected[c]=tanks[c].stock-reservations.get(c,0.)
	for trip in s.fleet:
		if trip.dest in projected: projected[trip.dest]+=trip.cargo
	var order=projected.keys()
	order.sort_custom(func(a,b):return projected[a]<projected[b])
	# The district graph is fixed for this dispatch. Share one reverse
	# distance field for all suppliers, and build only the selected path.
	var routing=false
	for dest in order:
		if projected[dest]>=56.: continue
		if not f.has_road(dest+ENTRY): continue
		var distances=PackedInt32Array()
		var best=null
		var cost=INF
		for source in tanks:
			if source==dest: continue
			var free=tanks[source].stock-reservations.get(source,0.)
			if free<72.: continue
			if not f.has_road(source+ENTRY): continue
			if distances.is_empty():
				if not routing:
					f.begin_routes(h)
					routing=true
				distances=f.Roads.distances(f,PackedInt32Array([f.index_of(dest+ENTRY)]))
			var steps=distances[f.index_of(source+ENTRY)]
			if steps<0 or steps>=49: continue
			var value=(steps+1)-.26*free
			if value<cost:
				best=source
				cost=value
		if best==null: continue
		var road=path(f,best,dest)
		if road.is_empty(): continue
		tanks[best].stock-=LOAD
		projected[best]-=LOAD
		s.serial+=1
		s.fleet.append({id=s.serial,source=best,dest=dest,cargo=LOAD,road=road,idx=1,pos=h.ground(f.index_of(best+ENTRY)),phase=0.,angle=0.})
	if routing: f.end_routes()

func deposit(tank,n):
	var stored=minf(n,Rain.RESERVE-tank.stock)
	tank.stock+=stored
	tank.spill+=n-stored
	return stored

func tick(h,dt):
	var shared=h.homes.life.shared89
	var s=shared.water108
	var tanks=shared.basins
	var f=h.rain89.net.food
	for c in WELLS:
		if c not in tanks: continue
		var pump=clampf(92.-tanks[c].stock,0.,dt*WELL_RATE/Rain.DAY)
		tanks[c].stock+=pump
		s.pumped+=pump
	s.review-=dt
	if dt>0. and s.review<=0.:
		s.review=1.
		schedule(h,s,tanks)
	var active={}
	for t in s.fleet.duplicate():
		if t.dest not in tanks or not f.has_road(t.road[t.idx]):
			if t.source in tanks: deposit(tanks[t.source],t.cargo)
			else: s.lost+=t.cargo
			s.fleet.erase(t)
			continue
		var goal=h.ground(f.index_of(t.road[t.idx]))
		var d=goal-t.pos
		if d.length_squared()>.00001: t.angle=atan2(d.x,d.z)
		var next=t.pos.move_toward(goal,3.6*dt+t.get("extra",0.) if dt>0. else 0.)
		t.extra=maxf(0.,3.6*dt+t.get("extra",0.)-d.length())
		t.phase+=next.distance_to(t.pos)*13.
		t.pos=next
		if next.distance_to(goal)<.001:
			t.idx+=1
			if t.idx==t.road.size():
				s.delivered+=deposit(tanks[t.dest],t.cargo)
				s.fleet.erase(t)
				continue
		active[t.id]=true
		if t.id not in actors:
			var cart=Cart.new()
			h.land.add_child(cart)
			cart.assemble("water","Кувшин")
			actors[t.id]=cart
		var model=actors[t.id]
		model.position=t.pos+Vector3(cos(t.angle),0,-sin(t.angle))*.19
		model.rotation.y=t.angle
		model.roll(t.phase,dt>0.,1)
	for id in actors.keys():
		if id not in active:
			actors[id].queue_free()
			actors.erase(id)

const CROPS=["field","garden","barley","trees","olives","vine"]
# 3 меры возмещают полный месячный дефицит осадков на одном участке.
# Две ходки водоноса остаются в запасе сверх уже зарезервированного.
func irrigate(f,h,id):
	var b=f.buildings[id]
	var target=b.get("deficit108",0.)
	b.deficit108=0.
	b.irrigated108=0.
	b.short108=0.
	if target<.00001 or not b.workers: return
	var need=target*3./(Rain.DAY*.6)
	var tank=f.supply(h,id,need+24.)
	if tank==null:
		b.short108=need
		return
	tank.stock-=need
	b.irrigated108=need
	b.wet+=target
	var s=h.homes.life.shared89.water108
	s.irrigated=s.get("irrigated",0.)+need

static func needs_water(f,id):
	var k=f.buildings[id].type
	if k in CROPS or k in ["weaver","pottery","herd","bakery"]: return true
	if k in f.Works.JOBS:
		for product in f.Works.JOBS[k]:
			if "Вода" in f.Works.recipe(f.craft,product)[0]: return true
	return false

func report(h):
	var life=h.homes.life
	var f=h.rain89.net.food
	var s=life.shared89.water108
	var lines=["ВОДОСНАБЖЕНИЕ   ·   Shift + 3"]
	var low=Rain.HOME_JUGS
	var supplied=0
	for family in life.families.values():
		var v=Rain.drinking(family.get("rain89",{}))
		low=minf(low,v)
		if v>.001: supplied+=1
	lines.append("С водой %d/%d   ·   Минимум %.1f / 24"%[supplied,life.families.size(),low])
	var total=0
	var ready=0
	var missing=[]
	for id in f.buildings:
		if not needs_water(f,id): continue
		total+=1
		var b=f.buildings[id]
		var amount=2. if b.type in ["flax","hides"] else 1.
		if f.supply(h,id,amount)!=null: ready+=1
		else: missing.append(f.names[b.type]+" "+str(f.cell_of(id)))
	lines.append("Вода для производства %d/%d"%[ready,total])
	lines.append("")
	lines.append("ЧАШИ   ·   Запас / 120   ·   Заявки домов")
	for c in life.shared89.basins:
		var well="  колодец" if c in WELLS else ""
		var prefix="› " if c==h.rain89.net.current else "   "
		lines.append(prefix+str(c)+"   %.1f    ·    %.1f"%[life.shared89.basins[c].stock,reservations.get(c,0.)]+well)
	lines.append("")
	lines.append("Водовозов в пути %d   ·   Привезено %.0f"%[s.fleet.size(),s.delivered])
	lines.append("Из колодцев получено %.1f мер"%s.pumped)
	lines.append("На полив израсходовано %.1f мер"%s.get("irrigated",0.))
	if missing: lines.append("Нет воды · "+", ".join(missing.slice(0,2)))
	lines.append("Круг — дом    ·    Квадрат — предприятие")
	return "\n".join(lines)
