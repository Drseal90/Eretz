extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var dry="--dry108" in OS.get_cmdline_user_args()
	if dry: h.game.weather.force="calm"
	var life=h.homes.life
	var rain=h.rain89
	print("TEST start ",f.houses.size()," ",f.buildings.size()," ",rain.net.reach.size()," rain ",h.game.weather.rain())
	var uses=["herd","garden","bakery","pottery","weaver","gold","silver","kilns","hides","flax"]
	var plants=[]
	for id in f.buildings:
		if f.buildings[id].type in uses or f.buildings[id].type in rain.net.water.CROPS:
			plants.append(id)
			if not f.supply(h,id): print("TEST NO ACCESS ",f.cell_of(id))
	for c in rain.net.occupied:
		if c in h.homes.taken or c in f.occupied: print("TEST OVERLAP ",c)
	var low=24.
	var interrupted=0
	var failures=0
	for m in 36:
		var minimum=24.
		var where=null
		for i in 60:
			f.tick(h,.25,.25)
			rain.update(h,.25)
			for c in life.families:
				var v=rain.R.drinking(life.families[c].rain89)
				if v<minimum: minimum=v; where=c
				if v<=.001: interrupted+=1
			for id in plants:
				var b=f.buildings[id]
				if b.get("short108",0.)>.001 or b.dry or "нет воды" in b.get("waiting","").to_lower(): failures+=1
			for tank in life.shared89.basins.values(): assert(tank.stock>=-.00001 and tank.stock<=120.0001)
		f.advance(h)
		for id in plants:
			if f.buildings[id].get("short108",0.)>.001: print("FAIL irrigation ",f.cell_of(id))
		h.m.next_day(h.game.weather.rain())
		life.advance()
		if m==6:
			h.slot="user://control108"+str(dry)+".dat"
			h.save()
			h.restore()
			f=h.rain89.net.food
			life=h.homes.life
			rain=h.rain89
		var w=life.shared89.water108
		print("CHECK ",m+1," meals ",[0,1,3,4].map(func(slot):return f.houses.values().filter(func(p):return p.goods[slot]>0).size())," shortage ",f.houses.values().filter(func(p):return p.bread==0).size())
		for id in plants:
			if not f.supply(h,id,2.): print("FAIL source ",id)
		var a=f.market.ledger.d.months.back()
		low=minf(low,minimum)
		print("TEST ",m+1," min ",snappedf(minimum,.01)," ",where," dry ",failures," hungry ",f.state.hungry," irrigation ",int(w.get("irrigated",0.))," full ",a.full," net ",a.discrepancy," tanks ",life.shared89.basins.values().map(func(b):return int(b.stock))," transfers ",int(w.delivered)," wells ",int(w.pumped))
	print("TEST done ",plants.size()," min ",low," interruptions ",interrupted," failures ",failures)
	quit()