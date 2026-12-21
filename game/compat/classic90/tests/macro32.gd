extends SceneTree
var folder
var game
var land
var live
var errors=0
func _init(): call_deferred("run")
func save(name):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_png(folder.path_join(name+".png"))!=OK: errors+=1
	return img
func wait_live(number):
	var goal=live.frames+number
	for i in 500:
		if live.frames>=goal: return
		if live.failed: break
		await process_frame
	errors+=1
func pair(cam,name):
	game._nature_camera(cam)
	await wait_live(12)
	game.pause_nature()
	await wait_live(11)
	var photo=await save(name)
	live.inspect_paths=true
	await wait_live(3)
	var raw=await save(name+"_raw")
	live.inspect_paths=false
	game.pause_nature()
	if photo.get_data()==raw.get_data(): errors+=1
	print("Pair ",name," ",live.label()," ",live.frames)
func run():
	folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	land=game.world3d
	live=land.live
	live.requested_mode=2
	await wait_live(7)
	if live.failed or live.output_mode!=2: quit(2);return
	for index in 5:
		var e=InputEventKey.new()
		e.keycode=KEY_U
		e.pressed=true
		e.shift_pressed=true
		root.push_input(e,true)
		await wait_live(10)
		if game.closeup_view!=(index+1)%5: errors+=1
		print("Macro ",index," ",land.orbit.target," ",land.orbit.dist)
		if index>=2: continue
		for j in 96:
			await process_frame
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			if shot.save_jpg(folder.path_join("clip%d_%03d.jpg"%[30+index,j]),.92)!=OK: errors+=1
			if j in [0,30,60]: shot.save_png(folder.path_join("macro%d_%d.png"%[index,j]))
	print("FAILURES ",errors)
	quit(errors)