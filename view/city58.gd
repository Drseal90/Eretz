extends RefCounted
# Polylines through the foothills, the two banks, southern coast and island.
const LANES=[
	[[31,16],[42,16],[42,22],[60,22],[60,12],[62,12]],
	[[33,23],[33,22],[34,22],[42,22]],
	[[33,29],[40,29],[40,30],[43,30],[43,29],[44,29],[60,29],[60,22]],
	[[33,30],[33,36],[40,36],[40,37],[44,37],[44,36],[60,36],[60,29]],
	[[40,22],[40,26],[41,26],[41,30]],[[40,30],[40,36]],
	[[44,22],[44,29]],[[43,30],[43,33],[43,37]],
	[[51,22],[51,23],[52,23],[52,25],[51,25],[51,29],[51,32],[50,32],[50,36]],
	[[55,22],[55,25],[54,25],[54,29],[54,36]],
	[[60,21],[67,21]],[[66,12],[76,12],[76,21],[71,21]],
	[[73,12],[73,9],[79,9]],[[74,21],[74,29],[72,29],[72,35]],
	[[60,29],[56,29],[56,39],[57,39],[57,48],[54,48]],
	[[60,12],[58,12],[58,18],[53,18],[53,21],[52,21],[52,22]],
	[[42,14],[52,14]],[[42,16],[42,12],[33,12],[33,16]],
	[[33,36],[30,36],[30,39],[29,39],[29,41],[30,41],[30,44],[30,50]],[[29,40],[30,40]],[[20,44],[24,44],[24,43],[30,43]],
	[[20,44],[20,53],[15,53],[15,54],[8,54],[8,47],[6,47],[6,39]],
	[[8,47],[20,47]],[[20,51],[25,51],[25,48],[26,48]],
	[[39,56],[42,56],[42,54],[46,54],[46,56],[49,56]],
	[[42,56],[42,58],[46,58],[46,56]],
	[[5,16],[5,10],[2,10]],[[19,7],[19,10]],[[19,10],[19,8],[23,8],[23,16]]]
# x, north edge, level, outward direction (south/east/north/west)
const LOTS=[
	[34,13,4,0],[37,13,3,0],[40,10,2,0],[32,10,2,0],
	[35,18,6,0],[39,19,3,0],[43,15,2,3],[49,11,3,0],
	[51,15,2,2],[55,15,3,0],[58,19,2,1],[61,15,2,3],
	[62,18,3,0],[65,19,2,0],[61,22,2,2],
	[74,10,2,0],[71,10,2,0],[75,6,3,0],[78,7,2,0],
	[71,13,2,2],[73,14,3,1],[73,18,3,0],[77,17,2,3],
	[77,19,3,3],[75,24,3,3],[72,27,2,0],[75,28,2,3],[73,31,2,3],
	[34,23,4,2],[37,23,5,2],[34,26,3,0],[37,26,4,0],
	[45,23,3,2],[48,23,4,2],[45,26,5,0],[48,26,3,0],
	[57,23,3,2],[55,27,2,0],[57,26,4,0],
	[34,30,5,2],[37,30,3,2],[34,33,4,0],[37,33,5,0],
	[44,30,3,2],[47,30,3,2],[44,33,4,0],[47,33,3,0],
	[57,30,3,2],[57,33,5,0],[52,26,2,1],[41,31,2,3],
	[34,37,3,2],[38,37,2,2],[45,37,2,2],[48,37,3,2],
	[52,37,3,2],[58,38,2,3],[54,40,3,1],[58,42,2,3],[55,46,2,0],
	[27,36,3,1],[31,39,3,3],[25,40,3,0],[21,41,3,0],
	[21,46,3,3],[25,44,2,2],[31,44,2,3],
	[3,41,3,1],[4,45,2,1],[9,44,3,0],[13,44,3,0],
	[9,48,4,2],[12,48,2,2],[16,48,3,2],[17,51,2,0],
	[5,49,3,1],[10,55,2,2],[14,55,1,2],[18,54,3,2],[21,52,2,2],
	[40,54,2,0],[43,52,2,0],[47,54,1,0],[40,57,2,1],[43,59,2,2],[47,57,1,2],
	[2,11,3,1],[6,11,2,3],[17,6,2,1],[20,5,3,0],[21,9,2,2]]
const COURTS=[Vector2i(42,24),Vector2i(52,34),Vector2i(11,52)]
const TREES=[Vector2i(36,12),Vector2i(42,27),Vector2i(43,28),Vector2i(41,34),Vector2i(53,24),Vector2i(51,37),Vector2i(55,33),Vector2i(39,40),Vector2i(59,14),Vector2i(64,16),Vector2i(72,17),Vector2i(75,26),Vector2i(45,59),Vector2i(41,53),Vector2i(27,44),Vector2i(24,49),Vector2i(16,51),Vector2i(9,52),Vector2i(29,46),Vector2i(59,46)]
static func pave(h,a,b):
	var path=h.builder.elbow(h.w,h.w.index_of(a),h.w.index_of(b),false)
	for i in path:
		if h.clearing.eligible(i): h.clearing.set_cleared(i,true)
	var q=h.builder.quote(h.m,path.front(),path.back(),3)
	if q.changes.is_empty() and q.error=="Нет участков для изменения": return
	h.m.stock+=q.cost
	if not h.builder.apply(h.m,q): push_error("ROAD "+str([a,b,q.error]))
static func plant(t,h):
	for line in LANES:
		var a=Vector2i(line[0][0],line[0][1])
		for pair in line.slice(1):
			var b=Vector2i(pair[0],pair[1])
			pave(h,a,b)
			a=b
	for c in [Vector2i(64,12),Vector2i(69,21)]:
		var before=h.m.stock
		h.m.stock+=48
		if not h.m.bridge(c): push_error("BRIDGE "+str(c))
		h.m.stock=before
	for center in COURTS:
		for x in range(-1,2):
			for z in range(-1,2):
				var i=h.w.index_of(center+Vector2i(x,z))
				if h.clearing.eligible(i): h.clearing.set_cleared(i,true)
	for a in LOTS:
		var c=Vector2i(a[0],a[1])
		var q=t.check(c,a[2],null)
		if q.error!="":
			push_error("LOT "+str(a)+" "+q.error)
			continue
		q.turn=a[3]
		if c in t.Plans.SHOWCASE:
			var code=t.Plans.SHOWCASE[c]
			assert(q.rank==code/100)
			q.plan=code%100-1
		t.put(q)
		var f=t.life.families[c]
		f.age=9
		f.stock=4
		f.goods=3
		f.note="Дом заселён"
		if a[2]<6: f.job=posmod(c.x+c.y*2,5)
		if h.m.level(h.w.index_of(t.life.entrance(c)))<2: push_error("ENTRY "+str(a))
	# Place the six projects absent from the original town after its auto-selection.
	pave(h,Vector2i(17,53),Vector2i(17,56))
	for spec in [[16,44,5,0,2],[29,32,6,1,0],[77,11,6,3,1],[73,33,6,3,2],[44,9,7,0,2],[15,57,7,2,0]]:
		var c=Vector2i(spec[0],spec[1])
		var q=t.check(c,spec[2],null)
		if q.error!="":
			push_error("SHOWCASE "+str(spec)+" "+q.error)
			continue
		q.turn=spec[3]
		q.plan=spec[4]
		if c in t.Plans.SHOWCASE:
			var code=t.Plans.SHOWCASE[c]
			assert(q.rank==code/100)
			q.plan=code%100-1
		t.put(q)
		var f=t.life.families[c]
		f.age=9
		f.stock=4
		f.goods=3
		f.note="Дом заселён"
static func courtyards(life):
	for c in COURTS:
		var tiles=[]
		for x in range(-1,2):
			for z in range(-1,2): tiles.append(c+Vector2i(x,z))
		if not life.bazaar.free_cells(life,tiles): continue
		var p=life.h.ground(life.h.w.index_of(c))
		life.prop(["court",c],"well_square",[COURTS.find(c)%3],p)
		life.walk(["water",c],p+Vector3(.48,.03,1.38),p+Vector3(.12,.03,.53),life.Props.RED,false)
		life.walk(["guest",c],p+Vector3(-1.19,.03,.14),p+Vector3(-.48,.03,.23),life.Props.FLAX,true)
