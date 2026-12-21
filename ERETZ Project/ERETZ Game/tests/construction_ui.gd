extends SceneTree
var lab
func _init(): call_deferred("run")

func point(c):
	return lab.land.camera.unproject_position(lab.ground(lab.w.index_of(c)))

func mouse(c,kind):
	var e
	if kind==0:
		e=InputEventMouseMotion.new()
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=kind==1
	e.position=point(c)
	root.push_input(e,true)

func run():
	change_scene_to_file("res://title.tscn")
	for f in 8: await process_frame
	root.gui_get_focus_owner().pressed.emit()
	await RenderingServer.frame_post_draw
	for f in 22: await process_frame
	lab=current_scene.road_lab
	assert(lab.ready_map and lab.mode==5)
	lab.land.focus(Vector2i(14,15),true)
	lab.land.orbit.goal_tilt=deg_to_rad(46.)
	lab.land.orbit.goal_dist=20.
	lab.land.orbit.snap()
	for f in 5: await process_frame
	var a=Vector2i(9,17)
	var b=Vector2i(19,17)
	var c=Vector2i(16,12)
	var d=Vector2i(16,20)

	lab.material(5)
	mouse(a,0)
	await process_frame
	mouse(a,1)
	mouse(b,0)
	for f in 3: await process_frame
	assert(lab.estimate.cost==44)
	mouse(b,-1)
	for f in 5: await process_frame
	print("STOCK ",lab.m.stock," ",lab.hint.text)
	assert(lab.m.stock==196)
	lab.material(3)
	mouse(c,0)
	await process_frame
	mouse(c,1)
	mouse(c,-1)
	mouse(d,0)
	for f in 6: await process_frame
	lab.set_process(false)
	lab.preview(d,true)
	assert(lab.estimate.cost==8 and lab.estimate.error=="")
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://construction38.png")
	lab.set_process(true)
	mouse(d,1)
	mouse(d,-1)
	assert(lab.m.stock==188)
	lab.slot="user://construction_test.dat"
	lab.save()
	lab.undo_build()
	assert(lab.m.stock==196)
	lab.restore()
	assert(lab.m.stock==188 and lab.w.road_count()==19)
	for f in 5: await process_frame
	print("PASS_BUILD_UI")
	quit()

