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
	h.first90=0.
	h.slot="res://test111.dat"
	var city=f.state.community
	var cash=f.market.data.treasury
	var stock=f.yard.data.stock.duplicate()
	var school=Vector2i(15,15)
	var prayer=Vector2i(36,19)
	for c in [school,prayer]:
		var k="school" if c==school else "prayer"
		f.community.open()
		f.community.place(k)
		if c==prayer:
			var e=InputEventKey.new()
			e.pressed=true
			e.keycode=KEY_R
			h.handle(e)
		f.preview=f.plan(h,c,k)
		f.street.preview_site(h,f)
		assert(f.street.ghost.visible)
		print("TEST plan ",k," ",f.plan(h,c,k).error," turn ",f.street.turn)
		f.input(h,c,f.index_of(c))
		print("TEST placed ",city.sites.back()," ",h.hint.text)
		assert(city.sites.back().center==c and city.sites.back().worker>=0)
		assert(f.plan(h,c,k).error!="")
		f.community.close()
	assert(city.sites.size()==5 and f.market.data.treasury==cash-560)
	for i in 5: assert(f.yard.data.stock[i]==stock[i]-f.yard.SITES.school[i]-f.yard.SITES.prayer[i])
	for j in 6: h.advance_sim109(1.)
	f.display109(h,.2)
	h.save()
	var snapshot=city.duplicate(true)
	h.choose(6)
	f.input(h,school,f.index_of(school))
	assert(city.sites.size()==4 and not f.street.cells.has(f.index_of(school)))
	h.undo_build()
	assert(city.sites.size()==5)
	h.undo_build()
	assert(city.sites.size()==4)
	h.undo_build()
	assert(city.sites.size()==3 and f.yard.data.stock==stock)
	print("TEST demolition and undo")
	h.restore()
	f.trade.refresh(h)
	city=f.state.community
	print("TEST restored ",city.sites.size()," ",city.used)
	assert(city==snapshot and f.street.places.size()==5)
	for m in 4:
		for j in 15: h.advance_sim109(1.)
		f.display109(h,.2)
		var a=f.market.ledger.d.months.back()
		print("TEST month ",m," visits ",city.previous," full ",a.full," balance ",a.discrepancy)
		assert(a.discrepancy==0 and a.full==22)
	assert(city.previous[3]>0 and city.previous[4]>0)
	var cut=[]
	for i in f.street.doors(f,prayer,1):
		cut.append([i,h.m.cells[i]])
		h.m.cells.erase(i)
	f.trade.refresh(h)
	f.display109(h,.2)
	assert(city.sites[4].worker==-1 and not f.street.places[4].leader.visible)
	for p in f.houses.values(): assert(p.civic[1].site!=4)
	print("TEST no access")
	for item in cut: h.m.cells[item[0]]=item[1]
	f.trade.refresh(h)
	assert(city.sites[4].worker>=0)
	h.choose(6)
	while city.sites:
		var c=city.sites[0].center
		f.input(h,c,f.index_of(c))
	f.display109(h,.2)
	assert(f.street.places.is_empty())
	h.restore()
	f.trade.refresh(h)
	f.display109(h,.2)
	assert(f.street.places.size()==5)
	print("TEST done")
	quit()
