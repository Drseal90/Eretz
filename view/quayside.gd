extends RefCounted
# West edge, exclusive south edge, rank and quarter turns towards the street.
const City=preload("res://view/city58.gd")
const LOTS=[
	[3,16,2,0],[6,16,3,0],[17,16,7,0],[24,16,6,0],[29,16,5,0],
	[3,21,4,3],[7,19,2,2],[10,22,3,0],
	[18,20,5,3],[22,22,4,1],[26,22,6,3],[31,22,2,3],
	[5,27,2,3],[8,27,3,0],[11,28,2,0],
	[16,27,4,0],[20,27,3,3],[24,26,2,0],
	[8,31,1,3],[11,31,2,2],[14,31,3,0],[18,31,1,1],
	# Two pairs, opposite entrances on rows 32 and 39, joined along z=36.
	[10,36,4,2],[13,36,5,2],[10,39,5,0],[13,39,4,0],
	[5,31,2,1],[4,35,3,1],[4,39,4,0],
	[8,43,3,2],[11,42,2,2],[16,42,1,2],[18,44,2,1],
	[18,36,2,1],[22,31,3,0],[27,31,2,0],[30,30,3,0],
	[23,35,3,0],[27,34,2,2],[18,42,1,1]]
const STREETS=[
	[3,16,31,16,4],[15,16,25,16,5],
	[2,21,8,21,3],[8,21,8,22,3],[8,22,25,22,3],
	[13,16,13,22,3],[17,16,17,22,4],[2,16,2,21,3],
	[25,16,25,23,3],[25,23,32,23,3],
	[30,16,30,17,3],[30,17,31,17,3],[31,17,31,19,3],
	[31,19,30,19,3],[30,19,30,23,3],
	[4,21,4,23,3],[4,23,3,23,3],[3,23,3,25,3],[3,25,4,25,3],[4,25,4,27,3],
	[4,27,10,27,3],[10,27,10,28,3],[10,28,13,28,3],[13,28,13,27,3],
	[13,27,23,27,3],[23,27,23,26,3],[23,26,27,26,3],
	[14,22,14,27,3],[19,22,19,27,3],[23,22,23,26,3],
	[7,27,7,31,3],[7,31,10,31,3],[10,31,10,32,3],[10,32,13,32,3],
	[13,32,13,31,3],[13,31,20,31,3],[17,27,17,31,3],[20,27,20,33,3],
	[13,32,17,32,3],[7,31,7,35,3],[7,35,8,35,3],[8,35,8,39,3],
	[17,31,17,39,3],[4,39,20,39,4],[20,33,20,44,3],
	[20,31,29,31,3],[29,31,29,30,3],[29,30,33,30,3],
	[32,23,33,23,3],[33,23,33,30,3],[26,26,26,31,3],
	[20,35,26,35,3],[26,31,26,35,3],[20,37,24,37,3]]
const PALMS=[Vector2i(3,32),Vector2i(9,33),Vector2i(16,38),Vector2i(7,41),Vector2i(15,42),Vector2i(21,36),Vector2i(25,37),Vector2i(29,28),Vector2i(30,32),Vector2i(30,24),Vector2i(2,12),Vector2i(16,12),Vector2i(22,13),Vector2i(28,14),Vector2i(12,13),Vector2i(14,18),Vector2i(16,18),Vector2i(2,24),Vector2i(11,23),Vector2i(28,23),Vector2i(6,29),Vector2i(22,30),Vector2i(22,29)]
const OLIVES=[Vector2i(7,36),Vector2i(3,38),Vector2i(9,37),Vector2i(16,33),Vector2i(18,38),Vector2i(11,41),Vector2i(14,44),Vector2i(19,40),Vector2i(22,33),Vector2i(25,29),Vector2i(28,35),Vector2i(24,36),Vector2i(32,31),Vector2i(26,24),Vector2i(30,26),Vector2i(5,13),Vector2i(9,15),Vector2i(14,15),Vector2i(23,14),Vector2i(32,15),Vector2i(2,18),Vector2i(6,18),Vector2i(9,18),Vector2i(12,17),Vector2i(16,17),Vector2i(21,18),Vector2i(28,17),Vector2i(31,18),Vector2i(4,24),Vector2i(8,23),Vector2i(11,25),Vector2i(15,24),Vector2i(20,23),Vector2i(24,24),Vector2i(7,25),Vector2i(10,30),Vector2i(13,29),Vector2i(19,28),Vector2i(5,30),Vector2i(25,28),Vector2i(9,32),Vector2i(17,32)]
static func species(x,y,normal):
	var c=Vector2i(x,y)
	if c in City.TREES: return ["palm" if (x+y)%3 else "olive"]
	if c in PALMS: return ["palm"]
	if c in OLIVES: return ["olive"]
	if x<1 or x>80 or y<5 or y>61: return normal
	var r=posmod(hash(c),100)
	for q in PALMS+OLIVES+City.TREES:
		if q.distance_squared_to(c)<=2 and r<66: return ["oleander" if r%3==0 else "sage"]
	if y>26 and r<9: return ["burnet"]
	return normal
static func turf(w,spots,variants):
	var rng=RandomNumberGenerator.new()
	rng.seed=59385
	for c in PALMS+OLIVES+City.TREES:
		for j in 57:
			var p=Vector2(c)+Vector2(.5,.5)+Vector2.from_angle(j*2.39996)*rng.randf_range(.05,1.31)
			if w.terrain_at(Vector2i(p))==0:
				spots.append([p,rng.randf_range(.24,.66),rng.randf()*TAU,rng.randi_range(0,variants-1),rng.randf()])
static func clear_tile(h,c):
	var i=h.w.index_of(c)
	if h.clearing.eligible(i): h.clearing.set_cleared(i,true)
static func plant_district(t,h):
	# Additional starting materials for the pre-built southern streets.
	h.m.stock+=100
	for road in STREETS:
		var a=h.w.index_of(Vector2i(road[0],road[1]))
		var b=h.w.index_of(Vector2i(road[2],road[3]))
		for i in h.builder.elbow(h.w,a,b,false): clear_tile(h,h.w.cell_of(i))
		var q=h.builder.quote(h.m,a,b,road[4])
		if not h.builder.apply(h.m,q): push_error("Street "+str(road)+" "+q.error)
	for x in range(14,17):
		for y in range(19,22): clear_tile(h,Vector2i(x,y))
	for p in preload("res://view/bazaar.gd").sites(): clear_tile(h,p)
	for j in LOTS.size():
		var address=LOTS[j]
		var l=address[2]
		var c=Vector2i(address[0],address[1]-t.size(l))
		var q=t.check(c,l,null)
		if q.error!="":
			push_error("Plot "+str(c)+" "+q.error)
			continue
		q.turn=address[3]
		if c in t.Plans.SHOWCASE:
			var code=t.Plans.SHOWCASE[c]
			assert(q.rank==code/100)
			q.plan=code%100-1
		t.put(q)
		var f=t.life.families[c]
		f.age=7+j%8
		f.stock=3+j%3
		f.goods=3
		if l<6: f.job=[1,0,2,3,4][(j+address[1])%5]
		f.note="Дом заселён"
		if j in [6,9,13,16,20,27,37]:
			f.gather=true
			clear_tile(h,c+Vector2i(-1,t.size(l)-1))
	City.plant(t,h)
	t.life.selected=Vector2i(18,17)
	h.builder.history.clear()
	h.m.dirty=true
	h.hint.text="Прибрежный квартал · Ctrl+H — семьи"




static func shared_space(life):
	var h=life.h
	City.courtyards(life)
	var count=0
	for c in life.families:
		if c.distance_to(Vector2i(15,20))<9: count+=1
	if count<3: return
	for x in range(14,17):
		for y in range(19,22):
			var idx=h.w.index_of(Vector2i(x,y))
			if not h.m.net.has_point(idx) or h.m.level(idx)>0 or idx in h.trees: return
			for line in h.m.lines:
				if idx in line.path: return
	var origin=h.ground(h.w.index_of(Vector2i(15,20)))
	life.prop("well","well_square",[],origin)
	life.walk("water",origin+Vector3(-1.918,0,.512),origin+Vector3(-.527,.031,.407),life.Props.FLAX,false)
	life.walk("cloth",origin+Vector3(1.943,0,1.117),origin+Vector3(.397,.025,.578),life.Props.RED,false)
	life.walk("child",origin+Vector3(-.117,0,1.99),origin+Vector3(-.039,.03,.684),life.Props.REED,false)
