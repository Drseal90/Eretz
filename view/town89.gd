extends RefCounted
const Coast = preload("res://view/quayside.gd")
const ROADS = [[23,38,28,38,3],[4,35,6,35,3],[4,31,8,31,3],[38,31,41,31,3],[6,16,8,16,3],[6,6,6,16,3],[6,6,7,6,3],[28,9,28,16,3],[24,9,34,9,3],[34,14,34,16,3],[37,16,43,16,3],[39,13,39,16,3],[23,44,33,44,3],[23,16,37,16,3],[23,31,38,31,3],[27,24,27,31,3],[37,16,37,31,3],[28,23,37,23,3],[27,27,37,27,3],[32,23,32,31,3],[8,16,23,16,3],[8,22,23,22,4],[13,16,13,27,3],[17,16,17,27,3],[8,27,23,27,3],[8,16,8,27,3],[23,16,23,31,3],[13,27,13,31,3],[17,27,17,31,3],[8,31,23,31,3],[8,31,8,35,3],[23,31,23,47,3],[6,35,26,35,3],[6,40,26,40,3],[6,35,6,40,3],[8,35,8,40,3],[14,35,14,40,3],[23,46,26,46,3]]
# x, северный край, уровень дома, поворот, план
const HOMES = [[24,17,2,2,0],[26,17,2,2,1],[5,17,3,1,1],[24,20,6,3,3],[19,11,7,0,1],
	[10,18,3,1,3],[18,18,5,3,4],
	[9,24,3,0,0],[14,24,4,0,1],[18,24,3,0,2],[21,24,2,1,4],
	[10,28,3,2,4],[14,28,4,2,3],[31,20,3,0,1],
	[28,24,2,2,0],[30,24,2,2,1],[33,24,2,2,2],[35,24,2,2,3],
	[28,29,2,0,3],[30,29,2,0,2],[28,21,2,0,1],[28,17,2,2,0],
	[15,17,2,1,2],[38,19,2,3,1],[15,19,2,1,2],[38,17,2,2,1],[39,32,2,2,2]]
static func build(h):
	var t=h.homes
	h.m.stock+=320
	for line in ROADS:
		var a=h.w.index_of(Vector2i(line[0],line[1]))
		var b=h.w.index_of(Vector2i(line[2],line[3]))
		for i in h.builder.elbow(h.w,a,b,false): Coast.clear_tile(h,h.w.cell_of(i))
		var q=h.builder.quote(h.m,a,b,line[4])
		if not h.builder.apply(h.m,q): push_error(str(line)+q.error)
	Coast.clear_tile(h,Vector2i(18,29))
	for x in range(9,15):
		for y in [41,42]: Coast.clear_tile(h,Vector2i(x,y))
	for x in range(14,17):
		for y in range(19,22): Coast.clear_tile(h,Vector2i(x,y))
	for x in range(33,38):
		for y in range(17,20): Coast.clear_tile(h,Vector2i(x,y))
	for site in preload("res://sim/water108.gd").WELLS:
		for x in range(-1,2):
			for y in range(-1,2): Coast.clear_tile(h,site+Vector2i(x,y))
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
		f.job=0 if c in [Vector2i(5,17),Vector2i(31,20)] else (c.x+c.y)%5
		if c==Vector2i(28,21): f.job=2
		if c==Vector2i(28,17): f.job=4
		if c.x>=28 and c.y in [24,29]: f.job=([0,3,1,2] if c.y==24 else [3,0,2,4])[[28,30,33,35].find(c.x)]
		f.note="Дом заселён"
	t.life.selected=Vector2i(14,24)
	h.builder.history.clear()
	h.m.dirty=true
	print("TOWN89 plots=",t.plots.size()," families=",t.life.families.size()," roads=",h.m.cells.size()," connected=",t.life.roads().size())
	assert(t.plots.size()==HOMES.size() and t.life.roads().size()==HOMES.size())
