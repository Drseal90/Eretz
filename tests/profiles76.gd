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
	keys=keys.filter(func(k): return k>=501 and k<=606)
	keys.sort()
	assert(keys.size()==16)
	var path=ProjectSettings.globalize_path("user://study/")
	DirAccess.make_dir_recursive_absolute(path)
	var vp=SubViewport.new()
	vp.size=Vector2i(640,128)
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
	var flat=StandardMaterial3D.new()
	flat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color=Color.BLACK
	var paper=flat.duplicate()
	paper.albedo_color=Color.WHITE
	sun.rotation_degrees=Vector3(-56,32,0)
	sun.light_energy=.49
	var normal_floor=floor_mesh.material_override
	var csv=FileAccess.open(path+"area.csv",FileAccess.WRITE)
	csv.store_line("view,id,pixels")
	print("PROFILE ",path)
	for a in 8:
		var az=[180,180,135,225,90,0,45,270][a]
		o.yaw=deg_to_rad(az-45)
		o.tilt=o.TILT_MAX if a in [1,6] else deg_to_rad(36 if a!=3 else 54)
		h.land._sync_camera()
		t.update_range(true)
		var px=root.size.y/cam.size
		eye.set_orthogonal(128./px,.1,250.)
		eye.transform=Transform3D(cam.global_basis,cam.global_basis.z*100.+Vector3.UP*1.1)
		var back=Vector3(eye.basis.z.x,0,eye.basis.z.z).normalized()
		assert(back.dot(Vector3(sin(deg_to_rad(az)),0,cos(deg_to_rad(az))))>.999)
		for i in keys.size():
			houses[i].position=(eye.basis.x*(i%10-4.5)*64.+back*(i/10-.5)*64./sin(o.tilt))/px
		for mode in ["render","mask"]:
			floor_mesh.material_override=paper if mode=="mask" else normal_floor
			for model in houses: model.material_override=flat if mode=="mask" else t.factory.map_material
			for j in 2: await process_frame
			await RenderingServer.frame_post_draw
			var im=vp.get_texture().get_image()
			im.save_png(path+mode+str(a)+".png")
			if mode=="mask":
				for i in keys.size():
					var count=0
					for x in range(4,60):
						for y in range(4,60):
							if im.get_pixel(i%10*64+x,i/10*64+y).r<.5: count+=1
					assert(count>40 and count<2300)
					csv.store_line("%d,%d,%d"%[a,keys[i],count])
	csv.close()
	for mode in ["rear","top","angle","street"]:
		var atlas=Image.create(640,128,false,Image.FORMAT_RGB8)
		var seen=0
		for rot in 4:
			o.yaw=deg_to_rad((15 if mode=="street" else (135 if mode!="angle" else 90))+rot*90)
			o.tilt=o.TILT_MAX if mode=="top" else deg_to_rad(43 if mode=="street" else 36)
			h.land._sync_camera()
			t.update_range(true)
			for j in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.save_png(path+mode+"-city"+str(rot)+".png")
			for i in keys.size():
				var n=t.nodes[targets[keys[i]]]
				if posmod(roundi(n.rotation.y/(PI*.5)),4)!=rot: continue
				assert(n.lod==3)
				var c=Vector2i(cam.unproject_position(n.global_position+Vector3.UP*1.1).round())
				atlas.blit_rect(im,Rect2i(c-Vector2i(32,32),Vector2i(64,64)),Vector2i(i%10,i/10)*64)
				seen+=1
		assert(seen==16)
		atlas.save_png(path+mode+".png")
	print("PROFILES DONE")
	quit()
