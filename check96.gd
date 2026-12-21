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
	print("RANKS ",initial==h.homes.plots)
	h.slot="user://test96.dat"
	var saved=f.state.sales96.duplicate(true)
	var stock=f.houses.values()[0].bin96.duplicate(true)
	h.save()
	h.restore()
	f.trade.refresh(h)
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