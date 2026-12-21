extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://title.tscn")
	for f in 8: await process_frame
	var play=root.gui_get_focus_owner()
	assert(play.name=="Play")
	play.pressed.emit()
	await RenderingServer.frame_post_draw
	for f in 23: await process_frame
	var lab=current_scene.road_lab
	assert(lab.ready_map)
	lab.demo()
	assert(lab.m.lines.size()==1)
	var line=lab.m.lines[0]
	print("Plants ",lab.land._plants.get_child_count())
	for k in 20:
		lab.m.move(line,15.)
		lab.m.next_day(0.)
	lab.m.move(line,3.)
	lab.rate=0
	lab.draw_map()
	for f in 10: await process_frame
	print("PASS_DEMO ",lab.m.delivered," trees ",lab.trees.size()," roads ",lab.w.road_count())
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://roads37.png")
	lab.choose(2)
	lab.select(lab.w.cell_of(line.path[0]))
	assert(not lab.m.jobs.is_empty())
	lab.slot="user://road_test.dat"
	lab.save()
	lab.restore()
	assert(not lab.m.jobs.is_empty())
	while lab.m.jobs: lab.m.work()
	lab.draw_map()
	assert(lab.m.level(line.path[0])>=4)
	lab.choose(4)
	lab.select(lab.w.cell_of(line.path[0]))
	assert(lab.m.lines.is_empty())
	print("PASS_ROAD_LAB")
	quit()

