extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 32: await process_frame
	var h=current_scene.road_lab
	assert(h.ready_map)
	h.rate=0
	var t=h.homes
	var c=Vector2i.ZERO
	for i in h.w.terrain.size():
		var p=h.w.cell_of(i)
		if p.distance_to(Vector2i(10,8))<7 and t.check(p,7,null).error=="":
			c=p+Vector2i.ONE
			break
	assert(c!=Vector2i.ZERO)
	t.select(1)
	assert(t.plan(Vector2i.ZERO).error!="")
	t.apply(t.plan(c))
	assert(t.plan(c).error!="")
	assert(t.taken.size()==4)
	var origin=c-Vector2i.ONE
	for rank in [1,2]:
		var model=t.Model.new()
		model.build(rank,2)
		for part in model.get_children():
			var bounds=part.transform*part.get_aabb()
			assert(bounds.position.x>=-1 and bounds.end.x<=1)
			assert(bounds.position.z>=-1 and bounds.end.z<=1)
		model.free()
	# Two adjacent plots block expansion to either side.
	t.restore({c:2,c+Vector2i(2,0):1})
	t.select(8)
	var left=h.w.index_of(c+Vector2i.LEFT)
	h.m.jobs=[[left,4]]
	var denied=t.plan(c)
	assert(denied.error!="")
	t.apply(denied)
	assert(t.plots[c]==2 and t.taken.size()==8)
	h.m.jobs.clear()
	var alternate=t.plan(c)
	assert(alternate.error=="" and alternate.origin.x==c.x-1)
	t.restore({origin:1})
	t.select(8)
	var saved=t.plots.duplicate()
	var blocked=t.check(c-Vector2i.ONE,6,null)
	assert(blocked.error!="")
	t.apply(blocked)
	assert(t.plots==saved)
	for l in range(2,8):
		var q=t.plan(c)
		assert(q.error=="")
		t.apply(q)
		assert(t.taken.size()==[0,4,4,9,9,9,16,25][l])
		print("LEVEL ",l," ",t.taken.size())
	assert(t.plan(c).error!="")
	for i in t.taken: assert(not h.m.net.has_point(i))
	h.slot="user://housing_test.dat"
	h.save()
	t.select(9)
	t.apply(t.plan(c))
	assert(t.taken.is_empty())
	h.undo_build()
	assert(t.taken.size()==25)
	t.apply(t.plan(c))
	h.restore()
	assert(t.taken.size()==25)
	print("HOUSING OK")
	if DisplayServer.get_name()!="headless":
		h.land.focus(c+Vector2i.ONE,true)
		h.land.orbit.goal_dist=21.
		h.stats.get_parent().get_parent().get_parent().hide()
		current_scene._view_hint.hide()
		h.land.orbit.goal_tilt=deg_to_rad(38.)
		h.land.orbit.snap()
		for frame in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://housing.png")
	quit()


