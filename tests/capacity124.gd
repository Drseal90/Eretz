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
	h.port.closed81=false
	assert(f.Warehouse.CAP==32 and f.Foreign.CAP==42)
	for id in [sea,land]:
		var b=f.buildings[id]
		b.bin96={"Охра":21,"Базальт":20}
		b.rules={"Пурпур":4}
		f.Foreign.visit(f,id)
		assert(f.Warehouse.total(b)==42 and b.bin96["Пурпур"]==1)
		b.next123=0
		var before=d.imports
		f.Foreign.visit(f,id)
		assert(d.imports==before and f.Foreign.free_space(f,id)==0)
		b.bin96.clear()
		print("PASS MIXED 42 ",b.type)
	w.bin96={"Кирпич":16,"Посуда":15}
	f.buildings[sea].bin96={"Пурпур":5}
	f.buildings[land].bin96={"Руно":4}
	f.Foreign.dispatch(f,sea)
	f.Foreign.dispatch(f,land)
	assert(f.Warehouse.inbound(f,depot)==1 and f.Warehouse.free_space(f,depot)==0)
	assert(f.buildings[sea].bin96["Пурпур"]==4 and f.buildings[land].bin96["Руно"]==4)
	run_trips(h,f)
	assert(f.Warehouse.total(w)==32)
	print("PASS MIXED 32")
	w.bin96["Кирпич"]+=10
	assert(h.save() and h.restore())
	f=h.rain89.net.food
	f.trade.refresh(h)
	w=f.buildings[depot]
	f.Foreign.dispatch(f,land)
	assert(f.Warehouse.total(w)==42 and f.haul.fleet.is_empty())
	assert(f.Warehouse.free_space(f,depot)==0 and "Сверх лимита" in f.Warehouse.report(f,depot))
	w.bin96["Кирпич"]-=11
	f.Foreign.dispatch(f,land)
	run_trips(h,f)
	assert(f.Warehouse.total(w)==32 and w.bin96["Руно"]==1)
	print("PASS OLD SAVE AND REOPEN")
	var b=f.buildings[sea]
	b.bin96={"Кирпич":41}
	b.rules={"Пурпур":6,"Посуда":4}
	f.Warehouse.owners(w,"Посуда").append([depot,f.haul.token(w),15])
	assert(f.Foreign.move(f,depot,sea,"Посуда",4,true))
	assert(f.Foreign.incoming(f,sea)==1)
	b.next123=0
	h.port.closed81=false
	f.Foreign.visit(f,sea)
	assert(not b.bin96.has("Пурпур"))
	run_trips(h,f)
	assert(f.Warehouse.total(b)==42 and b.bin96["Посуда"]==1)
	print("PASS INBOUND RESERVATION 42")
	quit()
func run_trips(h,f):
	for j in 600:
		if not f.haul.fleet: return
		f.haul.tick(h,.125)
	assert(false)
