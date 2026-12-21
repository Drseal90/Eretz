extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(22)
	var live=land.live
	for i in 250:
		if live.active or live.failed: break
		await process_frame
	print("RT ",live.active," ",live.folder," items ",live.items.size())
	if not live.active: quit(2);return
	var stamp=Time.get_ticks_msec()
	var count=live.frames
	var first=live.atlas.get_image().get_data()
	for i in 180: await process_frame
	var sec=(Time.get_ticks_msec()-stamp)/1000.
	var last=live.atlas.get_image().get_data()
	var shadow=0
	var mirror=0
	for i in range(0,last.size(),4):
		if last[i]!=first[i]: mirror+=1
		if last[i+3]!=first[i+3]: shadow+=1
	print("seconds ",sec," frames ",live.frames-count," rt_hz ",(live.frames-count)/sec," fps ",180/sec," changed ",shadow," ",mirror)
	print(FileAccess.get_file_as_string(live.folder+".log").right(550))
	var errors=0
	land.nature_paused=true
	for i in 10: await process_frame
	for code in [KEY_J,KEY_V,KEY_F6,KEY_P]:
		var before=live.atlas.get_image().get_data()
		for press in 2:
			var e=InputEventKey.new()
			e.pressed=true
			e.keycode=code
			e.alt_pressed=code==KEY_F6
			e.ctrl_pressed=code==KEY_P
			root.push_input(e,true)
			for i in 12: await process_frame
			if code==KEY_F6:
				if live.active!=(press==1): errors+=1
			elif code==KEY_P:
				if (game.weather.force=="rain")!=(press==0): errors+=1
			elif not press:
				var after=live.atlas.get_image().get_data()
				var occ=0
				var refl=0
				for k in range(0,before.size(),4):
					if before[k]!=after[k]: refl+=1
					if before[k+3]!=after[k+3]: occ+=1
				print("isolate ",OS.get_keycode_string(code)," shadow ",occ," reflection ",refl)
				if not occ or not refl: errors+=1
	print("FAILURES ",errors)
	quit(0 if shadow and mirror and not errors else 1)