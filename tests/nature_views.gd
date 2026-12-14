extends SceneTree
var game
var folder="user://"
var failures=0
func _init(): call_deferred("start")
func key(code):
	var k=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	root.push_input(k,true)
	for j in 5: await process_frame
func snap(id):
	for k in 12: await process_frame
	await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_png(folder.path_join(id+".png"))
	if err!=OK: failures+=1
	print("SAVE ",id," ",err)
func start():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--output="): folder=a.trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 14: await process_frame
	var w=game.world
	var data=JSON.stringify(w.to_dict())
	print("LAB ",w.width," ",w.height," ",game.world3d.nature_mode)
	await key(KEY_H)
	await key(KEY_1)
	await key(KEY_L)
	await key(KEY_L)
	await snap("sunset")
	await key(KEY_L)
	for i in [7,8,9,1,2,6,3,4,5]:
		await key(KEY_1+i-1)
		await snap("nature"+str(i))
	await key(KEY_TAB)
	print("ORIGINAL ",not game.world3d.nature_mode)
	for i in [1,2,3,4,5]:
		await key(KEY_1+i-1)
		await snap("original"+str(i))
	if game.world3d.nature_mode: failures+=1
	await key(KEY_6)
	await snap("original6")
	await key(KEY_TAB)
	await key(KEY_2)
	await key(KEY_L)
	await snap("noon")
	await key(KEY_L)
	await snap("evening")
	await key(KEY_1)
	
	
	await key(KEY_4)
	await snap("dusk")
	await key(KEY_L)
	if game.world3d.daylight!=0: failures+=1
	await key(KEY_P)
	await key(KEY_F10)
	for k in 80: await process_frame
	print("RESTORED ",game.world3d.nature_mode," ISO ",game.world3d.orbit.is_classic()," WORLD ",data==JSON.stringify(w.to_dict()))
	if not game.world3d.nature_mode or not game.world3d.orbit.is_classic() or data!=JSON.stringify(w.to_dict()) or game.weather.force!="calm": failures+=1
	print("FAILURES ",failures)
	quit(failures)
