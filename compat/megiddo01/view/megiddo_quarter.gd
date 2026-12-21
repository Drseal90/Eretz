extends RefCounted
## Visual prototype, enabled only by --quarter on Megiddo.
const B = preload("res://view/build3d.gd")
const LINEN = Color(0.81,0.64,0.42)
const MADDER = Color(0.62,0.145,0.105)
const INDIGO = Color(0.15,0.265,0.43)

static func jar(k, at:Vector3, r:float, tint:Color=B.CLAY):
	k.tube(at, r*.62, r*1.2, tint, r, 8)
	k.tube(at+Vector3.UP*r*1.2, r, r*.53, tint, r*.53, 8)
	k.tube(at+Vector3.UP*r*1.73, r*.58, r*.18, tint, r*.6, 8)
	k.tube(at+Vector3.UP*r*1.92, r*.4, .002, B.SOOT, -1, 8)

static func canopy(k, at:Vector3, color:Color, half:float, long:float, height:float, sag:float):
	var edge = height - .045
	k.painted=false
	for x in [-half+.02,half-.02]:
		for z in [-long+.02,long-.02]:
			var h = height if z < 0 else edge
			k.box(at+Vector3(x,0,z),Vector3(.016,h+.025,.016),B.WOOD)
	for j in 12:
		var a = float(j)/12
		var b = float(j+1)/12
		var p = at+Vector3(half*(a*2-1),height-sag*sin(PI*a),-long)
		var q = at+Vector3(half*(b*2-1),height-sag*sin(PI*b),-long)
		var v = Vector3(0,-.045,2*long)
		var dye = color.lerp(B.CREAM,.68) if j in [1,10] else color.lightened(.17)
		k.sheet(p,q,q+v,p+v,dye)
		var fringe = Vector3.DOWN*(.029+.007*(j%2))
		k.sheet(p+v,q+v,q+v+fringe,p+v+fringe,dye*.78)

	k.painted=true

static func market(k):
	k.box(Vector3(0,-.18,0),Vector3(1.89,.185,1.89),B.MUD)
	for i in 4:
		var a = Vector3(-.47+.94*(i%2),.008,-.47+.94*(i/2))
		canopy(k,a,[MADDER,LINEN,LINEN,INDIGO][i],.414,.34,.415,.052)
		k.box(a+Vector3(0,0,.15),Vector3(.67,.096,.20),B.WOOD)
		for j in 4:
			var p = a+Vector3(-.24+j*.16,.097,.15)
			k.tube(p,.058,.038,B.REED,.074,9)
			k.ball(p+Vector3.UP*.04,.059,[B.CLAY,B.WHEAT,B.LEAF,MADDER][(i+j)%4],true,.66,8)
		jar(k,a+Vector3(-.27,0,-.08),.064)
		jar(k,a+Vector3(-.14,0,-.105),.048,B.MUD)
		# A merchant under each canopy.
		var c = a+Vector3(.08,0,-.10)
		k.tube(c,.041,.135,[LINEN,MADDER,INDIGO,B.CREAM][i],.029,8)
		k.ball(c+Vector3.UP*.154,.026,B.SKIN,false,1.06,8)
		k.ball(c+Vector3.UP*.164,.028,B.CREAM,true,.77,8)

static func house(k, pick:int, level:int):
	var wall = [B.PLASTER,B.CREAM,B.MUD,B.CREAM,B.PLASTER][pick%5]
	var height = .357 + .030*(pick%3)
	var half = .315
	var z = -.06
	k.box(Vector3(0,-.62,z),Vector3(.695,.69,.67),B.STONE)
	k.box(Vector3(0,.054,z),Vector3(.66,height-.054,.63),wall)
	k.box(Vector3(0,height,z),Vector3(.664,.012,.636),B.ROOF)
	for side in [-1,1]:
		k.box(Vector3(side*.315,height+.011,z),Vector3(.034,.046,.636),wall)
		k.box(Vector3(0,height+.011,z+side*.30),Vector3(.60,.046,.035),wall)
		k.box(Vector3(side*.332,.204,z),Vector3(.012,.068,.084),B.DOOR)
		for i in 5:
			k.box(Vector3(-.28+i*.14,height-.039,z+side*.323),Vector3(.032,.032,.060),B.WOOD)
	for j in 2:
		for i in 7:
			var p = Vector3(-.282+i*.094,.004+j*.035,.279)
			k.box(p,Vector3(.090,.032,.03),B.STONE*(.78+.06*((j+i+pick)%4)))
	k.box(Vector3(.08,.0,.283),Vector3(.115,.20,.026),B.DOOR)
	k.box(Vector3(.08,.20,.282),Vector3(.169,.028,.037),B.WOOD)
	k.box(Vector3(.08,.0,.34),Vector3(.18,.025,.095),B.STONE)
	k.box(Vector3(-.18,.18,.260),Vector3(.075,.074,.024),B.DOOR)
	k.box(Vector3(-.18,.157,.28),Vector3(.11,.02,.053),B.WOOD)
	jar(k,Vector3(-.18,0,.35),.057)
	jar(k,Vector3(-.276,0,.32),.038,B.MUD)
	if pick%2==0 or level>=4:
		canopy(k,Vector3(.08,0,.365),B.REED,.174,.105,.32,.012)
	if level>=4:
		k.plants.append(["olive",Vector3(-.345,0,.287),.64+.042*pick,pick])
		k.box(Vector3(-.39,-.20,.03),Vector3(.04,.34,.81),B.MUD)
		k.box(Vector3(-.23,0,.426),Vector3(.36,.14,.036),B.MUD)
		jar(k,Vector3(-.12,height+.012,.06),.045)
		jar(k,Vector3(-.02,height+.012,.08),.032)
	if pick==2:
		canopy(k,Vector3(.04,height+.012,-.12),B.REED,.216,.13,.22,.026)
	if pick%3!=1:
		for x in [.36,.45]:
			k.box(Vector3(x,0,.195),Vector3(.014,height+.10,.017),B.WOOD)
		for j in 8:
			k.box(Vector3(.405,.046+j*.055,.193),Vector3(.11,.012,.017),B.WOOD)
	else:
		k.box(Vector3(-.08,height+.014,-.065),Vector3(.30,.01,.25),B.REED)
		for i in 4:
			k.box(Vector3(-.18+.067*i,height+.026,-.064),Vector3(.044,.014,.215),B.CLAY)

static func house_side(k):
	k.box(Vector3(.46,-.35,-.36),Vector3(.66,.72,.62),B.CREAM)
	k.box(Vector3(.46,.37,-.36),Vector3(.70,.043,.66),B.ROOF)
	k.box(Vector3(.47,0,-.044),Vector3(.108,.21,.019),B.DOOR)
	for i in 4: k.box(Vector3(.23+i*.15,.322,-.035),Vector3(.034,.035,.064),B.WOOD)

static func parts(type:String,size:int,pick:int,level:int,grow:float):
	var k = B.Kit.new()
	if type=="market":
		market(k)
		k.plants.append(["olive",Vector3(-.92,0,.025),1.12,1])
	elif type=="house" and level in [3,4]:
		house(k,pick,level)
	elif type=="cistern":
		k.basin(Vector3.ZERO,.29,.23,.112,.008,B.STONE,B.DARK_STONE,16)
		if grow>.02:
			k.pool("disc",Vector3(0,lerpf(.02,.098,grow),0),Vector2(.226,0),B.WATER*.56)
		for j in 16:
			var a = j*TAU/16
			k.box(Vector3(sin(a)*.26,.110,cos(a)*.26),Vector3(.095,.02,.063),B.STONE*(.84+.05*(j%4)),a)
		jar(k,Vector3(.30,0,.19),.048)
	elif type=="source":
		k.basin(Vector3(-.32,0,-.23),.35,.28,.16,.02,B.STONE,B.DARK_STONE,16)
		k.pool("spring",Vector3(-.32,.128,-.23),Vector2(.272,0),B.WATER*.62)
		for j in 14:
			var angle=TAU*j/14
			k.box(Vector3(-.32+.315*sin(angle),.155,-.23+.315*cos(angle)),Vector3(.134,.027,.075),B.STONE*(.86+.04*(j%4)),angle)
		for side in [-1,1]:
			k.box(Vector3(-.32+side*.363,0,-.23),Vector3(.034,.48,.035),B.WOOD)
		k.box(Vector3(-.32,.464,-.23),Vector3(.844,.042,.043),B.WOOD)
		k.box(Vector3(-.32,.18,-.23),Vector3(.009,.29,.009),B.REED)
		house_side(k)
		k.plants.append(["olive",Vector3(.74,0,.78),1.07,3])
		canopy(k,Vector3(-.38,0,.537),LINEN,.43,.257,.35,.022)
		for i in 4: jar(k,Vector3(.15+i*.134,0,.46+.068*(i%2)),.057)
	elif type=="granary":
		for i in 4:
			var pos=Vector3(-.43+.86*(i%2),0,-.43+.86*(i/2))
			k.tube(pos-Vector3.UP*.32,.36,.82,B.MUD,.30,14)
			k.tube(pos+Vector3.UP*.49,.35,.245,B.REED,.055,16)
			k.tube(pos+Vector3.UP*.49,.356,.025,B.WOOD,.35,16)
	elif type in ["bakery","quern","healer_house","tax_house","scribe_house","oil_press"]:
		k=B.parts(type,size,pick,level,grow)
		for j in 4:
			k.box(Vector3(-.30+.124*j,.338,.183),Vector3(.028,.03,.079),B.WOOD)
		for dx in [-.372,.17]:
			k.box(Vector3(dx,.378,-.1),Vector3(.038,.048,.535),B.MUD)
		for dz in [-.353,.15]:
			k.box(Vector3(-.10,.378,dz),Vector3(.55,.048,.036),B.MUD)
		if type=="bakery":
			canopy(k,Vector3(-.121,0,.30),B.REED,.215,.115,.307,.021)
			k.box(Vector3(.30,.014,.422),Vector3(.058,.039,.008),Color(1.0,.32,.046))
			for j in 3:
				k.ball(Vector3(-.26+.12*j,.39,-.14),.047,B.WHEAT,true,.58,7)
			k.tube(Vector3(.088,.38,-.28),.066,.128,B.MUD,.049,9)
			k.tube(Vector3(.088,.508,-.28),.031,.003,B.SOOT,-1,9)
		elif type=="quern":
			k.sheet(Vector3(-.34,.39,-.30),Vector3(.10,.39,-.30),Vector3(.10,.39,.09),Vector3(-.34,.39,.09),B.REED)
			for j in 3:
				k.tube(Vector3(-.245+.12*j,.393,-.15),.049,.023,B.WHEAT,.054,9)
			jar(k,Vector3(-.32,0,.32),.067)
		else:
			k.plants.append(["olive",Vector3(.35,0,-.24),.87,2+pick])
			canopy(k,Vector3(-.13,0,.29),B.REED,.21,.11,.309,.017)
			jar(k,Vector3(-.235,.383,-.20),.052)
	elif type=="court":
		k=B.parts(type,size,pick,level,grow)
		for side in [-1,1]:
			k.box(Vector3(.808*side,.56,-.31),Vector3(.046,.08,1.02),B.CREAM)
			k.box(Vector3(0,.56,-.31+.48*side),Vector3(1.62,.08,.044),B.CREAM)
			k.plants.append(["olive",Vector3(.91*side,0,.79),.96,3+side])
			jar(k,Vector3(.52*side,.06,.61),.073)
		for j in 11:
			k.box(Vector3(-.79+j*.158,.562,.874),Vector3(.047,.04,.129),B.WOOD)
		k.box(Vector3(0,.608,.54),Vector3(1.72,.012,.68),B.REED)
	elif type=="warehouse":
		k=B.parts(type,size,pick,level,grow)
		for j in 8:
			k.box(Vector3(-.693+.198*j,.46,.38),Vector3(.044,.036,.14),B.WOOD)
		canopy(k,Vector3(-.09,0,.522),LINEN,.417,.162,.405,.029)
		k.plants.append(["olive",Vector3(-.78,0,.62),1.05,3])
	else:
		return B.parts(type,size,pick,level,grow)
	return k

## Rows of offset stones share the building material and a single mesh.
static func terrace(size:int,depth:float):
	var k = B.Kit.new()
	var half = size*.5-.025
	var rows = ceili(depth/.091)
	var step = depth/rows
	for side in 4:
		var turn=side*PI*.5
		var rot=Basis(Vector3.UP,turn)
		for row in rows:
			var x=-half
			var n=0
			while x<half-.004:
				var width=minf(half-x,.098 if n==0 and row%2 else .19+.022*((n+side+row)%3))
				var pos=Vector3(x+width*.5,-(row+1)*step,half-.017)
				k.box(rot*pos,Vector3(maxf(.002,width-.006),step-.004,.059),B.STONE*(.73+.058*((row*7+side+n*3)%5)),turn,false)
				x+=width
				n+=1
	return k.mesh()

static func visitor(i:int):
	var k=B.Kit.new()
	var tint=[MADDER,LINEN,B.CREAM,INDIGO,B.MUD][i%5]
	k.tube(Vector3(0,.033,0),.036,.094,tint,.024,8)
	k.tube(Vector3(0,.071,0),.031,.009,B.WOOD,.032,8)
	k.ball(Vector3(0,.147,0),.023,B.SKIN,false,1.08,8)
	k.ball(Vector3(0,.156,-.003),.026,B.CREAM if i%3 else B.DOOR,true,.80,8)
	for side in [-1,1]:
		k.box(Vector3(.031*side,.066,.004),Vector3(.013,.057,.016),B.SKIN)
	if i%3==1:
		jar(k,Vector3(0,.17,0),.025)
	return k.mesh()

static func feet():
	var k=B.Kit.new()
	k.box(Vector3(0,-.045,-.009),Vector3(.018,.014,.036),B.WOOD)
	k.box(Vector3(0,-.035,0),Vector3(.016,.038,.017),B.SKIN)
	return k.mesh()

static func street_edge(relief, rise:float):
	var k=B.Kit.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=4750
	for j in 2:
		for sign_x in [-1,1]:
			for index in 102:
				var u=44.1+index*.093
				if absf(u-(47.5 if j==0 else 49.5))<.55 or rng.randf()<.22: continue
				var edge=sign_x*(.43+rng.randf_range(-.037,.037))
				var p=Vector2(49.5+edge,u) if j==0 else Vector2(u,47.5+edge)
				var h=relief.height_at(p)*rise
				var r=rng.randf_range(.019,.05)
				k.ball(Vector3(p.x,h-.003,p.y),r,B.STONE*rng.randf_range(.67,1.04),true,.61,5)
				if index%11==0:
					for a in 4:
						var base=Vector3(p.x+.02*a,h,p.y)
						var tip=base+Vector3(rng.randf_range(-.055,.055),rng.randf_range(.04,.10),.02)
						k.sheet(base,base+Vector3(.028,0,0),tip+Vector3(.004,0,0),tip,B.OLIVE_LEAF)
	return k.mesh()
