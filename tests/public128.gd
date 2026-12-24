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
	var u=f.university
	var P=preload("res://sim/prosperity128.gd")
	var photos="--photo" in OS.get_cmdline_user_args()
	if photos:
		for child in h.get_children():
			if child is Control: child.hide()
		h.land.orbit.goal_target=Vector3(22,0,20)
		h.land.orbit.goal_dist=16.
		h.land.orbit.snap()
	for index in [1,3]:
		h.choose(0)
		var c=city.sites[index].center
		f.input(h,c,f.index_of(c))
		assert(u.visible and u.site==index and u.tier==city.sites[index].kind)
		assert(u.branches.size()==(2 if index==1 else 4))
		if index==1:
			u.select_cell(0)
			f.Edu.select(f,1,1)
			assert(city.sites[1].topic127==0)
			f.Edu.work(f,city.sites[1],30.)
			assert(f.Edu.known(f,0))
			u.select_cell(1)
		else:
			u.select_cell(0)
			f.Edu.select(f,30,3)
			assert(city.sites[3].topic127==1)
		f.Edu.work(f,city.sites[index],3.)
		u.refresh(f)
		if photos: await snap(base,"school128" if index==1 else "college128")
		u.close()
	print("PASS CLICK")
	assert(h.save() and h.restore())
	f.trade.refresh(h)
	city=f.state.community
	assert(city.sites[1].topic127==2 and city.sites[3].topic127==1)
	var all=[]
	for index in [1,3]:
		u.open(index)
		for k in u.branches.size():
			u.switch_branch(k)
			for pos in 6:
				var i=u.branches[k][pos]
				assert(i not in all)
				all.append(i)
				if f.Edu.known(f,i): continue
				assert(f.Edu.available(f,i))
				if city.sites[index].get("topic127",-1)!=i: u.select_cell(pos)
				assert(city.sites[index].topic127==i)
				f.Edu.work(f,city.sites[index],60.)
				assert(f.Edu.known(f,i))
		u.close()
	assert(all.size()==36)
	assert(f.Edu.production(f,{type="ship125"})==1.2)
	print("PASS 36")
	for j in 10: h.advance_sim109(1.5)
	var a=P.score(f)
	assert(a.weights[7]==0 and a.total>0)
	f.label.hide()
	f.local125.open(4)
	if photos: await snap(base,"prosperity128")
	P.monuments(f,["temple","palace"])
	var b=P.score(f)
	assert(P.completed(f,"temple") and not P.completed(f,"other"))
	assert(P.score(f).total==b.total+5)
	assert(h.save() and h.restore())
	assert(P.score(f).values[7]==.5)
	print("PASS PROSPERITY ",a)
	quit()
func snap(base,key):
	for j in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png(base.path_join(key+".png"))
	image.resize(960,540,Image.INTERPOLATE_LANCZOS)
	image.save_png(base.path_join(key+"-small.png"))
