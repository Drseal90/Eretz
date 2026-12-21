extends RefCounted
const Solar=preload("res://view/daylight.gd")
const BIN="res://rtx/eretz-rt.exe"
const CS="res://rtx/trace.spv"
var pid=-1
var requested=false
var enabled=true
var ready=false
var status="Ожидание"
var direct:ImageTexture
var indirect:ImageTexture
var grid:PackedFloat32Array
var dims=Vector2i.ZERO
var root="user://light-"+str(OS.get_process_id())
var generation=0
var keys=[]
func refresh():
	requested=true
	ready=false
func batch(f,mesh,transforms):
	if mesh==null or transforms.is_empty(): return
	for s in mesh.get_surface_count():
		var a=mesh.surface_get_arrays(s)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		if v.is_empty(): continue
		var indices=PackedInt32Array()
		if a[Mesh.ARRAY_INDEX]!=null: indices=a[Mesh.ARRAY_INDEX]
		f.store_32(v.size())
		f.store_32(indices.size())
		f.store_32(transforms.size()/4)
		f.store_buffer(v.to_byte_array())
		f.store_buffer(indices.to_byte_array())
		f.store_buffer(transforms.to_byte_array())
func export_scene(land):
	var f=FileAccess.open(root+".scene",FileAccess.WRITE)
	if not f: return false
	f.store_32(dims.x)
	f.store_32(dims.y)
	f.store_float(land.world.width)
	f.store_float(land.world.height)
	f.store_float(land._sea_level+.004)
	var solar=Solar.new()
	keys.clear()
	for k in 3:
		solar.advance(0.,k)
		var sun=solar.sun.normalized()
		keys.append(sun)
		f.store_buffer(PackedVector3Array([sun]).to_byte_array())
	f.store_buffer(grid.to_byte_array())
	var meshes={}
	for group in [land._plants,land._stones]:
		if not group.visible: continue
		for node in group.get_children():
			if node.is_queued_for_deletion() or not node is MultiMeshInstance3D: continue
			if group==land._plants and node.visibility_range_end>0.: continue
			var m=node.multimesh
			if not meshes.has(m.mesh): meshes[m.mesh]=PackedVector3Array()
			var xforms:PackedVector3Array=meshes[m.mesh]
			for i in m.instance_count:
				var tr=node.transform*m.get_instance_transform(i)
				xforms.append(tr.basis.x)
				xforms.append(tr.basis.y)
				xforms.append(tr.basis.z)
				xforms.append(tr.origin)
	for mesh in meshes: batch(f,mesh,meshes[mesh])
	var identity=PackedVector3Array([Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.ZERO])
	if is_instance_valid(land.riparian) and land.gardens: batch(f,land.riparian.plants.mesh,identity)
	for node in land._land.get_children():
		if node is MeshInstance3D and not node.is_queued_for_deletion() and node.name=="CoastalCliffs": batch(f,node.mesh,identity)
	f.store_32(0)
	f.close()
	return true
func update(land):
	if pid>0:
		if OS.is_process_running(pid): return
		pid=-1
		if not requested: consume()
		for suffix in [".scene",".light"]:
			if FileAccess.file_exists(root+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(root+suffix))
	if not requested or not enabled or not land.trace_enabled or grid.is_empty(): return
	requested=false
	if OS.get_name()!="Windows" or DisplayServer.get_name()=="headless" or not FileAccess.file_exists(BIN) or not FileAccess.file_exists(CS):
		status="Резерв"
		return
	generation+=1
	root="user://light-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	if not export_scene(land):
		status="Ошибка экспорта"
		return
	var args=PackedStringArray()
	for file in [root+".scene",CS,root+".light",root+".log"]:
		args.append(ProjectSettings.globalize_path(file))
	pid=OS.create_process(ProjectSettings.globalize_path(BIN),args,false)
	status="Расчёт" if pid>0 else "Резерв"
func consume():
	var log=FileAccess.get_file_as_string(root+".log")
	print("ERETZ RTX ",log)
	var size=(dims-Vector2i.ONE)*3
	var length=size.x*size.y*4
	if not log.strip_edges().ends_with("OK"):
		status="Резерв"
		return
	var data=FileAccess.get_file_as_bytes(root+".light")
	if data.size()!=length*2:
		status="Резерв"
		return
	direct=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,data.slice(0,length)))
	indirect=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,data.slice(length)))
	ready=true
	status="RTX"
func bind(mat,sun,tracing):
	var use=enabled and ready and tracing
	mat.set_shader_parameter("hw_ready",use)
	if not use: return
	var weights=Vector3.ZERO
	var best=0.
	for i in 3:
		var d=maxf(0.,keys[i].dot(sun.normalized()))
		best=maxf(best,d)
		weights[i]=pow(d,16.)
	mat.set_shader_parameter("hw_world",Vector2(dims-Vector2i.ONE)/5.)
	mat.set_shader_parameter("hw_weights",weights/maxf(.00001,weights.x+weights.y+weights.z))
	mat.set_shader_parameter("hw_match",smoothstep(.76,.995,best))
	mat.set_shader_parameter("hw_direct",direct)
	mat.set_shader_parameter("hw_bounce",indirect)
