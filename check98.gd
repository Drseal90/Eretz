extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	var m=f.market
	var l=m.ledger
	h.slot="res://audit98.dat"
	h.save()
	print("TEST final saved ",h.hint.text,FileAccess.file_exists(h.slot))
	m.data.cycle=99
	h.restore()
	print("TEST final loaded ",h.hint.text," ",m.data.cycle)
	assert(m.data.cycle==0)
	# Изолированные проверки, затем восстановление единой исходной карты.
	f.trade.refresh(h)
	var shop=f.trade.clients.keys()[0]
	var p=f.houses[f.trade.clients[shop][0]]
	m.data.reserve+=p.cash
	p.cash=0
	p.bread=0
	l.d.aid=true
	l.support()
	assert(p.cash==m.gross(40)*3 and l.d.aid_paid==p.cash)
	var loc=null
	for y in range(26,33):
		for x in range(9,24):
			var site=Vector2i(x,y)
			if f.plan(h,site,"shop").error!="": continue
			var distance=f.Roads.nearest(f.routes[shop],f.trade.dock(f.index_of(site)))
			if distance>=0 and distance<=30: loc=site
	assert(loc!=null)
	f.choose(h,"shop")
	f.input(h,loc,f.index_of(loc))
	f.trade.refresh(h)
	var new_id=f.index_of(loc)
	var second=f.buildings[new_id]
	assert(second.workers>0)
	f.trade.clients[new_id]=[]
	second.stock=22
	f.buildings[shop].stock=0
	l.relay()
	print("TEST final relay ",loc," ",second.stock," ",f.buildings[shop].stock)
	assert(f.buildings[shop].stock==3 and second.stock==19)
	assert(m.total(f)==200000)
	print("TEST final help and relay OK")
	h.restore()
	f.trade.refresh(h)
	for run_id in ([3,4] if "--extra98" in OS.get_cmdline_user_args() else range(3)):
		if run_id>0:
			h.restore()
			f.trade.refresh(h)
		assert(m.data.cycle==0)
		if run_id==1:
			l.d.mode=0
			m.data.rate=20
		elif run_id==3:
			m.data.rate=20
		elif run_id==4:
			l.d.mode=0
		elif run_id==2:
			l.d.maintenance=false
			l.d.fixed=false
		m.expanded=true
		for i in 5: l.select(i)
		m.expanded=false
		assert(f.yard.pay(100,[8,12,16,4,6]))
		var first=h.homes.plots.duplicate(true)
		var count=0
		var broke=0
		var served=0
		for i in 60:
			for j in 150:
				f.tick(h,.1,.1)
				h.rain89.update(h,.1)
			f.advance(h)
			h.m.next_day(h.game.weather.rain())
			h.homes.life.advance()
			var a=l.d.months.back()
			assert(a.discrepancy==0)
			assert(m.data.treasury==m.OPENING+m.data.received-m.data.spent-f.yard.data.paid-l.d.aid_paid-l.d.upkeep)
			count+=a.hungry
			broke+=a.poor
			served+=a.full
			if i%12==11: print("TEST M ",run_id," ",i+1," ",a)
			if i%4==0: await process_frame
		print("TEST final ",run_id," empty ",count," poor ",broke," full ",served," rank ",first==h.homes.plots," income ",l.d.exports," expenses ",l.d.imports," city ",m.total(f)," stock ",f.yard.data.stock," repair ",l.d.upkeep," treasury ",m.data.treasury," min ",l.d.months.back().minimum)
		for person in f.houses.values(): print("FAM98 ",person.uid," ",person.cash," ",person.shifts98)
	var snap=l.d.duplicate(true)
	h.slot="res://review98.dat"
	h.save()
	l.d.mode=55
	h.restore()
	f.trade.refresh(h)
	assert(snap==l.d)
	print("TEST PASS")
	quit()
