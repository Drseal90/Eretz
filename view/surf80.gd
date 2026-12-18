extends MultiMeshInstance3D
# Water jets start at actual rock/sea interfaces. Each droplet follows a short
# ballistic arc. A shared sea clock also makes pause and replay deterministic.
const T=preload("res://sim/terrain.gd")
const Sea=preload("res://view/sea.gd")
const COUNT=38
var impacts=[]
var randoms=[]
var waterline=0.
var last=-1.
static func phase(g:Vector2,t:float)->float:
	return t/3.2+g.dot(Vector2(.047,.031))+.085*sin(g.x*.67-g.y*.52+t*TAU*17./409.6)
static func height(g:Vector2,field:Dictionary,t:float,amp:float)->float:
	var d=Sea.at(field,g)[0]
	var p=TAU*(phase(g,t)+.32*d)
	var open=TAU*(g.dot(Vector2(.124,.099))+t*93./409.6)+.49*sin(.31*g.x-.27*g.y)
	var swell=lerpf(.107*cos(p)+.026*cos(2*p),.071*cos(open)+.019*sin(p),smoothstep(1.,6.,d))
	var dy=.008+.027*sin(t*TAU/51.2)+swell*clampf(amp,.45,1.3)
	return lerpf(maxf(dy,.005),dy,smoothstep(.94,2.18,d))
func setup(w,level):
	waterline=level
	var rng=RandomNumberGenerator.new()
	rng.seed=807712
	for i in w.terrain.size():
		if w.terrain[i]!=T.ROCK: continue
		var c=w.cell_of(i)
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if w.in_bounds(c+dir) and w.terrain_at(c+dir)==T.SEA:
				var normal=Vector2(dir)
				var pt=Vector2(c)+Vector2(.5,.5)+normal*.56
				impacts.append([pt,normal])
				for j in COUNT:
					randoms.append(Vector4(rng.randf_range(-.47,.47),rng.randf_range(-.26,.27),rng.randf_range(.48,1.),rng.randf()))
	var droplet=SphereMesh.new()
	droplet.radial_segments=6
	droplet.rings=3
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("e2f7ee")
	droplet.material=mat
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=droplet
	multimesh.instance_count=randoms.size()
	multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers=2
	custom_aabb=AABB(Vector3(0,level-1,0),Vector3(w.width,4,w.height))
func sync(t:float,amp:float):
	if last==t: return
	last=t
	var visible_count=0
	for k in impacts.size():
		var p:Vector2=impacts[k][0]
		var n:Vector2=impacts[k][1]
		var age=fposmod(phase(p,t)+.109,1.)*3.2
		if age>1.62: continue
		for j in COUNT:
			var r:Vector4=randoms[k*COUNT+j]
			var dt=age-.14-.43*r.w
			if dt<0.: continue
			var vy=(1.52+2.66*r.z*r.z)*clampf(amp+.18,.72,1.16)
			var y=.062+dt*(vy-4.91*dt)
			if y<.015: continue
			var loc=p+n*(.046+dt*(.22+.91*r.w))+n.orthogonal()*(r.x+dt*r.y)
			var radius=(.038+.068*(1.-r.z))*smoothstep(.0,.13,y)*(1.-.61*dt)
			var at=Vector3(loc.x,waterline+y,loc.y)
			var shape=Basis.from_scale(Vector3(radius,radius*(.61+.12*absf(vy-9.82*dt)),radius))
			multimesh.set_instance_transform(visible_count,Transform3D(shape,at))
			visible_count+=1
	multimesh.visible_instance_count=visible_count
