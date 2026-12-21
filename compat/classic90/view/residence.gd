extends Node3D
# ERETZ V3. Local units are grid cells. South (+Z) is the entry.
enum {NATIVE,CUT,BRICK,EARTH,LIME,ROOF,WOOD,REED,WOOL,RED,FLAX,POT,SHADE,ASH}
const PALETTE=["d8c6a0","dccbaa","b58a63","c5ab87","e1d5b8","b99a74","75573f","b8a16b","604b3b","9c4938","cfc0a2","b56b4c","3b3026","584437"]
const PARTS=["Structure","Roofs","Furnishings","Roof_details","Interior"]
static var shared
static var primitives={}
var bins=[]
var part=0
var rank
var style
var stone
var finish
var lev=0.
var env
var rng=RandomNumberGenerator.new()
var tris=0
var origin2
var side
var steps=[]
var export_mode=false

func ground(x,z):
	if not env: return 0.
	return env.relief.height_at(origin2+Vector2(x,z).rotated(-rotation.y))*env.RISE-position.y

func build(l,n,land=null,variant=0):
	env=land
	rank=l
	side=n
	style=variant
	origin2=Vector2(position.x,position.z)
	rng.seed=l*2857+937*style
	stone=CUT if rank>=6 else NATIVE
	finish=[WOOL,WOOL,BRICK,EARTH,EARTH,EARTH,LIME,LIME][rank]
	for i in PARTS.size():
		bins.append([PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedInt32Array(),PackedVector2Array()])
	if not shared and land:
		shared=ShaderMaterial.new()
		shared.shader=load("res://view/harmony.gdshader")
		shared.set_shader_parameter("grain",land._noise_tex)
	match rank:
		1: tent()
		2:
			room(0,-.28,1.56,1.06,1)
			arbor(-.32,.26,.82,.45,.65)
			jars(.56,.48)
			ladder(.55,.31,.96)
		3:
			room(0,-.77,2.55,1.,1)
			room(-.9,.47,.74,1.48,1)
			fence(1.28,.39,true)
			arbor(.75,-.23,.88,.79,.74)
			jars(.9,.78)
			ladder(-.47,.47,1.,true)
			mill(.53,.31)
		4:
			room(0,-.69,2.58,1.18,2)
			room(-.89,.53,.8,1.26,1)
			arbor(.31,-.06,1.48,.67,.84,true)
			stairs(1.12,1.16,9)
			jars(-.28,.92)
			ladder(-.78,.01,1.,false,1.08)
		5:
			room(0,-.76,2.64,1.08,2)
			room(-.92,.53,.8,1.5,1)
			room(1.,.23,.64,.9,1)
			fence(1.33,.5,true)
			arbor(.03,-.19,1.14,.61,.83,true)
			carpet(.03,.72,.47,.75)
			jars(.95,.9)
			ladder(-.87,-.06,1.,false,1.08)
			banner(.49,1.57,-.2,.25,.68)
		6,7: estate()
	flush()

func primitive(key):
	if not primitives.has(key):
		var mesh
		if key==0: mesh=BoxMesh.new()
		else:
			mesh=CylinderMesh.new()
			mesh.height=1.
			mesh.bottom_radius=.5
			mesh.top_radius=.5*key/100.
			mesh.radial_segments=10
			mesh.rings=0
		primitives[key]=mesh.get_mesh_arrays()
	return primitives[key]

func shape(pos,dims,mat,rot=Vector3.ZERO,key=0,tone=1.):
	var b=bins[part]
	var a=primitive(key)
	var basis=Basis.from_euler(rot)
	var color=Color(PALETTE[mat])*(tone*(.977+.023*style if mat in [EARTH,ROOF,LIME,WOOL] else 1.))
	color.a=1
	var start=b[0].size()
	var uv2=Vector2(mat,1. if dims.y>maxf(dims.x,dims.z) else 0.)
	for k in a[0].size():
		var v=basis*(a[0][k]*dims)+pos
		var normal=basis*(a[1][k]/dims).normalized()
		b[0].append(v)
		b[1].append(normal)
		b[2].append(color)
		b[3].append(uv2)
		b[5].append(Vector2(v.x,v.z) if absf(normal.y)>.68 else Vector2(v.z if absf(normal.x)>.68 else v.x,v.y))
	for j in a[12]: b[4].append(start+j)

func box(x,y,z,w,h,d,mat,tilt=0.,tone=1.):
	shape(Vector3(x,y,z),Vector3(w,h,d),mat,Vector3(0,0,tilt),0,tone)

func pole(x,y,z,r,h,mat,ratio=100):
	shape(Vector3(x,y,z),Vector3(2*r,h,2*r),mat,Vector3.ZERO,ratio)

func rod(a,b,r,mat):
	var dir=b-a
	var rot=Basis(Quaternion(Vector3.UP,dir.normalized())).get_euler()
	shape((a+b)*.5,Vector3(r,dir.length(),r),mat,rot,100)

func flush():
	for i in bins.size():
		var b=bins[i]
		if b[0].is_empty(): continue
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[0]=b[0]
		a[1]=b[1]
		a[3]=b[2]
		a[4]=b[5]
		a[5]=b[3]
		a[12]=b[4]
		tris+=b[4].size()/3
		var node=MeshInstance3D.new()
		node.name=PARTS[i]
		node.mesh=ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		node.material_override=shared
		if i in [2,3,4]:
			node.visibility_range_end=44 if i!=4 else 32
			node.visibility_range_end_margin=3
		add_child(node)
	bins.clear()

func cutaway(on):
	for child in get_children():
		if str(child.name) in ["Roofs","Roof_details"]: child.visible=not on

func base(x,z,w,d,top):
	var low=0.
	for u in [-.5,0.,.5]:
		for v in [-.5,0.,.5]: low=minf(low,ground(x+w*u,z+d*v))
	low-=.065
	box(x,(top+low)*.5,z,w,top-low,d,stone)

func room(x,z,w,d,floors,start_floor=0):
	var front=z+d*.5
	var rear=z-d*.5
	var height=floors*.92
	var thick=.108
	if start_floor==0: base(x,z,w+.03,d+.03,.075)
	for f in range(start_floor,floors):
		var y=.072+f*.92
		var skin=stone if rank>=3 and f==0 else finish
		var doorw=minf(.33,w*.39)
		var wh=.89
		var edge=(w-doorw)*.5
		var top= .62 if f==0 else .59
		# Open front with solid jambs, a recessed timber door and a real lintel.
		for s in [-1,1]:
			var dx=x+s*(w-edge)*.5
			var wallx=x+s*(w-thick)*.5
			var m=skin if rank!=3 or w>1. else EARTH
			box(wallx,y+wh*.5,z,thick,wh,d-.22,m)
			box(dx,y+wh*.5,front-.055,edge,wh,.11,m)
			if w>1.45: window(dx,y+.483,front+.004,0)
			if d>.76: window(x+s*(w*.5+.005),y+.49,z,s)
		box(x,y+wh*.5,rear+.055,w,wh,.11,skin)
		box(x,y+(wh+top)*.5,front-.055,doorw,wh-top,.11,skin)
		box(x,y+top,front+.012,doorw+.135,.069,.15,WOOD)
		if f==0:
			box(x,y+.309,front-.1,doorw,.618,.024,SHADE)
			for j in 5:
				box(x+(j-2)*doorw/5.,y+.285,front-.073,doorw*.19,.57,.033,WOOD,0.,.83+.04*j)
			for dy in [.11,.43]: box(x,y+dy,front-.05,doorw-.025,.034,.021,ASH)
			threshold(x,front,doorw+.12)
		else:
			box(x,y+.27,front-.076,doorw,.54,.035,SHADE)
			box(x,y+.135,front+.01,doorw+.06,.26,.075,stone)
		if f==0 and rank>2:
			for s in [-1,1]:
				var cx=x+s*(w*.5-.059)
				for j in 5:
					box(cx,y+.086+j*.17,front-.056,.134 if j%2 else .17,.162,.143,stone,0.,rng.randf_range(.9,1.03))
		if f==0 and floors>1:
			box(x,y+.881,z,w+.042,.072,d+.045,ROOF)
		for k in range(1,ceili(w/.23)):
			var bx=x-w*.5+w*k/ceili(w/.23)
			box(bx,y+.796,front+.018,.054,.065,.145,WOOD)
		part=4
		if w>1.7:
			box(x-.26,y+.37,z,.09,.74,.09,WOOD)
			box(x,y+.767,z,w-.18,.075,.095,WOOD)
			box(x+.31,y+.22,z+.08,.08,.44,d-.25,EARTH)
		part=0
	part=1
	var cap=height+.055
	box(x,cap,z,w+.055,.103,d+.055,ROOF)
	for s in [-1,1]:
		box(x,cap+.109,z+s*(d-.069)*.5,w,.129,.082,finish)
		box(x+s*(w-.075)*.5,cap+.105,z,.082,.121,d-.165,finish)
	part=3
	if w>1.5:
		for j in 3:
			box(x-w*.32,cap+.078,rear+.22+j*.061,.49,.04,.054,REED,0.,.88+j*.035)
	part=0

func window(x,y,z,s):
	var old=part
	var sidewall=s!=0
	box(x,y,z,.022 if sidewall else .147,.228,.147 if sidewall else .022,SHADE)
	for off in [-.124,.124]:
		box(x+s*.009,y+off,z if sidewall else z+.009,.071 if sidewall else .216,.04,.216 if sidewall else .071,WOOD if off>0 else NATIVE)
	part=2
	for j in [-1,1]:
		box(x+(s*.015 if sidewall else j*.035),y,z+(j*.035 if sidewall else .015),.014,.212,.014,WOOD)
	part=old

func threshold(x,z,w):
	var delta=.078-ground(x,z+.12)
	var count=clampi(ceili(delta/.07),1,5)
	for j in count:
		var p=z+.055+j*.093
		if p>side*.5-.04: break
		base(x,p,w+.02*j,.106,.076-j*delta/count)
	steps.append(Vector2(x,z))

func arbor(x,z,w,d,h,columns=false):
	var end=z+d
	for s in [-1,1]:
		var a=x+s*(w*.5-.068)
		base(a,end,.137,.137,.093)
		pole(a,h*.5+.037,end,.052 if columns else .032,h-.074,stone if columns else WOOD,84)
		box(a,h-.051,end,.122,.067,.121,WOOD)
	box(x,h,end,w+.08,.057,.061,WOOD)
	part=1
	var cnt=ceili(w/.175)
	for i in cnt+1:
		box(x-w*.5+i*w/cnt,h+.042,z+d*.5,.038,.044,d+.18,WOOD)
	part=3
	for j in ceili(d/.042):
		box(x,h+.075+rng.randf_range(-.006,.006),z+.042*j,w+.07,.026,.044,REED,0.,rng.randf_range(.78,1.))
	part=0

func fence(r,h,right):
	if right: base(r-.069,.55,.125,2*r-1.1,h)
	for s in [-1,1]:
		var end=r if right else r-(1.05 if rank==7 else .88)
		base(s*(end+.28)*.5,r-.06,end-.28,.132,h)
		base(s*.334,r-.065,.157,.186,.73)
		box(s*.334,.76,r-.065,.19,.067,.22,stone)
	box(0,.825,r-.065,.9,.086,.176,WOOD)
	steps.append(Vector2(0,r))

func ladder(x,z,h,along=false,y=0.):
	part=2
	for s in [-1,1]:
		var a=Vector3(x+(0. if along else s*.114),y,z+(s*.114 if along else 0.))
		rod(a+Vector3(.24 if along else 0.,0.,0. if along else .24),a+Vector3.UP*(h+.23),.029,WOOD)
	for i in 9:
		var off=.24*(1.-(i+1)*.1)
		box(x+(off if along else 0.),y+(h+.23)*(i+1)*.1,z+(0. if along else off),.03 if along else .25,.026,.25 if along else .03,WOOD)
	part=0

func stairs(x,z,n):
	for j in n: base(x,z-j*.133,.355,.139,(j+1)*.101)

func jar(x,z,s):
	var y=ground(x,z)-.017
	for a in [[.04,.059,.085,146],[.126,.087,.092,101],[.201,.088,.058,51],[.246,.044,.035,100],[.271,.054,.019,100]]:
		pole(x,y+a[0]*s,z,a[1]*s,a[2]*s,POT,a[3])
	pole(x,y+.282*s,z,.039*s,.003*s,SHADE)
	for sign_ in [-1,1]:
		rod(Vector3(x+sign_*.049*s,y+.24*s,z),Vector3(x+sign_*.089*s,y+.157*s,z),.014*s,POT)

func jars(x,z):
	part=2
	jar(x,z,1.+style*.08)
	jar(x-.158,z+.063,.74)
	if style!=1: jar(x-.064,z+.177,.64)
	part=0

func carpet(x,z,w,d):
	part=2
	var y=ground(x,z)+.017
	box(x,y,z,w,.014,d,RED)
	for s in [-1,1]:
		for j in [0.,.041]: box(x,y+.01,z+s*(d*.5-.043-j),w,.008,.017,FLAX)
	part=0

func mill(x,z):
	part=2
	var y=ground(x,z)
	pole(x,y+.064,z,.129,.155,NATIVE,86)
	pole(x,y+.16,z,.106,.054,CUT)
	box(x,y+.2,z,.136,.045,.054,WOOD)
	part=0

func banner(x,y,z,w,h):
	part=2
	box(x,y,z,w,h,.027,RED)
	for s in [-1,1]: box(x,y+s*(h*.5-.067),z+.017,w,.032,.013,FLAX)
	part=0

func estate():
	var r=side*.5-.16
	var palace=rank==7
	var d=1.36 if palace else 1.21
	var wing=1.05 if palace else .88
	var front=-r+d
	room(0,-r+d*.5,2*r,d,2)
	for s in [-1,1]:
		room(s*(r-wing*.5),d*.5,wing,2*r-d,2 if palace or s<0 else 1)
		if palace:
			room(s*(r-.59),-r+.59,1.08,1.08,3,2)
		var px=s*(r-wing-.16)
		for j in range(3 if palace else 2):
			var z=front+.55+j*.91
			base(px,z,.194,.194,.084)
			pole(px,.487,z,.074,.824,CUT,86)
			box(px,.88,z,.181,.08,.181,CUT)
		box(px,.94,d*.5-.16,.13,.105,2*r-d-.36,WOOD)
		part=1
		box(px+s*.103,1.017,d*.5-.16,.37,.05,2*r-d-.36,REED)
		part=0
		if palace: banner(s*.83,1.48,front+.035,.31,.73)
	arbor(0,front+.02,1.56 if palace else 1.18,.67,.955,true)
	fence(r,.6,false)
	carpet(0,front+1.39,.63,1.08)
	jars(-r+wing+.38,r-.59)
	mill(r-wing-.36,r-.62)
	if palace:
		ladder(-r+.49,front+.03,.98,false,1.99)
	else: ladder(r-.46,front+.05,.97,false,1.08)

func tent():
	var a=.79
	var depth=.61
	for s in [-1,1]:
		for u in [-1,1]:
			var p=Vector3(s*a,.42,u*depth-.11)
			rod(Vector3(p.x,ground(p.x,p.z)-.025,p.z),p,.037,WOOD)
			var peg=Vector3(s*.938,ground(s*.938,u*.79),u*.79)
			rod(peg,p,.012,REED)
			rod(peg,peg+Vector3(.022,.112,0),.034,WOOD)
		rod(Vector3(0,-.055,s*depth-.11),Vector3(0,.91,s*depth-.11),.045,WOOD)
		box(s*.785,.196,-.11,.035,.452,depth*2,WOOL)
		box(s*.574,.249,.5,.407,.56,.034,WOOL)
		part=1
		for j in 6:
			var u=j/6.
			var v=(j+1)/6.
			var y=.878-.46*u-.069*sin(u*PI)
			var dy=.878-.46*v-.069*sin(v*PI)-y
			var len=Vector2(.137,dy).length()
			var x=s*(u+v)*.41
			var tilt=s*atan2(dy,.137)
			box(x,y+dy*.5,-.11,len+.008,.036,1.37,WOOL,tilt,.96+.032*(j%2))
			for stripe in [-.56,.34]:
				box(x,y+dy*.5+.025,stripe,len+.008,.011,.051,REED,tilt,.84)
				box(x,y+dy*.5+.025,stripe+.069,len+.008,.011,.02,FLAX,tilt,.8)
		part=0
	for j in 16:
		var h=.88-.46*absf((j-7.5)/8.)-.06
		box((j-7.5)*.096,h*.5-.02,-.717,.097,h+.04,.03,WOOL)
	carpet(-.135,.47,.395,.74)
	jars(-.61,.681)
	part=2
	for i in 9:
		var x=.48+.126*cos(TAU*i/9)
		var z=.76+.126*sin(TAU*i/9)
		pole(x,ground(x,z)+.024,z,.048,.072,NATIVE,77)
	pole(.48,ground(.48,.76)+.013,.76,.105,.02,ASH)
	part=0


