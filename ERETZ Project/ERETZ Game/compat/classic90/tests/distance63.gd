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
	root.get_texture().get_image().save_png("user://59-catalogStart.png")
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
	t.root.hide()
	h.land._plants.hide()
	h.land._stones.hide()
	var path=ProjectSettings.globalize_path("user://catalog/")
	DirAccess.make_dir_recursive_absolute(path)

	t.life.scene.hide()
	var orbit=h.land.orbit
	orbit.dist=orbit.DIST_MAX
	orbit.iso=true
	h.land._air.fog_enabled=false
	var wide=orbit.span()
	print("MAX ",wide," ",root.size.y/wide)
	var origin=t.nodes[Vector2i(17,11)].position
	var plates=[]
	for a in 3:
		plates.append(Image.create(12*60,5*56,false,Image.FORMAT_RGB8))
		plates.back().fill(Color("322616"))
	var rect=Rect2i(root.size/2-Vector2i(29,27),Vector2i(58,54))
	var levels=[1,3,5,6,7]
	for l in levels:
		for k in t.Plans.NAMES[l].size():
			var m=t.factory.new()
			h.land.add_child(m)
			m.position=origin
			m.build(l,t.size(l),h.land,k)
			for a in 3:
				var yaw=deg_to_rad([16.,117.,201.][a])
				var tilt=deg_to_rad([36.,51.,36.][a])
				var at=origin+Vector3.UP*[0.,.34,0.,.49,0.,.93,1.,1.15][l]
				orbit.target=at
				orbit.tilt=tilt
				orbit.yaw=yaw-PI*.25
				h.land._sync_camera()
				await process_frame
				await RenderingServer.frame_post_draw
				var snap=root.get_texture().get_image().get_region(rect)
				snap.convert(Image.FORMAT_RGB8)
				plates[a].blit_rect(snap,Rect2i(Vector2i.ZERO,rect.size),Vector2i(1+60*k,1+56*levels.find(l)))
			m.queue_free()
	for a in 3: assert(plates[a].save_png(path+"far63-"+str(a)+".png")==OK)
	print("DISTANCE VERIFIED")
	quit()


