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
	var pit=-1
	var clients=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type=="claybank": pit=id
		if b.type in ["pottery","kilns"]:
			clients.append(id)
			if "--empty-clay" in OS.get_cmdline_user_args(): b.stores["Глина"]=0
	var site=f.buildings[pit]
	site.bin96["Глина"]=9
	f.Works.start(f,h,pit,site)
	assert(not site.batch and site.waiting.contains("места"))
	site.bin96["Глина"]=6
	f.Works.start(f,h,pit,site)
	assert(site.batch=="Глина")
	site.batch=""
	for id in clients:
		f.buildings[id].stores["Глина"]=6
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.is_empty())
	var buyer=clients[0]
	var second=clients[1]
	var third=clients[2]
	f.buildings[buyer].stores["Глина"]=0
	var dist=f.routes[buyer]
	f.routes[buyer]=dist.duplicate()
	f.routes[buyer].fill(-1)
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.is_empty() and f.buildings[buyer].clay_wait.contains("пути"))
	f.routes[buyer]=dist
	var cash=f.buildings[buyer].cash
	f.buildings[buyer].cash=0
	f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.is_empty())
	f.buildings[buyer].cash=cash
	f.buildings[second].stores["Глина"]=0
	for i in 8: f.Clay.dispatch(f,1.)
	assert(f.haul.fleet.size()==2)
	for t in f.haul.fleet:
		assert(t.want["Глина"]==3 and t.target==pit and t.id!=third)
	print("PASS capacity full disconnected broke fair duplicate")
	quit()
