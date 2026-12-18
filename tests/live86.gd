extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 32: await process_frame
	var h=current_scene.road_lab
	var st=h.fleet.storm86
	var seen=false
	var max_spray=0
	assert(h.game.weather.sea_event and st.enabled)
	for i in 299:
		await process_frame
		max_spray=maxi(max_spray,st.spray.size())
		if st.spray.size()>330 and st.rock_hits>0 and not seen:
			seen=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("user://game86.jpg",.97)
	print("STORM ",st.hits," rocks ",st.rock_hits," drops ",max_spray," status ",h.fleet.ships[0].phase)
	assert(seen and st.hits>0 and st.rock_hits>0)
	print("LIVE 86 VERIFIED")
	quit()
