extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	f.trade.refresh(h)
	for c in h.homes.plots:
		if c not in h.rain89.net.reach: print("TEST unreachable ",c)
	var net=f.market.total(f)+f.market.ledger.d.foreign
	print("TEST start ",net," homes ",f.houses.size()," water ",h.rain89.net.reach.size()," sites ",f.buildings.size()," reserve ",f.market.data.reserve)
	for id in f.trade.clients: print("TEST shop ",f.cell_of(id)," clients ",f.trade.clients[id].size())
	for id in f.buildings:
		var b=f.buildings[id]
		if not b.workers or b.cash==0: print("TEST BAD ",f.cell_of(id)," ",b.type," ",b.cash," ",b.workers)
	var seen={}
	var loads={}
	for m in 15:
		for i in 100:
			f.tick(h,.15,.15)
			h.rain89.update(h,.15)
			for b in f.buildings.values():
				if b.type in f.Works.MINES:
					if b.has("loading102"): loads[b.loading102.k]=true
					elif b.batch: seen[f.Works.status(b)]=true
		f.advance(h)
		h.m.next_day(h.game.weather.rain())
		h.homes.life.advance()
		if m==6:
			h.slot="user://test_delivery106.dat"
			h.save()
			h.restore()
			f=h.rain89.net.food
			print("TEST restored ",f.houses.size()," ",f.buildings.size()," ",f.market.data.cycle)
		if m==14: print("TEST ",preload("res://view/district105.gd").report(f,h))
		var a=f.market.ledger.d.months.back()
		var stats=[]
		for id in f.buildings:
			var b=f.buildings[id]
			if b.type in ["bakery","shop","quern","field"]: stats.append(b.stock)
		var health=[]
		for shop in f.trade.clients:
			var local=f.trade.clients[shop]
			health.append([f.buildings[shop].cash,local.filter(func(i):return f.houses[i].goods[4]).size(),local.filter(func(i):return f.houses[i].goods[3]).size()])
		print("TEST ",m+1," jobs ",a.jobs," net ",a.discrepancy," full ",a.full," hungry ",a.hungry," dry ",f.houses.values().filter(func(p):return p.drink<1).size()," goods ",[0,1,3,4].map(func(g):return f.houses.values().filter(func(p):return p.goods[g]>0).size())," ",health)
	for b in f.buildings.values():
		if b.type in f.Works.MINES: print("TEST ",b.type," ",b.bin96," sent ",b.sent102," ",b.waiting)
	print("TEST stages ",seen.size()," loads ",loads.keys())
	print("TEST depot ",f.yard.data.get("minerals",{}))
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()
