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
		assert(a.full==22 and a.discrepancy==0 and f.state.hungry==0)
		for p in f.houses.values():
			assert(p.bread>0)
			for slot in [0,1,3,4]: assert(p.goods[slot]>0)
		print("TEST ",m," ",a.full," ",a.discrepancy," ",f.state.hungry," ",[0,1,3,4].map(func(slot):return f.houses.values().filter(func(p):return p.goods[slot]>0).size())," ",f.houses.values().filter(func(p):return p.bread==0).size()," ",hash([a,f.houses.values().map(func(p):return [p.bread,p.goods,p.cash]),f.buildings.values().map(func(b):return [b.stock,b.cash,b.made])]))
	quit()
