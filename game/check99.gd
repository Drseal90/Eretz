extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	var f=h.rain89.net.food
	var t=f.tour
	h.rate=1
	t.toggle()
	assert(h.rate==0 and t.visible)
	for j in 2: await process_frame
	var start=f.market.total(f)
	var seen={}
	var count=0
	print("TEST size ",t.scale_box.size," control ",t.size," menu ",f.market.view_button.get_parent().get_combined_minimum_size())
	for i in t.data.rows.size():
		t.select_row(i)
		for j in t.data.rows[i].path.size():
			t.show_step(j)
			var key=t.data.rows[i].path[j]
			seen[key]=true
			count+=1
			for v in [0.,.2,.5,.79,.978]:
				t.stage.animate(v)
			assert(t.stage.get_child_count()>4 or key in ["cart","transfer","trade","foodrun","sail"])
		if i%3==0: await process_frame
	for k in f.craft.BOOK:
		assert(t.data.rows.any(func(r):return r.name==k))
	for site in f.Diet.HARVEST:
		for k in f.Diet.HARVEST[site]: assert(t.data.rows.any(func(r):return r.name==k))
	for site in f.Diet.RECIPES:
		for rec in f.Diet.RECIPES[site]: assert(t.data.rows.any(func(r):return r.name==rec[1]))
	assert(seen.size()==t.data.steps.size())
	assert(f.market.total(f)==start)
	t.close()
	assert(h.rate==1)
	print("TEST gallery ",t.data.rows.size()," scenes ",seen.size()," steps ",count)
	h.rate=0
	for j in 150:
		f.tick(h,.1,.1)
		h.rain89.update(h,.1)
	f.advance(h)
	print("TEST PASS ",f.market.total(f))
	quit()

