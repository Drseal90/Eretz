extends Node3D
const P=preload("res://view/dock_props.gd")
var body
var jug
var liquid
var feet=[]
var arms=[]
var cords=[]
var cloth
func piece():
	var p=P.new()
	add_child(p)
	p.begin()
	return p
func seal(p):
	p.finish_prop()
	for ch in p.get_children(): ch.material_override=P.silk
func link(tint,width):
	var p=piece()
	p.pole(0,0,0,width,1.,tint)
	seal(p)
	return p
func span(p,a,b):
	var d=b-a
	var basis_link=Basis(Quaternion(Vector3.UP,d.normalized()))
	basis_link.y*=d.length()
	p.transform=Transform3D(basis_link,(a+b)*.5)

# Повторно используем только геометрию. Поза и видимость у каждой фигуры свои.
static var bodies={}
func meshes_of(part):
	var result=[]
	for child in part.get_children(): result.append(child.mesh)
	return result

func from_meshes(meshes):
	var part=Node3D.new()
	add_child(part)
	for mesh in meshes:
		var child=MeshInstance3D.new()
		child.mesh=mesh
		child.material_override=P.silk
		child.visibility_range_end=58
		part.add_child(child)
	return part

func build(color):
	cloth=color
	if not bodies.has(color):
		build_body(color)
		bodies[color]=[meshes_of(body),meshes_of(feet[0]),meshes_of(arms[0][0]),meshes_of(arms[0][1]),meshes_of(jug),meshes_of(cords[0])]
	else:
		var parts=bodies[color]
		body=from_meshes(parts[0])
		for i in 2:
			feet.append(from_meshes(parts[1]))
			arms.append([from_meshes(parts[2]),from_meshes(parts[3])])
		jug=from_meshes(parts[4])
		for i in 2: cords.append(from_meshes(parts[5]))
	add_liquid()

func build_body(color):
	cloth=color
	body=piece()
	body.pole(0,.042,0,.096,.183,color,81)
	body.pole(0,.058,0,.096,.024,P.WOOD)
	body.pole(0,-.016,0,.103,.114,color,87)
	body.pole(0,-.064,0,.103,.012,P.REED)
	body.box(0,.203,0,.141,.137,.137,P.BRICK)
	body.box(0,.205,-.055,.15,.134,.056,P.WOOD)
	for side in [-1,1]:
		body.box(.033*side,.214,.07,.014,.018,.009,P.ASH)
	body.box(0,.195,.073,.021,.023,.018,P.BRICK)
	body.pole(0,.268,0,.099,.062,P.FLAX,73)
	body.pole(0,.249,0,.101,.023,P.REED)
	body.pole(0,.269,0,.095,.01,color)
	body.box(-.057,.189,-.087,.067,.142,.031,P.FLAX,-.15)
	seal(body)
	for side in [-1,1]:
		var foot=piece()
		foot.pole(0,-.061,0,.026,.116,P.BRICK)
		foot.box(0,-.114,.015,.061,.038,.098,P.WOOD)
		seal(foot)
		feet.append(foot)
		arms.append([link(color,.031),link(P.BRICK,.023)])
	jug=piece()
	jug.pole(0,-.044,0,.049,.077,P.POT,168)
	jug.pole(0,.012,0,.083,.04,P.POT,94)
	jug.pole(0,.046,0,.079,.032,P.POT,64)
	jug.pole(0,.012,0,.084,.019,P.FLAX,97)
	jug.pole(0,.012,0,.085,.007,P.RED,98)
	jug.pole(0,.074,0,.049,.027,P.POT)
	jug.pole(0,.089,0,.06,.015,P.POT)
	jug.pole(0,.097,0,.048,.003,P.SHADE)
	for side in [-1,1]:
		var last=Vector3(side*.041,.077,0)
		for i in range(1,9):
			var a=PI*i/8.
			var p=Vector3(side*(.049+.052*sin(a)),.035+.042*cos(a),0)
			jug.rod(last,p,.015,P.POT)
			last=p
	seal(jug)
	for i in 2: cords.append(link(P.REED,.006))

func add_liquid():
	liquid=MeshInstance3D.new()
	var mesh=CylinderMesh.new()
	mesh.top_radius=.044
	mesh.bottom_radius=.047
	mesh.height=.004
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("417d76")
	mat.emission_enabled=false
	mat.emission=Color("0c4142")
	mesh.material=mat
	liquid.mesh=mesh
	jug.add_child(liquid)
	liquid.position.y=.1


func pose(phase,walking,t,water,amount,domestic=false):
	var lift=smoothstep(0.,.40,t)*(1.-smoothstep(1.59,1.98,t))
	var reach=smoothstep(.32,.78,t)*(1.-smoothstep(1.26,1.68,t))
	var dip=smoothstep(.73,1.,t)*(1.-smoothstep(1.04,1.3,t))
	var bob=.013*absf(sin(phase))*walking
	body.position=Vector3(0,.15+bob,.028*reach)
	body.rotation.x=.54*reach
	body.rotation.y=.084*sin(phase)*walking
	var hold=Vector3(0,.216+bob+.094*lift-.147*reach,.163+.098*reach)
	if domestic:
		# Поднимаем сосуд над каменным венцом до опускания на шнурах.
		hold.y+=.177*reach
		hold.z+=.056*reach
		body.rotation.x=.36*reach
	jug.position=hold.lerp(Vector3(0,water-.021,.408 if domestic else .344),dip)
	jug.rotation.x=1.36*dip+.05*sin(phase)*walking
	liquid.visible=amount>0.
	for i in 2:
		var side=2*i-1
		var f=feet[i]
		f.position=Vector3(.042*side,.137+.029*maxf(0.,side*cos(phase))*walking,.063*side*sin(phase)*walking)
		f.rotation.x=-.17*side*sin(phase)*walking
		var shoulder=body.transform*Vector3(.075*side,.111,0)
		var hand=hold+Vector3(.092*side,.032,0)
		cords[i].visible=dip>.002
		if dip>.002: span(cords[i],hand,jug.transform*Vector3(side*.095,.035,0))
		var elbow=(shoulder+hand)*.5+Vector3(side*.038,-.065,.004)
		span(arms[i][0],shoulder,elbow)
		span(arms[i][1],elbow,hand)
