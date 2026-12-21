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
	for i in 1600:
		if live.frames>=goal: return
		if live.failed: break
		await process_frame
	errors+=1
func pair(cam,name):
	game._nature_camera(cam)
	await wait_live(12)
	game.pause_nature()
	await wait_live(17)
	var photo=await save(name)
	var direct=live.display.texture.get_image()
	if direct.get_width()!=1920 or direct.get_height()!=1080 or live.display.material!=null or land.camera.cull_mask!=0: errors+=1
	if photo.get_data()!=direct.get_data():
		print("Output mismatch ",name)
		errors+=1
	direct.save_png(folder.path_join(name+"_direct.png"))
	game.pause_nature()
	print("Frame ",name," ",live.label()," ",live.frames)
func run():
	folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	land=game.world3d
	live=land.live
	live.requested_mode=3
	await wait_live(7)
	if live.failed or live.output_mode!=3: quit(2);return
	print("RT ",live.folder," meadow ",live.meadow_count," palms ",live.detailed_palms)
	var counts={}
	for e in live.items: counts[e[1]]=counts.get(e[1],0)+1
	for j in range(10,16):
		if not counts.has(j): errors+=1
	if not live.meadow_count or not live.detailed_palms: errors+=1
	var log_text=FileAccess.get_file_as_string(live.folder+".log")
	if not log_text.contains("geometry 1 count 300") or live.meadow_count!=6348: errors+=1
	var views=[[24,"lake"],[22,"river"],[20,"shoal"],[12,"grass"],[23,"palms"],[14,"valley"],[2,"ridge"]]
	for sample in views: await pair(sample[0],sample[1])
	game.weather.force="rain"
	for i in 104: await process_frame
	for sample in views: await pair(sample[0],sample[1]+"_rain")
	print("Rain ",game.weather.rain()," wet ",land.saturation," rock ",land.rock_wet)
	if min(land.rock_wet,land.saturation)<.3: errors+=1
	game.weather.force="calm"
	for i in 128: await process_frame
	print("Drying ",land.saturation," rock ",land.rock_wet)
	if land.rock_wet>=land.saturation: errors+=1
	print("FAILURES ",errors)
	quit(errors)