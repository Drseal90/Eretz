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
	h.slot="res://test113.dat"
	h.rate=1
	var c=Vector2i(36,19)
	f.street.turn=1
	assert(f.plan(h,c,"guard").error!="")
	for b in f.buildings.values(): assert(b.type in f.Edu.POSTS)
	f.university.open()
	f.university.choose(5)
	assert(f.state.academy.active==-1)
	f.university.choose(4)
	for j in 8: h.advance_sim109(1.)
	h.save()
	var a=f.state.academy.duplicate(true)
	var homes=f.houses.values().map(func(p):return [p.degree.duplicate(),p.lessons.duplicate()])
	f.university.choose(2)
	h.restore()
	f.trade.refresh(h)
	assert(a==f.state.academy and homes==f.houses.values().map(func(p):return [p.degree,p.lessons]))
	print("TEST restored ",a)
	var city=f.state.community
	var cut=[]
	for i in f.street.doors(f,f.Edu.UNI,1):
		cut.append([i,h.m.cells[i]])
		h.m.cells.erase(i)
	f.trade.refresh(h)
	for j in 2: h.advance_sim109(1.)
	assert(city.sites[3].worker<0 and a.progress==f.state.academy.progress)
	for item in cut: h.m.cells[item[0]]=item[1]
	f.trade.refresh(h)
	print("TEST restored university ",city.sites[3])
	for i in [4,5,0,1,2,3]:
		if i!=4: f.university.choose(i)
		for j in f.Edu.TREE[i][2]*15+1: h.advance_sim109(1.)
		print("TEST research ",i," ",f.state.academy," ",city.previous)
		assert(f.Edu.known(f,i))
		if i==1:
			f.university.build("guard")
			f.street.turn=1
			print("TEST guard ",f.plan(h,c,"guard").error)
			f.input(h,c,f.index_of(c))
			print("TEST post ",city.sites.back())
			assert(city.sites.back().kind==3 and city.sites.back().worker>=0)
	var m=f.market.ledger.d.months.back()
	print("TEST readiness ",f.Edu.defense(f)," salary ",m.public_pay," supply ",m.full," ",m.discrepancy)
	assert(f.Edu.defense(f)==100 and m.public_pay==366 and m.discrepancy==0)
	for p in f.houses.values():
		for n in p.people:
			if p.degree[n]!=2: p.degree[n]=0
	f.trade.refresh(h)
	assert(city.sites[3].worker>=0 and city.sites[1].worker>=0)
	print("TEST training survives shortage")
	for p in f.houses.values():
		for n in p.people: p.degree[n]=mini(p.degree[n],1)
	f.trade.refresh(h)
	assert(city.sites.all(func(b):return b.worker<0))
	for p in f.houses.values(): p.degree.fill(0)
	f.trade.refresh(h)
	assert(f.buildings.values().all(func(b):return b.team.is_empty()))
	print("TEST vacancies OK")
	quit()
