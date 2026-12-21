extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	var id=f.index_of(Vector2i(16,13))
	var b=f.buildings[id]
	assert(b.workers==2)
	var start=f.yard.data.stock.duplicate()
	var site=Vector2i(6,24)
	var q=f.plan(h,site,"pottery")
	assert(not q.error)
	f.choose(h,"pottery")
	f.input(h,site,f.index_of(site))
	var other=f.index_of(q.start)
	assert(other in f.models and f.buildings[other].stores.is_empty())
	assert(start[1]-f.yard.data.stock[1]==9)
	f.undo(h,h.builder.history.pop_back())
	h.choose(0)
	assert(other not in f.models and f.yard.data.stock==start)
	print("TEST build & undo PASS")
	var saved=false
	var net=f.market.total(f)+f.market.ledger.d.foreign
	var phases={}
	for m in 14:
		for j in 150:
			f.tick(h,.1,.1)
			h.rain89.update(h,.1)
			if b.batch: phases[f.Pottery.phase(b.processing)]=true
			if b.has("loading102"):
				phases[9]=true
				if not saved:
					var left=b.loading102.time
					h.slot="res://../../../work/testpots102.dat"
					h.save()
					b.loading102.time=999.
					h.restore()
					b=f.buildings[id]
					assert(b.loading102.time==left)
					saved=true
					print("TEST load PASS")
		f.advance(h)
		h.homes.life.advance()
		print("TEST month ",m," ",f.Pottery.report(b).replace("\n"," ")," ",b.queue102," ",f.market.total(f)+f.market.ledger.d.foreign-net)
	assert(saved and phases.size()==10 and b.sent102>0)
	assert(f.market.total(f)+f.market.ledger.d.foreign==net)
	var left=0
	for n in b.bin96.values(): left+=n
	assert(b.total102==b.sent102+left)
	print("TEST stages ",phases," ",f.state.made96)
	for k in f.Pottery.GOODS:
		var test=b.duplicate(true)
		f.Pottery.init(test)
		test.processing=0.
		test.queue102=k
		test.stores={"Глина":4,"Дрова":2}
		test.workers=0
		f.Pottery.tick(f,h,id,test,.1)
		assert(not test.batch and test.stores["Глина"]==4)
		test.workers=2
		for step in 211:
			f.Pottery.tick(f,h,id,test,.1)
			f.models[id].animate_site(test,1,0.)
		assert(test.bin96[k]==f.craft.BOOK[k][1])
		print("TEST batch ",k," ",test.total102)
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit()