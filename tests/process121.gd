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
	var o=f.Orders
	var ids={}
	for id in f.buildings:
		if not f.buildings[id].type in ids: ids[f.buildings[id].type]=id
	var cook=f.buildings[ids.cook]
	var barley=f.buildings[ids.barley]
	var textile=f.buildings[ids.weaver]
	var mill=f.buildings[ids.quern]
	var bread=f.buildings[ids.bakery]
	var kiln=f.buildings[ids.kilns]
	var pot=f.buildings[clients[0]]
	var warehouse=f.buildings[store]
	mill.stock=0
	mill.raw=5
	bread.stock=0
	bread.raw=4
	f.diet.add(barley,"Ячмень",6,14)
	pot.stores["Дрова"]=0
	warehouse.bin96["Дрова"]=1
	f.Warehouse.owners(warehouse,"Дрова").append([ids.grove,f.haul.token(f.buildings[ids.grove]),1])
	o.add(f,clients[0],"Кувшин",1)
	o.prepare(f,clients[0],pot,.125)
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].target in f.houses)
	print("PASS PRIORITY ",f.haul.fleet[0].want)
	f.haul.fleet.clear()
	for home in f.houses.values(): home.bin96.erase("Дрова")
	pot.retry121=0.
	o.prepare(f,clients[0],pot,.125)
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].target==store)
	o.add(f,ids.weaver,"Накидка",1)
	o.add(f,ids.cook,"Лепёшка",2)
	o.add(f,ids.quern,"Мука",3)
	o.add(f,ids.bakery,"Хлеб",2)
	o.add(f,ids.kilns,"Кирпич",1)
	assert(o.add(f,ids.kilns,"Известь",1))
	assert(not o.add(f,ids.kilns,"Вино",1))
	for i in 320:
		var dt=.125
		f.haul.tick(h,dt)
		for id in [clients[0],ids.weaver,ids.cook,ids.kilns]:
			var b=f.buildings[id]
			if not o.manual(b): continue
			o.prepare(f,id,b,dt)
			match b.type:
				"weaver": f.Weaver.tick(f,h,id,b,dt)
				"cook": f.Works.cook(f,id,b,dt)
				"pottery": f.Pottery.tick(f,h,id,b,dt)
				"kilns": f.Works.tick(f,h,id,b,dt)
		if o.manual(mill) or o.manual(bread): f.produce(h,dt)
	print("POTTERY ",pot.get("last121")," store ",warehouse.bin96)
	print("WEAVE ",textile.get("last121")," COOK ",cook.get("last121")," MILLED ",mill.get("last121")," BAKED ",bread.get("last121")," KILN ",kiln.get("last121"))
	assert(pot.get("last121")=="Кувшин × 3" and warehouse.bin96["Дрова"]==0)
	assert(textile.get("last121")=="Накидка × 2" and cook.get("last121")=="Лепёшка × 2")
	assert(mill.last121=="Мука × 3" and bread.last121=="Хлеб × 2")
	assert(kiln.last121=="Кирпич × 6" and kiln.orders121[0].item=="Известь")
	print("PASS PROCESSING")
	quit()
