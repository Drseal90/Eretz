extends "res://view/nature_engine.gd"
## A single time source for CPU groups, wing joints and shader animation.
var feathers:Array[StandardMaterial3D]=[]
var sky_tint:=Color.WHITE:
	set(value):
		if value==sky_tint: return
		sky_tint=value
		for material in feathers: material.albedo_color=value

var rate:=1.
var activity:=1.
var wind:=Vector2.ZERO
var phase:=0.
var stride_delta:=0.
var accumulator:=0.
var phase_label:="glide"
var wingbeat:=0.

func _init():
	# Pace, abundance, duration of powered flight.
	super({"natural":[1.,1.,.39],"forage":[.72,1.35,.23],"active":[1.34,1.6,.68]})

func advance(delta:float,flow:Vector2,rain:float,dust:float,heat:float):
	var p:Array=profiles[preset]
	var storm=maxf(rain,dust)
	wind=wind.lerp(flow,1.-exp(-delta*1.7))
	rate=lerpf(rate,float(p[0])*(1.-.29*heat),1.-exp(-delta*2.1))
	activity=lerpf(activity,float(p[1])*(1.-.64*storm),1.-exp(-delta*2.))
	stride_delta=delta*rate
	time+=stride_delta
	phase+=stride_delta*(.26+.036*wind.length())
	wingbeat+=stride_delta*(9.5+wind.length()*3.2)
	phase_label="shelter" if storm>.55 else ("flap" if drive(0)>.35 else "glide")

func drive(i:int)->float:
	var duty=float(profiles[preset][2])
	return smoothstep(-.17,.17,sin(1.78*time+i*.47+seed_value*.01)-(1.-2.*duty))

func apply(mat:ShaderMaterial,active:bool):
	mat.set_shader_parameter("motion_clock",time if active else -1.)
	mat.set_shader_parameter("motion_debug",active and debug)
	mat.set_shader_parameter("drift",wind if active else Vector2.ZERO)

func count_ratio(kind:int)->float:
	if kind>=6: return 1.
	return clampf(activity*float([.45,.76,1.][quality]),0.,1.65)

func tick_herds(herds:RefCounted,people:PackedVector2Array):
	# Bound the catch-up work after a slow frame, retain sub-frame remainder.
	var tick=1./float([12,24,48][quality])
	accumulator+=minf(stride_delta,.25)
	while accumulator>=tick:
		herds.step(tick,people)
		accumulator-=tick

func path(angle:float,i:int,level:float)->Vector3:
	var r=6.+i*.43
	return Vector3(32.+r*cos(angle)+wind.x*.72,level+2.15+.41*sin(angle*2.6+i)+.15*i,30.+r*.82*sin(angle)+wind.y*.72)

# Local forward is -Z. Each outer wing pivots at its own wrist.
func _face(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color):
	s.set_color(tint)
	for v in [a,b,c]: s.add_vertex(v)

func _section(s:SurfaceTool,rows:Array):
	for j in range(1,rows.size()):
		var a=rows[j-1]
		var b=rows[j]
		for k in 3:
			var lift_a=.014 if (a[0]!=.213 and a[0]!=0.) else 0.
			var lift_b=.014 if b[0]!=.213 else 0.
			var u=k/3.
			var v=(k+1)/3.
			var tint=Color(b[4]).darkened(k*.048)
			var p=Vector3(a[0],a[1]+lift_a*sin(PI*u),lerpf(a[2],a[3],u))
			var q=Vector3(b[0],b[1]+lift_b*sin(PI*u),lerpf(b[2],b[3],u))
			var r=Vector3(a[0],a[1]+lift_a*sin(PI*v),lerpf(a[2],a[3],v))
			var t=Vector3(b[0],b[1]+lift_b*sin(PI*v),lerpf(b[2],b[3],v))
			var inner=Color(a[4]).darkened(k*.048) if a[4]!="" else tint
			for point in [p,q,r,r,q,t]:
				s.set_color(inner if point==p or point==r else tint)
				s.add_vertex(point)

func _oval(s:SurfaceTool,center:Vector3,radii:Vector3,color:Color):
	for j in 8:
		for k in 12:
			var ring=[]
			for uv in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var u=(k+uv.x)*TAU/12.
				var v=(j+uv.y)*PI/8.
				ring.append(center+Vector3(cos(u)*sin(v),cos(v),sin(u)*sin(v))*radii)
			var tint=color.darkened(.24*smoothstep(1.,7.,j))
			_face(s,ring[0],ring[1],ring[2],tint)
			_face(s,ring[2],ring[3],ring[0],tint)

# Overlapping vanes with a raised shaft and a rounded, swept tip.
func _feather(s:SurfaceTool,root:Vector3,tip:Vector3,width:float,tint:Color,white:=false):
	var lateral=(tip-root).cross(Vector3.UP).normalized()
	var prior=[]
	for i in 9:
		var t=i/8.
		var arc=sin(t*PI)
		var shaft=root.lerp(tip,t)+Vector3.UP*(.003*arc-.005*t*t)+lateral*.003*arc
		var w=width*(.82+.18*arc)*sqrt(1.-smoothstep(.86,1.,t))
		var row=[shaft-lateral*w,shaft+Vector3.UP*w*.17,shaft+lateral*w*.94]
		if i>0:
			var col=tint.lerp(Color("f8f4e8"),smoothstep(.78,1.,t)*.91 if white else .0)
			for lane in 2:
				var strip=[prior[lane],row[lane],prior[lane+1],prior[lane+1],row[lane],row[lane+1]]
				for v in strip:
					s.set_color(col.lightened(.115) if v==prior[1] or v==row[1] else col.darkened(.145))
					s.add_vertex(v)
		prior=row

func _plumage(part:int)->ArrayMesh:
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=sky_tint
	feathers.append(mat)
	s.set_material(mat)
	if part==0:
		_section(s,[[0.,0.,-.071,.088,""],[.078,.006,-.067,.1,"eee9da"],[.151,.012,-.083,.068,"d5d8d5"],[.213,0.,-.103,.027,"c3ccd1"]])
		for k in 11:
			var u=k/10.
			var x=.032+.157*u
			var y=.006+.007*sin(u*PI)
			_feather(s,Vector3(x,y,.005-.049*u),Vector3(x+.012+.018*u,y-.006,.112-.058*u*u+.0018*sin(k*1.8)),.0117,Color("d9deda").darkened(.09*u))
	elif part==1:
		_section(s,[[0.,0.,-.103,.027,"c3ccd1"],[.067,-.008,-.069,.045,"cbd2d3"],[.126,-.019,-.012,.057,"647484"],[.191,-.03,.075,.081,"394352"]])
		for k in 8:
			var u=k/7.
			var x=.008+u*.114
			var start=Vector3(x,.004-.018*u,-.055+.061*u)
			var end=Vector3(.052+.153*u,-.008-.023*u,.067+.042*sin(PI*u*.84))
			var ink=Color("c6cfd1").lerp(Color("303946"),smoothstep(.04,.79,u))
			_feather(s,start,end,.014,ink,k>=5)
	else:
		_oval(s,Vector3.ZERO,Vector3(.048,.047,.144),Color("f9f4df"))
		_oval(s,Vector3(0,.026,-.124),Vector3(.039,.041,.052),Color("fff9e9"))
		_oval(s,Vector3(0,.02,-.183),Vector3(.013,.011,.038),Color("eaa444"))
		for side in [-1,1]:
			_oval(s,Vector3(.035*side,.037,-.143),Vector3.ONE*.006,Color("211d1d"))
			_section(s,[[0.,.0,.079,.219,""],[.038,.005,.106,.216,"ecebdf"],[.066,.013,.19,.206,"dddede"]].map(func(a): a[0]*=side; return a))
			for j in 4:
				_feather(s,Vector3(side*.007*j,.009,.095),Vector3(side*(.008+.015*j),.012,.23-.003*j*j),.011,Color("f7f2e6"))
	return s.commit()

func fly(group:Node3D,level:float):
	if group.get_child_count()==0:
		var meshes=[_plumage(0),_plumage(1),_plumage(2)]
		for i in 5:
			_rig(group,meshes,.81+.045*sin(i*3.7))
	for i in 5:
		var bird=group.get_child(i)
		bird.visible=i<int([2,4,5][quality])
		if not bird.visible: continue
		var angle=phase+i*.19+.041*sin(time*.48+i)
		var tangent=(path(angle+.015,i,level)-path(angle-.015,i,level)).normalized()
		var beat=drive(i)
		var cycle=wingbeat*(1.+.014*i)+i*.96+.12*sin(.72*time+i)
		# Shorter powered downstroke, smoother recovery, trailing wrist.
		var stroke=cycle-.18*cos(cycle)
		var roll=.175+.085*sin(angle*2.+i)+.026*sin(time*1.9+i)
		bird.position=path(angle,i,level)+Vector3.UP*(.014*beat*sin(stroke-1.8)+.033*sin(1.42*time+i))
		bird.basis=Basis.looking_at(tangent,Vector3.UP).rotated(tangent,roll)
		for j in 2:
			var arm=bird.get_child(j).get_child(0)
			arm.rotation.z=lerpf(.19+.046*sin(time*1.7+i+j),.16+.61*sin(stroke),beat)
			arm.get_child(0).rotation.z=-.18+.028*sin(time*2.1+i+j)+beat*(.32*sin(stroke-.82)-.18*maxf(0.,cos(stroke)))

func _rig(group,meshes,size):
	var bird=Node3D.new()
	group.add_child(bird)
	bird.scale=Vector3.ONE*size
	for side in [-1,1]:
		var arm=MeshInstance3D.new()
		arm.mesh=meshes[0]
		var mirror=Node3D.new()
		bird.add_child(mirror)
		mirror.scale.x=side
		mirror.add_child(arm)
		var wrist=MeshInstance3D.new()
		wrist.mesh=meshes[1]
		wrist.position.x=.213
		arm.add_child(wrist)
	var body=MeshInstance3D.new()
	body.mesh=meshes[2]
	bird.add_child(body)

# Separate silhouettes for the raptor, migrating storks and grove birds.
func _flight_mesh(kind:int,part:int)->ArrayMesh:
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=sky_tint
	feathers.append(mat)
	s.set_material(mat)
	var eagle=kind==1
	var stork=kind==2
	var coat=["","68412c","f5efe2","867157"][kind]
	var hood=["","b5834c","fff8ec","50473f"][kind]
	var ink=Color(["","392e29","303039","403d40"][kind])
	if part==0:
		_section(s,[[0.,0.,-.063,.102,coat],[.074,.009,-.093,.121,coat],[.15,.01,-.097,.114,hood],[.213,0.,-.109,.075,coat]])
		for k in 10:
			var u=k/9.
			var x=.025+.17*u
			if eagle:
				_feather(s,Vector3(x,.016,-.05),Vector3(x+.022,.017,.097-.018*u),.012,Color("996338").darkened(.17*u))
			var col=ink.lightened(.1*u) if stork else Color(coat).darkened(.29+.075*sin(k))
			_feather(s,Vector3(x,.006,.027),Vector3(x+.025,-.006,.152-.035*u*u),.014,col)
	elif part==1:
		_section(s,[[0.,0.,-.109,.075,coat],[.078,-.004,-.086,.071,coat],[.139,-.012,-.075,.041,"504542"],[.174,-.016,-.042,.013,"393537"]])
		for k in 8:
			var u=k/7.
			var p=Vector3(.034+u*.095,.002-.009*u,.018-.085*u)
			var end=Vector3(.096+.183*sin(u*1.72),-.016+.014*u,.122-.208*u)
			if kind==3: end=Vector3(.094+.19*u,-.019,.114-.048*u)
			_feather(s,p,end,.019,ink.lightened(.08*sin(k*2.)+.08))
	else:
		_oval(s,Vector3.ZERO,Vector3(.058,.056,.158),Color(coat))
		if not stork:
			_oval(s,Vector3(0,-.021,-.013),Vector3(.052,.042,.132),Color("bb8955" if eagle else "dec9a5"))
		var z=-.306 if stork else -.135
		if stork:
			_oval(s,Vector3(0,.024,-.188),Vector3(.021,.022,.139),Color(coat))
		_oval(s,Vector3(0,.03,z),Vector3(.042,.043,.053),Color(hood))
		var beak=Color("ca5532") if stork else Color("deaa49")
		_oval(s,Vector3(0,.023,z-(.097 if stork else .059)),Vector3(.015,.013,.069 if stork else .03),beak)
		if eagle:
			_oval(s,Vector3(0,.012,z-.082),Vector3(.008,.017,.009),Color("4a3325"))
			for side in [-1,1]:
				_oval(s,Vector3(side*.036,.048,z-.018),Vector3(.007,.005,.025),Color("54321e"))
		for side in [-1,1]:
			_oval(s,Vector3(.038*side,.04,z-.018),Vector3.ONE*.008,Color("1a1714"))
			if stork: _oval(s,Vector3(side*.015,-.01,.249),Vector3(.005,.005,.165),Color("bd5b39"))
			for j in 5:
				var u=j*.25
				_feather(s,Vector3(side*.017*u,.008,.09),Vector3(side*(.009+.082*u),.012,(.19 if stork else .265)-.032*u*u),.016,Color(coat).darkened(.27*u))
	return s.commit()

func _route(kind:int,i:int,t:float,back:bool)->Vector3:
	if kind==1:
		var a=.216*t+i*2.9
		return Vector3(37.+9.*cos(a),7.55+.49*sin(a*1.6)+.8*i,15.+6.*sin(a))
	var side=1. if i%2 else -1.
	var row=ceilf(i*.5)
	if kind==2:
		# Rotate both arms of the V with the leader's tangent.
		var a=t*.102-.77
		var direction=1. if back else -1.
		var forward=Vector3(-21.*sin(a),0.,direction*17.*cos(a)).normalized()
		var across=forward.cross(Vector3.UP)
		var lead=Vector3(28.+21.*cos(a),11.15+.37*sin(t*.47),28.+direction*17.*sin(a))
		var gap=row*(.83+.035*sin(t*.62+row))+.07*sin(t+i)
		return lead+across*side*gap-forward*(row*.89+.13*sin(t*.69+i))+Vector3.UP*(.13*sin(t*1.38+i)+.053*row)
	var a=.44*t-.175*row
	var r=4.7+side*(.45+.16*row)+.135*sin(t*1.61+i)
	return Vector3(13.+r*cos(a),4.95+.34*sin(t*1.17+i*2.)+.16*side,12.+r*.76*sin(a)+.085*sin(i+t))

func sky(groups:Array,month:int,rain:float,dust:float,eye:Vector3,focus:int):
	for kind in range(1,4):
		var group=groups[kind-1]
		group.visible=rain<=(.5 if kind==1 else .3) and dust<=.5
		if kind==2 and month not in [1,2,7,8] and focus!=2: group.visible=false
		if not group.visible: continue
		var count=[0,2,11,9][kind]
		var scale_factor=[0.,1.16,.865,.39][kind]
		if not group.get_child_count():
			var meshes=[_flight_mesh(kind,0),_flight_mesh(kind,1),_flight_mesh(kind,2)]
			for i in count: _rig(group,meshes,scale_factor)
		var limit=count if quality==2 else (count-2 if quality==1 else 5)
		if kind==1: limit=1 if quality==0 else 2
		if kind==3 and rain>.05: limit=mini(limit,5)
		for i in count:
			var bird=group.get_child(i)
			bird.visible=i<limit
			if not bird.visible: continue
			var pos=_route(kind,i,time,month>=6)
			var ahead=(_route(kind,i,time+.035,month>=6)-_route(kind,i,time-.035,month>=6)).normalized()
			var cycle=time*[0.,5.6,6.7,17.8][kind]+i*1.73+.19*sin(i+time)
			var drive_wave=sin(time*[0.,.81,1.24,2.6][kind]-.44*ceilf(i*.5)+.16*i)
			var beat=smoothstep([0.,.69,.02,-.76][kind], [0.,.98,.58,-.22][kind],drive_wave)
			var roll=[0.,.31,.105,.32][kind]+.055*sin(time+i)
			if kind==2 and month<6: roll=-roll
			bird.basis=Basis.looking_at(ahead,Vector3.UP).rotated(ahead,roll)
			bird.position=pos+Vector3.UP*.016*beat*sin(cycle-1.7)+Vector3(wind.x,0.,wind.y)*.19
			var fade=smoothstep(.65,2.1,eye.distance_to(pos)) if focus==kind else smoothstep(1.8,5.8,eye.distance_to(pos))
			bird.scale=Vector3.ONE*scale_factor*maxf(.001,fade)
			for j in 2:
				var arm=bird.get_child(j).get_child(0)
				arm.rotation.z=lerpf(.12+.036*sin(time*1.5+i+j),.09+(.84 if kind==3 else .56)*sin(cycle-.17*cos(cycle)),beat)
				arm.get_child(0).rotation.z=-.11+.036*sin(time+i)+beat*(.35*sin(cycle-.97)-.17*maxf(0.,cos(cycle)))

