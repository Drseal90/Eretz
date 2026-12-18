extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(24)
	var live=land.live
	for j in 750:
		if live.active or live.failed: break
		await process_frame
	print("RT ",live.active," ",live.folder)
	if not live.active: quit(2);return
	var failed=0
	game.pause_nature()
	land.solar.running=false
	var baseline
	for spec in ["control","stable","without_plants","restored","sun"]:
		if spec=="without_plants" or spec=="restored": land.switch_layer(KEY_V)
		if spec=="sun": land.daylight=(land.daylight+1)%3
		var start=live.frames
		for k in 240:
			if live.frames>=start+34: break
			await process_frame
		var img=live.indirect.get_image()
		img.save_png(folder.path_join("gi_"+spec+".png"))
		var px=img.get_data()
		if spec=="control": baseline=px; continue
		var changed=0
		for j in range(0,px.size(),4):
			if absi(px[j]-baseline[j])>7: changed+=1
		print("GI ",spec," changed ",changed)
		if spec in ["stable","restored"] and changed>100: failed+=1
		if spec in ["without_plants","sun"] and changed<150: failed+=1
	print("FAILURES ",failed)
	quit(failed)