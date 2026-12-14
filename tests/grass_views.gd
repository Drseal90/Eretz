extends SceneTree
func _init(): call_deferred("start")
func start():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 14: await process_frame
	var k=InputEventKey.new()
	k.keycode=KEY_H
	k.pressed=true
	root.push_input(k,true)
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var i=0
	for p in [[16,10,8,68,39],[14,13,7,18,33],[13,14,7,-24,39],[16,9,8,-75,30],[9,12,8,140,32],[14,13,8,-120,27]]:
		game.world3d.focus(Vector2i(p[0],p[1]),true)
		var orbit=game.world3d.orbit
		orbit.goal_dist=p[2]
		orbit.goal_yaw=deg_to_rad(p[3])
		orbit.goal_tilt=deg_to_rad(p[4])
		orbit.snap()
		for j in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("grass"+str(i)+".png"))
		i+=1
	quit()

