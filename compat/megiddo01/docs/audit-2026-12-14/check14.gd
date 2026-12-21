extends SceneTree
func _init():
	call_deferred("probe")
func probe():
	if ProjectSettings.get_setting("application/config/name") != "ERETZ_AUDIT_b9c6936":
		quit(2)
		return
	var start=Time.get_ticks_msec()
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g._on_action("speed0")
	var w=g.world
	print("CHECK size=",w.width,"x",w.height," name=",w.map_name," houses=",w.houses.size()," init_ms=",Time.get_ticks_msec()-start)
	var errors=[0,0]
	for x in [0.25,0.5,0.75]:
		for y in [0.25,0.5,0.75]:
			var c=Vector2i(int(w.width*x),int(w.height*y))
			g.world3d.focus(c,true)
			g._set_classic(true,true)
			g._set_classic(false,true)
			if g.world3d.seen_cell()!=c: errors[0]+=1
			g._set_3d(false)
			var actual=g.map_view.relief.pick(w,g.camera.position)
			g._set_3d(true)
			if actual!=c or g.world3d.seen_cell()!=c: errors[1]+=1
	print("CHECK classic_flat_errors=",errors)
	start=Time.get_ticks_msec()
	g._on_action("save")
	print("CHECK save_ms=",Time.get_ticks_msec()-start," bytes=",FileAccess.get_file_as_bytes(g.SAVE_PATH).size())
	start=Time.get_ticks_msec()
	g._on_action("load")
	print("CHECK load_ms=",Time.get_ticks_msec()-start," replaced=",g.world!=w)
	var a=w.to_dict()
	var b=g.world.to_dict()
	for key in a:
		if JSON.stringify(a[key])!=JSON.stringify(b.get(key)): print("DIFF ",key)
	if w.houses.size()>0:
		var month=load("res://sim/month.gd")
		for i in 36:
			month.advance(w)
			month.advance(g.world)
			if JSON.stringify(w.to_dict())!=JSON.stringify(g.world.to_dict()):
				print("DIVERGED ",i+1)
				break
			if i==35: print("CHECK 36 months identical")
	print("CHECK DONE")
	quit()
