extends SceneTree
func _init(): call_deferred("run")
func run():
	var base=OS.get_environment("ERETZ_TEST_ROOT").replace("\\","/")
	if base=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(base+"/") or not OS.is_debug_build():
		quit(2)
		return
	change_scene_to_file("res://main.tscn")
	for i in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	h.first90=0.
	h.slot="audit-economy-116"
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var c=Vector2i(18,18)
	var p=f.houses[f.index_of(c)]
	p.cash=30000
	p.joy=100
	p.drink=p.water_target
	for v in p.civic: v.score=3
	p.civic[0].score=6
	assert(f.market.need(p,5)=="")
	for k in range(4,8):
		p.civic[k].score=0
		assert(f.market.need(p,5).contains(f.Civic.SERVICE[k]))
		p.civic[k].score=1
	p.civic[4].score=0
	p.civic[4].miss=8
	var uid=p.uid
	f.trade.consume(h)
	assert(h.homes.plots[c]==5)
	p.civic[4].miss=9
	f.trade.consume(h)
	for origin in h.homes.plots:
		if h.homes.life.families[origin].pantry.uid==uid:
			assert(h.homes.plots[origin]==4)
			print("PASS LOSS 127 ",f.trade.notice)
			quit()
			return
	assert(false)
