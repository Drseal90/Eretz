extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game.world3d.nature_paused=true
	var failed=0
	for cam in [24,22,2,23]:
		game._nature_camera(cam)
		for i in 7: await process_frame
		var a
		for toggle in 2:
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			var img=root.get_texture().get_image()
			if land.trace_enabled!=(toggle==0): failed+=1
			var id="rt%d_"%cam+("on" if land.trace_enabled else "off")
			if img.save_png(folder.path_join(id+".png"))!=OK: failed+=1
			if toggle==0: a=img.get_data()
			else:
				var b=img.get_data()
				var changed=0
				for j in range(0,b.size(),12):
					if absi(a[j]-b[j])>2: changed+=1
				print(id," pixels changed ",changed)
				if changed<30: failed+=1
			var key=InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_F6
			root.push_input(key,true)
	print("FAILURES ",failed)
	quit(failed)