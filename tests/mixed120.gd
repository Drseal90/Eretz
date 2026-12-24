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
	var goods=f.craft.BOOK.keys()+f.Works.EXTRA.keys()+["Шкура","Руно","Солома","Пурпур"]
	var food=["Пшеница","Мука","Хлеб","Улов"]
	for field in f.Diet.HARVEST.values(): food.append_array(field.keys())
	for recipes in f.Diet.RECIPES.values():
		for r in recipes: food.append(r[1])
	for k in food+["Вода"]:
		site.bin96[k]=1
		assert(not w.eligible(f,k) and f.haul.ask(store,pit,"deposit",k,1)==0)
		site.bin96.erase(k)
	print("REJECTED ",food.size()," FOODS AND WATER")
	assert(goods.size()==65)
	var cash=site.cash
	for k in goods:
		site.bin96[k]=1
		assert(f.haul.ask(store,pit,"deposit",k,1)==1)
		var trip=f.haul.fleet.back()
		f.haul.pickup(trip,b)
		assert(trip.load.get(k,0)==1)
		f.haul.deliver(trip,b)
		f.haul.fleet.erase(trip)
		assert(b.bin96[k]==1)
	assert(site.cash==cash and w.total(b)==65)
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	b=f.buildings[store]
	site=f.buildings[pit]
	assert(w.total(b)==65)
	print("PASS MIXED RELOAD ",w.total(b))
	f.roster.populate()
	f.roster.go_to(store)
	for i in 11:
		var report=w.report(f,store)
		for k in w.contents(b).slice(6*i,6*i+6): assert(k in report)
		f.roster.more120.pressed.emit()
	print("PASS PAGES")
	if "--photo" in OS.get_cmdline_user_args():
		h.rate=0
		h.paint109=true
		f.display109(h,1.)
		f.models[store].animate_site(b,2,0.)
		for child in h.get_children():
			if child is Label and child.position==Vector2(22,92): child.hide()
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("APPDATA").path_join("mixed.png"))
	var buyer=f.buildings[clients[0]]
	buyer.cash=100000
	for k in goods:
		var prior=buyer.stores.get(k,0)
		assert(f.haul.ask(clients[0],store,"craft",k,1)==1)
		var trip=f.haul.fleet.back()
		f.haul.pickup(trip,buyer)
		assert(trip.load.get(k,0)==1)
		f.haul.deliver(trip,buyer)
		f.haul.fleet.erase(trip)
		assert(buyer.stores[k]==prior+1 and b.bin96[k]==0 and w.owners(b,k).is_empty())
	assert(w.total(b)==0 and site.cash>cash)
	print("PASS 65 RECEIPTS AND 65 RELEASES")
	quit()
