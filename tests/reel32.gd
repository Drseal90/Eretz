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
	print("PT ",live.output_mode)
	for cam in [20,23,12]:
		game._nature_camera(cam)
		await wait_live(9)
		for i in 96:
			await process_frame
			await RenderingServer.frame_post_draw
			var shot=root.get_texture().get_image()
			if shot.save_jpg(folder.path_join("clip%d_%03d.jpg"%[cam,i]),.93)!=OK: errors+=1
		print("clip ",cam," ",live.frames)
	var count=0
	for e in live.items:
		if e[1]!=12:continue
		var n=e[0]
		var d=n.multimesh.get_instance_custom_data(e[2])
		if fposmod(d.r*7.13+d.a*3.71,1.)>n.material_override.get_shader_parameter("share"): continue
		var pos=n.multimesh.get_instance_transform(e[2]).origin
		land.orbit.goal_target=pos+Vector3.UP*.35
		land.orbit.goal_dist=2.2
		land.orbit.goal_yaw=-.31
		land.orbit.goal_tilt=.67
		land.orbit.snap()
		await wait_live(9)
		await save("butterfly"+str(count))
		print("butterfly ",count," ",pos)
		count+=1
		if count>=6: break
	print("FAILURES ",errors)
	quit(errors)