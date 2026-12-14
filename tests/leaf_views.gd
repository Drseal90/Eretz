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
	for p in [[33,15,6,-39,23],[32,16,6,-20,26],[34,16,5,-76,26],[33,16,6,21,26],[16,11,6,35,29],[11,14,6,37,23],[10,13,5,-22,23],[9,10,6,66,21],[13,13,6,72,27]]:
		game.world3d.focus(Vector2i(p[0],p[1]),true)
		var orbit=game.world3d.orbit
		orbit.goal_dist=p[2]
		orbit.goal_yaw=deg_to_rad(p[3])
		orbit.goal_tilt=deg_to_rad(p[4])
		orbit.snap()
		for j in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("leaf"+str(i)+".png"))
		i+=1
	quit()

