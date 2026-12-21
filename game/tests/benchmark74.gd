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
	for c in t.plots:
		var code=t.plots[c]*100+t.life.families[c].plan+1
		if not targets.has(code): targets[code]=c
	var keys=targets.keys()
	seed(63127)
	keys.shuffle()
	assert(keys.size()==59)
	keys.sort()
	var path=ProjectSettings.globalize_path("user://bench/")
	DirAccess.make_dir_recursive_absolute(path)
	var csv=FileAccess.open(path+"pairs.csv",FileAccess.WRITE)
	csv.store_line("context,light,yaw,tilt,left,right,rms_rgb")
	var vp=SubViewport.new()
	vp.size=Vector2i(800,480)
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var eye=Camera3D.new()
	vp.add_child(eye)
	var sun=DirectionalLight3D.new()
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=240.
	vp.add_child(sun)
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(250,250)
	floor_mesh.material_override=StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color=Color("c19562")
	vp.add_child(floor_mesh)
	var houses=[]
	for key in keys:
		var model=MeshInstance3D.new()
		model.mesh=t.nodes[targets[key]].reduced[1].mesh
		model.material_override=t.factory.map_material
		vp.add_child(model)
		houses.append(model)
	var total=0
	for light in 2:
		for source in [sun,h.land._sun]:
			source.rotation_degrees=Vector3(-59,38,0) if light==0 else Vector3(-22,128,0)
			source.light_color=Color.WHITE if light==0 else Color("ffcc93")
			source.light_energy=.476 if light==0 else .33
		for a in 4:
			var yaw=-60+90*a
			var tilt=36 if a%2==0 else 54
			o.yaw=deg_to_rad(yaw)
			o.tilt=deg_to_rad(tilt)
			h.land._sync_camera()
			t.update_range(true)
			var px=root.size.y/cam.size
			eye.set_orthogonal(480./px,.1,250.)
			eye.transform=Transform3D(cam.global_basis,cam.global_basis.z*100.+Vector3.UP*.9)
			var back=Vector3(eye.basis.z.x,0,eye.basis.z.z).normalized()
			for i in keys.size():
				houses[i].position=(eye.basis.x*(i%10-4.5)*80.+back*(i/10-2.5)*80./sin(o.tilt))/px
			for j in 3: await process_frame
			await RenderingServer.frame_post_draw
			for context in ["isolated","city"]:
				var im=(vp if context=="isolated" else root).get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var samples=[]
				var sheet=Image.create(600,360,false,Image.FORMAT_RGB8)
				for i in keys.size():
					var node=t.nodes[targets[keys[i]]]
					var center=Vector2i(i%10,i/10)*80+Vector2i(40,40)
					if context=="city": center=Vector2i(cam.unproject_position(node.global_position+Vector3.UP*.9).round())
					var rect=Rect2i(center-Vector2i(30,30),Vector2i(60,60))
					assert(Rect2i(Vector2i.ZERO,im.get_size()).encloses(rect))
					var tile=im.get_region(rect)
					sheet.blit_rect(tile,Rect2i(0,0,60,60),Vector2i(i%10,i/10)*60)
					tile.resize(20,20,Image.INTERPOLATE_LANCZOS)
					samples.append(tile.get_data())
				sheet.save_png(path+"%s-%d-%d.png"%[context,light,a])
				for i in keys.size():
					var left:PackedByteArray=samples[i]
					for j in range(i):
						var right:PackedByteArray=samples[j]
						var err=0
						for k in 1200:
							var d=left[k]-right[k]
							err+=d*d
						assert(err>0, "Empty render or duplicate pair")
						csv.store_line("%s,%d,%d,%d,%d,%d,%.6f"%[context,light,yaw,tilt,keys[j],keys[i],sqrt(err/1200.)/255.])
						total+=1
				print("PAIR PASS ",context," ",light," ",a," px ",px," ",total)
	csv.close()
	assert(total==27376)
	print("BENCH DONE ",path)
	quit()
