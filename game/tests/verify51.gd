extends SceneTree
var h
var t
var cam
var tag="51"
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
	await shot("Row",Vector3(22,.71,16.46),16.85,0,28)
	await shot("Game",Vector3(22,.71,16.46),16.85,-32,33)
	await shot("Early",Vector3(12.5,.61,16.76),5.85,8,25)
	await shot("Middle",Vector3(19.54,1.,16.51),7.59,6,31)
	await shot("Late",Vector3(29.01,.91,15.97),8.56,8,30)
	await shot("Plan",Vector3(22,.51,16.21),16.85,0,64)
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









