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
	h.slot="res://test114.dat"
	h.rate=1
	var city=f.state.community
	var u=f.university
	u.open()
	u.switch_branch(2)
	u.select_cell(1)
	assert(f.state.academy.active==-1)
	u.open(1)
	u.select_cell(0)
	for j in 8: h.advance_sim109(1.)
	h.save()
	var progress=f.state.academy.duplicate(true)
	var snapshot=city.sites[4].duplicate(true)
	var family=f.houses.values().map(func(p):return p.civic[3].duplicate(true))
	h.restore()
	f.trade.refresh(h)
	city=f.state.community
	assert(progress==f.state.academy and snapshot==city.sites[4])
	assert(family==f.houses.values().map(func(p):return p.civic[3]))
	print("TEST save and load")
	for index in [1,3]:
		u.open(index)
		for k in u.branches.size():
			u.switch_branch(k)
			for pos in 6:
				var i=u.branches[k][pos]
				if city.sites[index].get("topic127",-1)!=i: u.select_cell(pos)
				assert(city.sites[index].topic127==i)
				for j in 400:
					f.Edu.work(f,city.sites[index],.125)
					if f.Edu.known(f,i): break
				assert(f.Edu.known(f,i))
	u.close()
	for j in 38: h.advance_sim109(1.)
	for b in f.buildings.values():
		if b.type=="fish": assert(b.wide and b.twine and b.lookout)
	assert(city.sites[4].served>0 and city.previous[5]>0)
	for i in [5,4]:
		var c=city.sites[i].center
		var kind=f.Civic.KEYS[city.sites[i].kind]
		var turn=city.sites[i].turn
		h.choose(6)
		f.input(h,c,f.index_of(c))
		assert(city.sites.size()==i)
		f.community.place(kind)
		f.street.turn=turn
		f.input(h,c,f.index_of(c))
		assert(city.sites.size()==i+1)
		print("TEST build ",kind," ",city.sites[i].worker)
		f.community.close()
		h.choose(6)
		f.input(h,c,f.index_of(c))
		assert(city.sites.size()==i)
	f.trade.refresh(h)
	assert(f.houses.values().all(func(p):return p.civic[3].route.is_empty()))
	var peak=f.houses.values().map(func(p):return p.civic[3].score).max()
	for j in 4: f.Civic.finish_month(f)
	assert(f.houses.values().map(func(p):return p.civic[3].score).max()<peak)
	print("TEST decay ",peak)
	quit()
