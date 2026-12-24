extends RefCounted
const Industry=preload("res://sim/industry125.gd")
var local125
const Foreign=preload("res://sim/foreign123.gd")
var customs
const Supply=preload("res://sim/supply122.gd")
const Orders=preload("res://sim/orders121.gd")
const Warehouse=preload("res://sim/warehouse119.gd")
const Clay=preload("res://sim/clay118.gd")
const B=preload("res://data/balance.gd")
const Month=preload("res://sim/month.gd")
const Roads=preload("res://sim/roads.gd")
const World=preload("res://sim/world.gd")
var market=preload("res://sim/market93.gd").new()
var trade=preload("res://sim/trade92.gd").new()
const Diet=preload("res://sim/diet95.gd")
var yard=preload("res://sim/build97.gd").new()
const Edu=preload("res://sim/academy113.gd")
var university
const Civic=preload("res://sim/community110.gd")
var community
var street=preload("res://view/neighborhood109.gd").new()
var tour
var haul=preload("res://sim/haul100.gd").new()
var craft=preload("res://sim/craft96.gd").new()
var diet=Diet.new()
var names={}
const Pottery=preload("res://sim/pottery102.gd")
const Works=preload("res://sim/works104.gd")
var districts105=false
var supply_panel
var roster
const Weaver=preload("res://sim/weaver103.gd")
const NAMES={"weaver":"Ткацкая","pottery":"Гончарная","shop":"Лавка","field":"Пшеничная ферма","granary":"Зернохранилище","quern":"Мельница","bakery":"Пекарня"}
const GOODS={"shop":"На прилавке","field":"Пшеница","granary":"На хранении","quern":"Мука","bakery":"Хлеб"}
var buildings={}
var houses={}
var transfers=[]
var width
var height
var host
var occupied={}
var selected=null
var kind="field"
var models={}
var piers={}
var label
var tools
var preview={}
var due=0.
var last_cell=null
var state
var routes={}

# Внутри одного расчёта сеть неизменна. Между расчётами сравниваем
# проходимость и высоты, включая мосты, разрушенные и закрытые дороги.
var routing_depth=0
var dock_cache={}
var road_snapshot=PackedInt32Array()
var neighbors={}
var distance_fields={}
var road_width=0

func begin_routes(h):
	routing_depth+=1
	if routing_depth>1: return
	var snapshot=PackedInt32Array()
	snapshot.resize(width*height)
	snapshot.fill(-1)
	var m=h.m
	for i in m.cells:
		if m.level(i)>=2 and m.net.has_point(i): snapshot[i]=h.w.levels[i]
	for i in m.bridges:
		if m.net.has_point(i): snapshot[i]=h.w.levels[i]
	if road_width==width and snapshot==road_snapshot: return
	road_width=width
	road_snapshot=snapshot
	distance_fields.clear()
	neighbors.clear()
	for i in snapshot.size():
		if snapshot[i]<0: continue
		var links=PackedInt32Array()
		var c=h.w.cell_of(i)
		for d in Roads.DIRS:
			var p=c+d
			if not h.w.in_bounds(p): continue
			var j=h.w.index_of(p)
			if snapshot[j]>=0 and absi(snapshot[i]-snapshot[j])<=1: links.append(j)
		neighbors[i]=links

func end_routes():
	routing_depth-=1
	if routing_depth==0: dock_cache.clear()

func can_route(sources):
	for i in sources:
		if not neighbors.has(i): return false
	return true

func district_distances(sources:PackedInt32Array)->PackedInt32Array:
	if distance_fields.has(sources): return distance_fields[sources]
	var dist:=PackedInt32Array()
	dist.resize(width*height)
	dist.fill(-1)
	var queue:=sources.duplicate()
	for i in sources: dist[i]=0
	var head:=0
	while head<queue.size():
		var i:=queue[head]
		head+=1
		for j:int in neighbors[i]:
			if dist[j]==-1:
				dist[j]=dist[i]+1
				queue.append(j)
	if distance_fields.size()>=256: distance_fields.clear()
	distance_fields[sources.duplicate()]=dist
	return dist

func side(k): return 3 if k=="plaza125" else 2 if k=="royal125" else 2 if k in Foreign.TYPES or k in Civic.TYPES else 3 if k in ["weaver","pottery"] else 2 if k in ["quern","warehouse"] or k in Works.SITES or k in Diet.SITES else 1 if k=="shop" else B.BUILDINGS[k].size
func index_of(c): return host.get_ref().w.index_of(c)
func cell_of(i): return host.get_ref().w.cell_of(i)
func level_at(c): return host.get_ref().w.level_at(c)
func has_road(c):
	var h=host.get_ref()
	return h.w.in_bounds(c) and h.m.level(index_of(c))>=2 and h.m.net.has_point(index_of(c))

func building_cells(id):
	var cells=[]
	var span=3 if buildings[id].get("plaza125",false) else side(buildings[id].type)
	for y in span:
		for x in span: cells.append(cell_of(id)+Vector2i(x,y))
	return cells

func staffing(id): return float(buildings[id].workers)/B.BUILDINGS[buildings[id].type].workers
func record(k):
	var original=k
	if k=="plaza125": k="shop"
	if k=="royal125": k="warehouse"
	var b={type=k,lots={},age=0,mature=false,counter={},cash=0,raw=0,processing=0.,team=[],credit=0,tax=0,earned=0,sales=0,cost=0,rotation_steps=0,protected_grain=0,goods={0:0,1:0,3:0,4:0},received=0,sold=0,workers=0,stock=0,dry=false,sown=false,wet=0.,days=0.,made=0}
	market.fund(b,market.CAPITAL.get(k,1500 if k in Diet.RECIPES else 160))
	market.ledger.init_site(b)
	if original=="plaza125": b.stalls126=[1]
	if original in Industry.BUILD: b[original]=true
	if k in Foreign.TYPES: Foreign.init(b)
	if k=="warehouse":
		b.bin96={}
		b.owners119=[]
		b.sent102=0
	if k=="pottery": Pottery.init(b)
	if k=="weaver": Weaver.init(b)
	if k in Works.SITES: Works.init(b)
	if k=="shop": b.stores={}
	return b
func pantry(f):
	if not f.has("pantry"):
		f.pantry={plates={1:["Сушёный инжир","Финики"],4:["Сыр","Чечевичная похлёбка"]},people=3,bread=6,hunger=0,shop=false,cash=0,joy=60,credit=0,tax=0,empty={},goods={0:2,1:2,3:2,4:2},meals=0,offset=f.job%4}
		market.data.serial=market.data.get("serial",0)+1
		f.pantry.uid=market.data.serial
		market.fund(f.pantry,960)
	Civic.init_home(f.pantry)
	market.ledger.family(f.pantry)
	craft.init_home(f.pantry)
	var water=f.get("rain89",{})
	f.pantry.drink=preload("res://sim/rain89.gd").drinking(water)
	f.pantry.water_target=water.get("per_day",4.)
	return f.pantry

func labor_order(id):
	var k=buildings[id].type
	if k=="warehouse": return 500000+id
	return market.ledger.labor(k)+id+(300000 if k in Works.SITES else 0)+(0 if k not in Diet.SITES else (100000 if k=="fish" else 200000))

func connect_roads(h,budget=null):
	houses={}
	var access={}
	for c in h.homes.life.families:
		var id=index_of(c)
		houses[id]=pantry(h.homes.life.families[c])
		var door=h.homes.life.entrance(c)
		access[id]=PackedInt32Array([index_of(door)]) if has_road(door) else PackedInt32Array()
	routes={}
	var available={}
	for id in houses: available[id]=houses[id].people-houses[id].degree.count(0)
	var ids=buildings.keys()
	var priority={}
	for id in ids: priority[id]=labor_order(id)
	ids.sort_custom(func(a,b): return priority[a]<priority[b])
	var pool={}
	for id in ids:
		var b=buildings[id]
		if budget and budget.due(): await budget.resume
		b.address98=cell_of(id)
		var dist=Roads.distances(self,trade.dock(id))
		routes[id]=dist
		b.workers=0
		b.team=[]
		var jobs=0 if b.type in Foreign.TYPES else 1 if b.type in Works.SITES or b.type in Diet.SITES and b.type!="fish" else 2
		var candidates=Month._houses_by_distance(dist,houses.keys(),access,B.WORK_REACH)
		candidates.sort_custom(func(a,b): return houses[a].shifts98+3-available[a]<houses[b].shifts98+3-available[b])
		pool[id]=candidates
		for home in candidates:
			var n=mini(available[home],mini(1,jobs-b.workers))
			available[home]-=n
			b.workers+=n
			for j in n: b.team.append(home)
			if b.workers==jobs: break
	for id in ids:
		var b=buildings[id]
		var jobs=0 if b.type in Foreign.TYPES else 1 if b.type in Works.SITES or b.type in Diet.SITES and b.type!="fish" else 2
		while b.workers<jobs and match_worker(id,pool,available,{}): b.workers+=1
	Civic.hire(self,available,pool,access)
	return access

# Переназначаем смену только при наличии замены в прежней мастерской.
func match_worker(id,pool,available,visited):
	if id in visited: return false
	visited[id]=true
	var team=buildings[id].team
	for home in pool[id]:
		if home in team: continue
		if available[home]>0:
			available[home]-=1
			team.append(home)
			return true
		for other in pool:
			if other in visited or home not in buildings[other].team: continue
			if match_worker(other,pool,available,visited):
				buildings[other].team.erase(home)
				team.append(home)
				return true
	return false

func supply(h,id,amount=1.):
	var doors=[]
	for i in Roads.access(self,building_cells(id)): doors.append(cell_of(i))
	var site=h.rain89.net.water.choose(h,doors,amount)
	return h.homes.life.shared89.basins.get(site)

func advance(h,budget=null):
	begin_routes(h)
	Industry.grow(self,h)
	await trade.refresh(h,budget)
	if budget and budget.due(): await budget.resume
	var ids=buildings.keys()
	ids.sort()
	transfers.clear()
	var m=state.month
	state.previous_baked=state.baked
	state.previous_milled=state.milled
	state.baked=0
	state.milled=0
	state.harvest=0
	allocate_storage()
	state.hungry=0
	for id in ids:
		var b=buildings[id]
		b.made=0
		if b.type in h.rain89.net.water.CROPS: h.rain89.net.water.irrigate(self,h,id)
		if b.type!="field": continue
		if m==B.SOW_MONTHS[0]: b.stock=mini(b.stock,b.protected_grain)
		if m in B.SOW_MONTHS and b.workers>0: b.sown=true
		if m==B.HARVEST_MONTH and b.sown:
			var rain=clampf(100.*b.wet/maxf(.01,b.days*.6),B.CROP_RAIN_MIN,B.CROP_RAIN_MAX)
			b.made=roundi(B.FIELD_YIELD*(1.1 if Edu.known(self,24) else 1.)*(1.05 if b.get("kit104",{}).get("Орудия",0) else 1.)*staffing(id)*(1.+(rain*.01-1.)*B.CROP_RAIN_SHARE))
			b.made=mini(b.made,maxi(0,384-b.stock))
			state.harvest+=b.made
			b.stock+=b.made
			if not b.has("bin96"): b.bin96={}
			craft.add(b,"Солома",mini(b.made/4,maxi(0,96-b.bin96.get("Солома",0))))
			b.sown=false
			b.wet=0.
			b.days=0.
	allocate_storage()
	for id in ids:
		var b=buildings[id]
		if b.type=="bakery": b.water_checked=false
	market.ledger.relay()
	market.ledger.support()
	if budget and budget.due(): await budget.resume
	await diet.run_month(h,m,budget)
	if budget and budget.due(): await budget.resume
	await craft.run_month(h,m,budget)
	end_routes()
	if budget and budget.due(): await budget.resume
	market.settle(self)
	Civic.finish_month(self)
	last_cell=null
	h.m.dirty=true
	for p in houses.values():
		if p.bread==0: state.hungry+=1
	state.month=m%12+1
	print("FOOD93 month=",m," harvest=",state.harvest," ground=",state.previous_milled," baked=",state.previous_baked," hungry=",state.hungry)
	due=0.

# Хранилище защищает урожай от порчи. Владельцем зерна остаётся ферма.
func allocate_storage():
	for b in buildings.values():
		b.protected_grain=0
		if b.type=="granary": b.stock=0
	for id in buildings:
		var field=buildings[id]
		if field.type!="field": continue
		for store in buildings:
			var g=buildings[store]
			if g.type!="granary" or not g.workers: continue
			var d=Roads.nearest(routes[id],trade.dock(store))
			if d<0 or d>B.GOODS_REACH: continue
			var n=mini(B.GRANARY_CAPACITY+(8 if g.get("kit104",{}).get("Мешок",0) else 0)+(8 if g.get("jar96",0) else 0)-g.stock,field.stock-field.protected_grain)
			g.stock+=n
			field.protected_grain+=n

func produce(h,dt):
	for id in buildings:
		var b=buildings[id]
		if b.type not in ["quern","bakery"] or not b.workers or b.raw<=0 or b.stock>=80: continue
		if Orders.paused(b): continue
		var mill=b.type=="quern"
		if not mill and not b.get("water_checked",false):
			var water=supply(h,id)
			b.dry=water==null
			if water!=null: water.stock-=1.
			b.water_checked=true
		var speed=B.QUERN_PER_MONTH if mill else B.BAKERY_PER_MONTH
		if mill and b.get("kit104",{}).get("Зернотёрка",0): speed*=1.1
		b.processing+=dt*(1.15 if Edu.known(self,2) else 1.)*speed*staffing(id)*(B.WATER_DRY_SHARE if b.dry else 1.)/15.
		var n=mini(floori(b.processing),mini(b.raw,80-b.stock))
		if Orders.manual(b):
			var o=b.orders121[0]
			n=mini(n,o.goal-o.done)
			if n>0: Orders.finish(self,id,b,o.serial,n)
		b.processing-=n
		b.stock+=n
		b.raw-=n
		b.rotation_steps+=n
		b.made+=n
		if mill: state.milled+=n
		else: state.baked+=n

func plan(h,c,k):
	var n=side(k)
	var start=c-Vector2i.ONE*floori(n*.5)
	var q={ids=[],error="",start=start}
	var high=-INF
	var low=INF
	for y in n:
		for x in n:
			var p=start+Vector2i(x,y)
			if not h.w.in_bounds(p):
				q.error="За краем карты"
				continue
			var i=index_of(p)
			q.ids.append(i)
			var z=h.ground(i).y
			low=minf(low,z)
			high=maxf(high,z)
			if i in occupied or i in h.homes.taken or i in h.homes.life.reserved or i in h.rain89.net.occupied: q.error="Участок занят"
			elif h.port.inside(p) or (h.w.beach_blocks(p) and k not in preload("res://sim/geology107.gd").BANK) or h.w.unusable89(i) or not h.w.is_free(p) or h.m.level(i)>=2 or i in h.m.bridges: q.error="Нужна свободная суша"
			elif not h.m.net.has_point(i) and not i in h.trees: q.error="Непроходимая клетка"
			for job in h.m.jobs:
				if job[0]==i: q.error="Идёт укладка дороги"
			for line in h.m.lines:
				if i in line.path: q.error="Здесь проходит маршрут"
	if not q.error: q.error=preload("res://sim/geology107.gd").reason(h,start,k)
	if k in ["fish","ship125"]:
		var near=false
		for x in range(-7,8):
			for y in range(-7,8):
				var p=c+Vector2i(x,y)
				if h.w.in_bounds(p) and h.w.terrain[index_of(p)] in [h.homes.T.SEA,h.homes.T.WATER]: near=true
		if not near: q.error="Нужен берег в пределах 7 клеток"
	if k in Foreign.TYPES:
		if Foreign.find(self,k)>=0: q.error="Уже построено"
		elif k==Foreign.SEA and (c.y!=46 or c.x not in [28,29,30]): q.error="Пристройка к порту · место (28, 46)"
	if high-low>.23: q.error="Слишком крутой склон"
	if k=="guard" and not Edu.known(self,4): q.error="Изучите военное дело в университете"
	return q

func sync(h):
	trade.pending=true
	state=h.homes.life.shared89.food
	buildings=state.sites
	market.setup(self)
	yard.setup(self)
	Industry.migrate(self)
	for i in occupied:
		if i in h.homes.taken or i in h.rain89.net.occupied: continue
		if i not in h.clearing.cleared: h.clearing.show_cell(i,true)
		if not h.m.net.has_point(i): h.m.open_cell(i)
	occupied.clear()
	for id in models.keys():
		if not id in buildings or models[id].kind!=buildings[id].type or models[id].get_meta("variant",false)!=(buildings[id].get("plaza125",false) or buildings[id].get("royal125",false)):
			piers.erase(id)
			models[id].queue_free()
			models.erase(id)
	for id in buildings:
		for p in building_cells(id):
			var i=index_of(p)
			occupied[i]=id
			h.clearing.show_cell(i,false)
			if h.m.net.has_point(i): h.m.net.remove_point(i)
			h.m.cells.erase(i)
		if id in models:
			if buildings[id].has("stalls126"): models[id].show_stalls(buildings[id].stalls126)
			continue
		var k=buildings[id].type
		var model=preload("res://view/yard104.gd").new() if k in Works.SITES or k in Diet.RECIPES else preload("res://view/weaver103.gd").new() if k=="weaver" else preload("res://view/pottery102.gd").new() if k=="pottery" else preload("res://view/farms95.gd").new() if k in Diet.SITES else preload("res://view/food91.gd").new()
		h.land.add_child(model)
		var center=Vector2(cell_of(id))+Vector2.ONE*((3 if buildings[id].has("stalls126") else side(k))*.5)
		model.position=Vector3(center.x,h.land.relief.height_at(center)*h.land.RISE,center.y)
		model.build_site(k,h.land)
		if buildings[id].get("plaza125",false):
			model.position.y+=.085
			model.square125()
			model.show_stalls(buildings[id].stalls126)
		if buildings[id].get("royal125",false): model.royal125()
		models[id]=model
		if k in Foreign.TYPES:
			var visitors=preload("res://view/visitors123.gd").new()
			visitors.name="Visitors"
			model.add_child(visitors)
		if k in Works.FARM: preload("res://view/yard104.gd").attach_farm(model,k)
		if k=="fish":
			var pier=preload("res://view/fishing101.gd").new()
			model.add_child(pier)
			pier.setup(h,id,center)
			piers[id]=pier
	Civic.init_city(self)
	street.reserve(h,self)
	await connect_roads(h)
	allocate_storage()
	h.m.dirty=true
	due=0.

func setup(h):
	host=weakref(h)
	haul.source=weakref(self)
	width=h.w.width
	height=h.w.height
	trade.setup(h,self)
	diet.setup(h,self)
	craft.setup(h,self)
	state={output={},waste=0,eaten={},market=market.fresh(),sites={},meal_time=0.,month=2,harvest=0,milled=0,baked=0,hungry=0}
	h.homes.life.shared89.food=state
	market.setup(self)
	var east=[[25,33,"herd"],[27,33,"field"],[37,33,"field"],[31,33,"quern"],[34,33,"granary"],[35,32,"bakery"],[34,29,"plaza125"],[31,18,"grove"],[33,18,"trees"],[39,23,"garden"],[39,25,"herd"],[39,27,"milkroom"],[39,29,"cook"],[31,14,"pottery"]]
	for spec in [[25,27,"weaver"],[17,14,"pottery"],[10,33,"field"],[17,32,"bakery"],[14,33,"quern"],[16,33,"granary"],[20,33,"field"],[19,29,"plaza125"],[10,37,"barley"],[13,37,"garden"],[16,37,"trees"],[19,37,"vine"],[22,37,"olives"],[25,37,"hives"],[10,39,"herd"],[13,39,"milkroom"],[16,39,"cook"],[19,39,"press"],[22,39,"dry"],[25,48,"fish"]]+Works.START+east+[[8,15,"warehouse"]]:
		var k=spec[2]
		var q=plan(h,Vector2i(spec[0],spec[1]),k)
		if q.error!="":
			push_error(str(spec)+" "+q.error)
			continue
		var b=record(k)
		if k in ["gold","silver"]: b.stores={"Уголь":1}
		if k=="gypsum": b.stores={"Дрова":1}
		if k=="kilns": b.stores={"Глина":3,"Солома":1}
		if k=="hides": b.stores={"Шкура":2}
		if k=="joiner": b.stores={"Дерево":1}
		if k=="weaver":
			b.stores={"Руно":4}
			b.queue102="Ткань"
		if k=="pottery":
			b.stores={"Глина":6,"Дрова":2}
			b.queue102="Посуда"
		if k=="plaza125":
			b.stalls126=[1,2,3] if spec[0]<28 else [1,2]
			b.stores={"Посуда":3,"Ткань":3} if spec[0]<28 else {"Посуда":2}
		if k=="field": b.sown=true
		if k=="field": b.stock=30
		if k=="bakery": b.stock=36
		state.sites[index_of(q.start)]=b
	Edu.founders(h,self)
	sync(h)
	diet.seed()
	for b in buildings.values():
		if b.type=="field": b.bin96={"Солома":6}
		if b.type=="herd": b.bin96={"Руно":8}
	buildings[index_of(Vector2i(9,32))].bin96["Солома"]-=1
	for c in h.homes.plots:
		var fam=h.homes.life.families[c]
		var p=pantry(fam)
		fam.goods=0
		if c==Vector2i(18,24): p.bin96={"Глина":4,"Стебли":6,"Дерево":2}
		if c==Vector2i(18,18): p.bin96={"Дрова":6}
		if c==Vector2i(31,20): p.bin96={"Пряжа":8,"Ткань":4}
		for n in p.bin96.values(): fam.goods+=n
	for c in h.homes.plots:
		var p=pantry(h.homes.life.families[c])
		var target=market.INITIAL[h.homes.plots[c]]
		if c==Vector2i(10,18): target=5400
		market.fund(p,maxi(0,target-p.cash))
	print("FOOD113 sites=",buildings.size())
	label=Label.new()
	h.add_child(label)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	label.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	label.offset_right=-22
	label.offset_top=22
	label.add_theme_stylebox_override("normal",h.rain89.label.get_theme_stylebox("normal"))
	label.add_theme_color_override("font_color",Color("ffdf9f"))
	label.add_theme_font_size_override("font_size",17)
	community=preload("res://view/community110.gd").new()
	community.setup(h)
	university=preload("res://view/academy113.gd").new()
	university.setup(h)
	h.overlay.draw.connect(draw.bind(h))
	h.land.cover_rebuilt.connect(cover.bind(h))

func cover(h):
	for i in occupied: h.clearing.show_cell(i,false)
	for i in street.cells: h.clearing.show_cell(i,false)

func menu(h,row,layout):
	names=NAMES.duplicate()
	names["warehouse"]="Городской склад"
	names.merge(Foreign.TYPES)
	names.merge(Industry.BUILD)
	names.merge(Civic.TYPES)
	names.merge(Diet.SITES)
	names.merge(Works.SITES)
	tools=HBoxContainer.new()
	h.button(row," Производство ",toggle.bind(h))
	h.button(row," Рацион ",diet.toggle).tooltip_text="Запасы, цепочки и источники"
	h.button(row," Товары ",craft.toggle).tooltip_text="Выпуск, дворы и рецепты"
	craft.priority=h.button(layout," Сначала ",craft.switch_mode)
	craft.priority.hide()
	yard.menu(h,row)
	supply_panel=preload("res://view/supply122.gd").new()
	supply_panel.setup(h,self,row)
	customs=preload("res://view/customs123.gd").new()
	customs.setup(h,self)
	local125=preload("res://view/industry125.gd").new()
	local125.setup(h,self)
	market.menu(h,row)
	market.ledger.menu(h,layout)
	tour=preload("res://view/tour99.gd").new()
	tour.setup(h,self,row)
	layout.add_child(tools)
	tools.alignment=BoxContainer.ALIGNMENT_CENTER
	for k in ["weaver","pottery","plaza125","field","granary","quern","bakery"]: h.button(tools," %s  ·  %d ₪ "%[names[k],market.PRICES94[k]],choose.bind(h,k)).tooltip_text="%d×%d · "%[side(k),side(k)]+yard.text_of(yard.SITES[k])
	diet.menu(h,layout)
	roster=preload("res://view/roster104.gd").new()
	roster.setup(h,self,layout)
	tools.hide()

func toggle(h):
	tools.visible=not tools.visible
	for bar in diet.rows: bar.visible=tools.visible
	h.choose(0)
	if tools.visible: h.hint.text="Выберите производство · цены в шекелях"

var locations107=[]
var next107=-1
func next_deposit(h):
	if not locations107:
		h.hint.text="Нет доступной площадки"
		return
	next107=(next107+1)%locations107.size()
	var c=locations107[next107]
	var o=h.land.orbit
	h.land.follow_bird=false
	h.land.offset89=0.
	o.goal_target=h.ground(index_of(c))
	o.goal_dist=13.
	o.goal_tilt=1.04
	o.snap()
	h.hint.text=names[kind]+" · "+str(c)+" · G — следующая площадка"

func choose(h,k):
	kind=k
	street.turn=0
	locations107.clear()
	next107=-1
	if k in Works.MINES or k=="iron125":
		var geo=preload("res://sim/geology107.gd")
		for y in range(1,height):
			for x in range(1,width):
				var p=Vector2i(x,y)
				if geo.reason(h,p-Vector2i.ONE,k): continue
				if not plan(h,p,k).error: locations107.append(p)
	h.choose(9)
	h.hint.text=names[k]+"   ·   %d ₪"%market.PRICES94[k]
	preview={}
	if k in Works.MINES: h.hint.text+=" · G — свободные площадки"

func edit(h,id,old):
	h.builder.history.append({food=id,prior=old})
	if h.builder.history.size()>32: h.builder.history.pop_front()

func undo(h,e):
	if not e.prior and e.food in buildings and Warehouse.protected_site(self,e.food):
		h.builder.history.append(e)
		h.hint.text="Сначала освободите склад и завершите рейсы"
		return
	if e.prior:
		buildings[e.food]=e.prior
		market.fund(e.prior,e.get("refund",0))
	else:
		yard.undo(e.bill,e.materials)
		market.close(buildings[e.food])
		buildings.erase(e.food)
	sync(h)
	h.hint.text="Изменение отменено"

func input(h,c,i):
	if h.mode==9:
		var q=plan(h,c,kind)
		if q.error!="":
			h.hint.text=q.error
			return true
		var id=index_of(q.start)
		var price=market.PRICES94[kind]
		var bill=yard.quote(yard.SITES[kind])
		if not yard.pay(price,bill):
			h.hint.text=yard.refusal(price,bill)
			return true
		if kind in Civic.TYPES:
			street.build(h,self,c,kind)
			h.builder.history.back().materials=bill
			return true
		edit(h,id,null)
		h.builder.history.back().bill=price
		h.builder.history.back().materials=bill
		buildings[id]=record(kind)
		selected=id
		sync(h)
		h.hint.text=names[kind]+" · построено"
		if buildings[id].cash<100 and (kind in Works.SITES or kind in ["plaza125","shop","pottery","weaver"]): h.hint.text+=" · Обзор → Внести 200 ₪ на закупки"
		return true
	if i in street.cells and h.mode==6:
		street.change(h,self,street.cells[i],null)
		h.hint.text="Учреждение снесено"
		return true
	if i in occupied:
		if h.mode==6:
			var id=occupied[i]
			if Warehouse.protected_site(self,id):
				h.hint.text="Завершите рейсы и освободите склад в режиме выдачи"
				return true
			edit(h,id,buildings[id])
			h.builder.history.back().refund=buildings[id].cash
			market.close(buildings[id])
			buildings.erase(id)
			sync(h)
			h.hint.text="Постройка снесена"
			return true
		if h.mode==0:
			selected=occupied[i]
			if buildings[selected].has("stalls126"): local125.open(2)
			if buildings[selected].type in Foreign.TYPES: customs.open(buildings[selected].type)
			h.rain89.selected=null
			due=0.
			return true
	if h.mode==0:
		selected=null
		if i in street.cells:
			if state.community.sites[street.cells[i]].kind in [0,2]: university.open(street.cells[i])
			else: community.open()
			return true
	return false

func coverage(h,q):
	var roads=Roads.access(self,q.ids.map(func(i): return cell_of(i)))
	if kind in ["shop","bakery"]: roads=trade.dock(index_of(q.start))
	q.near=not roads.is_empty()
	q.served={}
	if kind not in ["shop","plaza125"] or not q.near: return
	var dist=Roads.distances(self,roads)
	for home in h.homes.plots:
		var door=h.homes.life.entrance(home)
		if not has_road(door): continue
		var d=dist[index_of(door)]
		if d>=0 and d<=B.BREAD_REACH: q.served[home]=true

func draw(h):
	if h.mode==9:
		preload("res://sim/geology107.gd").draw(h,kind)
		for c in locations107:
			var pt=h.ground(index_of(c))
			if not h.land.camera.is_position_behind(pt):
				h.overlay.draw_circle(h.land.camera.unproject_position(pt),4,Color("6afac1"))
	if h.mode==9 and preview:
		for i in preview.ids: h.clearing.outline(i,Color("ffce69") if preview.error=="" else Color("ff7165"))

		if kind in Civic.TYPES:
			for door in street.entrance(preview.start+Vector2i.ONE,street.turn):
				if h.w.in_bounds(door): h.clearing.outline(index_of(door),Color("63e3cf") if has_road(door) else Color("ff9654"))
		if kind in ["shop","plaza125"] and preview.has("served"):
			for c in h.homes.plots:
				var pt=h.homes.nodes[c].position+Vector3.UP*.55
				if h.land.camera.is_position_behind(pt): continue
				var p=h.land.camera.unproject_position(pt)
				h.overlay.draw_circle(p,7,Color("382b1c"))
				h.overlay.draw_circle(p,5,Color("98f6af") if c in preview.served else Color("ff9455"))

func tick(h,dt,delta):
	if dt>0.: simulate109(h,dt)
	display109(h,delta)

func simulate109(h,dt,budget=null):
	begin_routes(h)
	var rain=h.game.weather.rain()
	trade.tick(h,dt)
	if budget and budget.due(): await budget.resume
	Civic.tick(h,self,dt)
	if budget and budget.due(): await budget.resume
	var craft_dt=dt*(1.15 if Edu.known(self,3) else 1.)
	Clay.dispatch(self,dt)
	Supply.tick(self,dt)
	Industry.tick(self,dt)
	Foreign.tick(self,dt)
	if budget and budget.due(): await budget.resume
	await haul.tick(h,dt,budget)
	if dt>0.: produce(h,dt)
	for id in buildings:
		if budget and budget.due(): await budget.resume
		var b=buildings[id]
		if b.type=="field" and b.sown or b.type in Diet.HARVEST:
			b.wet+=rain*dt
			if b.type in h.rain89.net.water.CROPS:
				b.deficit108=b.get("deficit108",0.)+maxf(0.,.6-rain)*dt
			b.days+=dt
		if dt>0. and Orders.manual(b): Orders.prepare(self,id,b,dt)
		if b.type in Works.SITES and dt>0. and not Orders.paused(b): Works.tick(self,h,id,b,craft_dt*Edu.production(self,b))
		if b.type in Diet.RECIPES and dt>0. and not Orders.paused(b): Works.cook(self,id,b,dt)
		if b.type=="weaver" and dt>0. and not Orders.paused(b): Weaver.tick(self,h,id,b,craft_dt*Edu.production(self,b))
		if b.type=="pottery" and dt>0. and not Orders.paused(b): Pottery.tick(self,h,id,b,craft_dt*Edu.production(self,b))
		if b.type in Works.FARM and b.workers: b.time104=b.get("time104",0.)+dt
		if h.paint109:
			models[id].animate_site(b,state.month,h.elapsed)
			if b.type in Foreign.TYPES: models[id].get_node("Visitors").update(h,self,id,b)
			if b.type in Works.FARM: models[id].get_node("Shift104").work(b,state.month,0.)
		if id in piers: piers[id].tick(self,b,dt)
	end_routes()

func display109(h,delta):
	if trade.pending: trade.refresh(h)
	street.update(h,self)
	if h.mode==9:
		var c=null if h.get_viewport().gui_get_hovered_control() else h.land.pick(h.get_viewport().get_mouse_position())
		if last_cell!=c or preview.is_empty() or h.m.dirty:
			last_cell=c
			preview={} if c==null else plan(h,c,kind)
			if preview:
				if preview.error=="": preview.error=yard.refusal(market.PRICES94[kind],yard.quote(yard.SITES[kind]))
				h.hint.text=preview.error
				if preview.error=="":
					coverage(h,preview)
					h.hint.text=names[kind]+"   ·   %d ₪   ·   "%market.PRICES94[kind]+yard.text_of(yard.quote(yard.SITES[kind]))+(" · Рядом дорога" if preview.near else " · Нужна дорога")
					if kind in Civic.TYPES:
						var access=street.doors(self,c,street.turn)
						h.hint.text=names[kind]+" · %d ₪ · "%market.PRICES94[kind]+yard.text_of(yard.quote(yard.SITES[kind]))+" · R повернуть · "+("Вход у дороги" if access else "У входа нужна дорога")
					if kind in ["shop","plaza125"]: h.hint.text+="   ·   До 20 клеток   ·   Домов %d из %d"%[preview.served.size(),h.homes.plots.size()]
		h.overlay.queue_redraw()
	else:
		preview={}
	street.preview_site(h,self)
	due-=delta
	if due>0.: return
	due=.2
	var total={shop=0,field=0,granary=0,quern=0,bakery=0}
	var hungry=0
	var ready=0
	var moving=0
	for b in buildings.values():
		if b.type=="shop" and b.has("trip"): moving+=b.trip.cargo
	for b in buildings.values():
		if b.type in total: total[b.type]+=b.stock
	diet.refresh(h)
	craft.refresh()
	yard.refresh()
	for f in h.homes.life.families.values():
		var p=pantry(f)
		if p.bread==0: hungry+=1
		ready+=p.bread
	var s="ХЛЕБ    ·    Месяц %d / 12    ·    Жатва в марте\nПшеница %d    ·    Мука %d    ·    В пекарне %d\nХлеб в пути %d    ·    В лавках %d\nИспекли %d    ·    В домах %d    ·    Голод %d/%d"%[state.month,total.field,total.quern,total.bakery,moving,total.shop,state.baked,ready,hungry,h.homes.plots.size()]
	if trade.remaining>0.: s+="\nСнижение уровня · "+trade.notice
	if state.harvest>0: s+="\nУрожай   +%d мер зерна"%state.harvest
	s+="\nВ хранилище %d   ·   Куплено хлеба %d"%[total.granary,market.data.volume]
	var info=market.report(self)
	s=info if market.expanded else s+"\n"+info
	if selected in buildings and buildings[selected].has("report98"):
		var r=buildings[selected].report98
		s+="\nЗа месяц · пришло %d · закупки %d · выплаты %d"%r
	roster.refresh(h,self)
	if selected in buildings and buildings[selected].type in Works.SITES:
		var site=buildings[selected]
		s=(s+"\n" if market.expanded else "")+Works.report(site)+"\n"+Industry.intake(self,selected)
		if site.mode104 and not Orders.manual(site):
			var batch_details=roster.batch_info(self,selected,site.mode104)
			s+="\nСледующая партия · "+batch_details.line+"\n"+batch_details.reason
		elif site.waiting=="Ждём сырьё или сбыт":
			s=s.replace(site.waiting,roster.overview_status(self,selected))
	elif selected in buildings and buildings[selected].type in Foreign.TYPES:
		var hub=buildings[selected]
		s=names[hub.type]+" · Склад консолидации %d/%d\n"%[Warehouse.total(hub),Foreign.CAP]+hub.last123+"\n"+Foreign.reason(self,selected)+"\nСнабжение → Торговля"
	elif selected in buildings and buildings[selected].type=="warehouse":
		s=Warehouse.report(self,selected)
		if buildings[selected].get("royal125",false): s=s.replace("ГОРОДСКОЙ СКЛАД","ЦАРСКОЕ ХРАНИЛИЩЕ")
	elif selected in buildings and buildings[selected].type=="weaver":
		s=(s+"\n" if market.expanded else "")+Weaver.report(buildings[selected])
	elif selected in buildings and buildings[selected].type=="pottery" and not market.expanded:
		s=Pottery.report(buildings[selected])
	elif selected in buildings and buildings[selected].type=="pottery":
		s+="\n"+Pottery.report(buildings[selected])
	elif selected in buildings and buildings[selected].type in Diet.SITES:
		s+="\n"+diet.detail(buildings[selected])
		if buildings[selected].type in Diet.RECIPES: s= diet.detail(buildings[selected])+"\n"+Works.kitchen_status(buildings[selected])
		if selected in piers:
			var b=buildings[selected]
			for j in b.get("voyages",[]).size():
				s+="\n"+piers[selected].report(b,j)
			s+="\nВетер %d%%   ·   Дождь %d%%"%[roundi(100*h.game.weather.wind()),roundi(100*h.game.weather.rain())]
			s+="\nВыгружено всего   ·   "+str(b.get("landed",0))
		if buildings[selected].type=="herd": s+="\nРуно · %d   /   Стрижка в апреле"%buildings[selected].get("bin96",{}).get("Руно",0)
	elif selected in buildings:
		var b=buildings[selected]
		s+="\n%s    ·    Работают %d/2\n%s %d"%[("Рыночная площадь" if b.get("plaza125",false) else NAMES[b.type]),b.workers,GOODS[b.type],b.stock]
		s+="\nКасса %d    ·    НДС уплачен %d    ·    Вычет %d"%[b.cash,b.tax,b.credit]
		if market.expanded: s+="\nВыручка %d   ·   Закупки %d   (без НДС)"%[b.sales,b.cost]
		if b.type in ["quern","bakery"]:
			s+="\n%s %d    ·    Выпуск %d"%["Пшеница" if b.type=="quern" else "Мука",b.raw,b.made]
			if b.has("trip"): s+="    ·    "+("Путь закрыт" if b.trip.blocked else ("Везёт %d"%b.trip.cargo if b.trip.back else "За сырьём"))
			elif b.workers==0: s+="    ·    Нет работников"
			elif b.raw==0: s+="    ·    Нет сырья" if b.cash>=market.gross(market.PRICES[market.INPUT[b.type]]) else "    ·    Нет денег"
		if b.type=="field": s+="    ·    "+("Растёт" if b.sown else "Сев в сентябре")
		elif b.type=="granary":
			s+="\nСосуд · +8 мест на %d мес."%b.jar96 if b.get("jar96",0)>0 else "\nОжидает сосуд"
		elif b.type=="shop":
			s+="    ·    Продано %d"%b.sold
			s+="\nПосуда %d   ·   Текстиль %d"%[b.counter.get("Посуда",0),b.counter.get("Ткань",0)+b.counter.get("Накидка",0)]
			var carts122=haul.fleet.filter(func(t):return t.kind=="home122" and t.target==selected)
			s+="\nВезут семьям · %d   На полке · посуда %d, ткань %d"%[carts122.size(),b.get("stores",{}).get("Посуда",0),b.get("stores",{}).get("Ткань",0)]
			var inv=haul.inventory(selected)
			s+="\nНа полке · плоды %d   блюда %d"%inv[0]
			s+="\nЗаказано · плоды %d   блюда %d"%inv[1]
			if b.has("preorder101"): s+="\nЗаранее · "+b.preorder101
			if b.has("trip"): s+="\n"+("Дорога прервана" if b.trip.blocked else ("Везёт хлеб" if b.trip.back else "Едет в пекарню"))
			else: s+="\nОхват лавки · %d домов"%trade.clients.get(selected,[]).size()
		elif b.type=="bakery": s+="\n"+("Нет воды · ½ выпуска" if (b.dry if b.get("water_checked",false) else supply(h,selected)==null) else "Вода доступна")
	elif h.rain89.selected in h.homes.life.families:
		var p=pantry(h.homes.life.families[h.rain89.selected])
		if not market.expanded: s="СЕМЬЯ   ·   "+market.progress(p,h.homes.plots[h.rain89.selected])
		s+="\n"+"  ·  ".join(diet.at_table(p))+"\n"+craft.detail(p)
		if p.get("extra","")!="": s+="\nК столу · "+p.extra
		s+="\nВода дома %.2f  /  нужно %.1f"%[p.drink,p.water_target]
		var level=h.homes.plots[h.rain89.selected]
		s+="\nДом %s    ·    У семьи %s ₪"%[market.NUMERAL[level],market.fmt(p.cash)]
		s+="\nСемья №%d · работают %d из %d"%[p.uid,p.jobs98,p.people]+"\n"+Edu.summary(self,p)
		var study=p.civic[2]
		if study.route:
			s+="\nВуз · житель %d · %s"%[study.trainee+1,Civic.status(study,2,state.community)]
		for b in state.community.sites:
			if b.uid==p.uid:
				s+="\nЖитель %d · %s · %d ₪/мес."%[b.member,Civic.ROLE[b.kind],Civic.SALARY[b.kind]]
		if p.paid112 or p.earn112>0.:
			s+="\nОбщина · получено %d ₪ · к выплате %.1f ₪"%[p.paid112,p.earn112]
		if level<7:
			var reason=market.need(p,level)
			if reason!="" and reason==Civic.need(p,level+1): reason="Проверьте общественные услуги"
			s+="\nПорог %s ₪    ·    Стройка %s ₪"%[market.fmt(market.MINIMUM[level+1]),market.fmt(market.LEVEL_COST[level+1])]
			if reason=="": reason=yard.refusal(market.LEVEL_COST[level+1],yard.quote(yard.HOMES[level+1]))
			s+="\n"+(reason if reason!="" else "Условия семьи выполнены · Повысить")
		else: s+="\nВысший уровень"
		s+="\n"+Civic.detail(p,state.community,level)
		if not p.shop: s+="\nНет доступа к лавке"
	if not market.expanded:
		var owner=selected if selected in buildings else (index_of(h.rain89.selected) if h.rain89.selected in h.homes.life.families else -1)
		var report=haul.info(owner)
		s+="\nРейсы · "+str(haul.fleet.size()+trade.carts.size())+"   Доставки · "+str(state.get("delivered",0))
		if report: s+="\n"+report
	if selected in buildings:
		var plant=buildings[selected]
		if Orders.manual(plant) or Orders.paused(plant):
			var head="ПАУЗА" if Orders.paused(plant) else "ЗАКАЗ"
			if Orders.manual(plant):
				var o=plant.orders121[0]
				head+=" · %s  %d/%d"%[o.item,o.done,o.goal]
			s=head+"\n"+s
		if plant.type in ["claybank","pottery","kilns"]: s+="\n"+Clay.report(self,selected)
		if plant.type not in Foreign.TYPES: s+="\n"+Edu.POSTS[plant.type]+" · среднее образование"
		if plant.members112:
			var crew=[]
			for j in plant.team.size(): crew.append("семья %d, №%d"%[houses[plant.team[j]].uid,plant.members112[j]])
			s+="\n"+"   ·   ".join(crew)
		if plant.type in h.rain89.net.water.CROPS:
			s+="\nПолив за месяц · %.1f мер"%plant.get("irrigated108",0.)
			if plant.get("short108",0.)>.001: s+=" · не хватает воды"
		var kit=buildings[selected].get("kit104",{})
		for x in kit:
			if kit[x]: s+="\n"+x+" · "+str(kit[x])+" мес."
	if districts105 and not market.expanded and selected==null and h.rain89.selected==null and h.mode==0: s=preload("res://view/district105.gd").report(self,h)
	if h.rain89.net.show and not districts105 and not market.expanded and selected==null and h.rain89.selected==null and h.mode==0:
		s=h.rain89.net.water.report(h)
	supply_panel.refresh()
	customs.refresh()
	local125.refresh()
	community.refresh(self)
	university.refresh(self)
	label.add_theme_font_size_override("font_size",14 if h.rain89.selected in h.homes.life.families else 17)
	label.text=s
	label.reset_size()
	label.position.x=maxf(8.,h.get_viewport().get_visible_rect().size.x-label.size.x-22.)
