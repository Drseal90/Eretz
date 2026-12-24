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
	var pit=-1
	var clients=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type=="claybank": pit=id
		if b.type in ["pottery","kilns"]:
			clients.append(id)
			if "--empty-clay" in OS.get_cmdline_user_args(): b.stores["Глина"]=0
	var store=f.buildings.keys().filter(func(id):return f.buildings[id].type=="warehouse")[0]
	var w=f.Warehouse
	var b=f.buildings[store]
	var site=f.buildings[pit]
	var c=f.craft
	f.state.sales96={}
	var pottery=clients[0]
	var kiln=clients[1]
	var field=f.buildings.keys().filter(func(id):return f.buildings[id].type=="field")[0]
	var shop=f.buildings.keys().filter(func(id):return f.buildings[id].type=="shop")[0]
	for id in [field,kiln,pottery,store,shop]:
		c.routes[id]=f.routes[id]
		c.doors[id]=f.trade.dock(id)[0]
	c.sources=[field,kiln,pottery,store]
	var farm=f.buildings[field]
	var bricks=f.buildings[kiln]
	var pot=f.buildings[pottery]
	var stall=f.buildings[shop]
	farm.bin96={"Солома":6}
	bricks.stores["Солома"]=0
	w.request(f,kiln,"Солома",3)
	w.gather(f,[store])
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].id==kiln and f.haul.fleet[0].target==field)
	run_trips(h,f)
	assert(bricks.stores["Солома"]==3)
	w.gather(f,[store])
	run_trips(h,f)
	assert(b.bin96["Солома"]==3 and farm.bin96["Солома"]==0)
	bricks.stores["Солома"]=0
	w.gather(f,[store])
	run_trips(h,f)
	assert(b.bin96["Солома"]==0 and bricks.stores["Солома"]==3)
	print("PASS STRAW DIRECT STORE FALLBACK")
	pot.bin96["Посуда"]=4
	bricks.bin96["Кирпич"]=6
	w.gather(f,[store])
	w.gather(f,[store])
	assert(w.inbound(f,store)==10)
	run_trips(h,f)
	assert(b.bin96["Посуда"]==4 and b.bin96["Кирпич"]==6)
	stall.stores["Посуда"]=0
	c.order(shop,stall,{"Посуда":4},1400)
	run_trips(h,f)
	assert(stall.stores["Посуда"]==4 and b.bin96["Посуда"]==0)
	print("PASS POTTERY SHOP")
	var old=f.market.data.treasury
	f.yard.data.stock[1]-=2
	f.yard.procure(c)
	run_trips(h,f)
	assert(f.yard.gap("Кирпич")==0 and b.bin96["Кирпич"]==4 and f.market.data.treasury<old)
	print("PASS BRICKS CITY")
	f.yard.data.stock[1]-=4
	for gate in f.buildings:
		if f.buildings[gate].type in ["shop","granary"]: c.routes[gate]=f.routes[gate]
	bricks.bin96["Кирпич"]=2
	f.yard.procure(c)
	f.yard.procure(c)
	assert(f.yard.reserved("Кирпич")==4 and f.yard.gap("Кирпич")==4)
	run_trips(h,f)
	print("SPLIT ",f.yard.gap("Кирпич")," ",b.bin96," ",bricks.bin96," ",bricks.workers)
	assert(f.yard.gap("Кирпич")==0 and b.bin96["Кирпич"]==2 and bricks.bin96["Кирпич"]==0)
	print("PASS SPLIT AND RESERVED")
	quit()

func run_trips(h,f):
	for i in 800:
		if not f.haul.fleet: return
		f.haul.tick(h,.125)
	assert(false)
