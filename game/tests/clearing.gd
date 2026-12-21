extends SceneTree
func _init(): call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless":
		print("SKIP: MultiMesh transform checks require a rendering device")
		quit()
		return
	change_scene_to_file("res://main.tscn")
	for f in 30: await process_frame
	var lab=current_scene.road_lab
	assert(lab.ready_map)
	var tool=lab.clearing
	lab.rate=0
	lab.slot="user://clearing_test.dat"
	tool.btn.pressed.emit()
	assert(lab.mode==6 and lab.land.show_grid)
	var tree=lab.w.index_of(Vector2i(8,10))
	var stone=-1
	for i in tool.cells:
		if tool.cells[i].count.y>0 and tool.eligible(i) and i not in tool.trunks:
			stone=i
			break
	print("Trees ",tool.trunks.size()," cells ",tool.cells.size()," stone ",stone," tree ",tree)
	assert(stone>=0 and tree in lab.trees and not lab.m.net.has_point(tree))
	var w=lab.w
	assert(w.goods_total("wood")==0 and w.goods_total("stone")==0)
	for kind in [Vector3i(1,0,0),Vector3i(0,0,1),Vector3i(0,1,0),Vector3i(0,9,0)]:
		var found=false
		for i in tool.cells:
			if tool.cells[i].count!=kind or not tool.eligible(i): continue
			found=true
			tool.select(i)
			tool.commit()
			print("Harvest ",kind," ",w.harvested)
			assert(w.goods_total("wood")==4*kind.x+2*kind.z and w.goods_total("stone")==kind.y)
			for item in tool.cells[i].items: assert(item[0].get_instance_transform(item[1]).origin.y < -30)
			tool.select(i)
			tool.commit()
			lab.undo_build()
			assert(w.goods_total("wood")==0 and w.goods_total("stone")==0)
			break
		assert(found)
	var camera=lab.land.camera
	var tested={}
	for node in lab.land._stones.get_children():
		var shape=node.get_meta("stones",-1)
		if shape not in [tool.Stones.SLAB,tool.Stones.BLOCK,tool.Stones.BOULDER]: continue
		var mm=node.multimesh
		for k in mm.instance_count:
			var pose=mm.get_instance_transform(k)
			var cell=w.index_of(Vector2i(floori(pose.origin.x),floori(pose.origin.z)))
			if shape==tool.Stones.BOULDER and pose.basis.x.length()>.60:
				if tool.eligible(cell):
					tool.select(cell)
					tool.commit()
					assert(mm.get_instance_transform(k).is_equal_approx(pose))
					lab.undo_build()
				continue
			assert(cell in tool.rock_centers)
			if not tool.eligible(cell): continue
			tool.select(cell)
			var expected=tool.counts.y
			tool.commit()
			assert(mm.get_instance_transform(k).origin.y < -30)
			assert(expected>0 and w.goods_total("stone")==expected)
			lab.undo_build()
			assert(w.goods_total("stone")==0 and mm.get_instance_transform(k).is_equal_approx(pose))
			var key=tool.Stones.SHAPES[shape].name
			tested[key]=tested.get(key,0)+1
	print("Removed and restored ",tested)
	assert(tested.has("slab") and tested.has("block"))
	var pos=camera.unproject_position(tool.trunks[tree][0]+Vector3.UP*.3)
	assert(tool.pick(pos)==tree)
	if DisplayServer.get_name()!="headless":
		root.warp_mouse(pos)
		for f in 12: await process_frame
		print("Cursor ",tool.cursor," hover ",tool.end," control ",root.gui_get_hovered_control())
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../Clearing-43.png")
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=pos
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		assert(lab.handle(event))
	assert(tree in tool.cleared and lab.m.net.has_point(tree))
	for item in tool.cells[tree].items: assert(item[0].get_instance_transform(item[1]).origin.y < -30)
	var q=lab.builder.quote(lab.m,tree,tree,3)
	assert(lab.builder.apply(lab.m,q))
	lab.undo_build()
	assert(tree in tool.cleared)
	lab.undo_build()
	assert(tree in lab.trees and not lab.m.net.has_point(tree))
	for item in tool.cells[tree].items: assert(item[0].get_instance_transform(item[1]).is_equal_approx(item[2]))
	print("Bank trees ",tool.bank_trees.size())
	for i in tool.bank_trees:
		tool.select(i)
		tool.commit()
		assert(not tool.bank_trees[i][0].visible)
		lab.undo_build()
		assert(tool.bank_trees[i][0].visible)
	tool.anchor=stone
	tool.select(tree)
	assert(stone in tool.selection and tree in tool.selection)
	var total=tool.counts
	tool.commit()
	assert(w.goods_total("wood")==4*total.x+2*total.z and w.goods_total("stone")==total.y)
	print("Area ",total," ",w.harvested)
	lab.save()
	lab.undo_build()
	assert(tool.cleared.is_empty() and w.harvested.wood==0 and w.harvested.stone==0)
	lab.restore()
	lab.restore()
	assert(w.goods_total("wood")==4*total.x+2*total.z and w.goods_total("stone")==total.y)
	assert(stone in tool.cleared and tree in tool.cleared and lab.m.net.has_point(tree))
	for item in tool.cells[stone].items: assert(item[0].get_instance_transform(item[1]).origin.y < -30)
	assert(not lab.land.show_grid)
	tool.toggle_grid()
	assert(lab.land.show_grid)
	tool.toggle_grid()
	tool.btn.pressed.emit()
	tool.anchor=stone
	tool.select(tree)
	var cancel=InputEventMouseButton.new()
	cancel.pressed=true
	cancel.button_index=MOUSE_BUTTON_RIGHT
	assert(tool.handle(cancel) and tool.anchor==-1 and lab.mode==6)
	assert(tool.handle(cancel) and lab.mode==0 and not lab.land.show_grid)
	lab.demo()
	assert(lab.m.lines.size()==1)
	print("PASS_CLEARING")
	quit()
