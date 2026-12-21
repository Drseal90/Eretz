extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 35: await process_frame
	var h=current_scene.road_lab
	var f=h.fleet
	assert(f.hydro.available and f.contours)
	var seen=false
	var min_z=999.
	for i in 110:
		await process_frame
		var a=f.ships[0]
		var b=f.ships[1]
		min_z=minf(min_z,absf(a.pos.z-b.pos.z))
		if not seen and a.pos.x>b.pos.x+2.3:
			seen=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("user://cross85.jpg",.975)
			print("CROSS ",a.pos," ",b.pos," surface ",f.hydro.height(Vector2(46,69.5)))
	assert(seen and min_z>1.8)
	f.toggle85(h)
	assert(not f.contours)
	print("CROSS 85 VERIFIED")
	quit()
