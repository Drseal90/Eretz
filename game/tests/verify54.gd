extends SceneTree
var h
var t
var cam
var tag="53"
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
	t.life.choose_home(t.SITES[4])
	t.life.close_up()
	h.land.orbit.snap()
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://54-Focus.png")
	h.land.orbit.goal_dist=34.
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
	for version in ["54","53"]:
		tag=version
		await shot("Close",Vector3(19.52,1.162,16.883),1.62,14,16)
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
	tag="54"
	h.elapsed=12.
	t.life.tick()
	await shot("Lamps",Vector3(19.54,1.,16.51),7.59,6,31)
	h.elapsed=5.
	t.life.tick()
	await shot("Early",Vector3(12.5,.61,16.76),5.85,8,25)
	for l in [1,2,3,4,5,6,7]:
		var at=t.nodes[t.SITES[l]].position+Vector3.UP*.81
		await shot("Home"+str(l),at,3.4 if l<3 else (4.5 if l<6 else 6.4),19,28)
	print("VIEW OK MSAA ",root.msaa_3d)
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


















