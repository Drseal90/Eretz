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
	var panel=f.local125
	panel.open()
	for page in [1,2,3,0]: panel.switch(page)
	if "--photo" in OS.get_cmdline_user_args():
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(base.path_join("industry.png"))
	var royal=-1
	for k in ["royal125","plaza125"]:
		var c=Vector2i(5,12) if k=="royal125" else Vector2i(21,43)
		if f.plan(h,c,k).error:
			for y in range(10,46):
				for x in range(3,37):
					var q=f.plan(h,Vector2i(x,y),k)
					if not q.error and f.Roads.nearest(f.routes[depot],f.Roads.access(f,q.ids.map(func(i):return f.cell_of(i))))>=0:
						c=Vector2i(x,y)
						break
				if not f.plan(h,c,k).error: break
		panel.build(k)
		f.input(h,c,f.index_of(c))
		h.choose(0)
		var id=f.index_of(c-Vector2i.ONE)
		print("BUILD ",k,c," ",h.hint.text)
		assert(f.buildings.has(id) and f.buildings[id][k])
		assert(f.building_cells(id).size()==(4 if k=="royal125" else 9))
		if k=="royal125": royal=id
		else:
			panel.open(2)
			panel.add_stall(2)
			assert(f.buildings[id].stalls126==[1,2])
	f.selected=royal
	panel.open(1)
	panel.set_priority(0,2)
	panel.adjust("Посуда",1,1)
	panel.adjust("Посуда",1,1)
	panel.adjust("Посуда",2,-1)
	assert(f.Industry.rule(f.buildings[royal],"Посуда")==[true,2,31])
	var src=f.buildings[depot]
	var dst=f.buildings[royal]
	print("STAFF ",src.workers," ",dst.workers)
	assert(src.workers and dst.workers)
	src.bin96["Посуда"]=7
	f.Warehouse.owners(src,"Посуда").append([depot,f.haul.token(src),7])
	f.Industry.balance(f,[royal,depot])
	assert(f.Warehouse.inbound(f,royal)==2)
	h.paint109=true
	f.haul.tick(h,.125)
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	for j in 400: f.haul.tick(h,.125)
	dst=f.buildings[royal]
	assert(dst.bin96["Посуда"]==2 and f.Warehouse.owners(dst,"Посуда")[0][2]==2)
	assert(preload("res://sim/stock107.gd").free_stock(f,royal,"Посуда")==0)
	f.selected=royal
	f.local125.open(1)
	f.local125.unlock()
	assert(preload("res://sim/stock107.gd").free_stock(f,royal,"Посуда")==2)
	print("PASS ROYAL")
	if "--photo" in OS.get_cmdline_user_args():
		for child in h.get_children():
			if child is Label and child.position==Vector2(22,92): child.hide()
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(base.path_join("stock.png"))
	f.local125.hide()
	var oil="Оливковое масло"
	var wine="Вино"
	var city=f.buildings[depot]
	var press=f.buildings[f.Foreign.find(f,"press")]
	dst.rules125[oil]=[true,3,4]
	press.lots.clear()
	f.diet.add(press,oil,7,14)
	print("PRESS ",press.workers," ",city.workers," ",f.market.data.treasury," DIST ",f.Roads.nearest(f.routes[depot],f.trade.dock(f.Foreign.find(f,"press"))))
	f.Industry.store_drinks(f,[depot])
	for j in 450: f.haul.tick(h,.125)
	print("OIL ",city.lots)
	assert(f.diet.count_of(city,oil)>0)
	f.Industry.balance(f,[royal,depot])
	for j in 450: f.haul.tick(h,.125)
	assert(f.diet.count_of(dst,oil)==3)
	f.diet.add(press,wine,5,15)
	f.Industry.store_drinks(f,[depot])
	for j in 450: f.haul.tick(h,.125)
	assert(f.diet.count_of(city,wine)==4)
	print("PASS WINE AND OIL")
	var fish=f.buildings[f.Foreign.find(f,"fish")]
	f.diet.add(fish,"Улов",3,2)
	f.state.format125=false
	f.Industry.migrate(f)
	assert(f.diet.count_of(fish,"Рыба")==3)
	print("PASS FISH")
	print("PASS DISTRICT 125")
	quit()
