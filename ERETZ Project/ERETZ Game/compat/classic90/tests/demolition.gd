extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 30: await process_frame
	var lab=current_scene.road_lab
	assert(lab.ready_map)
	lab.rate=0
	lab.slot="user://demolition_test.dat"
	var tool=lab.clearing
	var w=lab.w
	var m=lab.m
	var first=-1
	for i in w.terrain.size():
		if w.cell_of(i).x<3 or w.cell_of(i).x>18 or w.cell_of(i).y<6: continue
		if lab.builder.apply(m,lab.builder.quote(m,i,i+2,4)):
			first=i
			break
	assert(first>=0)
	lab.choose(6)
	var stock=m.stock
	tool.anchor=first
	tool.select(first+2)
	assert(tool.selection.size()==3 and tool.objects.kind=="Дорога")
	tool.commit()
	assert(w.road_count()==0 and m.stock==stock)
	lab.undo_build()
	assert(w.road_count()==3 and m.level(first)==4)
	tool.select(first+1)
	tool.commit()
	assert(w.road_count()==2 and m.level(first+1)==0)
	print("PASS_ROAD_DEMOLITION")
	var bridge=-1
	for y in range(9,24):
		for x in range(61,74):
			if m.bridge(Vector2i(x,y)):
				bridge=w.index_of(Vector2i(x,y))
				break
		if bridge>=0: break
	assert(bridge>=0)
	lab.draw_map()
	stock=m.stock
	var size=m.bridges.size()
	var a=m.bridges.keys().min()-1
	var b=m.bridges.keys().max()+1
	assert(m.connect_trip(a,b))
	assert(bridge in m.lines[0].path)
	tool.select(bridge)
	tool.commit()
	assert(m.bridges.size()==size and m.lines.size()==1)
	m.lines.clear()
	tool.select(bridge)
	assert(tool.selection.size()==size)
	tool.commit()
	assert(m.bridges.is_empty() and lab.spans.is_empty() and not m.net.has_point(bridge))
	lab.save()
	lab.undo_build()
	assert(m.bridges.size()==size and m.net.has_point(bridge) and m.stock==stock)
	assert(m.connect_trip(a,b))
	lab.restore()
	assert(lab.m.bridges.is_empty() and lab.m.lines.is_empty() and w.road_count()==2)
	print("PASS_BRIDGE_DEMOLITION_SAVE")
	lab.choose(6)
	var site=-1
	for i in w.terrain.size():
		if w.place_building("granary",w.cell_of(i))=="": 
			site=i
			break
	assert(site>=0)
	var id=w.occupied[site]
	w.buildings[id].stock=10
	tool.select(site+w.width+1)
	assert(tool.selection.size()==4)
	tool.commit()
	assert(not w.buildings.has(id) and not w.occupied[site])
	lab.undo_build()
	assert(w.buildings[id].stock==10 and w.occupied[site+w.width+1]==id)
	for i in w.terrain.size():
		if w.place_house(w.cell_of(i))!="": continue
		tool.select(i)
		tool.commit()
		assert(not w.houses.has(i))
		lab.undo_build()
		assert(w.houses.has(i))
		break
	assert(w.houses.size()>0)
	lab.save()
	tool.select(site)
	tool.commit()
	assert(not w.buildings.has(id))
	lab.restore()
	assert(w.buildings[id].stock==10 and w.houses.size()==1)
	lab.choose(6)
	tool.select(site)
	tool.commit()
	lab.save()
	lab.undo_build()
	assert(w.buildings.has(id))
	lab.restore()
	assert(not w.occupied[site] and not w.buildings.has(id))
	for f in 5: await process_frame
	print("PASS_HOUSE_BUILDING_UNDO_AND_SAVE")
	quit()
