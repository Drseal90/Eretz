extends SceneTree
var game
var folder
var failures:=0
func _init(): call_deferred("start")
func snap(id:String):
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.get_size()!=Vector2i(1920,1080) or img.save_png(folder.path_join(id+".png"))!=OK: failures+=1
	print(id," ",img.get_size())
func start():
	folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 15: await process_frame
	game._view_hint.visible=false
	game.animal_camera()
	await snap("gazelles")
	game.bird_camera(1)
	await snap("eagle")
	game.bird_camera()
	await snap("gulls")
	for i in [2,1,10,12,13,9,4,3,6,8,0,11]:
		game._nature_camera(i)
		await snap("view%02d"%i)
	game.bird_camera(2)
	await snap("storks")
	for i in 60: await process_frame
	await snap("migration")
	game.bird_camera(3)
	await snap("flock")
	for light in [1,2]:
		game.world3d.daylight=light
		for i in [0,1,2,4,10]:
			game._nature_camera(i)
			await snap("light%d-%02d"%[light,i])
	print("ERRORS ",failures)
	quit(failures)
