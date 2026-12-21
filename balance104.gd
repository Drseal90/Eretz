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
	var loads={}
	for m in 24:
		for j in 100:
			f.tick(h,.15,.15)
			h.rain89.update(h,.15)
			for id in ids:
				var b=f.buildings[id]
				if b.batch: made[b.batch]=1
				if b.has("loading102"): loads[b.type]=1
		f.advance(h)
		h.homes.life.advance()
		print("TEST m",m+1," good ",[0,1,3,4].map(func(slot):return f.houses.values().filter(func(p):return p.goods[slot]>0).size())," shop ",f.buildings[f.index_of(Vector2i(18,28))].cash," hungry ",f.state.hungry," money ",f.market.total(f)+f.market.ledger.d.foreign-z," items ",made.size()," loads ",loads.size())
	for id in ids:
		var b=f.buildings[id]
		print("TEST ",b.type," ",b.workers," ",b.total102," sent ",b.sent102," ",b.cash," ",b.stores," ",b.bin96)
	for k in f.Works.PATH:
		if k not in made: print("TEST missing ",k)
	print("TEST food ",f.state.output.keys())
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()