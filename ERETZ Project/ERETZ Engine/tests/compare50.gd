extends SceneTree
const SITES=[null,Vector2i(16,17),Vector2i(19,17),Vector2i(22,16),Vector2i(27,11),Vector2i(26,16),Vector2i(22,10),Vector2i(16,9)]
var h
var t
var cam
var tag="45" if "--legacy" in OS.get_cmdline_user_args() else "47"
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
	t.exhibit()
	t.contact()
	print("HOUSES ",t.plots.size()," ROADS ",h.m.cells.size())
	h.draw_map()
	h.land.focus(Vector2i(22,14),true)
	h.land.orbit.snap()
	for frame in 5: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	print("LIGHT ",h.land._sun.global_transform," energy ",h.land._sun.light_energy," seed ",h.w.seed_value)
	for version in ["50","49"]:
		tag=version
		await shot("Pair",Vector3(20.45,.364,17.83),5.86,9,30)
		await shot("Street",Vector3(20.45,.364,17.83),5.78,-8,18)
		for i in [1,2,3]:
			var at=Vector3(t.nodes[SITES[i]].position.x,.37,t.nodes[SITES[i]].position.z)
			await shot("H0"+str(i),at+Vector3.UP*.12,3.09,21,30)
			await shot("Facade"+str(i),at+Vector3.UP*.12,2.68,-9,15)
			await shot("Roof"+str(i),at,3.51,-24,58)
			t.nodes[SITES[i]].cutaway(true)
			await shot("Open"+str(i),at,3.41,0,68)
			t.nodes[SITES[i]].cutaway(false)
		if version=="50":
			var key=InputEventKey.new()
			key.keycode=KEY_F8
			key.ctrl_pressed=true
			key.pressed=true
			assert(h.handle(key))
			await process_frame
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







