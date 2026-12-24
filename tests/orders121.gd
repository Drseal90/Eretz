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
	var roster=f.roster
	var panel=roster.orders_panel
	roster.populate()
	var count=0
	for id in f.buildings:
		var b=f.buildings[id]
		if not o.products(f,b): continue
		count+=1
		roster.go_to(id)
		roster.orders_button.pressed.emit()
		assert(panel.visible)
		for i in panel.items.size():
			panel.select.select(i)
			panel.refresh()
		panel.hide()
	print("PASS PANELS ",count)
	var id=clients[0]
	var p=f.buildings[id]
	roster.go_to(id)
	roster.orders_button.pressed.emit()
	for k in ["Посуда","Сосуд","Кувшин"]:
		panel.select.select(panel.items.find(k))
		panel.quantity.value=2 if k=="Посуда" else 1
		panel.submit.pressed.emit()
	assert(p.orders121.size()==3 and p.orders121[0].goal==2)
	panel.change(2,-1)
	assert(p.orders121[1].item=="Кувшин")
	h.advance_sim109(1.)
	assert(p.batch=="Посуда" and p.stores["Глина"]==3)
	panel.pause_button.pressed.emit()
	var progress=p.processing
	h.advance_sim109(1.)
	assert(progress==p.processing and o.paused(p))
	print("PASS PAUSE")
	panel.pause_button.pressed.emit()
	f.display109(h,1.)
	if "--photo" in OS.get_cmdline_user_args():
		for i in 7: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("APPDATA").path_join("orders.png"))
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	p=f.buildings[id]
	assert(p.orders121.size()==3 and p.batch=="Посуда" and p.processing==progress)
	o.change(f,id,0,1)
	for i in 200:
		f.Pottery.tick(f,h,id,p,.125)
		if not p.batch: break
	assert(p.orders121[0].done==0 and p.orders121[1].done==1 and p.total102==4)
	o.change(f,id,1,0)
	assert(p.orders121.size()==2)
	print("PASS RESTORE MOVE CANCEL")
	var forge=f.buildings.keys().filter(func(x):return f.buildings[x].type=="forge")[0]
	var smith=f.buildings[forge]
	smith.batch=""
	smith.bin96={}
	smith.stores={"Уголь":2,"Рукоять":2}
	o.add(f,forge,"Орудия",1)
	for i in 450:
		f.Works.tick(f,h,forge,smith,.125)
		if not o.manual(smith): break
	print("FORGE ",smith.bin96,smith.stores,smith.waiting)
	assert(not o.manual(smith) and smith.bin96["Орудия"]==2 and smith.bin96["Железо"]==1)
	print("PASS FORGE")
	quit()
