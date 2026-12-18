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
	var path=ProjectSettings.globalize_path("user://isolated80/")
	DirAccess.make_dir_recursive_absolute(path)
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
	var groups=[]
	for code in keys:
		var inserted=false
		var n=t.nodes[targets[code]]
		for group in groups:
			var ok=true
			for other in group:
				if n.position.distance_to(t.nodes[targets[other]].position)<12.: ok=false
			if ok:
				group.append(code)
				inserted=true
				break
		if not inserted: groups.append([code])
	var colored=StandardMaterial3D.new()
	colored.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	colored.albedo_color=Color.MAGENTA
	var csv=FileAccess.open(path+"visibility.csv",FileAccess.WRITE)
	csv.store_line("view,code,visible,isolated")
	sun.global_transform=h.land._sun.global_transform
	sun.light_energy=.476
	for a in 3:
		o.tilt=deg_to_rad([34.,38.,76.][a])
		o.yaw=deg_to_rad([-73.,107.,17.][a])
		h.land._sync_camera()
		t.update_range(true)
		var px=root.size.y/cam.size
		eye.set_orthogonal(480./px,.1,250.)
		eye.transform=Transform3D(cam.global_basis,cam.global_basis.z*100.)
		var back=Vector3(eye.basis.z.x,0,eye.basis.z.z).normalized()
		var points={}
		for i in keys.size():
			var n=t.nodes[targets[keys[i]]]
			var lift=[0.,.34,.38,.49,.8,.93,1.,1.15][n.rank]
			var pt=cam.unproject_position(n.global_position+Vector3.UP*lift)
			points[keys[i]]=Vector2i(pt.round())
			var delta=pt-pt.round()
			houses[i].basis=n.global_basis*n.reduced[1].basis
			houses[i].position=(eye.basis.x*((i%10-4.5)*80.+delta.x)+back*((i/10-2.5)*80.+delta.y)/sin(o.tilt))/px-Vector3.UP*lift
			houses[i].material_override=n.reduced[1].material_override
		for j in 3: await process_frame
		await RenderingServer.frame_post_draw
		var im=vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var sheet=Image.create(768,448,false,Image.FORMAT_RGB8)
		sheet.fill(Color("28201c"))
		for i in keys.size():
			sheet.blit_rect(im,Rect2i(Vector2i(i%10,i/10)*80+Vector2i(9,9),Vector2i(62,62)),Vector2i(keys[i]%100-1,keys[i]/100-1)*64+Vector2i.ONE)
			houses[i].material_override=colored
		sheet.save_png(path+"iso%d.png"%a)
		for group in groups:
			for code in group: t.nodes[targets[code]].reduced[1].material_override=colored
			for n in 2: await process_frame
			await RenderingServer.frame_post_draw
			var city=root.get_texture().get_image()
			var alone=vp.get_texture().get_image()
			for code in group:
				var i=keys.find(code)
				var ctr=Vector2i(i%10,i/10)*80+Vector2i(40,40)
				var visible=0
				var full=0
				for x in range(-31,31):
					for y in range(-31,31):
						var p=Vector2i(x,y)
						var m=alone.get_pixelv(ctr+p)
						if m.r>.62 and m.b>.62 and m.g<.4:
							full+=1
							var c=city.get_pixelv(points[code]+p)
							if c.r>.62 and c.b>.62 and c.g<.4: visible+=1
				assert(full>10)
				csv.store_line("%d,%d,%d,%d"%[a,code,visible,full])
			t.update_range(true)
	csv.close()
	print("ISOLATED DONE")
	quit()




