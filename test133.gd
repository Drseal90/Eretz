extends SceneTree
var a
var game
func snap(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../work/"+name+".png"))
func wheel(button,p=Vector2(800,450),double=false):
	var e=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=button
	e.pressed=true
	e.double_click=double
	Input.parse_input_event(e)
	await process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.physical_keycode=key
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
func _init():
	call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for j in 22: await process_frame
	game=current_scene
	a=game.atlas
	var o=game.world3d.orbit
	var focus=o.goal_target
	for j in 15: await wheel(5,Vector2(425,590))
	for j in 32: await process_frame
	assert(focus.is_equal_approx(o.goal_target))
	await snap("zoomFinal")
	assert(not a.page.visible and not paused and is_equal_approx(o.goal_dist,200.))
	var start=o.goal_target
	for j in 8: await wheel(5,Vector2(712,418))
	assert(not a.page.visible and not paused and start.is_equal_approx(o.goal_target))
	print("ZOOM LIMIT PASS ",o.goal_dist)
	await wheel(4)
	assert(o.goal_dist<200.)
	a.variant_id=5
	await press(KEY_M)
	while a.direction: await process_frame
	assert(a.page.visible and paused and a.paper_fx.material.get_shader_parameter("style")==5)
	await press(KEY_M)
	while a.direction: await process_frame
	assert(not paused and not a.page.visible)
	print("KEY PASS")
	await wheel(1,a.handle_rect().get_center())
	await wheel(4)
	assert(a.direction==1 and a.paper_fx.material.get_shader_parameter("style")==0)
	while a.direction: await process_frame
	assert(a.page.visible and paused and a.variant_id==5)
	await press(KEY_ESCAPE)
	while a.direction: await process_frame
	assert(not paused and not a.page.visible)
	print("SCROLL PASS 133")
	quit()