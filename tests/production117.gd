extends SceneTree
func _init(): call_deferred("run")
func run():
	var base=OS.get_environment("ERETZ_TEST_ROOT").replace("\\","/")
	if base=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(base+"/") or not OS.is_debug_build():
		quit(2)
		return
	change_scene_to_file("res://main.tscn")
	for i in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	h.first90=0.
	h.slot="audit-economy-116"
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var roster=f.roster
	roster.populate()
	var menu=roster.summary.get_popup()
	assert(menu.item_count==22)
	for i in range(1,menu.item_count):
		var id=menu.get_item_id(i)
		if f.buildings[id].type=="forge":
			roster.go_to(id)
			assert(f.selected==id)
			roster.order(3)
			roster.refresh(h,f)
			print("ORDER ",roster.plan.get_item_tooltip(3))
			assert(f.buildings[id].mode104=="Орудия")
			roster.order(0)
	h.rate=20
	var args=OS.get_cmdline_user_args()
	for m in 12:
		var frame=0
		var left=15.
		while left>1e-8:
			var delta=minf(left/20.,[.016,.033,.075,.22][frame%4])
			h.advance_sim109(delta*h.rate)
			left-=delta*20
			frame+=1
		while h.carry109>=h.STEP109: h.advance_sim109(1e-10)
		f.street.update(h,f)
		var a=f.market.ledger.d.months.back()
		var homes=f.houses.values()
		var digest=hash([a,homes.map(func(p):return [p.bread,p.goods,p.cash]),f.buildings.values().map(func(b):return [b.stock,b.cash,b.made])])
		print("MONTH ",m+1," ",digest," cash ",a.treasury," jobs ",a.jobs," full ",a.full," hungry ",f.state.hungry," debt ",a.debt," diff ",a.discrepancy)
		assert(a.discrepancy==0)
		if m==5 and "--reload" in args:
			var treasury=h.w.treasury
			assert(h.save())
			h.w.treasury=-1
			assert(h.restore() and h.w.treasury==treasury)
			f=h.rain89.net.food
			f.trade.refresh(h)
			print("RESTORED ",h.rate," ",f.state.month," ",h.w.treasury)
			assert(h.rate==20)
	for b in f.buildings.values():
		if b.type in f.Works.SITES: print(b.type," ",b.total102,"/",b.sent102," ",b.waiting," ",b.stores," ",b.bin96)
	roster.populate()
	for i in range(1,menu.item_count): print("ROW ",menu.get_item_text(i))
	# No foreign transactions until a trading post is built.
	assert(f.market.ledger.d.imports==0 and f.market.ledger.d.exports==0)
	assert(f.market.ledger.d.months.back().treasury==3877)
	print("PASS YEAR")
	quit()
