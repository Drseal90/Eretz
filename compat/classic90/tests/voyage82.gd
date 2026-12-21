extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 33: await process_frame
	var h=current_scene.road_lab
	var s=h.fleet.ships[0]
	print("FOLLOW ",h.fleet.following," TARGET ",h.land.orbit.goal_target," POS ",s.pos)
	assert(h.fleet.following==0 and h.game.weather.sea_event)
	var seen={}
	for frame in 2700:
		await process_frame
		if not seen.has(s.phase) and (s.phase!="split" or s.timer>1.5):
			seen[s.phase]=true
			print("VOYAGE ",s.phase," ",h.game.weather.sea_age," follow ",h.fleet.following," sheltered ",h.shelter.sheltered)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("user://demo-"+s.phase+".jpg",.97)
		if s.phase=="wreck" and s.timer>5.5: break
	assert(h.fleet.following==0 and s.phase=="wreck")
	var old=h.w.treasury
	var event=InputEventMouseButton.new()
	event.position=h.land.camera.unproject_position(s.pos)
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	root.push_input(event,true)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://demo-reward.jpg",.97)
	print("BALANCE ",old," -> ",h.w.treasury," ",h.w.harvested)
	assert(h.w.treasury==old+75 and s.phase=="taken")
	print("VOYAGE VERIFIED")
	quit()
