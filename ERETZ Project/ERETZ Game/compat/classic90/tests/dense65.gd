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
		if t.plots[c]>3: continue
		var n=t.nodes[c]
		var code=t.plots[c]*100+t.life.families[c].plan+1
		var score=0.
		for q in t.nodes:
			if q!=c: score+=maxf(0.,7.-n.position.distance_to(t.nodes[q].position))*t.plots[q]
		if score>scores.get(code,-1.):
			targets[code]=c
			scores[code]=score
		old[c]=preload("res://view/range64.gd").new().make(n,true)
		fresh[c]=n.reduced[1].mesh
	assert(targets.size()==30)
	var lens=preload("res://view/lens65.gd").new()
	h.add_child(lens)
	lens.hide()
	for a in 3:
		o.tilt=deg_to_rad([36.,36.,54.][a])
		o.yaw=deg_to_rad([-60.,120.,32.][a])
		h.land._sync_camera()
		var centers={}
		for code in targets:
			var n=t.nodes[targets[code]]
			centers[code]=cam.unproject_position(n.global_position+Vector3.UP*[0.,.38,.46,.56][n.rank])
		for ver in [64,65]:
			for c in old: t.nodes[c].reduced[1].mesh=(old if ver==64 else fresh)[c]
			for j in 3: await process_frame
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			var grid=Image.create(768,192,false,Image.FORMAT_RGB8)
			grid.fill(Color("28201c"))
			for code in targets:
				var l=t.plots[targets[code]]
				var rect=Rect2i(Vector2i(centers[code].round())-Vector2i(31,31),Vector2i(62,62))
				grid.blit_rect(frame,rect,Vector2i(code%100-1,l-1)*64+Vector2i.ONE)
			grid.save_png(path+"%d-%d.png"%[ver,a])
		for code in targets:
			lens.focus(t,cam,centers[code])
			if not lens.visible or lens.picked!=t.nodes[targets[code]].get_instance_id(): push_error("Pick "+str(code))
			if code==[103,211,304][a]:
				for j in 4: await process_frame
				await RenderingServer.frame_post_draw
				var pic=root.get_texture().get_image()
				var mid=Vector2i((lens.tile.get_rect().get_center()+lens.anchor)*.5)
				pic.get_region(Rect2i(mid-Vector2i(220,156),Vector2i(440,312))).save_png(path+"lens%d.png"%a)
		lens.hide()
	print("DENSE VERIFIED ",targets.size()," HOUSES ",fresh.size())
	quit()
