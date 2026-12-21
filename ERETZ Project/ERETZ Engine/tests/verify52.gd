extends SceneTree
var h
var t
var cam
var tag="52"
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 26: await process_frame
	h=current_scene.road_lab
	h.rate=0
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	root.get_texture().get_image().save_png("user://Start.png")
	t.contact()
	print("HOUSES ",t.plots.size()," ROADS ",h.m.cells.size())
	h.draw_map()
	h.land.focus(Vector2i(22,16),true)
	h.land.orbit.snap()
	for frame in 5: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	print("LIGHT ",h.land._sun.global_transform," energy ",h.land._sun.light_energy," seed ",h.w.seed_value)
	assert(t.plots.size()==7)
	for c in t.plots:
		var l=t.plots[c]
		print(l," ",c," ",t.nodes[c].position," style ",t.nodes[c].style)
		assert(c.y+t.size(l)==18)
	for version in ["52","51"]:
		tag=version
		await shot("Row",Vector3(22,.71,16.46),16.85,0,28)
		await shot("Group",Vector3(24.11,1.,16.44),7.62,8,30)
		await shot("Pair",Vector3(21.52,1.,16.44),4.85,-10,24)
		await shot("House",Vector3(23.5,1.,16.44),3.94,22,31)
		t.nodes[t.SITES[5]].cutaway(true)
		await shot("Open",Vector3(23.5,.63,16.44),4.32,-10,60)
		t.nodes[t.SITES[5]].cutaway(false)
		var key=InputEventKey.new()
		key.keycode=KEY_F8
		key.ctrl_pressed=true
		key.pressed=true
		assert(h.handle(key))
		await process_frame
	tag="Blind"
	for l in range(1,8):
		for c in t.nodes: t.nodes[c].visible=t.plots[c]==l
		var at=Vector3(21,.009,15.5)
		t.nodes[t.SITES[l]].position=at
		for j in 2:
			await shot(str(l)+"-"+str(j),at+Vector3.UP*.77,5.26,[-27,15][j],[33,24][j])
	print("VERIFIED")
	quit()

func shot(id,at,span,angle,tilt):
	cam.set_orthogonal(span,.1,150)
	var a=deg_to_rad(angle)
	var b=deg_to_rad(tilt)
	cam.global_position=at+32*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
	cam.look_at(at)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png("user://"+tag+"-"+id+".png")
	print("SHOT ",id," ",pic.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))












