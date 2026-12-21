extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	var z=f.market.total(f)+f.market.ledger.d.foreign
	print("TEST start ",z," sites ",f.buildings.size()," reserve ",f.market.data.reserve)
	var ids=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type in f.Works.SITES: ids.append(id)
		if not b.workers: print("TEST NO STAFF ",b.type)
	var made={}
	var tour=f.tour
	tour.toggle()
	for i in tour.data.rows.size():
		tour.select_row(i)
		for j in tour.data.rows[i].path.size():
			tour.show_step(j)
			tour.stage.animate(.44)
		if not i%4: await process_frame
	tour.close()
	print("TEST gallery ",tour.data.rows.size())
	for i in 5: f.craft.toggle()
	f.craft.toggle()
	for k in f.Works.SITES:
		var site=Vector2i(25,18)
		var plan=f.plan(h,site,k)
		assert(not plan.error)
		f.choose(h,k)
		f.input(h,site,f.index_of(site))
		assert(f.index_of(plan.start) in f.models)
		f.undo(h,h.builder.history.pop_back())
	h.choose(0)
	print("TEST build pass")
	f.yard.data.stock[1]-=6
	var restored=false
	for i in f.roster.ids.size():
		f.roster.visit(i)
		var b=f.buildings[f.selected]
		if b.type in f.Works.SITES:
			f.roster.order(1)
			assert(b.mode104==f.Works.JOBS[b.type][0])
			f.roster.order(0)
	f.selected=null
	var full=12
	var loads={}
	for m in 30:
		for j in 100:
			f.tick(h,.15,.15)
			h.rain89.update(h,.15)
			for id in ids:
				var b=f.buildings[id]
				if b.batch: made[b.batch]=1
				if b.has("loading102"): loads[b.type]=1
			if m==2 and j==42:
				h.slot="res://../../../work/save104.dat"
				h.save()
				var data=f.buildings[ids[0]].total102
				f.buildings[ids[0]].total102=-1
				h.restore()
				assert(f.buildings[ids[0]].total102==data)
				print("TEST restore pass")
		f.advance(h)
		h.homes.life.advance()
		full=mini(full,f.market.ledger.d.months.back().full)
		print("TEST m",m+1," covered ",f.market.ledger.d.months.back().full," food ",f.houses.values().filter(func(p):return p.goods[4]>0).size()," cook ",[f.buildings[f.index_of(Vector2i(15,38))].cash,f.buildings[f.index_of(Vector2i(15,38))].made]," hunger ",f.state.hungry," money ",f.market.total(f)+f.market.ledger.d.foreign-z," items ",made.size()," loads ",loads.size())
	for id in ids:
		var b=f.buildings[id]
		print("TEST ",b.type," ",b.workers," ",b.total102," sent ",b.sent102," ",b.cash," ",b.stores," ",b.bin96)
	for k in f.Works.PATH:
		if k not in made: print("TEST missing ",k)
	print("TEST full minimum ",full," loads ",loads," sales ",f.state.sales96)
	print("TEST food ",f.state.output.keys())
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()