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
	for type in f.Foreign.TYPES:
		var c=Vector2i(28,46)
		if type=="caravan123":
			for y in range(12,33):
				for x in range(4,24):
					var p=Vector2i(x,y)
					var q=f.plan(h,p,type)
					if q.error: continue
					var roads=f.Roads.access(f,q.ids.map(func(i):return f.cell_of(i)))
					if f.Roads.nearest(f.routes[depot],roads)>=0: c=p
				if c.y!=46: break
		print("PLAN ",type,c,f.plan(h,c,type))
		f.supply_panel.toggle()
		f.customs.open(type)
		f.customs.focus_site()
		assert(h.mode==9 and f.kind==type)
		f.input(h,c,f.index_of(c))
		print("BUILT ",h.hint.text)
		h.choose(0)
		var id=f.Foreign.find(f,type)
		assert(id>=0)
		print("LINK ",f.Foreign.link(f,id), " ",f.Foreign.reason(f,id))
		assert(f.Foreign.link(f,id)==depot)
	var sea=f.Foreign.find(f,"seaport")
	var land=f.Foreign.find(f,"caravan123")
	var w=f.buildings[depot]
	var m=f.market
	var d=m.ledger.d
	var money=m.total(f)+d.foreign
	h.port.closed81=true
	f.Foreign.month_end(f)
	assert(f.buildings[sea].visits==0 and f.buildings[land].visits==1)
	h.port.closed81=false
	f.Foreign.month_end(f)
	assert(f.buildings[sea].visits==1 and f.buildings[land].visits==1)
	f.Foreign.dispatch(f,sea)
	assert(f.haul.fleet.size()==1)
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	w=f.buildings[depot]
	m=f.market
	d=m.ledger.d
	run_trips(h,f)
	f.Foreign.dispatch(f,land)
	run_trips(h,f)
	print("IMPORTED ",w.bin96)
	assert(w.bin96["Пурпур"]==2 and w.bin96["Руно"]==4)
	for id in [sea,land]:
		var k="Посуда" if id==sea else "Корзина"
		w.bin96[k]=6
		f.Warehouse.owners(w,k).append([depot,f.haul.token(w),6])
		f.Foreign.dispatch(f,id)
		run_trips(h,f)
		print("STAGED ",f.buildings[id].bin96)
		assert(w.bin96[k]==2)
	for child in h.get_children():
		if child is Label and child.position==Vector2(22,92): child.hide()
	m.data.cycle=1
	f.customs.open("caravan123")
	f.customs.turn(1)
	f.customs.section(true)
	f.customs.adjust(0,1)
	f.customs.open("seaport")
	f.customs.section(true)
	if "--photo" in OS.get_cmdline_user_args():
		for j in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(base.path_join("trade.png"))
	f.customs.hide()
	m.data.cycle=3
	h.port.closed81=false
	f.Foreign.month_end(f)
	print("TRADE ",d.exports," ",d.imports," ",m.total(f)+d.foreign-money)
	assert(m.total(f)+d.foreign==money and d.exports>0 and d.imports>0)
	assert(f.buildings[sea].ex123 and f.buildings[land].ex123)
	for id in [sea,land]: f.models[id].get_node("Visitors").update(h,f,id,f.buildings[id])
	d.mode=0
	var imports=d.imports
	var exports=d.exports
	m.data.cycle=7
	f.Foreign.month_end(f)
	assert(imports==d.imports and exports==d.exports)
	d.mode=2
	f.buildings[land].drain=true
	f.buildings[land].bin96["Охра"]=2
	f.Foreign.dispatch(f,land)
	assert(f.Warehouse.protected_site(f,land))
	run_trips(h,f)
	assert(w.bin96["Охра"]==2)
	for k in f.Foreign.BUY+f.Foreign.SELL: assert(f.Warehouse.eligible(f,k))
	var buyer=f.buildings[f.Foreign.find(f,"flax")]
	assert(f.Warehouse.sell(f,buyer,w,"Пурпур",1,false)==1)
	assert(m.total(f)+d.foreign==money)
	print("PASS TRADE 123")
	quit()
func run_trips(h,f):
	for j in 600:
		if not f.haul.fleet: return
		f.haul.tick(h,.125)
	assert(false)
