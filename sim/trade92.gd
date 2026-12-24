extends RefCounted
const GOODS=[0,3]
const NAMES={-2:"Вода",0:"Ткань",1:"Плоды",3:"Керамика",4:"Блюда",-1:"Хлеб"}
const Roads=preload("res://sim/roads.gd")
const B=preload("res://data/balance.gd")
const Cart=preload("res://view/cart92.gd")
var carts={}
var clients={}
var pending=true
var timer=0.
var notice=""
var remaining=0.
var badge
var source
var food:
	get: return source.get_ref()
func setup(h,f):
	source=weakref(f)
	badge=preload("res://view/pantry92.gd").new()
	h.add_child(badge)
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.z_index=3
	badge.hide()

func refresh(h,budget=null):
	food.begin_routes(h)
	pending=false
	food.street.dirty=true
	var access=await food.connect_roads(h,budget)
	if budget and budget.due(): await budget.resume
	await food.Civic.plan(h,food,food.street,budget)
	if budget and budget.due(): await budget.resume
	clients.clear()
	for id in food.buildings:
		var s=food.buildings[id]
		if s.type!="shop": continue
		clients[id]=food.Month._houses_by_distance(food.routes[id],food.houses.keys(),access,B.BREAD_REACH)
	var nearest={}
	for id in clients:
		if not food.buildings[id].workers or not food.Industry.accepts(food.buildings[id],1): continue
		for home in clients[id]:
			var d=food.routes[id][access[home][0]]
			if home not in nearest or nearest[home].x>d: nearest[home]=Vector2i(d,id)
	for id in clients:
		if food.Industry.accepts(food.buildings[id],1): clients[id]=clients[id].filter(func(home):return home in nearest and nearest[home].y==id)
		clients[id].sort_custom(func(a,b):return food.Industry.priority(food,a)>food.Industry.priority(food,b))
	for id in carts.keys():
		if not food.buildings.has(id) or not food.buildings[id].has("trip"):
			carts[id].queue_free()
			carts.erase(id)
	food.allocate_storage()
	for id in clients:
		var doors=dock(id)
		if doors and id in food.models:
			var delta=food.cell_of(doors[0])-food.cell_of(id)
			food.models[id].rotation.y=atan2(delta.x,delta.y)
	for p in food.houses.values(): p.shop=false
	for id in clients:
		if food.buildings[id].workers>0:
			for home in clients[id]: food.houses[home].shop=true
	food.end_routes()

func dock(id):
	var district=food
	if district.routing_depth==0: return find_dock(id)
	if not district.dock_cache.has(id): district.dock_cache[id]=find_dock(id)
	return district.dock_cache[id]

func find_dock(id):
	var points=PackedInt32Array()
	var cells=food.building_cells(id) if id in food.buildings else [food.cell_of(id)]
	for cell in cells:
		for d in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
			var p=cell+d
			if food.has_road(p) and not food.index_of(p) in points: points.append(food.index_of(p))
	if points and id in food.buildings and (food.buildings[id].type in food.Works.SITES or food.buildings[id].type in food.Diet.RECIPES):
		var v=food.cell_of(points[0])-food.cell_of(id)
		if id in food.models:
			var m=food.models[id]
			m.rotation.y=atan2(signi(v.x),0) if v.x in [-1,2] else atan2(0,signi(v.y))
			m.gate=m.to_local(food.host.get_ref().ground(points[0]))
		return PackedInt32Array([points[0]])
	if points and id in food.buildings and food.buildings[id].type in ["pottery","weaver"]:
		var center=food.cell_of(id)+Vector2i.ONE
		var gate=points[0]
		for p in points:
			if food.cell_of(p).distance_squared_to(center)<food.cell_of(gate).distance_squared_to(center): gate=p
		var v=food.cell_of(gate)-center
		if id in food.models:
			food.models[id].rotation.y=atan2(signi(v.x),0) if absi(v.x)==2 else atan2(0,signi(v.y))
		return PackedInt32Array([gate])
	return points

func choose_trip(h,id,s):
	if not food.market.INPUT.has(s.type) or food.Orders.paused(s): return
	if s.type=="shop" and not food.Industry.accepts(s,1): return
	var source_kind=food.market.INPUT[s.type]
	var stock=s.stock if s.type=="shop" else s.raw
	var trigger=40
	if s.type=="shop": trigger=clampi(clients.get(id,[]).size()*4,12,60)
	if s.workers==0 or stock>=trigger or food.market.affordable(s,food.market.PRICES[source_kind])<1: return
	var best=[]
	var target=-1
	for other in food.buildings:
		var b=food.buildings[other]
		if b.type!=source_kind or b.stock<=0: continue
		# При наличии местного поставщика не посылаем тележку через весь город за малой партией.
		var dist=Roads.nearest(food.routes[id],dock(other))
		if dist>10 and s.type!="quern":
			var local=false
			for near in food.buildings:
				var supplier=food.buildings[near]
				if supplier.type!=source_kind or not supplier.workers: continue
				var lead=Roads.nearest(food.routes[id],dock(near))
				if lead>=0 and lead<=10 and (supplier.stock>0 or supplier.raw>0 or supplier.has("trip")):
					local=true
					break
			if local: continue
		if b.stock<12 and stock>=10: continue
		var path=Roads.path(food,dock(id),dock(other))
		if not path or path.size()>B.GOODS_REACH+1: continue
		if best and path.size()>=best.size(): continue
		best=path
		target=other
	if target<0: return
	var start=food.models[id].position
	var goal=h.ground(food.index_of(best[0]))
	var pos=start.lerp(goal,.57)
	s.trip={target=target,path=best,index=0,back=false,cargo=0,pos=pos,angle=atan2(goal.x-start.x,goal.z-start.z),phase=0.,delay=0.,blocked=false}

func route_home(h,id,t):
	var p=Vector2i(floori(t.pos.x),floori(t.pos.z))
	var starts=PackedInt32Array()
	if food.has_road(p): starts.append(food.index_of(p))
	t.path=Roads.path(food,starts,dock(id))
	t.index=0
	t.back=true
	t.blocked=t.path.is_empty()

func drive(h,id,s,dt):
	var t=s.trip
	if not carts.has(id):
		var cart=Cart.new()
		h.land.add_child(cart)
		cart.assemble(s.type)
		carts[id]=cart
	var actor=carts[id]
	var walking=false
	var turn=t.angle
	if t.delay>0.: t.delay=maxf(0.,t.delay-dt)
	elif dt>0.:
		if t.blocked:
			route_home(h,id,t)
			if t.blocked: t.delay=.5
		elif t.index<t.path.size():
			var cell=t.path[t.index]
			if not food.has_road(cell):
				route_home(h,id,t)
			else:
				var goal=h.ground(food.index_of(cell))
				var d=goal-t.pos
				if d.length_squared()>.00001: turn=atan2(d.x,d.z)
				var next=t.pos.move_toward(goal,(2.9 if s.get("kit104",{}).get("Упряжь",0) else 2.55)*dt)
				t.phase+=next.distance_to(t.pos)*13.
				t.pos=next
				walking=true
				if t.pos.distance_to(goal)<.001:
					t.index+=1
					if t.index==t.path.size(): t.delay=.55
		elif not t.back:
			var b=food.buildings.get(t.target)
			if b and b.type==food.market.INPUT[s.type] and food.index_of(t.path[-1]) in dock(t.target):
				var room=80-(s.stock if s.type=="shop" else s.raw)
				var n=food.market.deal(s,b,b.type,mini(40,mini(room,b.stock)))
				b.stock-=n
				t.cargo=n
				if b.type=="field": food.allocate_storage()
			t.back=true
			t.path.reverse()
			t.index=0
			t.delay=.42
		else:
			if t.path.is_empty() or food.index_of(t.path[-1]) not in dock(id):
				route_home(h,id,t)
				return
			if s.type=="shop": s.stock+=t.cargo
			else: s.raw+=t.cargo
			s.received+=t.cargo
			s.erase("trip")
			actor.queue_free()
			carts.erase(id)
			sell(h)
			return
	t.angle=lerp_angle(t.angle,turn,minf(1.,dt*14.))
	actor.position=t.pos
	actor.rotation.y=t.angle
	actor.roll(t.phase,walking,t.cargo)

func sell(h):
	# Сначала минимум всем семьям. Оставшийся хлеб идёт в запас.
	for target in range(1,7):
		for id in clients:
			var s=food.buildings[id]
			if not s.workers or s.stock<=0 or not food.Industry.accepts(s,1): continue
			for home in clients[id]:
				if s.stock<=0: break
				var p=food.houses[home]
				if p.bread>=target: continue
				if not food.market.deal(p,s,"shop",1,true): continue
				s.stock-=1
				s.sold+=1
				p.bread+=1
				p.joy=mini(100,p.joy+2)
				p.empty.erase(-1)
				if p.has("short101"): p.short101.erase(-1)
				if p.bread>=3: p.hunger=0

func consume(h):
	var changes={}
	for c in h.homes.life.families:
		var f=h.homes.life.families[c]
		var p=food.pantry(f)
		if p.bread>0: p.bread-=1
		p.meals+=1
		if p.meals%3==0:
			p.joy=maxi(0,p.joy-3)
			for slot in [1,4]:
				if p.plates[slot]: p.plates[slot].pop_front()
				p.goods[slot]=p.plates[slot].size()
		if not p.has("short101"): p.short101={}
		for g in [-2,-1,0,1,3,4]:
			if g in GOODS and p.missing96[g]<3: continue
			var amount=p.drink if g==-2 else (p.bread if g==-1 else p.goods[g])
			if amount>0:
				p.empty.erase(g)
				p.short101.erase(g)
			elif not p.empty.has(g):
				p.short101[g]=p.short101.get(g,0)+1
				if g in GOODS or p.short101[g]>=4:
					p.empty[g]=true
					changes[c]=g
		if p.bread==0:
			p.hunger+=1
			p.joy=maxi(0,p.joy-9)
	# До проверки уровня семья может пополнить исчерпанные запасы с прилавка.
	if not changes.is_empty():
		for id in clients: food.diet.retail(h,id,food.buildings[id])
		for c in changes.keys():
			var g=changes[c]
			if g in [1,4] and h.homes.life.families[c].pantry.goods[g]>0: changes.erase(c)
	for c in h.homes.plots:
		if c in changes: continue
		var p=h.homes.life.families[c].pantry
		for k in range(4,8):
			if h.homes.plots[c]>=food.Civic.FROM[k] and p.civic[k].miss>=food.Civic.DURATION[k]+6:
				changes[c]=-10-k
				for j in range(4,8): p.civic[j].miss=0
				break
	for c in changes: downgrade(h,c,changes[c])
	if changes:
		refresh(h)
		h.rain89.net.refresh(h)

func downgrade(h,c,g):
	var houses=h.homes
	var old=houses.plots[c]
	if old<=1: return
	food.state.drops101=food.state.get("drops101",0)+1
	var f=houses.life.families[c]
	var turn=f.turn
	var door=houses.life.entrance(c)
	var start=door-houses.doorstep(Vector2i.ZERO,houses.size(old-1),turn)
	var q=houses.check(start,old-1,c)
	q.turn=turn
	var water=f.get("rain89",{})
	if water.has("trip"):
		if water.trip.drawn: h.rain89.R.deliver(water)
		else: water.erase("trip")
	if old==4 and water: water.stock=0.
	for a in h.rain89.walkers.duplicate():
		if a.home==c: h.rain89.remove_carrier(a)
	houses.remove(c)
	houses.put(q)
	f.plan=q.plan
	var cause=NAMES[g] if g>=-2 else food.Civic.SERVICE[-10-g]
	f.note=("Закончился товар · " if g>=-2 else "Нет услуги · ")+cause
	houses.life.families[start]=f
	if h.rain89.selected==c: h.rain89.selected=start
	notice="%s · дом %s → %s"%[cause,houses.ROMAN[old],houses.ROMAN[old-1]]
	remaining=6.
	h.m.dirty=true

func tick(h,dt):
	remaining=maxf(0.,remaining-dt)
	if pending: refresh(h)
	timer-=dt
	if dt>0: food.haul.review(dt)
	if timer<=0.:
		timer=.4
		if dt>0.:
			sell(h)
			for id in food.buildings:
				var b=food.buildings[id]
				if not b.has("trip"): choose_trip(h,id,b)
	for id in food.buildings:
		var s=food.buildings[id]
		if s.has("trip"): drive(h,id,s,dt)
	food.state.meal_time+=dt
	while food.state.meal_time>=5.:
		food.state.meal_time-=5.
		consume(h)
	badge.inspect(h,food)
