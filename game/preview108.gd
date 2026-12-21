extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	f.trade.refresh(h)
	h.first90=0.
	var e=InputEventKey.new()
	e.keycode=KEY_3
	e.pressed=true
	e.shift_pressed=true
	for i in 3: h.handle(e)
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Water108.png"))
	print("TEST ",f.label.text)
	h.rain89.net.show=false
	h.overlay.queue_redraw()
	h.set_process(false)
	h.hide()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Well108.png"))
	quit()