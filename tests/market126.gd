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
	var west=f.index_of(Vector2i(18,28))
	var east=f.index_of(Vector2i(33,28))
	var b=f.buildings[east]
	print("Coverage ",f.trade.clients, " Treasury ",f.market.data.treasury)
	assert(f.trade.clients.size()==2 and f.trade.clients[west].size()+f.trade.clients[east].size()==27)
	for id in [west,east]:
		assert(f.buildings[id].workers>0)
		for c in f.building_cells(id):
			assert(f.occupied[f.index_of(c)]==id and not f.index_of(c) in f.street.cells)
	for k in [0,1,2]:
		assert(f.state.community.sites.any(func(s):return s.kind==k))
	h.choose(0)
	f.input(h,Vector2i(34,29),f.index_of(Vector2i(34,29)))
	var panel=f.local125
	assert(panel.visible and panel.id==east and panel.page==2)
	if "--photo" in OS.get_cmdline_user_args():
		f.roster.go_to(east)
		for child in h.get_children():
			if child is Control and child!=panel: child.hide()
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(base.path_join("market126.png"))
	var funds=f.market.data.treasury
	assert(not f.Industry.room(f,east,"craft","Ткань"))
	assert(not f.Industry.expand126(f,east,4))
	assert(not f.Industry.expand126(f,east,2))
	assert(f.market.data.treasury==funds)
	f.market.data.treasury=0
	assert(not f.Industry.expand126(f,east,3))
	f.market.data.treasury=funds
	panel.add_stall(3)
	assert(f.Industry.room(f,east,"craft","Ткань")>0 and f.models[east].stalls[2].visible)
	assert(f.market.data.treasury==funds-150)
	h.homes.plots[Vector2i(14,24)]=5
	assert(f.Industry.expand126(f,east,4))
	assert(f.Industry.capacity(b)==48)
	h.homes.plots[Vector2i(14,24)]=4
	panel.hide()
	assert(h.save())
	b.stalls126.erase(4)
	f.models[east].show_stalls(b.stalls126)
	assert(not f.models[east].stalls[3].visible)
	assert(h.restore())
	assert(f.models[east].stalls[3].visible and f.buildings[east].stalls126.size()==4)
	print("PASS MARKET 126")
	quit()
