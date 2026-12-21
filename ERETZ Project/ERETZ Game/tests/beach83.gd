extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 34: await process_frame
	var h=current_scene.road_lab
	var f=h.fleet
	var s=f.ships[f.chosen]
	var last=""
	for j in 395:
		await process_frame
		if last!=s.phase or j%48==0:
			print(j," ",s.phase," ",s.pos," ",s.hp," wind ",f.pilot.wave(h.land.sea)," amp ",h.land.sea.amp)
			last=s.phase
		if j==223 or j==376:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("user://beach83-"+str(j)+".jpg",.97)
	print("END ",s.phase," request ",s.requested)
	quit()
