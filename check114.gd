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
	print("TEST start ",h.elapsed," ",h.carry109)
	var speed=20
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rate="): speed=int(arg.get_slice("=",1))
	h.rate=speed
	for m in 12:
		var frame=0
		var left=15.
		while left>1e-8:
			var delta=minf(left/speed,[.016,.033,.075,.22][frame%4] if speed>1 else 1./60.)
			h.advance_sim109(delta*h.rate)
			left-=delta*speed
			frame+=1
		while h.carry109>=h.STEP109: h.advance_sim109(1e-10)
		f.street.update(h,f)
		assert(absf(h.elapsed)<.00001 and f.street.walking>0)
		var homes=f.houses.values()
		print("TEST civic ",f.state.community.sites.map(func(b):return b.worker),f.state.community.previous," min ",[0,1].map(func(k):return homes.map(func(p):return p.civic[k].score).min())," ready ",homes.filter(func(p):return f.Civic.need(p,7)=="").size()," hash ",hash(homes.map(func(p):return [p.civic[0].visits,p.civic[1].visits,f.Civic.joy(p)])))
		var a=f.market.ledger.d.months.back()
		var jobs={}
		for b in f.buildings.values():
			assert(b.team.size()==b.workers)
			for i in b.team.size():
				var key=Vector2i(b.team[i],b.members112[i])
				assert(key not in jobs and key.y<=f.houses[key.x].people and f.houses[key.x].degree[key.y-1]>=1)
				jobs[key]=1
		for b in f.state.community.sites:
			var key=Vector2i(b.worker,b.member)
			assert(key not in jobs and b.worker in f.houses and f.houses[key.x].degree[key.y-1]>=(1 if b.kind>=4 else 2))
			jobs[key]=1
		print("TEST staff ",jobs.size()," ",a.jobs,"/",a.posts," paid ",a.public_pay," debt ",a.debt," cash ",a.treasury," dry ",homes.filter(func(p):return p.drink<.1).size())
		print("TEST grades ",f.state.academy.graduates," ",f.state.community.used)
		assert(a.discrepancy==0 and jobs.size()==72 and a.jobs==72 and a.public_pay==354)
		
		var bar=f.state.community.sites[4]
		print("TEST bar ",bar.sources," ",bar.batches," jars ",bar.get("jars",0)," ",bar.served," ",bar.wine," ",bar.purchases," ",homes.map(func(p):return p.civic[3].score).min())
		assert(a.full==25 and a.debt==0)
		if a.full<25:
			for id in f.houses:
				var p=f.houses[id]
				if p.goods.values().has(0) or p.bread==0: print("FAIL ",f.cell_of(id)," ",p.bread," ",p.goods," cash ",p.cash)
		print("TEST ",m," ",a.full," ",a.discrepancy," ",f.state.hungry," ",[0,1,3,4].map(func(slot):return f.houses.values().filter(func(p):return p.goods[slot]>0).size())," ",f.houses.values().filter(func(p):return p.bread==0).size()," ",hash([a,f.houses.values().map(func(p):return [p.bread,p.goods,p.cash]),f.buildings.values().map(func(b):return [b.stock,b.cash,b.made])]))
	assert(f.state.academy.graduates[0]==2 and f.state.academy.graduates[1]>=6)
	quit()
