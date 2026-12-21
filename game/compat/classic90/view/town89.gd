extends RefCounted
const Coast = preload("res://view/quayside.gd")
const ROADS = [[8,16,23,16,3],[8,22,23,22,4],[13,16,13,27,3],[17,16,17,27,3],[8,27,23,27,3],[8,16,8,27,3],[23,16,23,27,3]]
# x, северный край, уровень дома, поворот, план
const HOMES = [[5,17,3,1,1],[24,20,6,3,3],[19,11,7,0,1],
	[10,18,3,1,3],[18,18,5,3,4],
	[9,24,3,0,0],[14,24,4,0,1],[18,24,3,0,2],[21,24,2,1,4],
	[10,28,3,2,4],[14,28,4,2,3],[19,28,3,2,1]]
static func build(h):
	var t=h.homes
	h.m.stock+=100
	for line in ROADS:
		var a=h.w.index_of(Vector2i(line[0],line[1]))
		var b=h.w.index_of(Vector2i(line[2],line[3]))
		for i in h.builder.elbow(h.w,a,b,false): Coast.clear_tile(h,h.w.cell_of(i))
		var q=h.builder.quote(h.m,a,b,line[4])
		if not h.builder.apply(h.m,q): push_error(str(line)+q.error)
	for x in range(14,17):
		for y in range(19,22): Coast.clear_tile(h,Vector2i(x,y))
	for item in HOMES:
		var c=Vector2i(item[0],item[1])
		var q=t.check(c,item[2],null)
		if q.error!="":
			push_error(str(c)+q.error)
			continue
		q.turn=item[3]
		q.plan=item[4]
		t.put(q)
		var f=t.life.families[c]
		f.age=10
		f.stock=5
		f.goods=3
		f.job=(c.x+c.y)%5
		f.note="Дом заселён"
	t.life.selected=Vector2i(14,24)
	h.builder.history.clear()
	h.m.dirty=true
	print("TOWN89 plots=",t.plots.size()," families=",t.life.families.size()," roads=",h.m.cells.size()," connected=",t.life.roads().size())
	assert(t.plots.size()==HOMES.size() and t.life.roads().size()==HOMES.size())
