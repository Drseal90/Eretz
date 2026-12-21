extends SceneTree
var errors:=0
var game
func _init(): call_deferred("run")
func key(code,shift=false):
	var event=InputEventKey.new()
	event.keycode=code
	event.shift_pressed=shift
	event.pressed=true
	root.push_input(event,true)
	await process_frame
	await process_frame
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 12: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	var clock=land.solar
	var before=JSON.stringify(game.world.to_dict())
	await key(KEY_L,true)
	if not clock.running: errors+=1
	var start=clock.progress
	for i in 4: await process_frame
	if clock.progress<=start: errors+=1
	await key(KEY_SPACE)
	var stopped=clock.progress
	for i in 5: await process_frame
	if stopped!=clock.progress: errors+=1
	for view in [0,2,1,4]:
		game._nature_camera(view)
		for t in [0.,.13,.34,.51,.77,.89]:
			clock.progress=t
			for j in 4: await process_frame
			await RenderingServer.frame_post_draw
			var name="sun%d-%02d"%[view,roundi(t*100)]
			var img=root.get_texture().get_image()
			if img.save_png(folder.path_join(name+".png"))!=OK: errors+=1
			print(name," ",img.get_size())
	clock.progress=.99999
	await key(KEY_SPACE)
	if clock.progress>.05: errors+=1
	await key(KEY_L)
	if clock.running or land.daylight!=1: errors+=1
	if JSON.stringify(game.world.to_dict())!=before: errors+=1
	print("SOLAR ERRORS ",errors)
	quit(errors)
