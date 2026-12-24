extends SceneTree
func _init():
	if DisplayServer.get_name()=="headless":
		push_error("This comparison requires a graphics device")
		quit(2)
		return
	call_deferred("run")

func capture():
	for frame in 8: await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run():
	var stage=preload("res://view/stage99.gd").new()
	root.add_child(stage)
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(2,3,5),Vector3.ZERO)
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation=Vector3(-.7,.64,0.)
	for i in 5:
		var x=(i-2)*1.3
		var col=["c86134","5991bc","ffd400","777777","42c85b"][i]
		stage.box(x,0,1,.8,.65,.5,col).rotation.y=.35
		stage.egg(x,0,0,.8,1.5,.45,col)
		stage.drum(x,0,-1.2,.4,1.2,col)
	var before=await capture()
	stage.batch_static()
	var after=await capture()
	var max_error=0.
	var total=0.
	var changed=0
	for y in before.get_height():
		for x in before.get_width():
			var diff=before.get_pixel(x,y)-after.get_pixel(x,y)
			var err=maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))
			if err>.01: changed+=1
			total+=err
			max_error=maxf(max_error,err)
	print("PARITY ",stage.get_child_count()," max ",max_error," mean ",total/(before.get_width()*before.get_height())," changed ",changed)
	var pixels=before.get_width()*before.get_height()
	if stage.get_child_count()!=3 or changed>pixels*.001 or max_error>.03:
		quit(1)
		return
	quit()
