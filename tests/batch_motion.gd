extends SceneTree

func _init():
	if DisplayServer.get_name()=="headless" or not OS.is_debug_build():
		push_error("Run with the Godot editor and a graphics device")
		quit(2)
		return
	call_deferred("run")

func run():
	var station=preload("res://view/station104.gd").new()
	root.add_child(station)
	var parts=[]
	for i in 5:
		var p=station.box(i,0,0,.2,.3,.4,station.W if i%2 else station.F)
		station.mark(p,"layer")
		parts.append(p)
	station.batch_static(parts)
	station.batch_motion()
	assert(station.animated_groups.size()==1)
	var data=station.animated_groups[0][0]
	for frame in 6:
		for i in parts.size():
			parts[i].visible=i>=frame
			parts[i].rotation.z=frame*.2
		station.sync_motion()
		assert(data.visible_instance_count==5-frame)
		for i in data.visible_instance_count:
			var source=parts[i+frame]
			assert(data.get_instance_transform(i).is_equal_approx(source.transform))
			var tint=source.material_override.albedo_color.srgb_to_linear()
			tint.a=.88
			assert(data.get_instance_custom_data(i).is_equal_approx(tint))
	var street=preload("res://view/neighborhood109.gd").new()
	var person=preload("res://view/citizen109.gd").new()
	var camera=Camera3D.new()
	station.add_child(camera)
	station.add_child(person)
	person.dress(1,5)
	street.people.append(person)
	street.bind_citizen(station,person)
	street.size_crowd()
	for frame in 5:
		person.stride(frame*.7,1.)
		person.position=Vector3(frame,0,0)
		person.visible=frame!=3
		camera.position.z=70. if frame==2 else 1.
		street.draw_crowd(camera)
		var seen={}
		for piece in person.render_parts:
			var batch=piece[1]
			if frame in [2,3]:
				assert(batch.data.visible_instance_count==0)
				continue
			var i=seen.get(batch,0)
			assert(i<batch.data.visible_instance_count)
			assert(batch.data.get_instance_transform(i).is_equal_approx(person.transform*piece[0].transform))
			seen[batch]=i+1
	print("BATCH MOTION OK")
	quit()
