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
	var city=f.state.community
	var seen={}
	for homes in f.trade.clients.values():
		for id in homes: seen[id]=true
	assert(seen.size()==h.homes.plots.size())
	for i in f.street.cells:
		assert(i not in f.occupied and i not in h.homes.taken)
	for b in city.sites:
		assert(b.worker>=0)
	var c=Vector2i(41,18)
	f.choose(h,"college")
	f.street.turn=2
	f.input(h,c,f.index_of(c))
	print("BUILD ",h.hint.text," ",city.sites.size())
	assert(city.sites.size()==11 and city.sites.back().kind==2)
	assert(city.sites.back().worker>=0)
	f.university.open(1)
	f.university.switch_branch(1)
	f.university.select_cell(0)
	f.university.open(2)
	f.university.switch_branch(0)
	f.university.select_cell(4)
	assert(city.sites[1].topic127==18 and city.sites[2].topic127==24)
	var photos="--photo" in OS.get_cmdline_user_args()
	if photos:
		for child in h.get_children():
			if child is Control and child!=f.university: child.hide()
		f.street.focus(h,10)
		await snap(base,"universities")
	f.university.close()
	var route={type="caravan123"}
	var price=f.Foreign.price(f,route,"Пурпур")
	for month in 3:
		for j in 10: h.advance_sim109(1.5)
		f.street.update(h,f)
		print("VISITS ",city.previous)
	assert(f.Edu.known(f,18) and f.Edu.known(f,24))
	assert(f.Foreign.price(f,route,"Пурпур")==price-1)
	var home=Vector2i(18,18)
	var p=f.houses[f.index_of(home)]
	print("SCORES ",p.civic.map(func(v):return v.score))
	for i in range(4,8):
		assert(p.civic[i].visits>0)
		var copy=p.duplicate(true)
		copy.civic[i].score=0
		assert(f.Civic.need(copy,6).contains(f.Civic.SERVICE[i]))
	if photos:
		f.community.open()
		f.community.scroll.scroll_vertical=9999
		await snap(base,"community")
		f.community.close()
		f.label.hide()
		var o=h.land.orbit
		o.goal_target=h.homes.nodes[home].position
		o.goal_dist=11.
		o.goal_tilt=.84
		o.goal_yaw=-.41
		o.snap()
		for i in 6: await process_frame
		h.choose(0)
		f.trade.badge.inspect_at(h,f,h.land.camera.unproject_position(h.homes.nodes[home].position))
		print("CARD ",f.trade.badge.visible)
		await snap(base,"services")
		f.trade.badge.hide()
		h.rain89.selected=home
		f.label.show()
		f.due=0.
		f.display109(h,0.)
		print("PANEL ",f.label.size)
		await snap(base,"details")
	f.Edu.select(f,19,3)
	f.Edu.select(f,25,10)
	assert(h.save())
	assert(h.restore())
	assert(f.state.community.sites[10].topic127==25 and f.state.community.sites[3].topic127==19)
	var old=f.houses.values()[0].duplicate(true)
	old.civic.resize(4)
	f.Civic.init_home(old)
	assert(old.civic.size()==8)
	var old_academy=f.state.academy
	old_academy.progress.resize(18)
	old_academy.active=4
	f.Edu.init(f)
	assert(old_academy.progress.size()==36 and f.state.community.sites[1].topic127==4)
	for i in [1,2]: f.Edu.work(f,f.state.community.sites[i],1.)
	assert(old_academy.progress[4]==2.)
	f.yard.data.stock.fill(80)
	f.market.data.treasury=5000
	for k in ["clinic","baths","assembly","library"]:
		var index=f.Civic.KEYS.find(k)
		var pos=f.state.community.sites[index].center
		var facing=f.state.community.sites[index].turn
		f.street.change(h,f,index,null)
		f.choose(h,k)
		f.street.turn=facing
		f.input(h,pos,f.index_of(pos))
		assert(f.state.community.sites.back().kind==index)
		f.community.close()
		f.street.change(h,f,f.state.community.sites.size()-1,null)
		var old_site=f.Civic.record(pos,false,facing,f.names[k],index)
		f.street.change(h,f,index,{building=old_site,extra=0,used=0,previous=0,month=0})
	print("PASS PUBLIC 127")
	quit()

func snap(base,key):
	for j in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png(base.path_join(key+".png"))
	image.resize(960,540,Image.INTERPOLATE_LANCZOS)
	image.save_png(base.path_join(key+"-small.png"))
