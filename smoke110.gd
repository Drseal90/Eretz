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
	h.slot="res://test-community110.dat"
	h.first90=0.
	var c=Vector2i(10,18)
	var p=f.houses[f.index_of(c)]
	var before=f.market.data.treasury
	var stock=f.yard.data.stock.duplicate()
	f.community.open()
	f.community.expand(1)
	assert(f.market.data.treasury==before-180)
	for i in 5: assert(f.yard.data.stock[i]==stock[i]-f.Civic.BILL[i])
	print("TEST expansion ",f.state.community.extra)
	f.community.close()
	assert(f.Civic.need(p,4)!="")
	for j in 30: h.advance_sim109(1.)
	print("TEST trained ",f.Civic.detail(p,f.state.community,3)," ",f.market.need(p,3))
	var saved=hash(p.civic)
	h.save()
	h.advance_sim109(1.)
	h.restore()
	f.trade.refresh(h)
	p=f.houses[f.index_of(c)]
	assert(saved==hash(p.civic) and f.state.community.extra[1]==6)
	print("TEST save ok")
	h.homes.level=8
	var q=h.homes.plan(c)
	print("TEST plan ",q.error)
	assert(not q.error)
	if not q.error:
		h.homes.apply(q)
		f.trade.refresh(h)
		assert(h.homes.plots[q.origin]==4 and saved==hash(f.houses[f.index_of(q.origin)].civic))
		print("TEST upgraded")
	var removed={}
	for court in f.street.COURTS:
		for id in f.street.doors(f,court):
			removed[id]=h.m.cells[id]
			h.m.cells.erase(id)
	h.rain89.net.refresh(h)
	f.trade.refresh(h)
	var visits=p.civic[1].visits
	for j in 5:
		for i in 120: f.Civic.tick(h,f,.125)
		f.Civic.finish_month(f)
	print("TEST isolated ",p.civic[1].visits," ",f.Civic.bonus(p))
	assert(p.civic[1].visits==visits and f.Civic.bonus(p)==0)
	h.m.cells.merge(removed)
	f.trade.refresh(h)
	for i in 120: f.Civic.tick(h,f,.125)
	print("TEST reconnected ",f.state.community.used)
	assert(f.state.community.used[0]>0)
	# Одна школа недоступна. Очередь не должна терять семьи при смене месяца.
	for door in f.street.doors(f,f.street.COURTS[1]): h.m.cells.erase(door)
	f.trade.refresh(h)
	var city=f.state.community
	var queued=0
	for m in 8:
		f.Civic.finish_month(f)
		for j in 120:
			h.elapsed=j*.125
			f.Civic.tick(h,f,.125)
		var queue=f.houses.values().filter(func(family):return family.civic[0].wait>=0.)
		print("TEST pressure ",city.used," queued ",queue.size())
		assert(city.used[1]==0 and city.used[2]<=12)
		if queue.size()>0:
			queued=queue.size()
			f.Civic.finish_month(f)
			f.Civic.tick(h,f,.125)
			assert(queue.all(func(family):return family.civic[0].wait<0.))
			print("TEST queue cleared")
			break
	assert(queued>0)
	quit()
