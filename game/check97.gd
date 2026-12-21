extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 47: await process_frame
	var h=current_scene.road_lab
	var f=h.rain89.net.food
	for b in f.buildings.values(): print("CHECK ",b.type," ",b.workers)
	h.rate=0
	assert(h.homes.life.JOBS[1]=="Дровосеки")
	for j in 4: f.craft.toggle()
	f.yard.toggle()
	f.yard.toggle()
	f.yard.toggle()
	var yard=f.yard
	var base=yard.data.stock.duplicate()
	yard.controls[0].pressed.emit()
	assert(yard.data.goal[0]==20)
	yard.reset()
	yard.switch_auto()
	assert(yard.pay(1,[1,0,0,0,0]))
	yard.procure(f.craft)
	assert(yard.data.stock[0]==15 and yard.data.paid==0)
	yard.undo(1,[1,0,0,0,0])
	yard.switch_auto()
	for k in f.market.PRICES94: assert(yard.SITES.has(k))
	var before=f.market.data.treasury
	var t=h.homes
	var net=h.rain89.net
	var estate=Vector2i(24,20)
	t.select(8)
	var family=t.life.families[estate].pantry
	f.market.fund(family,maxi(0,30000-family.cash))
	var up=t.plan(estate)
	print("TEST upgrade ",up.error)
	assert(not up.error)
	t.apply(up)
	assert(yard.data.stock==[8,12,20,2,12])
	h.undo_build()
	assert(yard.data.stock==base and f.market.data.treasury==before)
	var site=Vector2i(12,42)
	t.select(1)
	var q=t.plan(site)
	print("TEST site ",q.error)
	assert(not q.error)
	t.apply(q)
	assert(yard.data.stock==[14,20,30,8,10])
	h.undo_build()
	assert(yard.data.stock==base and f.market.data.treasury==before)
	h.choose(8)
	net.change(h,site,false)
	print("TEST basin ",h.hint.text)
	assert(yard.data.stock==[14,20,20,3,12])
	h.undo_build()
	assert(yard.data.stock==base and f.market.data.treasury==before)
	f.choose(h,"shop")
	f.input(h,site,f.index_of(site))
	assert(yard.data.stock==[13,19,30,8,10])
	h.undo_build()
	assert(yard.data.stock==base and f.market.data.treasury==before)
	yard.data.stock[1]=0
	f.choose(h,"shop")
	f.input(h,site,f.index_of(site))
	assert(not f.index_of(site) in f.buildings and f.market.data.treasury==before and yard.data.stock==[16,0,32,8,12])
	print("TEST shortage ",h.hint.text)
	yard.data.stock[1]=base[1]
	var legacy=h.m.stock
	h.material(3)
	h.start=f.index_of(Vector2i(12,31))
	h.finish_build(Vector2i(12,33))
	print("TEST road ",h.hint.text)
	assert(yard.data.stock[2]<32 and h.m.stock==legacy)
	h.undo_build()
	assert(yard.data.stock==base and f.market.data.treasury==before and h.m.stock==legacy)
	print("TEST construction OK")
	h.choose(0)
	f.trade.refresh(h)
	assert(f.yard.pay(100,[8,12,16,4,6]))
	var initial=h.homes.plots.duplicate(true)
	for i in 24:
		for j in 150:
			f.tick(h,.1,.1)
			h.rain89.update(h,.1)
		f.advance(h)
		h.homes.life.advance()
		print("RESULT ",i,f.state.made96," ",f.diet.at_table(f.houses.values()[0])," ",f.market.total(f)," ",f.trade.notice)
		await process_frame
	for b in f.buildings.values(): print("BANK ",b.type," ",b.workers," ",b.cash," ",b.goods)
	for fam in h.homes.life.families.values(): print("FAM ",fam.job," ",fam.goods," ",fam.pantry.goods)
	print("CHECK ",f.state.made96," SALES ",f.state.sales96," LIGHT ",f.state.lights96)
	print("PURCHASE ", f.state.eaten)
	print("TEST warehouse ",f.yard.data)
	print("RANKS ",initial==h.homes.plots)
	h.slot="user://test97.dat"
	assert(yard.data.stock==base and yard.data.paid==638)
	assert(f.state.sales96["Кирпич"]==12 and f.state.sales96["Известь"]==4)
	assert(f.market.data.treasury==3000+f.market.data.received-f.market.data.spent-yard.data.paid)
	var saved97=yard.data.duplicate(true)
	var saved=f.state.sales96.duplicate(true)
	var stock=f.houses.values()[0].bin96.duplicate(true)
	h.save()
	h.restore()
	f.trade.refresh(h)
	assert(saved97==yard.data)
	assert(saved==f.state.sales96 and stock==f.houses.values()[0].bin96)
	assert(initial==h.homes.plots)
	assert(f.market.total(f)==200000)
	for k in f.craft.BOOK: assert(f.state.made96.get(k,0)>0,k)
	var home=f.index_of(Vector2i(10,18))
	var p=f.houses[home]
	var shop=f.trade.clients.keys()[0]
	var cash=p.cash
	var old=p.bin96.duplicate(true)
	for b in h.homes.life.shared89.basins.values(): b.stock=0.
	assert(f.craft.make(h,home,"Посуда")=="Нет воды")
	assert(p.cash==cash and old==p.bin96)
	var oil="Оливковое масло"
	for b in f.buildings.values():
		if b.type=="press":
			b.lots.erase(oil)
			f.diet.add(b,oil,1,12)
			p.wear96["Светильник"]=6
			p.wear96["Фитиль"]=4
			p.lit=false
			f.craft.light(shop,p)
			assert(p.lit and p.wear96["Фитиль"]==3 and f.diet.count_of(b,oil)==0)
			p.lit=false
			f.craft.light(shop,p)
			assert(not p.lit and p.wear96["Фитиль"]==3)
	var dist=f.craft.routes[shop]
	var door=f.craft.doors[home]
	dist[door]=31
	assert(not f.craft.can_reach(shop,home))
	dist[door]=30
	assert(f.craft.can_reach(shop,home))
	f.craft.toggle()
	f.craft.switch_mode()
	print("TEST menu ",f.market.view_button.get_parent().get_combined_minimum_size()," panel ",f.craft.panel.get_combined_minimum_size())
	assert(f.market.total(f)==200000)
	print("TEST PASS ",f.market.total(f))
	quit()
