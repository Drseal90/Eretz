extends SceneTree
var h
var t
var cam
var tag="52"
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 26: await process_frame
	h=current_scene.road_lab
	h.rate=0
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera
	var d=t.life
	var v=t.SITES[5]
	var b=t.SITES[2]
	var p=t.SITES[7]
	var e=InputEventKey.new()
	e.ctrl_pressed=true
	e.keycode=KEY_H
	e.pressed=true
	assert(h.handle(e))
	assert(t.level==10 and h.box.visible and d.tools.visible)
	d.choose_home(v)
	assert(d.links.size()>0 and d.movers.size()==3)
	assert(d.roads().size()==7)
	print("STREET OK ",d.links," props ",d.cached.size())
	await snap("Panel")
	for j in 5:
		d.change_trade(j)
		assert(d.families[v].job==j)
		d.tick()
	d.change_trade(3)
	for day in 6:
		h.m.next_day(0.)
		d.advance()
		d.tick()
	assert(d.families[v].sales>0)
	var buyers=0
	for f in d.families.values():
		if f.pots.size(): buyers+=1
	print("POTTERY ",buyers)
	assert(buyers>0)
	d.toggle_supply()
	for j in 6:
		h.m.next_day(0.)
		d.advance()
	d.tick()
	assert(d.families[v].scar and d.families[v].stock==0 and not t.nodes[v].get_node("Furnishings").visible)
	d.toggle_supply()
	d.advance()
	d.tick()
	assert(d.families[v].stock>0 and d.families[v].scar)
	print("TRADE CRISIS RECOVERY OK")
	d.reserve(1)
	assert(d.reserves.has(v) and d.reserved.size()==7)
	for i in d.reserved: assert(not h.m.net.has_point(i))
	var next=d.reserves[v]
	assert(t.check(next,1,null).error!="")
	h.slot="user://qa54.dat"
	h.save()
	var state=d.snapshot()
	d.release_selected()
	assert(d.reserved.is_empty())
	h.restore()
	assert(d.snapshot()==state and d.reserved.size()==7)
	print("SAVE RESTORE RESERVE OK")
	t.select(8)
	var q=t.plan(v)
	assert(q.error=="" and q.origin==next)
	d.offer(q)
	d.confirm.hide()
	d.accept_offer()
	assert(t.plots[next]==6 and d.families[next].job==5 and d.reserved.is_empty())
	h.undo_build()
	assert(t.plots[v]==5 and d.snapshot()==state)
	print("ESTATE AND UNDO OK")
	h.stats.get_parent().get_parent().get_parent().hide()
	current_scene._view_hint.hide()
	current_scene.set_process(false)
	h.land.set_process(false)
	tag="54"
	d.choose_home(p)
	d.restart_palace()
	for j in 6:
		h.elapsed=8.
		d.tick()
		assert(t.nodes[p].visible==(j>=3))
		await shot("Palace"+str(j),t.nodes[p].position+Vector3.UP*.85,6.3,15,30)
		d.advance()
	print("PALACE OK")
	quit()
func snap(id):
	for f in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://54-"+id+".png")
func shot(id,at,span,angle,tilt):
	cam.set_orthogonal(span,.1,150)
	var a=deg_to_rad(angle)
	var b=deg_to_rad(tilt)
	cam.global_position=at+32*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
	cam.look_at(at)
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png("user://"+tag+"-"+id+".png")
	print("SHOT ",id," ",pic.get_size()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


















