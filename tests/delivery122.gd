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
	var shop=f.trade.clients.keys()[0]
	var home=f.trade.clients[shop][0]
	var p=f.houses[home]
	var s=f.buildings[shop]
	f.state.sales96={}
	s.stores["Посуда"]=3
	p.wear96.erase("Посуда")
	p.goods[3]=0
	var cash=p.cash
	assert(f.Supply.send(f,home,shop,"Посуда"))
	assert(s.stores["Посуда"]==2 and p.cash==cash and not p.goods[3])
	f.supply_panel.toggle()
	for i in [2,1,0]: f.supply_panel.switch(i)
	if "--photo" in OS.get_cmdline_user_args():
		for i in 7: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(base.path_join("supply.png"))
	f.supply_panel.hide()
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	p=f.houses[home]
	s=f.buildings[shop]
	for j in 500: f.haul.tick(h,.125)
	assert(p.goods[3] and p.cash<cash and f.state.receipts122==1)
	s.stores["Кувшин"]=2
	p.cash=1000
	assert(f.Supply.send(f,home,shop,"Кувшин"))
	p.cash=0
	for j in 500: f.haul.tick(h,.125)
	assert(s.stores["Кувшин"]==2 and p.cash==0 and f.state.receipts122==1)
	var y=f.yard
	y.data.stock[2]=0
	y.data.stock[3]=0
	for k in y.FINISH: y.data.minerals[k]=1 if k==y.FINISH[2] else 2
	var bill=y.quote([0,0,4,1,0])
	assert(bill==[0,0,0,0,0,2,2,1])
	assert(y.pay(10,bill))
	for k in y.FINISH: assert(y.data.minerals[k]==0)
	y.undo(10,bill)
	assert(y.quote([0,0,4,1,0])==bill)
	print("PASS DELIVERY 122")
	quit()
