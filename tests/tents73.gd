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
	var path=ProjectSettings.globalize_path("user://dense/")
	DirAccess.make_dir_recursive_absolute(path)
	var targets={}
	var scores={}
	var old={}
	var fresh={}
	
	t.update_range(true)
	for c in t.plots:
		if t.plots[c]!=1: continue
		var n=t.nodes[c]
		var code=t.plots[c]*100+t.life.families[c].plan+1
		var score=0.
		for q in t.nodes:
			if q!=c: score+=maxf(0.,7.-n.position.distance_to(t.nodes[q].position))*t.plots[q]
		if score>scores.get(code,-1.):
			targets[code]=c
			scores[code]=score
		assert(n.lod==3)
		var prior=preload("res://view/skyline63.gd").new()
		prior.transform=n.transform
		prior.env=n.env
		prior.origin2=n.origin2
		prior.side=2
		prior.rank=1
		prior.style=n.style
		prior.plan=n.plan
		old[c]=preload("res://view/range72.gd").new().make(prior,true)
		prior.free()
		fresh[c]=n.reduced[1].mesh
	assert(targets.size()==6)
	var slots=[]
	for code in targets: print("LOT ",code," ",targets[code]," ",scores[code])
	var ids=targets.keys()
	ids.sort_custom(func(x,y):return scores[x]>scores[y])
	
	for id in ids:
		var ok=true
		for other in slots:
			if targets[id].distance_to(targets[other])<10.: ok=false
		if ok: slots.append(id)
		if slots.size()==3: break
	assert(slots.size()==3)
	print("SLOTS ",slots)
	for a in 3:
		o.tilt=deg_to_rad([36.,36.,54.][a])
		o.yaw=deg_to_rad([-60.,120.,32.][a])
		h.land._sync_camera()
		var centers={}
		for code in targets:
			var n=t.nodes[targets[code]]
			centers[code]=cam.unproject_position(n.global_position+Vector3.UP*[0.,.38,.46,.56,.80,.93,1.][n.rank])
		for ver in [72,73]:
			for c in old: t.nodes[c].reduced[1].mesh=(old if ver==72 else fresh)[c]
			for j in 3: await process_frame
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			if ver==73: frame.save_png(path+"city%d.png"%a)
			var grid=Image.create(384,64,false,Image.FORMAT_RGB8)
			grid.fill(Color("28201c"))
			for code in targets:
				
				var rect=Rect2i(Vector2i(centers[code].round())-Vector2i(31,31),Vector2i(62,62))
				grid.blit_rect(frame,rect,Vector2i(code%100-1,0)*64+Vector2i.ONE)
			grid.save_png(path+"%d-%d.png"%[ver,a])
		# Freeze the neighbours in the new version for both samples.
		for ver in [72,73]:
			var samples={}
			for id in slots: samples[id]=[]
			for k in range(101,107):
				for id in slots: t.nodes[targets[id]].reduced[1].mesh=(old if ver==72 else fresh)[targets[k]]
				await process_frame
				await RenderingServer.frame_post_draw
				var frame=root.get_texture().get_image()
				for id in slots:
					samples[id].append(frame.get_region(Rect2i(Vector2i(centers[id].round())-Vector2i(21,21),Vector2i(42,42))))
			for id in slots:
				var sheet=Image.create(252,42,false,Image.FORMAT_RGB8)
				for j in 6:
					var img=samples[id][j]
					img.convert(Image.FORMAT_RGB8)
					sheet.blit_rect(img,Rect2i(0,0,42,42),Vector2i(j*42,0))
				sheet.save_png(path+"row%d-%d-%d.png"%[ver,a,id])
				for i in 6:
					for j in i:
						var count=0
						var total=0
						for x in 42:
							for y in 42:
								var d=samples[id][i].get_pixel(x,y)-samples[id][j].get_pixel(x,y)
								if d.r*d.r+d.g*d.g+d.b*d.b>.05536:
									total+=1
									if x>=10 and x<32 and y>=10 and y<32: count+=1
						print("FULL ",[ver,a,id,j+1,i+1,total])
						print("PAIR ",[ver,a,id,j+1,i+1,count])
		for id in slots: t.nodes[targets[id]].reduced[1].mesh=fresh[targets[id]]
	print("TENTS OK ",fresh.size())
	quit()












