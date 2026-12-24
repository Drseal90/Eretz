extends Node3D
const Sea=preload("res://view/sea.gd")
const River=preload("res://view/east_river.gd")
var rng=RandomNumberGenerator.new()
var field
var level:float
var plants=MeshInstance3D.new()
var mat=ShaderMaterial.new()
var st=SurfaceTool.new()
var edge_sites=[]
var bank_trees=[]
var clock:=0.
var high
var nx:int
var sub:int
var life=preload("res://view/waterlife.gd").new()
var flex:=1.
func rand(a,b): return rng.randf_range(a,b)
func ray(angle): return Vector3(cos(angle),0,sin(angle))
func surface(p):
	var g=p*sub
	var i=int(g.x)+int(g.y)*nx
	var f=g-g.floor()
	return lerpf(lerpf(high[i],high[i+1],f.x),lerpf(high[i+nx],high[i+nx+1],f.x),f.y)
func point(p): return Vector3(p.x,surface(p),p.y)
func vert(p,c):
	st.set_normal(Vector3.UP)
	st.set_color(c)
	st.set_uv(Vector2(maxf(0.,p.y-level)*flex,0.))
	st.add_vertex(p)
func strip(a,b,u,v,c,d):
	vert(a-u,c)
	vert(b-v,d)
	vert(a+u,c)
	vert(a+u,c)
	vert(b-v,d)
	vert(b+v,d)
func stem(a,b,r,s,c):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.FORWARD if absf(axis.z)<.9 else Vector3.RIGHT).normalized()
	var v=axis.cross(u)
	for k in 5:
		var l=u*cos(k*TAU/5)+v*sin(k*TAU/5)
		var h=u*cos((k+1)*TAU/5)+v*sin((k+1)*TAU/5)
		var tint=c.darkened(.1+.09*sin(k*TAU/5))
		for p in [a+l*r,b+l*s,a+h*r,a+h*r,b+l*s,b+h*s]: vert(p,tint)
func blade(a,dir,h,w,bow,c):
	var cross=dir.cross(Vector3.UP)
	var last=a
	var width=cross*w*.33
	var tint=c.darkened(.33)
	var steps=9 if h>.18 else 5
	for k in range(1,steps+1):
		var t=float(k)/steps
		var p=a+h*(Vector3.UP*t*(1.-bow*t)+dir*(.065*t+.55*t*t+.052*t*t*t))
		var side=(cross+Vector3.UP*.34*sin(4.*t+dir.x))*w*pow(maxf(0.,sin(PI*t)),.72)
		var tip=c.darkened(.25*(1.-t)).lightened(.065*t*t)
		strip(last,p,width,side,tint,tip)
		last=p
		width=side
		tint=tip
func reed(p,h,kind):
	var a=point(p)-Vector3.UP*.034
	var c=Color("687f3c").lerp(Color("acb764"),rand(0.,.62))
	var d=ray(rand(0,TAU))
	var tip=a+h*(Vector3.UP+d*rand(.03,.24))
	for k in 6:
		blade(a,ray(k*2.4+d.z),h*rand(.58,1.14),h*.031,rand(.21,.69),c)
	if h<.26: return
	stem(a,tip,h*.016,h*.009,c)
	if kind==0:
		stem(tip-Vector3.UP*h*.16,tip,h*.031,h*.024,Color("754726"))
		stem(tip,tip+Vector3.UP*h*.074,h*.006,.001,Color("dcb36b"))
	elif kind==1:
		for k in 15:
			blade(tip,ray(k*2.4),h*rand(.19,.37),h*.014,rand(.76,1.44),c)
	else:
		for k in 8:
			blade(a.lerp(tip,.2+k*.091),ray(k*3.+d.z),h*rand(.24,.47),h*.019,rand(.24,.7),c)
		for k in 7:
			var b=tip+ray(k*2.4)*h*.057+Vector3.UP*h*rand(.08,.21)
			stem(tip,b,h*.015,.001,Color("dfc480"))
func tamarisk(p,water,h):
	var a=point(p)-Vector3.UP*.035
	var bark=Color("715033")
	var d=Vector3(water.x,0,water.y)
	flex=0.
	for j in 7:
		var q=p+water.rotated(rand(-1.1,1.1))*rand(.26,.77)
		var b=point(q)-Vector3.UP*.04
		var elbow=a.lerp(b,.43)+Vector3.UP*.064+ray(j)*.05
		stem(a+Vector3.UP*.14,elbow,.053,.028,bark)
		stem(elbow,b,.032,.004,bark)
	var trunk=a+(Vector3.UP*.38+d*.13)*h
	stem(a,trunk,.082,.042,bark)
	for k in 10:
		var dir=ray(k*2.4)
		var fork=trunk+(dir*.24+Vector3.UP*rand(.07,.42))*h
		stem(trunk,fork,.034,.013,bark)
		flex=.33
		for j in 8:
			var out=(dir+ray(j*2.4)*.86).normalized()
			var end=fork+h*(out*rand(.08,.34)+Vector3.UP*rand(-.08,.31))
			stem(fork,end,.013,.002,Color("686539"))
			var green=Color("496635").lerp(Color("95aa53"),rand(.1,.82))
			for n in 9:
				blade(fork.lerp(end,.32+n*.085),ray(n*2.4+j),rand(.11,.29)*h,.016*h,rand(.5,1.65),green)
		flex=0.
	flex=1.
func setup(fld,water,heights,stride,res):
	name="Riparian"
	field=fld
	level=water
	high=heights
	nx=stride
	sub=res
	rng.seed=251201
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 78:
		var p:Vector2
		var side:Vector2
		var radius:float
		if k<48:
			var z=8.2+k*.365
			p=Vector2(River.axis(z),z)
			side=Vector2(1 if k%2 else -1,0)
			radius=4.
		else:
			p=River.SPRING if k<64 else Vector2(12.5,9.5)
			side=Vector2.from_angle((k-48)*2.4)
			radius=5.
		var lo=0.
		for n in 10:
			var mid=(lo+radius)*.5
			if Sea.at(field,p+side*mid)[0]>0.: lo=mid
			else: radius=mid
		var bank=p+side*lo
		if absf(Sea.at(field,bank)[0])>.05: continue
		if k<48 and River.bend(bank)>.25: continue
		if k in [4,17,29,40,54,68]:
			var reeds=st
			st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var site=bank+side*.24
			tamarisk(site,-side,rand(.84,1.25))
			var tree=MeshInstance3D.new()
			tree.mesh=st.commit()
			tree.material_override=mat
			plants.add_child(tree)
			bank_trees.append([point(site),tree])
			st=reeds
		if rng.randf()>.69: continue
		var kind=rng.randi_range(0,2)
		var span=rand(.41,1.08)
		var h=rand(.32,.65)
		edge_sites.append(bank)
		for j in 32:
			var t=rand(-1.,1.)
			var q=bank+side.orthogonal()*span*t+side*rand(-.29,.17)
			var d=Sea.at(field,q)[0]
			if d<-.24 or d>.36 or absf(surface(q)-level)>.12: continue
			if k in [27,31,35,39,43]: continue
			reed(q,h*rand(.58,1.19)*(1.-.51*abs(t)),kind)
		# Submerged strands stay below the water surface.
		flex=0.
		for j in 22:
			var q=bank-side*rand(.3,.68)+side.orthogonal()*rand(-.36,.36)
			var a=point(q)
			if level-a.y<.018: continue
			var b=a+Vector3(rand(-.07,.07),.011,rand(.08,.29))
			b.y=minf(b.y,level-.006)
			strip(a,b,Vector3.RIGHT*.022,Vector3.ZERO,Color("53682c"),Color("8f9a35"))
		flex=1.
	for angle in [.93,1.24,2.95,4.04]:
		var side=Vector2.from_angle(angle)
		var p=Vector2(12.5,9.5)
		for i in 96:
			if Sea.at(field,p)[0]<.16: break
			p+=side*.05
		for j in 21:
			var q=p+side.orthogonal()*rand(-.39,.39)+side*rand(-.12,.12)
			if absf(surface(q)-level)<.1: reed(q,rand(.25,.52),j%3)
	plants.mesh=st.commit()
	st.clear()
	high=null
	var shader=Shader.new()
	var sway="""
uniform float tick;
uniform vec2 breeze;
void vertex(){
 float phase=dot(VERTEX.xz,vec2(2.1,1.3))-tick*2.4;
 float gust=.12+.071*sin(phase)+.033*sin(phase*1.83-.9*UV.x);
 VERTEX.xz+=UV.x*UV.x*(breeze*gust+vec2(-breeze.y,breeze.x)*.026*cos(phase*.81+UV.x*2.));
"""
	shader.code="shader_type spatial;\nrender_mode cull_disabled;\n"+sway+"""
}
void fragment(){
 ALBEDO=COLOR.rgb*vec3(.54,.69,.53);
 ROUGHNESS=.86;
 NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}"""
	mat.shader=shader
	plants.material_override=mat
	add_child(plants)
	add_child(life)
	life.setup(self)
var life_elapsed=0.
func step(dt,wind,dust,gardens,wildlife,distant=false):
	clock+=dt
	life.visible=wildlife
	if wildlife and dt>0.:
		life_elapsed+=dt
		if not distant or life_elapsed>=1./30.:
			life.tick(life_elapsed,dust)
			life_elapsed=0.
	plants.visible=gardens
	mat.set_shader_parameter("tick",clock)
	mat.set_shader_parameter("breeze",wind)

