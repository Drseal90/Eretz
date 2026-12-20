extends RefCounted
const WEST=Vector2i(6,23)
const EAST=Vector2i(28,25)
const MEET=[[7,17,9,21],[22,19,21,21],[8,24,7,26],[20,24,20,23],[14,28,13,30],[4,32,3,34],[23,32,22,34]]
var walkers=[]
var plumes={}
var smoke
var used={}
static func apron_cells(c):
	var cells=[]
	for y in range(-1,2):
		for x in range(-1,2):
			if c==EAST and x==-1 and y==1: continue
			cells.append(c+Vector2i(x,y))
	return cells
static func sites():
	var cells=apron_cells(WEST)+apron_cells(EAST)
	for a in MEET: cells.append(Vector2i(a[2],a[3]))
	return cells
func free_cells(life,cells):
	var h=life.h
	for c in cells:
		var i=h.w.index_of(c)
		if not h.m.net.has_point(i) or h.m.level(i)>0 or i in h.trees or i in life.reserved: return false
		for line in h.m.lines:
			if i in line.path: return false
	return true
func at(h,c): return h.ground(h.w.index_of(c))
func layout(life):
	if life.h.quarter: return
	var h=life.h
	walkers.clear()
	used.clear()
	for c in life.families:
		var f=life.families[c]
		if f.age<1 or f.stock<=0 or f.closed: continue
		var n=life.t.nodes[c]
		if posmod(c.x*3+c.y+f.age,5)>1: continue
		for point in n.fires:
			fume(life,c,n.position+n.basis*point)
	if life.families.size()>=3:
		for a in MEET:
			var c=Vector2i(a[0],a[1])
			var site=Vector2i(a[2],a[3])
			if c in life.links or not life.families.get(c,{}).get("gather",false) or not free_cells(life,[site]): continue
			life.links.append(c)
			var p=at(h,site)
			life.prop(["tea",site],"bench_site",[],p)
			life.prop(["tea_guest",site],"visitor",[life.Props.RED,false],p+Vector3(.04,.02,.221)).rotation.y=PI
		if free_cells(life,apron_cells(WEST)):
			var p=at(h,WEST)
			life.prop("apron","apron",[false],p)
			for j in 2:
				var loc=p+([Vector3(-.454,.024,-.616),Vector3(.791,.024,-.006)][j])
				var angle=[-.18,-1.20][j]
				var dye=[life.Props.RED,life.Props.WOOL][j]
				life.prop(["stall",j],"stall",[dye],loc).rotation.y=angle
				var seller=life.prop(["seller",j],"visitor",[dye,false],loc+Vector3(0,0,-.115).rotated(Vector3.UP,angle))
				seller.rotation.y=angle
				seller.scale=Vector3.ONE*1.25
			life.walk("buyer",p+Vector3(-.154,.021,.997),p+Vector3(-.52,.021,.061),life.Props.WOOL,true)
			life.prop("patron","visitor",[life.Props.REED,false],p+Vector3(.218,.024,.428)).rotation.y=2.14
		if free_cells(life,apron_cells(EAST)):
			var p=at(h,EAST)
			life.prop("bakery","apron",[true],p)
			fume(life,"oven",p+Vector3(-.92,.291,-.83))
			life.prop("baker","visitor",[life.Props.FLAX,false],p+Vector3(-.472,.023,-.137)).rotation.y=-2.56
			beast(life,1,[p+Vector3(.364,.03,.072),p+Vector3(.123,.03,1.024)],.78)
			beast(life,2,[p+Vector3(-.063,.03,.246),p+Vector3(-.361,.03,1.071)],.56)
		# Follow the actual crooked streets, stopping if a player breaks a route.
		caravan(life,0,[[4,21],[4,23],[3,23],[3,25],[4,25],[4,27],[10,27],[10,28],[13,28],[13,27],[19,27]])
		caravan(life,3,[[3,16],[17,16],[17,22],[25,22],[25,23],[32,23]])
		caravan(life,4,[[7,31],[10,31],[10,32],[13,32],[13,31],[20,31],[20,33]])
		caravan(life,8,[[58,12],[76,12],[76,21],[60,21],[60,29]])
		caravan(life,9,[[33,29],[40,29],[40,30],[43,30],[43,29],[60,29]])
		caravan(life,10,[[34,22],[51,22],[51,23],[52,23],[52,25],[51,25],[51,29],[54,29],[54,36],[44,36]])
		caravan(life,11,[[20,44],[24,44],[24,43],[30,43],[30,50]])
		caravan(life,12,[[56,29],[56,39],[57,39],[57,48],[54,48]])
		caravan(life,13,[[39,56],[42,56],[42,58],[46,58],[46,56],[49,56]])
		caravan(life,6,[[7,31],[7,35],[8,35],[8,39],[20,39],[20,44]])
		caravan(life,7,[[33,23],[33,30],[29,30],[29,31],[20,31],[20,35],[26,35]])
		caravan(life,5,[[8,21],[8,22],[19,22],[19,27],[23,27],[23,26],[27,26]])
	for id in plumes.keys():
		if not id in used:
			plumes[id].queue_free()
			plumes.erase(id)
func caravan(life,id,points):
	var h=life.h
	var path=[]
	for k in range(1,points.size()):
		var a=points[k-1]
		var b=points[k]
		for i in h.builder.elbow(h.w,h.w.index_of(Vector2i(a[0],a[1])),h.w.index_of(Vector2i(b[0],b[1])),false):
			if h.m.level(i)<2: return
			var xy=h.street_center(i)
			var p=Vector3(xy.x,h.ground(i).y,xy.y)
			if path.is_empty() or path.back()!=p: path.append(p)
	if id==0: beast(life,id,path,1.)
	var merchant=life.prop(["merchant",id],"visitor",[[life.Props.RED,life.Props.WOOL,life.Props.REED][id%3],true],path[0])
	merchant.scale=Vector3.ONE*1.09
	walkers.append([merchant,path,id,[],1.])
func beast(life,id,path,sz):
	var kind=mini(id,1)
	var body=life.prop(["beast",id],"beast",[kind],path[0])
	body.scale=Vector3.ONE*sz
	var legs=[]
	for s in [-1,1]:
		var leg=life.prop(["legs",id,s],"stride",[kind,s],path[0])
		leg.scale=Vector3.ONE*sz
		legs.append(leg)
	walkers.append([body,path,id,legs,sz])
func animate(life):
	var h=life.h
	var time=h.m.day*15.+h.elapsed
	if smoke:
		smoke.surface_get_material(0).set_shader_parameter("seconds",time)
		smoke.surface_get_material(0).set_shader_parameter("breeze",h.land.wind.dir()*h.land.wind.power)
	for actor in walkers:
		var node=actor[0]
		if not is_instance_valid(node): continue
		var path=actor[1]
		var id=actor[2]
		var length=path.size()-1
		var step=time*(.34 if length==1 else .96)+length*(.35+.294*id)
		if id==0 and actor[3].is_empty(): step+=.615
		var u=fposmod(step,2.*length)
		var dist=minf(u,length*2.-u)
		var i=mini(floori(dist+.5),length)
		var a=path[maxi(0,i-1)].lerp(path[i],.5)
		var b=path[mini(i+1,length)].lerp(path[i],.5)
		var v=dist-i+.5
		var dir=path[i].lerp(b,v)-a.lerp(path[i],v)
		var phase=step*13.
		node.position=a.lerp(path[i],v).lerp(path[i].lerp(b,v),v)+Vector3.UP*.016*absf(sin(phase))
		var turn=smoothstep(length-.21,length+.21,u)+smoothstep(2.*length-.21,2.*length+.21,u)+smoothstep(-.21,.21,u)-1.
		node.rotation.y=atan2(dir.x,dir.z)+PI*turn
		for k in actor[3].size():
			var leg=actor[3][k]
			if not is_instance_valid(leg): continue
			var swing=.381*sin(phase)*(1-2*k)
			leg.rotation.y=node.rotation.y
			leg.position=node.position+Vector3(0,.192,swing*.174).rotated(Vector3.UP,node.rotation.y)*actor[4]
func fume(life,id,pos):
	if not smoke:
		smoke=ImmediateMesh.new()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://view/smoke.gdshader")
		smoke.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
		for i in 17:
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				smoke.surface_set_uv(uv)
				smoke.surface_set_uv2(Vector2(i/17.,0))
				smoke.surface_add_vertex(Vector3(uv.x*2.-1.,uv.y*2.-1.,0))
		smoke.surface_end()
	if id not in plumes:
		var cloud=MeshInstance3D.new()
		cloud.mesh=smoke
		cloud.extra_cull_margin=4.
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		life.scene.add_child(cloud)
		plumes[id]=cloud
	plumes[id].position=pos
	used[id]=true
