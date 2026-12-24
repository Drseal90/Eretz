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
		f.choose(h,type)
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
	h.rate=20
	for month in 12:
		for j in 10: h.advance_sim109(1.5)
		print("MONTH ",month," hungry ",f.state.hungry," basic ",f.houses.values().filter(func(p):return p.goods[0] and p.goods[3]).size()," qty ",f.Warehouse.total(w)," imports ",d.imports," exports ",d.exports," stock ",w.bin96," visits ",f.buildings[sea].visits," ",f.buildings[land].visits)
		assert(d.months.back().discrepancy==0)
		for id in [sea,land]:
			assert(f.Warehouse.total(f.buildings[id])+f.Foreign.incoming(f,id)<=42)
		assert(f.Warehouse.total(w)+f.Warehouse.inbound(f,depot)<=32)
	assert(f.buildings[land].visits==4 and f.buildings[sea].visits>=1 and d.imports>0)
	assert(f.state.hungry==0)
	print("OUTPUT ",f.state.made96)
	print("PASS YEAR 125")
	quit()
