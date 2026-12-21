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
	var reference=[2201705424,2187436868,507516114,3685366093,1440019677,320993080,1037903573,4112449005,652417120,2264007930,1286752133,2824231995,2175476229,182757011,1967920776,2995429790,2705087893,1366367218,2954746327,2937742948,3425582279,4131819575]
	for lot in t.plots:
		var span=t.size(t.plots[lot])*.5+.001
		for mesh in t.nodes[lot].get_children():
			var a=mesh.mesh.get_aabb()
			assert(maxf(maxf(-a.position.x,-a.position.z),maxf(a.end.x,a.end.z))<=span,str(lot))
	print("LOTS WITHIN BOUNDS ",t.plots.size())
	var count=0
	var signatures={}
	var c=Vector2i(17,11)
	var origin=t.nodes[c].position
	t.life.scene.hide()
	for l in [2,4]:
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
				bounds=bounds.merge(mesh.get_aabb())
				if str(part.name) in ["Structure","Roofs"]: sig.append(hash(vs))
			var signature=hash(sig)
			if signatures.has(signature): push_error("Duplicate "+key)
			signatures[signature]=key
			var r=t.size(l)*.5
			print("MODEL ",key," ",names[k]," ",bounds," ",m.tris," ",signature)
			if bounds.position.x<-r-.001 or bounds.end.x>r+.001 or bounds.position.z<-r-.001 or bounds.end.z>r+.001: push_error("OVERFLOW "+key+" "+str(bounds))
			assert(reference[count]==signature,key)
			m.queue_free()
			count+=1
	print("UNCHANGED II IV ",count," UNIQUE ",signatures.size())
	assert(count==22 and signatures.size()==22)
	quit()






