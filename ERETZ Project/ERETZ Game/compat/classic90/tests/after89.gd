extends SceneTree
func _init(): call_deferred("run")

func run():
	change_scene_to_file("res://main.tscn")
	for i in 52: await process_frame
	var h=current_scene.road_lab
	while not h.ready_map or not h.fleet.hydro.available: await process_frame
	h.slot="res://data/shore89.dat"
	h.restore()
	h.slot="user://demo89.dat"
	var o=h.land.orbit
	o.goal_target=Vector3(68,0,26)
	o.goal_dist=44.
	o.goal_tilt=deg_to_rad(61.)
	o.goal_yaw=deg_to_rad(13.)
	o.snap()
	for i in 6: h.fleet.currents.pressed.emit()
	h.box.show()
	h.hint.text="Нагон · оранжевым показана вода на суше. Нажмите ×1, чтобы продолжить."
	for i in 12: await process_frame
	if "--verify89" in OS.get_cmdline_user_args():
		assert(h.rate==0 and h.fleet.hydro.ocean.result[h.fleet.hydro.ocean.LEN+15]>0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://demo89.jpg",.95)
		print("DEMO 89 VERIFIED ",h.homes.plots.size()," houses. Wet tiles ",h.fleet.hydro.ocean.result[h.fleet.hydro.ocean.LEN+15])
		quit()
