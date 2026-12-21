extends SceneTree
const Trails=preload("res://sim/trails.gd")
func _init():
	var w=preload("res://tools/sea_stand.gd").make(true)
	var m=Trails.new()
	m.setup(w)
	var a=w.index_of(Vector2i(6,9))
	var b=w.index_of(Vector2i(18,9))
	assert(m.connect_trip(a,b))
	var p=m.lines[0].path
	for i in p: assert(w.terrain[i]!=7)
	for l in [1,2,3]:
		for k in [0,1,4,15][l]:
			for i in p: m.visit(i,10.)
		assert(m.level(a)==l)
	assert(w.has_road(w.cell_of(a)))
	assert(m.plan(p))
	while m.jobs: m.work()
	assert(m.level(a)==4)
	for d in 52: m.next_day(1.)
	assert(m.level(a)<4)
	for d in 90: m.next_day(0.)
	assert(m.level(a)==0 and not w.has_road(w.cell_of(a)))
	assert(m.bridge(Vector2i(64,12)))
	assert(not m.bridge(Vector2i(64,12)))
	assert(m.connect_trip(w.index_of(Vector2i(61,12)),w.index_of(Vector2i(73,12))))
	for line in m.lines: m.move(line,80.)
	assert(m.delivered>0)
	print("ROAD_TEST_OK ",p.size()," ",m.delivered)
	quit()


