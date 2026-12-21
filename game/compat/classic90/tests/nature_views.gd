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
	print("MSAA ",root.msaa_3d)
	if root.msaa_3d!=Viewport.MSAA_8X: failures+=1
	var w=game.world
	var data=JSON.stringify(w.to_dict())
	print("LAB ",w.width," ",w.height," ",game.world3d.nature_mode)
	await key(KEY_H)
	await key(KEY_I)
	await snap("leaves")
	await key(KEY_U)
	await snap("understory")
	await key(KEY_N)
	await snap("palms")
	await key(KEY_K)
	await snap("grove")
	await key(KEY_B)
	await snap("detail")
	print("BLOCKS ",game.world3d.cliff_pieces," POCKETS ",game.world3d.ledge_plants.size())
	if game.world3d.cliff_pieces<10: failures+=1
	var count:=0
	var terrain=preload("res://sim/terrain.gd")
	var relief=game.world3d.relief
	for y in w.height:
		for x in w.width:
			var p=Vector2(x+.5,y+.5)
			var delta=relief.height_at(p)-relief.bedrock_at(p)
			if w.terrain_at(Vector2i(x,y)) in [terrain.SEA,terrain.WATER,terrain.WADI]:
				if delta!=0.: failures+=1
			elif delta>.02: count+=1
	if count==0: failures+=1
	print("APRON ",count)
	await key(KEY_1)
	await key(KEY_L)
	await key(KEY_L)
	await snap("sunset")
	await key(KEY_L)
	for i in [7,8,9,1,2,6,3,4,5]:
		await key(KEY_1+i-1)
		await snap("nature"+str(i))
	var land=game.world3d
	if land.wildlife: await key(KEY_J)
	await key(KEY_1)
	await key(KEY_V)
	await snap("only-rock")
	if land._plants.visible or not land._stones.visible: failures+=1
	await key(KEY_M)
	await snap("bare")
	if not land.relief._apron.is_empty(): failures+=1
	if land.cliff_pieces!=0 or not land.ledge_plants.is_empty(): failures+=1
	if land._stones.visible or land.relief.coast_style!=2: failures+=1
	await key(KEY_V)
	await snap("only-green")
	if not land._plants.visible or land._stones.visible: failures+=1
	await key(KEY_M)
	await key(KEY_J)
	if not land._fauna.visible or land.relief.coast_style!=1: failures+=1
	await key(KEY_J)
	await snap("combined")
	print("LAB DATA ",game.world3d._blooms.size()," blooms, ",game.world3d._stone_spots.size()," stones, ",game.world3d._grass.get_child_count()," grass groups")
	if game.world3d._blooms.is_empty() or game.world3d._grass.get_child_count()==0: failures+=1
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
	await key(KEY_1)
	for mode in ["rain","storm","dust","heat","","calm"]:
		await key(KEY_P)
		if game.weather.force!=mode: failures+=1
		# Reach the selected conditions without waiting for a real-time weather front.
		game.weather._rain=game.weather.rain_target()
		game.weather._dust=game.weather.dust_target()
		game.world3d.heat=1. if mode=="heat" else 0.
		if mode in ["rain","storm","dust","heat"]: await snap(mode)
	await key(KEY_F10)
	for k in 80: await process_frame
	print("RESTORED ",game.world3d.nature_mode," ISO ",game.world3d.orbit.is_classic()," WORLD ",data==JSON.stringify(w.to_dict()))
	if not game.world3d.nature_mode or not game.world3d.orbit.is_classic() or data!=JSON.stringify(w.to_dict()) or game.weather.force!="calm": failures+=1
	print("FAILURES ",failures)
	quit(failures)

