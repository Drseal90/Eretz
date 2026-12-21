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
	print("TEST sea ",h.w.terrain_at(Vector2i(32,48))," lake ",h.w.terrain_at(Vector2i(12,10))," SEA ",h.homes.T.SEA)
	for k in f.Works.MINES:
		f.choose(h,k)
		var geo=preload("res://sim/geology107.gd")
		if k in geo.VEINS:
			var distinct=[]
			for a in geo.VEINS[k]:
				var pt=Vector2i(a[0],a[1])
				if h.ground(f.index_of(pt)).y>.26 and f.locations107.any(func(p):return (Vector2(p)-Vector2(.5,.5)).distance_to(Vector2(pt))<=3.35): distinct.append(pt)
			print("VEINS ",k," ",distinct)
		assert(f.plan(h,Vector2i(42,36),k).error!="")
	h.choose(0)
	var failed=0
	for m in 30:
		for i in 60:
			f.tick(h,.25,.25)
			h.rain89.update(h,.25)
			for b in f.buildings.values():
				if b.type in f.Works.MINES:
					if b.has("loading102"): loads[b.loading102.k]=true
					elif b.batch: seen[f.Works.status(b)]=true
		f.advance(h)
		h.m.next_day(h.game.weather.rain())
		h.homes.life.advance()
		if m==6:
			h.slot="user://test_verify107.dat"
			h.save()
			h.restore()
			f=h.rain89.net.food
			print("TEST restored ",f.houses.size()," ",f.buildings.size()," ",f.market.data.cycle)
		if m==14: print("TEST ",preload("res://view/district105.gd").report(f,h))
		for b in f.buildings.values():
			if b.type in ["shop","weaver","pottery","claybank"]: print("TRACE ",m," ",b.type," ",b.get("batch","")," ",b.get("waiting","")," ",b.get("stores",{})," ",b.get("bin96",{}))
		var a=f.market.ledger.d.months.back()
		for p in f.houses.values():
			if not p.goods[0] or not p.goods[3]: failed+=1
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
	print("TEST shortages ",failed)
	print("TEST stages ",seen.size()," loads ",loads.keys())
	print("TEST depot ",f.yard.data.get("minerals",{}))
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()
