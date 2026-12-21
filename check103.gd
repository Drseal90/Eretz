extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	var id=f.index_of(Vector2i(24,26))
	var b=f.buildings[id]
	assert(b.workers==2)
	var start=f.yard.data.stock.duplicate()
	var site=Vector2i(6,24)
	var q=f.plan(h,site,"weaver")
	assert(not q.error)
	f.choose(h,"weaver")
	f.input(h,site,f.index_of(site))
	var other=f.index_of(q.start)
	assert(other in f.models and f.buildings[other].stores.is_empty())
	assert(start[1]-f.yard.data.stock[1]==5)
	f.undo(h,h.builder.history.pop_back())
	h.choose(0)
	assert(other not in f.models and f.yard.data.stock==start)
	print("TEST build & undo PASS")
	var saved=false
	var net=f.market.total(f)+f.market.ledger.d.foreign
	var phases={}
	var delivered=false
	var named=false
	for m in 14:
		for j in 150:
			f.tick(h,.1,.1)
			h.rain89.update(h,.1)
			if b.batch and f.Weaver.phase(b.processing,b.batch)==7:
				assert(b.spools==4 and not b.waiting)
				named=true
			for t in f.haul.fleet:
				if t.target==id and t.back and t.load.get("Ткань",0): delivered=true
			if b.batch: phases[f.Weaver.phase(b.processing,b.batch)]=true
			if b.has("loading102"):
				phases[15]=true
				if not saved:
					var left=b.loading102.time
					h.slot="res://../../../work/testloom103.dat"
					h.save()
					b.loading102.time=999.
					h.restore()
					b=f.buildings[id]
					assert(b.loading102.time==left)
					saved=true
					print("TEST load PASS")
		f.advance(h)
		h.homes.life.advance()
		print("TEST month ",m," ",f.Weaver.report(b).replace("\n"," ")," ",b.queue102," ",f.market.total(f)+f.market.ledger.d.foreign-net)
	assert(delivered and named and saved and phases.size()>=12 and b.sent102>0)
	assert(f.market.total(f)+f.market.ledger.d.foreign==net)
	var left=0
	for n in b.bin96.values(): left+=n
	assert(b.total102==b.sent102+left)
	print("TEST stages ",phases," ",f.state.made96)
	for k in f.Weaver.GOODS:
		var test=b.duplicate(true)
		f.Weaver.init(test)
		test.processing=0.
		test.queue102=k
		test.stores={"Руно":4}
		test.workers=0
		f.Weaver.tick(f,h,id,test,.1)
		assert(not test.batch and test.stores["Руно"]==4)
		test.workers=2
		var maps=h.rain89.net.maps
		h.rain89.net.maps={}
		f.Weaver.tick(f,h,id,test,.1)
		assert(not test.batch and test.stores["Руно"]==4)
		h.rain89.net.maps=maps
		for step in 275:
			f.Weaver.tick(f,h,id,test,.1)
			f.models[id].animate_site(test,1,0.)
		assert(test.bin96[k]==f.Weaver.yield_count(k))
		print("TEST batch ",k," ",test.total102)
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()