extends SceneTree
# Sample normalized screen coordinates from the fixed valley cameras.
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var failed=0
	var colors=[]
	for camera in [14,15,16,17,1]:
		game._nature_camera(camera)
		for i in 9: await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.resize(510,287,Image.INTERPOLATE_LANCZOS)
		colors.append(img)
	var river=colors[0].get_pixel(270,188)
	var sea=colors[1].get_pixel(416,251)
	var lake=colors[2].get_pixel(236,108)
	var oasis=colors[4].get_pixel(285,145)
	print("River ",river," Sea ",sea," Lake ",lake," Oasis ",oasis)
	# Rob Roy palette: grey-green river, warmer shallows and a muted green oasis.
	if river.g-river.b<.025 or river.g-river.r<.09 or sea.b<sea.r+.1: failed+=1
	if lake.g<lake.b or oasis.g<=oasis.b or oasis.g-oasis.r<.10 or oasis.b>.56: failed+=1
	if sea.b-river.b<.09 or oasis.g-lake.g<.025: failed+=1
	var stones=game.world3d.find_child("RiverPebbles",true,false)
	if not stones or stones.multimesh.instance_count<100: failed+=1
	else: print("Pebbles ",stones.multimesh.instance_count)
	if "--clip" in OS.get_cmdline_user_args():
		for camera in [15,17,16,1,18,19]:
			game._nature_camera(camera)
			for i in 8: await process_frame
			for j in 72:
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_jpg(folder.path_join("view%d_%02d.jpg"%[camera,j]),.9)!=OK:
					quit(1)
					return
	print("FAILURES ",failed)
	quit(failed)
