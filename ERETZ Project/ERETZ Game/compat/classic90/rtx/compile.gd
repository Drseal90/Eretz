extends SceneTree
func _init():
	var rd=RenderingServer.create_local_rendering_device()
	if not rd: quit(2); return
	var s=RDShaderSource.new()
	s.source_compute=FileAccess.get_file_as_string("res://rtx/trace.comp")
	var out=rd.shader_compile_spirv_from_source(s,false)
	print(out.compile_error_compute)
	if not out.bytecode_compute.size(): rd.free(); quit(1); return
	var f=FileAccess.open("res://rtx/trace.spv",FileAccess.WRITE)
	f.store_buffer(out.bytecode_compute)
	print("SPIRV ",out.bytecode_compute.size())
	rd.free()
	quit()