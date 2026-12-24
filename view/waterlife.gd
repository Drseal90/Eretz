extends Node3D
const Sea=preload("res://view/sea.gd")
const River=preload("res://view/east_river.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var field
var water
var fish=[]
var darts=[]
var birds=[]
var materials={}
var ball=SphereMesh.new()
var cone=CylinderMesh.new()
var t=0.
var shelter=1.
func group(parent,p=Vector3.ZERO):
	var g=Node3D.new()
	parent.add_child(g)
	g.position=p
	return g
func shape(parent,p,rgb,size,tip=false):
	var m=MeshInstance3D.new()
	m.mesh=cone if tip else ball
	if not materials.has(rgb):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(rgb)
		mat.roughness=.78
		if mat.albedo_color.a<1.:
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.render_priority=1
		materials[rgb]=mat
	m.material_override=materials[rgb]
	if materials[rgb].albedo_color.a<1.: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position=p
	m.scale=size
	return m
func join(m,a,b,r):
	var y=(b-a).normalized()
	var x=y.cross(Z).normalized()
	m.transform=Transform3D(Basis(x*r,y*(b-a).length()*.5,x.cross(y)*r),(a+b)*.5)
func piece(parent,a,b,r,c,tip=false):
	var m=shape(parent,a,c,Vector3.ONE,tip)
	join(m,a,b,r)
	return m
var fish_skin
var swim_mat
func make_skin():
	# A single continuous outline from nose to forked tail, with paired fins.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections=[Vector2(.112,.001),Vector2(.102,.013),Vector2(.082,.023),Vector2(.049,.029),Vector2(.012,.031),Vector2(-.027,.026),Vector2(-.071,.014),Vector2(-.093,.008),Vector2(-.118,.019),Vector2(-.152,.037)]
	for j in range(1,sections.size()):
		for side in [-1,1]:
			var a=sections[j-1]
			var b=sections[j]
			var tip=.021 if j==sections.size()-1 else 0.
			var outer=Vector3(b.x,0.,b.y*side)
			var mid=Vector3(b.x+tip,.003,0.)
			var start=Vector3(a.x,.003,0.)
			for point in [start,Vector3(a.x,0.,a.y*side),outer,start,outer,mid]:
				st.set_uv(Vector2(point.x,absf(point.z)))
				st.add_vertex(point)
	for side in [-1,1]:
		for point in [Vector3(.046,0.,.019*side),Vector3(-.008,0.,.045*side),Vector3(.003,0.,.017*side)]:
			st.set_uv(Vector2(point.x,.038))
			st.add_vertex(point)
	fish_skin=st.commit()
	var shader=Shader.new()
	shader.code="""shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform float beat;
uniform float strength;
uniform float clarity;
void vertex(){
 float u=clamp((.112-VERTEX.x)/.264,0.,1.);
 VERTEX.z+=sin(beat-u*4.65)*(.002+.044*u*u*u)*strength;
 VERTEX.x+=.012*u*u*strength*abs(sin(beat-u*4.65));
}
void fragment(){
 float flank=smoothstep(.006,.029,UV.y);
 float glint=exp(-pow(abs(UV.x-.059)*23.,2.)-UV.y*106.);
 ALBEDO=mix(vec3(.062,.168,.129),vec3(.156,.246,.167),flank)+vec3(.106,.121,.072)*glint;
 ALPHA=clarity*(.72-.26*flank-.15*(1.-smoothstep(-.135,-.084,UV.x)));
}"""
	swim_mat=ShaderMaterial.new()
	swim_mat.shader=shader
	swim_mat.render_priority=1
func school(index):
	if not fish_skin: make_skin()
	for n in 5:
		var body=MeshInstance3D.new()
		body.mesh=fish_skin
		body.layers=2
		body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		body.scale=Vector3.ONE*(.754+.117*sin(n*2.4+index))
		var skin=swim_mat.duplicate()
		body.material_override=skin
		fish.append([body,skin,index,n,n*2.4+index,false])
func path(index,n,time):
	# A shared pulse keeps the school together while each fish glides between strokes.
	var phase=time*(.51+.057*sin(index))+index
	var a=phase+.102*sin(phase*3.+.13*n)+(.56 if index<4 else .34)*n
	var off=.024*(n-2)+.009*sin(time*1.52+n)
	if index<4:
		var z=[10.7,14.9,19.5,22.9][index]+(1.14+off)*sin(a)+.07*cos(2.*a)
		return Vector2(River.axis(z)+(.422+off)*cos(a),z)
	var origin=River.SPRING if index==4 else Vector2(12.5,9.5)
	return origin+Vector2(cos(a),.76*sin(a))*(1.21+off)
var wingskins={}
func glass_wing(arm,s,pair):
	var key=s*10+pair
	var node=MeshInstance3D.new()
	arm.add_child(node)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if wingskins.has(key):
		node.mesh=wingskins[key]
		return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 33:
		var u=j/32.
		var mid=pair*(.003+.023*u)-.012*u*u
		var radius=(.014 if pair>0 else .018)*pow(maxf(.00001,sin(PI*pow(u,1.17))),.51)
		for k in 13:
			var q=k/12.
			var c=Color("b5e6de77").lerp(Color("cbe3f953"),u)
			if k==0 or k==12 or k==8 or (j+int(q*4.))%5==0:
				c=Color("4b827ca3")
			if k>=10 and j in [25,26,27]: c=Color("6c4222ef")
			st.set_color(c)
			st.set_normal(U)
			st.add_vertex(Vector3(mid+radius*(2.*q-1.),.003*sin(PI*q)*sin(PI*u),s*u*(.143 if pair>0 else .134)))
			if j and k:
				var a=j*13+k
				for index in [a-14,a-13,a,a-14,a,a-1]: st.add_index(index)
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.26
	st.set_material(mat)
	node.mesh=st.commit()
	wingskins[key]=node.mesh

func dragon(p,i):
	var b=group(self)
	var c="197476" if i%3 else "ad5024"
	var sheen="59bebe" if i%3 else "ef9952"
	for j in 9:
		var r=.0074-.00042*j
		shape(b,-X*(.009+j*.014),c if j%3 else sheen,Vector3(.009,r,r))
		shape(b,-X*(.016+j*.014),"193836",Vector3(.002,r,r))
	shape(b,X*.018,c,Vector3(.031,.015,.015))
	shape(b,X*.018+U*.011,sheen,Vector3(.024,.005,.006))
	var wings=[]
	for s in [-1,1]:
		var eye=X*.052+Z*.011*s+U*.005
		shape(b,eye,"133f41",Vector3(.012,.013,.012))
		shape(b,eye+U*.009+X*.004,sheen,Vector3.ONE*.004)
		for j in 3:
			var joint=X*(.012+j*.011)+Z*.018*s-U*.014
			piece(b,X*(.006+j*.011),joint,.0017,"202f28")
			piece(b,joint,joint+X*.01-U*.014-Z*.01*s,.0014,"202f28",true)
		for pair in [-1,1]:
			var arm=group(b,X*(.016+pair*.011)+U*.01)
			glass_wing(arm,s,pair)
			wings.append([arm,s,pair])
	# Wings are separate movable groups. Only the opaque body moves as one unit.
	preload("res://view/stage99.gd").batch_rigid(b,[],[ball,cone],materials.values(),.78)
	darts.append([b,p,wings])
func plume(st,a,b,width,c,side):
	# Two vanes separated by a raised shaft, narrowing towards a curved tip.
	var down=(b-a).normalized().cross(Z)
	var last=[a,a,a]
	for j in range(1,10):
		var u=j/9.
		var r=width*pow(maxf(0.,sin(PI*pow(u,1.22))),.68)
		var mid=a.lerp(b,u)+U*.009*sin(u*PI)+Z*side*.007*sin(u*PI)
		var row=[mid-down*r,mid+Z*side*r*.25,mid+down*r*.83]
		for k in 2:
			for point in [last[k],last[k+1],row[k],row[k],last[k+1],row[k+1]]:
				st.set_color(c.darkened(.135*k+.085*u))
				st.set_normal((Z*side+U*(.42+.31*k)).normalized())
				st.add_vertex(point)
		last=row
func plumage(parent,crest=false):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		if crest:
			for j in 3:
				plume(st,Vector3(-.015,.024,.019*s),Vector3(-.157+j*.024,-.015-j*.01,.032*s),.008-j*.001,Color("263947"),s)
			continue
		for j in 7:
			var a=Vector3(.005,.397-.008*j,.073*s)
			var b=Vector3(-.257+.012*j,.334-.010*j,(.042+.006*j)*s)
			plume(st,a,b,.018,Color("263e51").lightened(j*.018),s)
		for row in 3:
			for j in 6:
				var a=Vector3(.096-j*.031,.434-.026*row-.003*j,(.065+.012*row)*s)
				var b=a+Vector3(-.089-.018*row,-.034-.005*j,.01*s)
				plume(st,a,b,.018+.002*row,Color("809ba9").darkened(.125*row+.076*sin(4.*j+row)),s)
		for j in 5:
			var a=Vector3(.127,.376-.009*j,(.032+j*.008)*s)
			plume(st,a,a+Vector3(-.05+.015*j,-.103+.009*j,.013*s),.011,Color("e7e3cc"),s)
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.91
	node.material_override=mat
	parent.add_child(node)
# Shoulder and wrist have independent pitch. The primary feathers spread
# toward the tip and lag behind the arm through the downstroke.
func flight_wing(body,side):
	var shoulder=group(body,Vector3(.036,.397,.042*side))
	var wrist=group(shoulder,Vector3(.005,0,.34*side))
	for outer in [false,true]:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 12:
			var u=k/11.
			var a=Vector3(.022-.086*u if outer else .012,.0,.29*u*side)
			var b=Vector3(-.25+.076*u if outer else -.245-.013*sin(u*PI),-.024,.48*u*side if outer else (.047+.31*u)*side)
			if outer: b.x+=.116*pow(u,3.)
			var width=.034 if outer else .027
			var last=[a,a,a]
			for j in range(1,8):
				var v=j/7.
				var mid=a.lerp(b,v)+U*.024*sin(v*PI)
				var color=Color("8e9ea6").lerp(Color("263b51") if outer else Color("516477"),smoothstep(.22,.91,v))
				var delta=(b-a).cross(U).normalized()*width*sqrt(maxf(0.,sin(PI*v)))
				var row=[mid-delta,mid+U*.005,mid+delta]
				for h in 2:
					for pos in [last[h],last[h+1],row[h],row[h],last[h+1],row[h+1]]:
						st.set_normal(U)
						st.set_color(color.darkened(.09*h+.04*sin(k*1.7)))
						st.add_vertex(pos)
				last=row
		var mesh=MeshInstance3D.new()
		mesh.mesh=st.commit()
		var material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.roughness=.89
		mesh.material_override=material
		(wrist if outer else shoulder).add_child(mesh)
	return [shoulder,wrist,side]

var habitat=preload("res://view/hunting.gd").new()
func pose_bird(bird,i):
	var body=bird[0]
	var b=habitat.birds[i]
	var p=b.p
	var walk=b.pace/3.
	var walking=0.
	if b.state=="walk": walking=smoothstep(0.,.27,minf(b.age,b.timer-b.age))
	var air=0.
	var spread=0.
	var crouch=0.
	if b.state=="fly":
		air=clampf((b.age-.52)/b.travel,0.,1.)
		spread=smoothstep(.02,.68,b.age)*smoothstep(.0,.71,b.timer-b.age)
		crouch=.045*(1.-smoothstep(.0,.34,minf(absf(b.age-.44),absf(b.timer-b.age-.51))))
	var airborne=maxf(0.,sin(PI*air))
	var stroke=TAU*(air*(round(b.travel*1.63)+.5)+.25*air*(1.-air))
	var bob=.011*walking*sin(12.*PI*walk)
	var heading=b.yaw
	var height=airborne*(1.03+.046*sin(stroke-.73))+bob-crouch
	body.position=Vector3(p.x,water+height,p.y)
	body.rotation.y=heading
	for wing in bird[5]:
		var s=wing[2]
		wing[0].visible=spread>.012
		wing[0].scale=Vector3(.62+.38*spread,1.,maxf(.012,spread))
		wing[0].rotation=Vector3(-s*(.24+.75*cos(stroke)),s*(spread-1.)*1.08,0.)
		wing[1].rotation=Vector3(-s*(.38*cos(stroke-.86)-.21),s*(1.-spread)*1.24,0.)
	var trail=smoothstep(.015,.24,air)*(1.-smoothstep(.74,.976,air))
	for leg in bird[4]:
		var s=leg[2]
		var stride=wrapf(walk*3.+(.5 if s>0 else 0.),0.,1.)
		var lift=sin(PI*clampf((stride-.54)/.46,0.,1.))
		var step=1.-2.*stride/.54 if stride<.54 else -1.+2.*smoothstep(.54,1.,stride)
		var hip=Z*.038*s+U*.32
		var foot=Z*.043*s+X*lerpf(.036*s,.113*step,walking)+U*(-.033+walking*.131*lift-bob+crouch)
		foot=foot.lerp(Z*.035*s-X*.417+U*.257,trail)
		var axis=(foot-hip).normalized()
		var knee=(hip+foot)*.5+Vector3(axis.y,-axis.x,0.)*sqrt(maxf(.0003,.041-(foot-hip).length_squared()*.25))
		join(leg[0],foot,knee,.009)
		join(leg[1],knee,hip,.011)
	return [spread,walking,walk]
func heron(p,angle,scale_factor):
	var b=group(self,Vector3(p.x,water,p.y))
	b.rotation.y=angle
	b.scale=Vector3.ONE*scale_factor
	var white="ece9d7"
	var blue="687e89"
	var ink="253946"
	var legs=[]
	var wings=[]
	for s in [-1,1]:
		var foot=Z*.042*s+X*.043*s-U*.046
		var knee=Z*.042*s+U*.153-X*.041
		legs.append([piece(b,foot,knee,.009,"836338"),piece(b,knee,Z*.04*s+U*.319,.011,"9e8448"),s])
		wings.append(flight_wing(b,s))
	shape(b,U*.339,white,Vector3(.183,.099,.085))
	shape(b,U*.37-X*.021,blue,Vector3(.164,.066,.079))
	plumage(b)
	var tube=MeshInstance3D.new()
	if not neck_skin: build_neck()
	var neck=ShaderMaterial.new()
	neck.shader=neck_shader
	neck.set_shader_parameter("feathers",materials[white].albedo_color)
	tube.mesh=neck_skin
	tube.material_override=neck
	materials[white].cull_mode=BaseMaterial3D.CULL_DISABLED
	b.add_child(tube)
	var head=group(b)
	shape(head,Vector3.ZERO,white,Vector3(.069,.045,.044))
	shape(head,U*.022-X*.018,ink,Vector3(.061,.02,.045))
	plumage(head,true)
	piece(head,X*.046,X*.235-U*.014,.022,"d9932e",true)
	for s in [-1,1]:
		shape(head,X*.023+U*.01+Z*.041*s,"f2ba4e",Vector3.ONE*.01)
		shape(head,X*.026+U*.01+Z*.049*s,ink,Vector3.ONE*.0055)
	var ripple=MeshInstance3D.new()
	var ring=TorusMesh.new()
	ring.inner_radius=.94
	ring.outer_radius=1.
	ring.rings=36
	ring.ring_segments=6
	ripple.mesh=ring
	var glint=StandardMaterial3D.new()
	glint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glint.render_priority=2
	glint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ripple.material_override=glint
	ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(ripple)
	ripple.position=X*.65+U*.004
	ripple.layers=2
	var side=1. if p.x>River.axis(p.y) else -1.
	b.remove_child(ripple)
	add_child(ripple)
	var meal=group(head)
	shape(meal,Vector3.ZERO,"62877e",Vector3(.021,.019,.085))
	for sign_x in [-1.,1.]:
		piece(meal,Z*.055,Z*.113+X*.026*sign_x,.013,"426961",true)
	meal.visible=false
	birds.append([b,neck,head,ripple,legs,wings,meal])
func setup(shore):
	name="Waterlife"
	field=shore.field
	water=shore.level+.004
	ball.height=2.
	ball.radius=1.
	ball.radial_segments=12
	ball.rings=7
	cone.top_radius=.018
	cone.bottom_radius=1.
	cone.radial_segments=10
	for i in 6: school(i)
	for i in range(0,shore.edge_sites.size(),3): dragon(shore.edge_sites[i],i/3)
	habitat.setup(self,randi())
	for b in habitat.birds:
		heron(b.p,b.yaw,[1.,.89,.92][birds.size()])
# Reuse the original 17 rings and 12 sides. Each bird supplies four Bézier controls.
var neck_skin:ImmediateMesh
var neck_shader:Shader
func build_neck():
	neck_skin=ImmediateMesh.new()
	neck_skin.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in range(1,17):
		for j in 13:
			var angle=TAU*j/12.
			for ring in [k,k-1]:
				var u=ring/16.
				neck_skin.surface_set_normal(Vector3.UP)
				neck_skin.surface_add_vertex(Vector3(cos(angle),u,sin(angle)))
	neck_skin.surface_end()
	neck_shader=Shader.new()
	neck_shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec4 feathers : source_color;
uniform vec3 a = vec3(0.12,0.345,0.);
uniform vec3 b = vec3(0.26,0.396,0.);
uniform vec3 c = vec3(0.02,0.514,0.);
uniform vec3 d = vec3(0.17,0.636,0.);
void vertex() {
	float u = VERTEX.y;
	vec3 ab = mix(a,b,u);
	vec3 bc = mix(b,c,u);
	vec3 cd = mix(c,d,u);
	vec3 p = mix(ab,bc,u);
	vec3 q = mix(bc,cd,u);
	vec3 tangent = normalize(q-p);
	vec3 x = normalize(cross(tangent,vec3(0.,0.,1.)));
	vec3 z = cross(x,tangent);
	NORMAL = x*VERTEX.x + z*VERTEX.z;
	VERTEX = mix(p,q,u) + NORMAL*mix(0.047,0.021,smoothstep(0.,0.85,u));
}
void fragment() {
	ALBEDO = feathers.rgb;
	ROUGHNESS = 0.78;
}
"""

func draw_neck(mat,a,b,c,d):
	mat.set_shader_parameter("a",a)
	mat.set_shader_parameter("b",b)
	mat.set_shader_parameter("c",c)
	mat.set_shader_parameter("d",d)

func tick(dt,dust):
	if dt<=0.: return
	habitat.advance(dt,dust)
	t+=dt
	shelter=move_toward(shelter,0. if dust>.48 else 1.,dt*.76)
	for index in fish.size():
		var f=fish[index]
		var swimmer=habitat.shoal[index]
		f[0].visible=swimmer.hide<=0.
		if not f[0].visible:
			f[5]=false
			continue
		var p=swimmer.p
		var v=swimmer.v
		var d=Sea.at(field,p)
		var speed=smoothstep(.09,1.02,v.length())
		f[0].position=Vector3(p.x,water-.009,p.y)
		var heading=-v.angle() if v.length()>.018 else f[0].rotation.y
		if f[5]: heading=lerp_angle(f[0].rotation.y,heading,1.-exp(-dt*11.))
		f[0].rotation.y=heading
		f[5]=true
		f[4]+=dt*(5.8+7.1*speed+6.*swimmer.fright)
		f[1].set_shader_parameter("beat",f[4])
		f[1].set_shader_parameter("strength",.28+.69*speed)
		f[1].set_shader_parameter("clarity",smoothstep(.15,.41,d[0])*(.97-.34*smoothstep(.46,1.68,d[1])))
	for i in darts.size():
		var dr=darts[i]
		var a=t*.92+i*3.7
		var g=dr[0]
		var p=dr[1]
		var flight=a+.58*sin(a*1.5)
		g.visible=shelter>.1
		g.position=Vector3(p.x+.67*cos(flight),water+.47+.16*sin(a*2.)+.051*cos(a*4.3)-.38*(1.-shelter),p.y+.42*sin(2.*flight))
		g.rotation.y=-atan2(.84*cos(2.*flight),-.67*sin(flight))
		g.rotation.z=.077*sin(a*3.7)+.065*cos(flight)
		for arm in dr[2]:
			var beat=t*68.+i+arm[2]*.68
			arm[0].rotation.x=-arm[1]*(.13+.48*sin(beat))
			arm[0].rotation.z=.22*cos(beat)
	for i in birds.size():
		var bird=birds[i]
		var state=pose_bird(bird,i)
		var bstate=habitat.birds[i]
		var folded=state[0]
		var dip=0.
		if bstate.state=="strike": dip=smoothstep(.0,.285,bstate.age)*(1.-smoothstep(.39,1.03,bstate.age))
		var wave=clampf(bstate.mark_age/.93,0.,1.)
		bird[3].visible=wave<1.
		if bird[3].visible:
			var radius=.022+wave*bstate.mark_size
			bird[3].position=Vector3(bstate.mark.x,water+.004,bstate.mark.y)
			bird[3].scale=Vector3(radius,.024,radius)
			bird[3].material_override.albedo_color=Color(.75,.89,.79,.45*(1.-wave))
		var meal=bird[6]
		meal.visible=bstate.meal>0.
		if meal.visible:
			meal.position=X*lerpf(.048,.184,smoothstep(.0,.5,bstate.meal))-U*.012
			meal.scale=Vector3.ONE*smoothstep(.0,.32,bstate.meal)
			meal.rotation.x=.26*sin(22.*t)
		var look=sin(t*.87+i*5.)*.125*(1.-dip)*(1.-folded)
		var a=U*.345+X*.123
		var b=U*(.396-.16*dip)+X*(.261+.073*dip)
		var c=U*(.514-.256*dip)+X*(.019+.41*dip)
		var end=U*(.636-.5*dip+.018*sin(t*1.61+i)*(1.-dip))+X*lerpf(.172,bstate.reach/bird[0].scale.x-.177,dip)+Z*look*.49
		b=b.lerp(X*.243+U*.312,folded)
		c=c.lerp(X*.082+U*.48,folded)
		end=end.lerp(X*.249+U*.452,folded)
		end.x+=.026*state[1]*sin(state[2]*12.*PI)
		draw_neck(bird[1],a,b,c,end)
		bird[2].position=end
		bird[2].rotation=Vector3(0,-look*3.,-.11-.57*dip+.064*sin(t*2.+i)+.42*sin(PI*clampf(bstate.meal/.68,0.,1.)))


