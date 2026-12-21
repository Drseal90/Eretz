extends RefCounted
const SIDE=640
var items=[]
var rigs=0
func rig_count(land):
	var total=land.flock.get_child_count()
	for group in land.air_groups: total+=group.get_child_count()
	return total
var generation=-1
var folder=""
var worker=Thread.new()
var queue=Semaphore.new()
var lock=Mutex.new()
var pending=PackedByteArray()
var result=PackedByteArray()
var area=Vector3.ZERO
var submitted=Vector3.ZERO
var busy=false
var stop=false
var failed=false
var frames=0
var atlas:ImageTexture
var indirect:ImageTexture
var display:TextureRect
var guide:ImageTexture
var pending_lens=Vector3.ZERO
var lens=Vector3.ZERO
var pending_target=Vector3.ZERO
var focus=Vector3.ZERO
var inspect_paths=false
var meadow_count=0
var detailed_palms=0
var saved_mask=-1
var render_camera:Camera3D
var hybrid:ShaderMaterial
var requested_mode=3 if "--path-full" in OS.get_cmdline_user_args() else 2 if "--path-dlss" in OS.get_cmdline_user_args() else 0
var output_mode=-1
var received=-1
var gi_enabled=true
func label():
	if failed: return "RT резерв"
	if output_mode==3: return "PT · 1080p"
	if inspect_paths and output_mode>0: return "PT · свет без материалов Godot"
	if requested_mode==0: return "RTX GI" if active and gi_enabled else "RTX Live"
	if output_mode<1: return "PT…"
	return "PT · DLSS 4.5" if output_mode==2 else "PT · 540p"
func init_display(land):
	var layer=CanvasLayer.new()
	layer.layer=-1
	land.add_child(layer)
	display=TextureRect.new()
	layer.add_child(display)
	if land.weather: land.weather.path_display=display
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode=TextureRect.STRETCH_SCALE
	var material=ShaderMaterial.new()
	material.shader=preload("res://view/nature_light.gdshader")
	hybrid=material
	display.material=material
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.hide()
var pid=0
var age=0.
var last_time=0
var interval=0.
var active=false
var enabled=true

func surface(file,node,mesh,kind,idx=-1,sway=0.,transforms=PackedVector3Array()):
	if not mesh or mesh is ImmediateMesh or mesh is TorusMesh: return
	for s in mesh.get_surface_count():
		var a=mesh.surface_get_arrays(s)
		if a.is_empty() or a[0]==null: continue
		var p:PackedVector3Array=a[0]
		var uv=PackedVector2Array()
		var color=PackedColorArray()
		var indices=PackedInt32Array()
		if a[Mesh.ARRAY_INDEX]!=null: indices=a[Mesh.ARRAY_INDEX]
		if a[Mesh.ARRAY_TEX_UV]!=null: uv=a[Mesh.ARRAY_TEX_UV]
		if a[Mesh.ARRAY_COLOR]!=null: color=a[Mesh.ARRAY_COLOR]
		if p.is_empty() or (indices.is_empty() and p.size()%3!=0) or indices.size()%3!=0: continue
		uv.resize(p.size())
		color.resize(p.size())
		file.store_32(kind)
		file.store_32(p.size())
		file.store_32(indices.size())
		file.store_buffer(p.to_byte_array())
		file.store_buffer(uv.to_byte_array())
		file.store_buffer(color.to_byte_array())
		file.store_buffer(indices.to_byte_array())
		if kind in [7,8]:
			var normals=PackedVector3Array()
			if a[Mesh.ARRAY_NORMAL]!=null: normals=a[Mesh.ARRAY_NORMAL]
			normals.resize(p.size())
			file.store_buffer(normals.to_byte_array())
		if kind in [1,10]:
			file.store_32(transforms.size() >> 2)
			file.store_buffer(transforms.to_byte_array())
		items.append([node,kind,idx,sway])

func rig(file,n,kind):
	if n is MeshInstance3D:
		surface(file,n,n.mesh,kind)
	for child in n.get_children(): rig(file,child,kind)

func setup(land):
	generation=land.rtx.generation
	rigs=rig_count(land)
	folder=ProjectSettings.globalize_path(land.rtx.root+"-motion")
	var file=FileAccess.open(folder+".bin",FileAccess.WRITE)
	if not file: failed=true; return
	file.store_32(land.rtx.dims.x)
	file.store_32(land.rtx.dims.y)
	file.store_buffer(land.rtx.grid.to_byte_array())
	file.store_32(land._sea_field.w)
	file.store_32(land._sea_field.h)
	for key in ["shore","depth"]: file.store_buffer(land._sea_field[key].to_byte_array())
	# Inland water weight from the same field used by Sea3D.
	var freshwater=PackedFloat32Array()
	freshwater.resize(land._sea_field.w*land._sea_field.h)
	if land._sea_field.w>70:
		var field:Image=land._sea_field.image
		for j in field.get_height():
			for i in field.get_width(): freshwater[j*field.get_width()+i]=field.get_pixel(i,j).a
	file.store_buffer(freshwater.to_byte_array())
	# Same source art as the terrain material, fixed-size RGBA layers in the scene stream.
	for layer in ["sand","crag","karst","scree","sand_wet"]:
		var tex:Texture2D=land._land_mat.get_shader_parameter(layer)
		var art=tex.get_image() if tex else null
		if not art or art.is_empty():
			art=Image.create(512,512,false,Image.FORMAT_RGBA8)
			art.fill(Color(.65,.65,.65))
			push_warning("Missing PT layer "+layer)
		if art.is_compressed(): art.decompress()
		art.clear_mipmaps()
		art.convert(Image.FORMAT_RGBA8)
		art.resize(512,512,Image.INTERPOLATE_LANCZOS)
		file.store_buffer(art.get_data())
	var pebble=SphereMesh.new()
	pebble.radial_segments=8
	pebble.rings=3
	pebble.radius=1.
	pebble.height=2.
	for n in land._land.get_children():
		if n is MultiMeshInstance3D and not n.is_queued_for_deletion() and str(n.name).begins_with("RiverPebbles"):
			for k in n.multimesh.instance_count: surface(file,n,pebble,9,k)
	for n in land._stones.get_children():
		if n is MultiMeshInstance3D and not n.is_queued_for_deletion():
			for k in n.multimesh.instance_count:
				surface(file,n,n.multimesh.mesh,9,k)
	for n in land._land.get_children():
		if n is MeshInstance3D and not n.is_queued_for_deletion() and n.material_override==land._land_mat:
			surface(file,n,n.mesh,8 if n.name=="CoastalCliffs" else 7)
	meadow_count=0
	detailed_palms=0
	for n in land._fauna.get_children():
		if not n is MultiMeshInstance3D or n.is_queued_for_deletion(): continue
		var species=n.get_meta("fauna",-1)
		if species in [3,4,5]:
			for j in n.multimesh.instance_count:
				surface(file,n,n.multimesh.mesh,species+9,j)
	if is_instance_valid(land.riparian):
		var reeds=land.riparian.plants
		surface(file,reeds,reeds.mesh,2)
		for bird in land.riparian.life.birds: rig(file,bird[0],3)
		for f in land.riparian.life.fish: surface(file,f[0],f[0].mesh,11)
		for dart in land.riparian.life.darts: rig(file,dart[0],15)
	rig(file,land.flock,3)
	for group in land.air_groups: rig(file,group,6)
	for species in land._herd_nodes:
		var n=land._herd_nodes[species][0]
		for i in n.multimesh.instance_count:
			surface(file,n,n.multimesh.mesh,4 if species==8 else 5,i)
	# Keep the full-resolution instance batches last in the Vulkan stream.
	for group in [land._plants,land._grass]:
		var grass=group==land._grass
		var batches={}
		for node in group.get_children():
			if not node is MultiMeshInstance3D or node.is_queued_for_deletion() or node.get_meta("far",false): continue
			var multi=node.multimesh
			var mesh=multi.mesh
			if not multi.instance_count: continue
			if grass: meadow_count+=multi.instance_count
			elif node.get_meta("flora",[""])[0]=="palm": detailed_palms+=multi.instance_count
			if not batches.has(mesh):
				var sway=null if grass else node.material_override.get_shader_parameter("sway")
				batches[mesh]=[PackedVector3Array(),sway.x if sway is Vector3 else .086]
			var poses=batches[mesh][0]
			for i in multi.instance_count:
				var tr=node.transform*multi.get_instance_transform(i)
				poses.append_array(PackedVector3Array([tr.basis.x,tr.basis.y,tr.basis.z,tr.origin]))
		for mesh in batches:
			surface(file,group,mesh,10 if grass else 1,-1,batches[mesh][1],batches[mesh][0])
	file.close()
	if items.is_empty(): failed=true; return
	if worker.start(pump)!=OK: failed=true

func pump():
	var args=PackedStringArray([folder+".bin",ProjectSettings.globalize_path("res://rtx/live.spv"),"stream",folder+".log"])
	var proc=OS.execute_with_pipe(ProjectSettings.globalize_path("res://rtx/eretz-live.exe"),args,true)
	if proc.is_empty(): return
	pid=proc.pid
	var pipe:FileAccess=proc.stdio
	while true:
		queue.wait()
		lock.lock()
		var packet=pending
		var exit_now=stop
		lock.unlock()
		if exit_now: break
		pipe.store_buffer(packet)
		var code=pipe.get_32()
		if code<0 or code>3: break
		var length=[SIDE*SIDE*5,960*540*8,(1920*1080+960*540)*4,1920*1080*4][code]
		var data=PackedByteArray()
		while data.size()<length:
			var part=pipe.get_buffer(length-data.size())
			if part.is_empty(): break
			if data.is_empty(): data=part
			else: data.append_array(part)
		if data.size()!=length: break
		lock.lock()
		received=code
		result=data
		lock.unlock()
	pipe.close()

func restore_camera():
	if saved_mask>=0 and is_instance_valid(render_camera): render_camera.cull_mask=saved_mask
	saved_mask=-1

func close():
	restore_camera()
	if worker.is_started():
		lock.lock()
		stop=true
		lock.unlock()
		queue.post()
		worker.wait_to_finish()
	if folder!="" and FileAccess.file_exists(folder+".bin"): DirAccess.remove_absolute(folder+".bin")
	items.clear()
	worker=Thread.new()
	stop=false
	failed=false
	busy=false
	pending.clear()
	result.clear()
	queue=Semaphore.new()
	atlas=null
	indirect=null
	output_mode=-1
	if display:
		display.hide()
		display.texture=null
		hybrid.set_shader_parameter("guide",null)
	guide=null
	active=false
	generation=-1

func update(land,dt):
	if DisplayServer.get_name()=="headless": return
	restore_camera()
	if not display: init_display(land)
	display.hide()
	age+=dt
	active=false
	if generation>=0 and (generation!=land.rtx.generation or rigs!=rig_count(land)): close()
	if not enabled or not land.trace_enabled or not land.rtx.enabled or not land.rtx.ready or failed: return
	if generation<0: setup(land)
	if not worker.is_started() or not worker.is_alive():
		failed=true
		push_warning("Live RT stopped: "+folder+".log")
		return
	lock.lock()
	var pixels=result
	var code=received
	result=PackedByteArray()
	lock.unlock()
	if not pixels.is_empty():
		if code!=output_mode and land.weather: land.weather.queue_redraw()
		output_mode=code
		if code==0:
			var image=Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,pixels.slice(0,SIDE*SIDE*4))
			if not atlas: atlas=ImageTexture.create_from_image(image)
			else: atlas.update(image)
			var gi=Image.create_from_data(320,320,false,Image.FORMAT_RGBA8,pixels.slice(SIDE*SIDE*4))
			if not indirect: indirect=ImageTexture.create_from_image(gi)
			else: indirect.update(gi)
		else:
			var factor=2 if code>=2 else 1
			var boundary=960*540*4*factor*factor
			if code!=3:
				var ref=Image.create_from_data(960,540,false,Image.FORMAT_RGBA8,pixels.slice(boundary))
				if not guide: guide=ImageTexture.create_from_image(ref)
				else: guide.update(ref)
				hybrid.set_shader_parameter("guide",guide)
			lens=pending_lens
			focus=pending_target
			pixels.resize(boundary)
			var img=Image.create_from_data(960*factor,540*factor,false,Image.FORMAT_RGBA8,pixels)
			if not display.texture or display.texture.get_width()!=img.get_width(): display.texture=ImageTexture.create_from_image(img)
			else: display.texture.update(img)
		area=submitted
		busy=false
		frames+=1
		var now=Time.get_ticks_usec()
		if last_time: interval=(now-last_time)/1000.
		last_time=now
		age=0.
	var center=land.orbit.target
	var span=clampf(land.orbit.dist*1.45,7.,85.)
	display.visible=output_mode>0 and requested_mode>0
	active=output_mode==0 and atlas!=null and age<.4 and Vector2(area.x-center.x,area.y-center.z).length()<span*.18
	var cam=land.camera
	var extent=cam.size*.5 if land.orbit.iso else tan(deg_to_rad(cam.fov)*.5)*cam.global_position.distance_to(center)
	var angle=cam.global_basis.z
	var aspect=land.get_viewport().get_visible_rect().size.aspect()
	if display.visible and output_mode==3:
		display.material=null
		render_camera=cam
		saved_mask=cam.cull_mask
		cam.cull_mask=0
	elif display.visible:
		display.material=hybrid
		var relative=center-focus
		var xy=Vector2(cam.global_basis.x.dot(relative),-cam.global_basis.y.dot(relative))
		var offset=xy*Vector2(9./16.,1.)/(2.*maxf(lens.x,.01))
		var motion=offset.length()+Vector2(angle.x-lens.y,angle.z-lens.z).length()
		var confidence=(1.-smoothstep(.006,.075,motion))*(1.-smoothstep(.12,.38,age))
		hybrid.set_shader_parameter("projection_scale",Vector2(aspect*9./16.,1.)*extent/maxf(lens.x,.01))
		hybrid.set_shader_parameter("shift",offset)
		hybrid.set_shader_parameter("strength",confidence*.88)
		hybrid.set_shader_parameter("storm",land.weather.dust() if land.weather else 0.)
		hybrid.set_shader_parameter("inspect_paths",inspect_paths)
	if busy: return
	pending_lens=Vector3(extent,angle.x,angle.z)
	pending_target=center
	submitted=Vector3(center.x,center.z,span)
	var eye=land.camera.global_position
	if land.orbit.iso: eye=land.camera.global_basis.z
	var sun=land.sun_from()
	var wind=land.wind.dir()*land.wind.power
	var t=land.riparian.clock if is_instance_valid(land.riparian) else land.motion.time
	var data=PackedFloat32Array([eye.x,eye.y,eye.z,sun.x,sun.y,sun.z,center.x,center.z,span,wind.x,wind.y,0.,0.,0.,0.,0.,0.,land._sea_level+.004,t,float(land.orbit.iso)])
	var camera=land.camera
	var eye_world=camera.global_position
	var right=camera.global_basis.x
	var up=camera.global_basis.y
	var ahead=-camera.global_basis.z
	var scale=camera.size*.5 if land.orbit.iso else tan(deg_to_rad(camera.fov)*.5)
	data.append_array(PackedFloat32Array([eye_world.x,eye_world.y,eye_world.z,right.x,right.y,right.z,up.x,up.y,up.z,ahead.x,ahead.y,ahead.z,scale,land.saturation,land.weather.rain() if land.weather else 0.,float(requested_mode)]))
	data.resize(64)
	data[55]=float(land.nature_paused)
	if requested_mode==3:
		data[55]=2. if land._land_mat.get_shader_parameter("mixed_cliffs") else (1. if land._land_mat.get_shader_parameter("red_cliffs") else 0.)
	data[56]=land.motion.wind.x
	data[57]=land.motion.wind.y
	data[58]=land.motion.time
	data[59]=land.canopy.time
	data[60]=land.weather.dust() if land.weather else 0.
	data[62]=land.rock_wet
	data[63]=land.canopy.sway
	for entry in items:
		var n=entry[0]
		var kind=entry[1]
		var idx=entry[2]
		var tr=Transform3D.IDENTITY
		var pose=Color(entry[3],0.,0.,1.)
		if is_instance_valid(n) and n.is_visible_in_tree():
			tr=n.global_transform
			if kind==11:
				var mat=n.material_override
				pose=Color(mat.get_shader_parameter("beat"),mat.get_shader_parameter("strength"),0.)
				if mat.get_shader_parameter("clarity")<.04: tr.basis=Basis.IDENTITY.scaled(Vector3.ZERO)
			if idx>=0:
				tr=tr*n.multimesh.get_instance_transform(idx)
				if kind>=12 and kind<=14:
					pose=n.multimesh.get_instance_custom_data(idx)
					var share=n.material_override.get_shader_parameter("share")
					var show=n.material_override.get_shader_parameter("habitat")
					if not show or fposmod(pose.r*7.13+pose.a*3.71,1.)>float(share):
						tr.basis=Basis.IDENTITY.scaled(Vector3.ZERO)
					else:
						# The insect shader needs a fourth seed. Its basis is reconstructed in Vulkan.
						tr.basis.x.z=pose.a
				if kind==4 or kind==5:
					pose=n.multimesh.get_instance_custom_data(idx)
					tr.basis=tr.basis.scaled(Vector3.ONE*(pose.a if kind!=5 or land.ridges else 0.))
		else:
			tr.origin=Vector3(-1000.,-500.,-1000.)
			tr.basis=Basis.IDENTITY.scaled(Vector3.ZERO)
		var x=tr.basis.x
		var y=tr.basis.y
		var z=tr.basis.z
		var p=tr.origin
		data.append_array(PackedFloat32Array([x.x,x.y,x.z,y.x,y.y,y.z,z.x,z.y,z.z,p.x,p.y,p.z,kind,pose.r,pose.g,pose.b]))
	lock.lock()
	pending=data.to_byte_array()
	lock.unlock()
	busy=true
	queue.post()

func bind(mat):
	mat.set_shader_parameter("live_on",active)
	if active:
		mat.set_shader_parameter("live_area",area)
		mat.set_shader_parameter("live_atlas",atlas)
		mat.set_shader_parameter("dynamic_gi",gi_enabled)
		mat.set_shader_parameter("gi_atlas",indirect)