extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	var f=h.rain89.net.food
	f.trade.refresh(h)
	h.slot="res://test-streets109.dat"
	h.first90=0.
	var e=InputEventKey.new()
	e.pressed=true
	e.shift_pressed=true
	e.keycode=KEY_1
	for n in [1,5,20,1]:
		h.handle(e)
		assert(h.rate==n)
	h.rate=0
	h.advance_sim109(1.287)
	f.display109(h,.05)
	var before=f.street.paths.size()
	var old=[h.elapsed,h.carry109,h.worker,f.trade.timer,f.street.walking]
	print("TEST paused ",old)
	h.save()
	print("TEST save ",h.hint.text)
	h._process(.2)
	assert(old==[h.elapsed,h.carry109,h.worker,f.trade.timer,f.street.walking])
	var removed={}
	for c in f.street.COURTS:
		for id in f.street.doors(f,c):
			removed[id]=h.m.cells[id]
			h.m.cells.erase(id)
	h.rain89.net.refresh(h)
	f.display109(h,.05)
	print("TEST disconnected ",before," -> ",f.street.paths.size()," ",f.street.counts)
	assert(f.street.paths.size()<before and f.street.counts[0]==0 and f.street.counts[2]==0)
	h.m.cells.merge(removed)
	h.advance_sim109(.68)
	h.restore()
	f.display109(h,.05)
	print("TEST restore ",h.hint.text," ",f.street.paths.size()," ",[h.elapsed,h.carry109,h.worker,f.trade.timer,f.street.walking])
	assert(old==[h.elapsed,h.carry109,h.worker,f.trade.timer,f.street.walking])
	assert(f.street.paths.size()==before)
	h.rate=20
	for i in 80: h._process(.01)
	print("TEST live ",h.m.day," ",h.elapsed," ",f.market.ledger.d.months.back().full," ",f.street.walking)
	quit()
