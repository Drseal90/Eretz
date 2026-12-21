extends SceneTree
func _init(): call_deferred("run")
func mouse(pos,down,key=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.position=pos
	e.button_index=key
	e.pressed=down
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)
func move_to(pos):
	root.warp_mouse(pos)
	var e=InputEventMouseMotion.new()
	e.position=pos
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
func run():
	change_scene_to_file("res://main.tscn")
	for f in 30: await process_frame
	var lab=current_scene.road_lab
	lab.rate=0
	var tool=lab.clearing
	var w=lab.w
	var cam=lab.land.camera
	var road=-1
	for y in range(12,16):
		for x in range(9,16):
			var i=w.index_of(Vector2i(x,y))
			if lab.builder.apply(lab.m,lab.builder.quote(lab.m,i,i+2,3)):
				road=i
				break
		if road>=0: break
	assert(road>=0)
	lab.draw_map()
	lab.choose(6)
	var a=cam.unproject_position(lab.ground(road))
	var b=cam.unproject_position(lab.ground(w.index_of(Vector2i(16,6))))
	print("Drag ",a," ",b," road ",w.cell_of(road))
	root.warp_mouse(a)
	for f in 3: await process_frame
	mouse(a,true)
	await process_frame
	move_to(b)
	for f in 5: await process_frame
	print("Frame ",tool.area," objects ",tool.structures.size()," nature ",tool.nature.size()," anchor ",tool.anchor," end ",tool.end)
	assert(tool.structures.size()>0 and tool.nature.size()>0 and w.road_count()==3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../Selection-43.png")
	mouse(b,true,MOUSE_BUTTON_RIGHT)
	mouse(b,false,MOUSE_BUTTON_RIGHT)
	mouse(b,false)
	for f in 3: await process_frame
	assert(w.road_count()==3 and tool.cleared.is_empty() and tool.anchor==-1)
	mouse(b,true)
	await process_frame
	move_to(a)
	for f in 4: await process_frame
	var gain=tool.reward(tool.counts)
	var n=tool.nature.size()
	assert(n>0 and road in tool.structures)
	mouse(a,false)
	for f in 3: await process_frame
	assert(w.road_count()<3 and tool.cleared.size()==n and w.harvested.wood==gain.x and w.harvested.stone==gain.y)
	lab.undo_build()
	assert(w.road_count()==3 and tool.cleared.is_empty() and w.harvested.wood==0 and w.harvested.stone==0)
	print("PASS_DRAG_CANCEL_MIXED_UNDO")
	quit()
