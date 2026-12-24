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
	var b=f.buildings[store]
	var site=f.buildings[pit]
	var key="Глина"
	for id in clients: f.buildings[id].stores[key]=6
	site.bin96[key]=6
	var start_cash=site.cash
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].kind=="deposit")
	for i in 200:
		f.haul.tick(h,.125)
		if f.haul.fleet[0].back: break
	assert(f.haul.fleet[0].load[key]==6 and site.cash==start_cash)
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	b=f.buildings[store]
	site=f.buildings[pit]
	for i in 130: f.haul.tick(h,.125)
	assert(b.received==6 and b.bin96[key]==6 and site.cash==start_cash)
	assert(f.Warehouse.protected_site(f,store))
	print("PASS DEPOSIT RELOAD")
	f.roster.populate()
	f.roster.go_to(store)
	f.roster.mode119.pressed.emit()
	assert(b.drain119)
	site.bin96[key]=6
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.is_empty())
	f.roster.mode119.pressed.emit()
	var buyer=f.buildings[clients[0]]
	buyer.stores[key]=0
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].target==pit)
	for i in 240: f.haul.tick(h,.125)
	assert(buyer.stores[key]==6 and b.bin96[key]==6)
	var kiln=f.buildings[clients[1]]
	assert(kiln.type=="kilns")
	kiln.stores[key]=3
	var money=kiln.cash
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.size()==1 and f.haul.fleet[0].target==store)
	if "--photo" in OS.get_cmdline_user_args():
		h.rate=0
		h.paint109=true
		f.display109(h,1.)
		f.models[store].animate_site(b,2,0.)
		await create_timer(4.).timeout
		for j in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("APPDATA").path_join("warehouse.png"))
	for i in 240: f.haul.tick(h,.125)
	assert(kiln.stores[key]==6 and kiln.from_depot119==3 and b.bin96[key]==3)
	assert(money-kiln.cash==3*f.market.gross(f.craft.price(key)))
	print("PASS PRIORITY AND SUPPLY")
	b.bin96[key]=31
	b.owners119[0][2]=31
	site.bin96[key]=6
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet[0].want[key]==1)
	for i in 240: f.haul.tick(h,.125)
	f.Clay.dispatch(f,1.)
	assert(b.bin96[key]==32 and f.haul.fleet.is_empty())
	print("PASS CAPACITY")
	h.choose(6)
	f.input(h,f.cell_of(store),store)
	assert(store in f.buildings)
	var loc=Vector2i(27,12)
	var new_id=f.index_of(loc-Vector2i.ONE)
	var cash=f.market.data.treasury
	f.choose(h,"warehouse")
	f.input(h,loc,f.index_of(loc))
	print("BUILD ",h.hint.text)
	assert(new_id in f.buildings and f.buildings[new_id].type=="warehouse")
	assert(f.market.data.treasury==cash-240)
	h.undo_build()
	assert(new_id not in f.buildings and f.market.data.treasury==cash)
	print("PASS BUILD UNDO")
	quit()
