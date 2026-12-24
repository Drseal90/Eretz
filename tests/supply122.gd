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
	var depot=f.buildings.values().filter(func(b):return b.type=="warehouse")[0]
	print("STAFF ",depot.workers)
	h.rate=20
	var saved=false
	for m in 12:
		for j in 10:
			h.advance_sim109(1.5)
			var site=f.buildings[pit]
			var stock=site.bin96.get("Глина",0)
			assert(stock>=0 and stock<=12)
			var reserved=0
			for t in f.haul.fleet:
				if t.target!=pit: continue
				if not t.back: reserved+=t.want.get("Глина",0)
				if t.id in clients and t.load.get("Глина",0)>0 and not saved:
					print("CARGO ",f.Clay.report(f,pit))
					saved=true
					if "--reload" in OS.get_cmdline_user_args():
						var serial=t.serial
						assert(h.save() and h.restore())
						f=h.rain89.net.food
						f.trade.refresh(h)
						assert(f.haul.fleet.any(func(trip):return trip.serial==serial and trip.load.get("Глина",0)>0))
						depot=f.buildings.values().filter(func(b):return b.type=="warehouse")[0]
						print("RELOADED")
					break
			assert(reserved<=stock)
			assert(site.total102==stock+site.sent102)
		var a=f.market.ledger.d.months.back()
		print("SUPPLIED ",f.state.get("receipts122",0)," spent ",f.yard.data.paid," hungry ",a.hungry," basics ",f.houses.values().filter(func(p):return p.goods[0] and p.goods[3]).size())
		print("DEPOT ",depot.workers," ",depot.received," ",depot.sent102," ",depot.bin96)
		assert(depot.received-depot.sent102==f.Warehouse.total(depot) and f.Warehouse.total(depot)<=f.Warehouse.CAP)
		print("MONTH ",m+1," ",a.treasury," full ",a.full," diff ",a.discrepancy," mined ",f.buildings[pit].total102)
		assert(a.discrepancy==0)
		for id in clients:
			var b=f.buildings[id]
			print("SITE ",id," ",b.type," delivered ",b.get("clay_received",0)," made ",b.total102," ",f.Clay.report(f,id))
		if m==4:
			for id in clients: assert(f.buildings[id].get("clay_received",0)>0)
	print("OUTPUT ",f.state.made96.get("Кирпич",0)," bricks ",f.state.made96.get("Посуда",0)," pottery")
	assert(saved and f.state.made96.get("Кирпич",0)>0 and f.state.made96.get("Посуда",0)>0)
	assert(depot.received>0 and depot.sent102>0)
	assert(f.state.get("receipts122",0)>0 and f.yard.data.paid>0)
	print("PASS SUPPLY 122")
	quit()
