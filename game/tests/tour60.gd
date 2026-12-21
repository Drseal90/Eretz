extends SceneTree
var h
var t
var cam
var tag="53"
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 26: await process_frame
	h=current_scene.road_lab
	h.rate=0
	print("RUN START ",h.port.snapshot())
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	tag="60"
	for j in range(59):
		var e=InputEventKey.new()
		e.pressed=true
		e.keycode=KEY_PAGEDOWN
		e.shift_pressed=j==6
		assert(h.handle(e))
		assert(h.tour_caption.visible==(j!=6))
		if j in [0,6,30,40,50,58]:
			h.land.orbit.snap()
			for k in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://60-tour%d.png"%j)
	assert(h.tour_at==58)
	h.visit_plan(-1)
	assert(h.tour_at==57)
	print("TOUR INPUT OK")
	quit()
