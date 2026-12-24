extends SceneTree
func _init(): call_deferred("run")
func run():
	var base=OS.get_environment("ERETZ_TEST_ROOT").replace("\\","/")
	if base=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(base+"/") or not OS.is_debug_build():
		quit(2)
		return
	change_scene_to_file("res://main.tscn")
	for i in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	h.first90=0.
	h.slot="audit-economy-116"
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var depot=f.Foreign.find(f,"warehouse")
	var port=-1
	var jeweler=-1
	for k in ["seaport","jewel125"]:
		var c=Vector2i(28,46) if k=="seaport" else Vector2i(5,12)
		f.choose(h,k)
		f.input(h,c,f.index_of(c))
		var i=f.index_of(c-Vector2i.ONE)
		print("SITE ",k,h.hint.text)
		assert(f.buildings[i].type==k)
		if k=="seaport": port=i
		else: jeweler=i
		h.choose(0)
	h.port.closed81=false
	f.trade.refresh(h)
	var p=f.buildings[port]
	var b=f.buildings[jeweler]
	var w=f.buildings[depot]
	var d=f.market.ledger.d
	var money=f.market.total(f)+d.foreign
	f.selected=jeweler
	for j in 5: f.roster.invest()
	print("STAFF ",b.workers," ",w.workers," CASH ",b.cash," ",f.market.data.treasury)
	p.rules={"Золотой слиток":3,"Серебряный слиток":3,"Драгоценные камни":3,"Драгоценности":1}
	f.Foreign.visit(f,port)
	print("BOUGHT ",p.bin96)
	for j in 3:
		f.Foreign.dispatch(f,port)
		run_trips(h,f)
	print("DELIVERED ",w.bin96)
	assert(f.Orders.add(f,jeweler,"Драгоценности",3))
	for id in [depot,jeweler]:
		f.craft.routes[id]=f.routes[id]
		f.craft.doors[id]=f.trade.dock(id)[0]
	f.craft.sources=[depot,jeweler]
	for i in 3:
		for j in 4:
			f.Orders.prepare(f,jeweler,b,2.)
			run_trips(h,f)
		f.Works.tick(f,h,jeweler,b,30.)
		print("JEWEL ",i," ",b.stores," ",b.bin96," ",b.waiting)
		assert(b.bin96.get("Драгоценности",0)==1)
		for attempt in 4:
			f.Warehouse.gather(f,[depot])
			run_trips(h,f)
			if not b.bin96.get("Драгоценности",0): break
		print("GATHER ",w.bin96)
	assert(w.bin96["Драгоценности"]==3)
	f.Foreign.dispatch(f,port)
	run_trips(h,f)
	f.market.data.cycle+=2
	f.Foreign.visit(f,port)
	print("EXPORTED ",d.exports," ",w.bin96)
	assert(d.exports>0 and w.bin96["Драгоценности"]==2 and f.market.total(f)+d.foreign==money)
	print("PASS JEWELRY")
	for type in ["sew125","ship125","smelt125","smith125","fiber125","loom125","furn125"]:
		var plant=f.record(type)
		plant.workers=1
		var product=f.Works.JOBS[type][0]
		var recipe=f.Works.recipe(f.craft,product)
		if "Вода" in recipe[0]: continue
		plant.stores=recipe[0].duplicate()
		f.buildings[jeweler]=plant
		assert(f.Orders.add(f,jeweler,product,1))
		f.Works.tick(f,h,jeweler,plant,30.)
		assert(plant.bin96.get(product,0)==recipe[1])
		print("MADE ",product)
		if type=="ship125":
			var cash=f.market.data.treasury
			f.market.data.treasury=300
			f.Industry.ship(f,jeweler)
			assert(plant.bin96[product]==1 and f.Foreign.limit(p)==12)
			f.market.data.treasury=2000
			print("SHIP COST ", f.market.gross(f.craft.price(product)), " BEFORE ",cash)
			f.Industry.ship(f,jeweler)
			assert(f.Foreign.limit(p)==16)
	print("PASS RECIPES 125")
	quit()
func run_trips(h,f):
	for j in 600:
		if not f.haul.fleet: return
		f.haul.tick(h,.125)
	assert(false)
