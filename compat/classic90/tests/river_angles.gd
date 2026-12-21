extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 13: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	var life=land.riparian.life
	var failed=0
	var views=[[65,12,8,-18,24],[69,6,12,67,19],[12,9,10,118,21],[12,9,10,-72,23],[69,6,12,25,21],[65,12,7,-47,23],[68,19,10,8,22],[65,12,9,-92,19]]
	for i in views.size():
		var p=views[i]
		game._nature_camera(19)
		land.focus(Vector2i(p[0],p[1]),true)
		land.orbit.goal_dist=p[2]
		land.orbit.goal_yaw=deg_to_rad(p[3])
		land.orbit.goal_tilt=deg_to_rad(p[4])
		land.orbit.snap()
		for k in 5: await process_frame
		for sec in ([1.5,5.,8.5,9.45,10.,11.6,15.] if i==0 else [9.45]):
			life.t=sec-.05
			await process_frame
			await RenderingServer.frame_post_draw
			var file=folder.path_join("v%d_%d.png"%[i,int(sec*10)])
			if root.get_texture().get_image().save_png(file)!=OK: failed+=1
			print(file)
	print("FAILURES ",failed)
	quit(failed)