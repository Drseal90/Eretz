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
	var count=0
	var signatures={}
	var c=Vector2i(17,11)
	var origin=t.nodes[c].position
	t.life.scene.hide()
	for l in range(1,8):
		var names=t.Plans.NAMES[l]
		for k in names.size():
			var m=t.factory.new()
			h.land.add_child(m)
			m.position=origin
			m.build(l,t.size(l),h.land,k)
			var key="%d-%02d"%[l,k+1]
			var bounds=AABB()
			var sig=[]
			for part in m.get_children():
				var mesh=part.mesh
				var vs=mesh.surface_get_arrays(0)[0]
				bounds=bounds.merge(part.transform*mesh.get_aabb())
				if str(part.name) in ["Structure","Roofs"]: sig.append(hash(vs))
				if str(part.name) in ["Distant","Overview"]: sig.append(hash(vs))
			var signature=hash(sig.slice(0,2))
			for j in [2,3]:
				if signatures.has([j,sig[j]]): push_error("Duplicate geometry "+key)
				signatures[[j,sig[j]]]=key
			if signatures.has(signature): push_error("Duplicate "+key)
			signatures[signature]=key
			var r=t.size(l)*.5
			print("MODEL ",key," ",names[k]," ",bounds," ",m.tris," ",signature)
			if bounds.position.x<-r-.001 or bounds.end.x>r+.001 or bounds.position.z<-r-.001 or bounds.end.z>r+.001: push_error("OVERFLOW "+key+" "+str(bounds))
			for side in (3 if l in [5,6] else 1):
				var span=[0.,2.64,2.95,3.99,4.55,4.93,5.78,7.04][l]
				var aim=[0.,.429,.316,.474,.737,1.023,1.077,1.182][l]
				var at=origin+Vector3(0,aim,0)
				if l in [4,5]: aim+=.137
				var a=deg_to_rad(-19. if l==4 else 20.)
				var b=deg_to_rad(30.)
				if side==2: a=deg_to_rad(199.)
				if side==1:
					b=deg_to_rad(73.)
					a=0.
					span=t.size(l)*1.23
				cam.set_orthogonal(span,.1,110)
				cam.global_position=at+27*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
				cam.look_at(at)
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_jpg(path+key+["","-top","-rear"][side]+".jpg",.972)==OK)
			m.queue_free()
			count+=1
	print("CATALOG ",count," UNIQUE ",signatures.size())
	assert(count==59 and signatures.size()==177)
	quit()
