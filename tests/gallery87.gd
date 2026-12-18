extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 52: await process_frame
	var h=current_scene.road_lab
	var l=h.land
	var sky=h.game.weather
	var o=l.orbit
	sky.force="storm"
	h.game.wind.fixed_power=.99
	h.game.wind.fixed_angle=PI
	for j in 150:
		sky._process(.1)
		l._sync_sea(.1,sky.rain())
	o.goal_target=Vector3(91,0,21)
	o.goal_dist=17.
	o.goal_yaw=deg_to_rad(73.)
	o.goal_tilt=deg_to_rad(31.)
	o.snap()
	for i in 70: await process_frame
	await shot("controls87")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	for i in 200:
		await process_frame
		if i in [18,55,98,151]: await shot("cape87_"+str(i))
	o.goal_target=Vector3(78,0,36)
	o.goal_dist=45.
	o.goal_yaw=deg_to_rad(13.)
	o.goal_tilt=deg_to_rad(61.)
	o.snap()
	for mode in ["surface87","deep87","heat87","salinity87","mud87","flood87","normal87"]:
		h.fleet.currents.pressed.emit()
		for i in 18: await process_frame
		await shot(mode)
	assert(h.fleet.hydro.ocean.mode==0)
	print("GALLERY VERIFIED")
	quit()
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+name+".jpg",.97)
