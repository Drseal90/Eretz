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
	tag="59"
	print("LOTS ",t.plots.size()," ACCESS ",t.life.roads().size()," SQUARES ",t.life.links," STOCK ",h.m.stock)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	pass
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	h.land.orbit.goal_dist=104.
	h.land.focus(Vector2i(42,29),true)
	h.land.orbit.snap()
	for frame in 6: await process_frame
	current_scene.set_process(false)
	h.land.set_process(false)
	h.land._sun.light_energy=.476
	h.set_process(false)

	var o=h.land.orbit
	o.dist=o.DIST_MAX
	o.iso=true
	h.land._air.fog_enabled=false
	o.target=Vector3(41.,.4,31.)
	var targets={}
	var density={}
	for c in t.plots:
		var code=t.plots[c]*100+t.life.families[c].plan+1
		var width=t.size(t.plots[c])
		var count=0
		for j in width:
			for d in [Vector2i(j,-1),Vector2i(j,width),Vector2i(-1,j),Vector2i(width,j)]:
				if h.w.in_bounds(c+d) and h.w.index_of(c+d) in t.taken: count+=1
		if not targets.has(code) or density[code]<count:
			targets[code]=c
			density[code]=count
	var keys=targets.keys()
	seed(63127)
	keys.shuffle()
	assert(keys.size()==59)
	var path=ProjectSettings.globalize_path("user://angles80/")
	DirAccess.make_dir_recursive_absolute(path)
	for distance in [14.,60.,110.,260.]:
		o.dist=distance
		h.land._sync_camera()
		t.update_range(true)
		var faces=0
		var unique={}
		for c in t.nodes:
			var n=t.nodes[c]
			var r=t.size(t.plots[c])*.5
			for ch in n.get_children():
				if ch.visible: faces+=ch.mesh.surface_get_array_index_len(0)/3
				var bounds=ch.transform*ch.mesh.get_aabb()
				if maxf(maxf(-bounds.position.x,-bounds.position.z),maxf(bounds.end.x,bounds.end.z))>r+.001: push_error(str([c,ch.name,bounds]))
			if n.lod>=2:
				var ar=n.reduced[n.lod-2].mesh.surface_get_arrays(0)
				var code=t.plots[c]*100+t.life.families[c].plan+1
				if targets[code]==c: unique[hash([ar[0],ar[3]])]=true
		print("LOD ",t.active_range," FACES ",faces," UNIQUE ",unique.size())
		if distance==260.: assert(unique.size()==59)
	o.dist=o.DIST_MAX
	var report=FileAccess.open(path+"frames.csv",FileAccess.WRITE)
	report.store_line("view,code,lot_x,lot_y,contacts,screen_x,screen_y")
	for c in t.plots:
		for i in t.area(c,t.plots[c]): assert(not h.w.beach_blocks(h.w.cell_of(i)))
	for level in range(1,8):
		var blocked=false
		for y in range(43,65):
			var c=Vector2i(2,y)
			var q=t.check(c,level,null)
			if q.error==h.w.BEACH_REFUSAL and not h.w.beach_cell(c):
				blocked=true
				break
		assert(blocked)
	print("COAST PLOTS VERIFIED")
	for a in 10:
		o.tilt=deg_to_rad([31.,49.,67.,40.,70.,45.,37.,54.,61.,77.][a])
		o.yaw=deg_to_rad([-5.,32.,65.,92.,125.,165.,-154.,-110.,-54.,-21.][a])
		h.land._sync_camera()
		t.update_range(true)
		for j in 4: await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		if a<3: frame.save_png(path+"city%d.png"%a)
		var grid=Image.create(640,384,false,Image.FORMAT_RGB8)
		grid.fill(Color("28201c"))
		var rows=Image.create(768,448,false,Image.FORMAT_RGB8)
		rows.fill(Color("28201c"))
		for i in keys.size():
			var c=targets[keys[i]]
			var l=t.plots[c]
			var n=t.nodes[c]
			var at=cam.unproject_position(n.global_position+Vector3.UP*[0.,.34,.38,.49,.8,.93,1.,1.15][l])
			assert(n.lod==3 and n.reduced[1].visible)
			report.store_line("%d,%d,%d,%d,%d,%d,%d"%[a,keys[i],c.x,c.y,density[keys[i]],roundi(at.x),roundi(at.y)])
			var rect=Rect2i(Vector2i(at.round())-Vector2i(31,31),Vector2i(62,62))
			assert(Rect2i(Vector2i.ZERO,frame.get_size()).encloses(rect))
			grid.blit_rect(frame,rect,Vector2i(i%10,i/10)*64+Vector2i.ONE)
			rows.blit_rect(frame,rect,Vector2i(keys[i]%100-1,l-1)*64+Vector2i.ONE)
			if a==0: print("KEY ",[i+1,keys[i],c.x,c.y])
		if a<3: grid.save_png(path+"blind%d.png"%a)
		rows.save_png(path+"rows%d.png"%a)
	report.close()
	print("REVIEW DONE")
	quit()



