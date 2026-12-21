extends SceneTree
const Fauna=preload("res://view/fauna.gd")
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.92
	root.add_child(camera)
	root.msaa_3d=Viewport.MSAA_4X
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("e1d2b1")
	camera.environment=env
	for kind in [3,4,7]:
		var multi=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.use_colors=true
		multi.use_custom_data=true
		multi.mesh=Fauna.mesh(kind)
		multi.instance_count=1
		multi.set_instance_transform(0,Transform3D.IDENTITY)
		multi.set_instance_color(0,{3:Color(.98,.59,.21),4:Color(.15,.66,.69),7:Color(.74,.60,.44)}[kind])
		multi.set_instance_custom_data(0,Color(.0,.0,.0,1.))
		var node=MultiMeshInstance3D.new()
		node.multimesh=multi
		var mat=Fauna.material(kind)
		var shader=Shader.new()
		# Hold position and orientation for the macro camera only.
		shader.code=Fauna.SHADER.replace("fwd = normalize(fwd);","at=home; fwd=vec3(0.,0.,1.);")
		mat.shader=shader
		mat.set_shader_parameter("mode",kind)
		mat.set_shader_parameter("motion_clock",.17 if kind==3 else .02)
		node.material_override=mat
		root.add_child(node)
		var target=Vector3(0,.247,0) if kind==7 else Vector3(0,.037,-.075)
		camera.position=target+(Vector3(2.,.62,1.28) if kind==7 else Vector3(.87,2.,.54))
		camera.look_at(target)
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.save_png(folder.path_join("wild%d.png"%kind))
		node.queue_free()
	quit()
