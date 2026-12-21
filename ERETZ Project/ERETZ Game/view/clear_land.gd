extends RefCounted
# One record per cell, including both near and distant tree meshes.
const Flora=preload("res://view/flora.gd")
const Stones=preload("res://view/stones.gd")
const T=preload("res://sim/terrain.gd")
# count.x — деревья, y — отдельные камни, z — кусты.
enum Kind { TREE, STONE, BUSH }
var objects=preload("res://sim/demolition.gd").new()
var cells={}
var cleared={}
var trunks={}
var rock_centers={}
var bank_trees={}
var lab
var anchor=-1
var end=-1
var selection=[]
var counts=Vector3i.ZERO
var strike=0.
var cursor=false
var grid=false
var btn
var grid_btn
var layer
var land
var w

func setup(host):
	lab=weakref(host)
	objects.setup(host)
	land=host.land
	w=host.w
	layer=host.overlay
	grid=land.show_grid
	index_cover()
	land.cover_rebuilt.connect(index_cover)

func index_cover():
	cells.clear()
	trunks.clear()
	rock_centers.clear()
	bank_trees.clear()
	if is_instance_valid(land.riparian):
		for pair in land.riparian.bank_trees:
			var p=pair[0]
			var c=Vector2i(floori(p.x),floori(p.z))
			if not w.in_bounds(c): continue
			var i=w.index_of(c)
			if w.terrain[i] in [T.ROCK,T.SEA,T.WATER,T.SPRING]: continue
			if not cells.has(i): cells[i]={items=[],count=Vector3i.ZERO}
			if not bank_trees.has(i): bank_trees[i]=[]
			bank_trees[i].append(pair[1])
			cells[i].count.x+=1
			trunks[i]=[p,1.]
	for node in land._plants.get_children():
		if node.has_meta("flora"):
			register_batch(node,Kind.BUSH if Flora.is_bush(node.get_meta("flora")[0]) else Kind.TREE)
	for node in land._stones.get_children():
		if node.get_meta("stones",-1) in [Stones.STONE,Stones.FLINT_SHAPE,Stones.HEAP,Stones.SLAB,Stones.BLOCK,Stones.BOULDER]:
			register_batch(node,Kind.STONE)
	for node in land._land.get_children():
		if node.name.begins_with("RiverPebbles"): register_batch(node,Kind.STONE)
	for i in cleared: show_cell(i,false)
	end=-1

func register_batch(node,kind):
	if node.is_queued_for_deletion(): return
	var mm=node.multimesh
	for k in mm.instance_count:
		var pose=mm.get_instance_transform(k)
		var shape=node.get_meta("stones",-1)
		# Keep large cracked boulders intact. Size is measured in map cells.
		var size=pose.basis.x.length()
		if shape==Stones.BOULDER and size>0.60: continue
		var p=pose.origin
		var c=Vector2i(floori(p.x),floori(p.z))
		if not w.in_bounds(c): continue
		var i=w.index_of(c)
		if w.terrain[i] in [T.ROCK,T.WATER,T.SEA,T.SPRING]: continue
		if not cells.has(i): cells[i]={items=[],count=Vector3i.ZERO}
		if shape in [Stones.SLAB,Stones.BLOCK,Stones.BOULDER]:
			if not rock_centers.has(i): rock_centers[i]=[]
			rock_centers[i].append([pose*mm.mesh.get_aabb().get_center(),size])
		cells[i].items.append([mm,k,pose])
		if node.get_meta("far",false): continue
		if kind==Kind.TREE:
			cells[i].count.x+=1
			trunks[i]=[p,mm.mesh.get_aabb().end.y*pose.basis.y.length()]
		elif kind==Kind.BUSH:
			cells[i].count.z+=1
		else:
			cells[i].count.y+=int(Stones.SHAPES[Stones.HEAP].cobbles) if node.get_meta("stones",-1)==Stones.HEAP else 1

func show_cell(i,on):
	if i not in cells: return
	for tree in bank_trees.get(i,[]): tree.visible=on
	for item in cells[i].items:
		var pose:Transform3D=item[2]
		if not on: pose.origin.y=-32.
		item[0].set_instance_transform(item[1],pose)

func set_cleared(i,value):
	var host=lab.get_ref()
	show_cell(i,not value)
	if value: cleared[i]=true
	else: cleared.erase(i)
	if i in trunks:
		if value:
			host.trees.erase(i)
			host.m.open_cell(i)
		else:
			host.trees[i]=true
			if host.m.net.has_point(i): host.m.net.remove_point(i)
			host.m.cells.erase(i)
	host.m.dirty=true
	end=-1

func restore(ids):
	for i in cleared: show_cell(i,true)
	cleared.clear()
	var host=lab.get_ref()
	host.trees.clear()
	for i in trunks: host.trees[i]=true
	for i in ids:
		if i in cells:
			cleared[i]=true
			host.trees.erase(i)
			show_cell(i,false)
	end=-1

func eligible(i):
	return (not lab.get_ref().rain89 or (i not in lab.get_ref().rain89.net.occupied and i not in lab.get_ref().rain89.net.food.occupied)) and i not in lab.get_ref().homes.taken and i not in lab.get_ref().homes.life.reserved and i in cells and i not in cleared and w.is_free(w.cell_of(i)) and not w.has_roadblock(w.cell_of(i))

var groups=[]
var nature=[]
var structures={}
var protected_tiles={}
var press_pos=Vector2.ZERO
var area=Rect2i()

func clear_plan():
	objects.reset()
	selection.clear()
	groups.clear()
	nature.clear()
	structures.clear()
	protected_tiles.clear()
	counts=Vector3i.ZERO
	area=Rect2i()

func select(i):
	if end==i: return
	clear_plan()
	end=i
	if i<0: return
	var b=w.cell_of(i)
	var a=w.cell_of(anchor) if anchor>=0 else b
	area=Rect2i(a.min(b),(a-b).abs()+Vector2i.ONE)
	var roads=[]
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var id=w.index_of(Vector2i(x,y))
			if id in structures or id in protected_tiles: continue
			var kind=objects.at(id)
			if kind=="":
				if eligible(id):
					nature.append(id)
					counts+=cells[id].count
				continue
			if kind=="Дорога":
				roads.append(id)
				structures[id]=true
				continue
			objects.plan(id)
			if objects.refusal!="":
				for tile in objects.ids: protected_tiles[tile]=true
				continue
			groups.append([kind,objects.ids.duplicate()])
			for tile in objects.ids: structures[tile]=true
	if roads: groups.append(["Дорога",roads])
	objects.reset()
	if groups.size()==1: objects.kind=groups[0][0]
	selection.append_array(nature)
	selection.append_array(structures.keys())

func reward(n:Vector3i) -> Vector2i:
	return Vector2i(4*n.x+2*n.z,n.y)

func commit():
	var host=lab.get_ref()
	if not selection or host.m.jobs:
		host.hint.text="Сначала уберите рейс через мост" if protected_tiles else "Здесь нечего сносить"
		if host.m.jobs: host.hint.text="Дождитесь окончания укладки"
		reset()
		return
	var gain=reward(counts)
	var edits=[]
	for group in groups: edits.append(objects.remove(group[0],group[1]))
	for i in nature: set_cleared(i,true)
	w.harvested.wood+=gain.x
	w.harvested.stone+=gain.y
	host.update_resources()
	host.builder.history.append({"clear":nature.duplicate(),"gain":gain,"edits":edits})
	if host.builder.history.size()>32: host.builder.history.pop_front()
	if edits: host.draw_map()
	if nature: land.rtx.refresh()
	host.hint.text="Клеток %d   ·   Дерево +%d   ·   Камень +%d" % [selection.size(),gain.x,gain.y]
	if protected_tiles: host.hint.text+="\nМост с рейсом сохранён"
	strike=.28
	reset()

func undo():
	var host=lab.get_ref()
	var operation=host.builder.history.back()
	for edit in operation.edits:
		var refusal=objects.check_undo(edit)
		if refusal!="": return refusal
	for i in operation["clear"]:
		if i not in trunks: continue
		for line in host.m.lines:
			if i in line.path: return "Сначала уберите рейс через участок"
		if host.m.level(i)>=3: return "Сначала снимите покрытие"
	var gain=operation.gain
	if w.harvested.wood<gain.x or w.harvested.stone<gain.y: return "Добытые материалы уже потрачены"
	for edit in operation.edits: objects.undo(edit)
	for i in operation["clear"]: set_cleared(i,false)
	w.harvested.wood-=gain.x
	w.harvested.stone-=gain.y
	host.update_resources()
	host.builder.history.pop_back()
	if operation.edits: host.draw_map()
	if operation["clear"]: land.rtx.refresh()
	return "Снос отменён"

func pick(pos):
	var m=lab.get_ref().m
	if m.bridges:
		var cam=land.camera
		var point=Plane(Vector3.UP,land._sea_level+.14).intersects_ray(cam.project_ray_origin(pos),cam.project_ray_normal(pos))
		if point!=null:
			var deck=Vector2i(floori(point.x),floori(point.z))
			if w.in_bounds(deck) and w.index_of(deck) in m.bridges: return w.index_of(deck)
	var c=land.pick(pos)
	if not w.in_bounds(c): return -1
	var id=w.index_of(c)
	if objects.at(id)!="": return id
	# A canopy may project into the cell behind the trunk.
	var camera=land.camera
	var best=INF
	# Stones can straddle a grid line. Aim at their visible center.
	for i in rock_centers:
		if not eligible(i): continue
		for rock in rock_centers[i]:
			var center=rock[0]
			if camera.is_position_behind(center): continue
			var screen=camera.unproject_position(center)
			var radius=screen.distance_to(camera.unproject_position(center+camera.global_basis.x*rock[1]*.34))
			var dist=pos.distance_to(screen)
			if dist<radius and dist<best:
				best=dist
				id=i
	if best<INF: return id
	for i in trunks:
		if i in cleared or not eligible(i): continue
		var p=trunks[i][0]
		if camera.is_position_behind(p): continue
		var a=camera.unproject_position(p)
		var b=camera.unproject_position(p+Vector3.UP*trunks[i][1])
		var dist=pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,b))
		if dist<clampf(a.distance_to(b)*.19,4.,26.) and dist<best:
			best=dist
			id=i
	return id

func drag_cell(pos):
	if anchor<0: return pick(pos)
	if pos.distance_to(press_pos)<5.: return anchor
	var cell=land.pick(pos)
	return w.index_of(cell) if w.in_bounds(cell) else -1

func handle(e):
	if e is InputEventMouseMotion and anchor>=0:
		select(drag_cell(e.position))
		layer.queue_redraw()
		return true
	if not e is InputEventMouseButton: return false
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		lab.get_ref().choose(6 if anchor>=0 else 0)
		return true
	if e.button_index!=MOUSE_BUTTON_LEFT: return false
	var id=drag_cell(e.position)
	if e.pressed:
		press_pos=e.position
		anchor=id
		end=-1
		select(id)
	elif anchor>=0:
		end=-1
		select(id)
		if id>=0: commit()
		else: reset()
	return true

func reset():
	clear_plan()
	anchor=-1
	end=-1
	layer.queue_redraw()

func toggle_grid():
	grid=not grid
	update_grid()

func update_grid():
	var active=lab.get_ref().mode==6 and lab.get_ref().visible
	land.show_grid=grid or active or lab.get_ref().mode in [8,9] or (lab.get_ref().mode==7 and lab.get_ref().homes.level!=10 and lab.get_ref().visible)
	grid_btn.modulate=Color("ffcf78") if grid else Color.WHITE
	btn.modulate=Color("ffcf78") if active else Color.WHITE

func set_cursor(on):
	if cursor==on: return
	cursor=on
	if on: Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	elif Input.mouse_mode==Input.MOUSE_MODE_HIDDEN: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func tick(delta):
	var host=lab.get_ref()
	var vp=host.get_viewport()
	var pos=vp.get_mouse_position()
	var active=host.visible and host.mode==6 and host.box.visible
	var on=active and vp.gui_get_hovered_control()==null and vp.get_visible_rect().has_point(pos) and host.get_window().has_focus()
	set_cursor(on)
	if not active:
		strike=0.
		if anchor>=0: reset()
		return
	if anchor>=0 and (not host.get_window().has_focus() or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): reset()
	select(drag_cell(pos) if on else -1)
	strike=maxf(0.,strike-delta)
	host.info.text="Деревья %d   Кусты %d   Камни %d\nДобыча    Дерево +%d    Камень +%d" % [counts.x,counts.z,counts.y,reward(counts).x,counts.y] if selection else "ЛКМ — клетка или область   ·   ПКМ — выход"
	if anchor>=0 and end>=0:
		host.info.text="%d × %d   ·   Природа %d кл.   ·   Постройки %d кл.\nДерево +%d   ·   Камень +%d   ·   ПКМ отменяет" % [area.size.x,area.size.y,nature.size(),structures.size(),reward(counts).x,counts.y]
	elif objects.kind!="":
		host.info.text="%s   ·   Клеток %d   ·   ЛКМ — снести" % [objects.kind,selection.size()]
	if protected_tiles: host.info.text+="\nМост с рейсом защищён"
	if host.m.jobs: host.info.text="Дождитесь окончания укладки"
	layer.queue_redraw()

func outline(i,tint):
	var c=Vector2(w.cell_of(i))
	var poly=PackedVector2Array()
	for off in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		var p=c+off
		var at=Vector3(p.x,land.relief.height_at(p)*land.RISE+.02,p.y)
		if i in lab.get_ref().m.bridges: at.y=land._sea_level+.15
		if land.camera.is_position_behind(at): return
		poly.append(land.camera.unproject_position(at))
	layer.draw_colored_polygon(poly,Color(tint,.26))
	poly.append(poly[0])
	layer.draw_polyline(poly,tint,1.6,true)

func frame():
	var points=PackedVector2Array()
	var start=area.position
	var stop=area.end
	var corners=[start,Vector2i(stop.x,start.y),stop,Vector2i(start.x,stop.y),start]
	for k in 4:
		var p=corners[k]
		var step=(corners[k+1]-p).sign()
		while p!=corners[k+1]:
			var at=Vector3(p.x,maxf(land.relief.height_at(Vector2(p))*land.RISE,land._sea_level)+.02,p.y)
			if land.camera.is_position_behind(at): return
			points.append(land.camera.unproject_position(at))
			p+=step
	points.append(points[0])
	layer.draw_polyline(points,Color("152627ce"),4.,true)
	layer.draw_polyline(points,Color("fff2bb"),2.,true)

func draw():
	if not cursor: return
	var gold=Color("ffcf72")
	var ink=Color("182529")
	var valid=not selection.is_empty() and objects.refusal=="" and lab.get_ref().m.jobs.is_empty()
	for i in selection:
		var tint=Color("ff865f") if i in structures else gold
		outline(i,tint if valid else Color("e37a65"))
	for i in protected_tiles: outline(i,Color("82bcda"))
	if anchor>=0 and end>=0: frame()
	elif end>=0 and end not in selection and end not in protected_tiles: outline(end,Color("e37a65"))
	var pos=layer.get_viewport().get_mouse_position()
	var swing=sin(PI*strike/.28)
	var color=gold if valid or strike>0 else Color("a7acac")
	layer.draw_arc(pos,4.,0.,TAU,20,ink,4.,true)
	layer.draw_arc(pos,4.,0.,TAU,20,color,2.,true)
	layer.draw_set_transform(pos+Vector2(22,-11+7*swing),-.68+1.05*swing+.065*sin(Time.get_ticks_msec()*.007))
	var a=Vector2(0,-13)
	var b=Vector2(0,15)
	layer.draw_line(a,b,ink,7.,true)
	layer.draw_line(a,b,Color("c58849"),4.,true)
	layer.draw_line(a,b,Color("ffdc92"),1.,true)
	var head=PackedVector2Array([Vector2(-17,-5),Vector2(-10,-13),Vector2(-3,-16),Vector2(5,-16),Vector2(15,-12),Vector2(14,-7),Vector2(5,-10),Vector2(-6,-10),Vector2(-17,-5)])
	layer.draw_colored_polygon(head,color)
	layer.draw_polyline(head,ink,1.6,true)
	layer.draw_line(Vector2(-8,-13),Vector2(5,-15),Color.WHITE,1.4,true)
	layer.draw_set_transform(Vector2.ZERO)
	if not valid and strike<=0:
		layer.draw_line(pos+Vector2(-4,4),pos+Vector2(4,-4),Color("ff7759"),2.,true)
