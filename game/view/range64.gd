extends RefCounted
# Two low-poly representations. Geometry uses the local coordinates of the detailed model.
const CLAY="c98352"
const EARTH="dcac72"
const STONE="ebc891"
const CHALK="ffe3ad"
const OCHRE="d69643"
const WOOD="854026"
const DARK="47261c"
const RED="c53820"
const VINE="617534"
const TAN="bc7540"
const LINEN="fff0c4"
const LIGHT="efc479"
const UMBER="94472b"
var vertices=PackedVector3Array()
var colors=PackedColorArray()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var indices=PackedInt32Array()
var plan
var farthest
var home
var floor_y
func face(a,b,c,d,paint,normal,glow=0.):
	var begin=vertices.size()
	var color=Color(paint)
	var backwards=(b-a).cross(c-a).dot(normal)>0.
	for p in [a,b,c,d]:
		vertices.append(p)
		colors.append(color)
		normals.append(normal)
		uv.append(Vector2(glow,0))
	for k in ([0,2,1,0,3,2] if backwards else [0,1,2,0,2,3]): indices.append(begin+k)
func mass(x,z,w,d,y,top,paint,cap="",clip=.062):
	if top<=y or minf(w,d)<=0.: return
	var a=w*.5
	var b=d*.5
	var c=minf(clip,minf(a,b)*.43)
	var pts=[Vector2(-a+c,-b),Vector2(a-c,-b),Vector2(a,-b+c),Vector2(a,b-c),Vector2(a-c,b),Vector2(-a+c,b),Vector2(-a,b-c),Vector2(-a,-b+c)]
	var start=vertices.size()
	for p in pts:
		vertices.append(Vector3(x+p.x,top,z+p.y))
		colors.append(Color(cap if cap!="" else paint))
		normals.append(Vector3.UP)
		uv.append(Vector2.ZERO)
	for j in range(1,7): indices.append_array(PackedInt32Array([start,start+j,start+j+1]))
	for j in 8:
		var p=vertices[start+j]
		var q=vertices[start+(j+1)%8]
		var n=Vector3(q.z-p.z,0,p.x-q.x).normalized()
		face(p,q,Vector3(q.x,y,q.z),Vector3(p.x,y,p.z),paint,n)
func opening(x,z,w,y,h,side=1):
	var a=Vector3(x-w*.5,y,z+.008*side)
	var b=a+Vector3.RIGHT*w
	face(a,b,b+Vector3.UP*h,a+Vector3.UP*h,DARK,Vector3.BACK*side,.57)
func block(x,z,w,d,bottom,top,wall,cap):
	mass(x,z,w,d,bottom,top,wall,cap,.094)
	var lip=.073 if farthest else .05
	for s in [-1,1]:
		mass(x,z+s*(d-lip)*.5,w,lip,top-.028,top+.087,wall,STONE)
		if not farthest: mass(x+s*(w-lip)*.5,z,lip,d-.085,top,top+.089,wall)
	opening(x,z+d*.5,minf(.32,w*.32),maxf(.0,bottom),minf(top-maxf(bottom,0.)-.06,.54))
	if not farthest and w>1.:
		if top>1.43:
			for s in [-1,1]: opening(x+s*w*.235,z-d*.5,.177,top-.417,.213,-1)
			mass(x,z-d*.5,w,.054,top-.16,top-.092,TAN)
		mass(x,z+d*.5,w,.064,top-.101,top-.037,WOOD)
		for s in [-1,1]: opening(x+s*w*.307,z+d*.5,.166,top-.41,.195)
func cover(x,z,w,d,low,y,col,stripes=false):
	for s in [-1,1]:
		for t in [-1,1]: mass(x+s*(w*.5-.061),z+t*(d*.5-.061),.075,.075,low,y,WOOD)
	var green=col==VINE
	mass(x,z,w,d,y-.052,y+(.141 if green else .049),col,col,.112)
	if green:
		for j in 3:
			mass(x+w*(j-1)*.26,z+.048*cos(j*4),w*.344,d*.88,y+.093,y+.198+.041*sin(j),"819139","849640",.16)
	elif stripes:
		for s in [-1,1]: mass(x+s*w*.345,z,w*.073,d+.016,y-.094,y+.058,LINEN if col!=LINEN else RED)
	if not green: mass(x,z+d*.5,w,.053,y-.142,y+.006,col)
func gate(r):
	for s in [-1,1]:
		mass(s*r,0,.116,r*2.,floor_y,.36,STONE)
		mass(s*(r+.254)*.5,r,r-.251,.141,floor_y,.36,STONE)
		mass(s*.306,r,.129,.193,floor_y,.628,EARTH)
	mass(0,r,.787,.198,.592,.69,WOOD)
func steps(x,z,h):
	var count=5 if farthest else 9
	for i in count: mass(x,z+1.11*(i+.5)/count,.414,1.12/count,floor_y,h*(1.-i*1./count),STONE,CHALK)
func tent():
	# Keep the actual ridge, folds and weave directions even at map scale.
	var stride=4 if farthest else 2
	for i in range(0,32,stride):
		for j in range(0,16,stride):
			var a=home.roof_point(i,j)
			var b=home.roof_point(i+stride,j)
			var c=home.roof_point(i+stride,j+stride)
			var d=home.roof_point(i,j+stride)
			var x=(i+stride*.5)/32.
			var col=DARK
			match plan:
				0: col=WOOD if i in [4,24] else DARK
				1: col=LINEN if absf(x-.5)<.32 else UMBER
				2: col=LINEN if absf(absf(x-.5)-.25)<.116 else DARK
				3: col=RED if j>=4 else OCHRE
				4: col=DARK if x<.5 else LIGHT
				5: col=OCHRE if j<9 else DARK
			var n=(d-a).cross(b-a).normalized()
			face(a,b,c,d,col,n)
			if j==0: face(a,b,Vector3(b.x,floor_y,b.z),Vector3(a.x,floor_y,a.z),col,Vector3.FORWARD)
			if i==0 or i+stride==32:
				var p=a if i==0 else b
				var q=d if i==0 else c
				face(p,q,Vector3(q.x,floor_y,q.z),Vector3(p.x,floor_y,p.z),WOOD,Vector3.LEFT if i==0 else Vector3.RIGHT)
	for s in [-1,1]:
		mass(s*.435,.351,.059,.061,floor_y,.51,WOOD)
	if plan==3: mass(0,.564,1.098,.495,.493,.612,RED)
	if plan==5:
		for s in [-1,1]: mass(.837*s,.094,.086,1.385,floor_y,.497,REED_COLOR)
const REED_COLOR="e9b560"
func cottage():
	var a=home.CLAY[plan] if plan else [1.39,1.016,-1,.685]
	var w=a[0]
	var d=a[1]
	var y=a[3]
	var x=.84-w*.5 if a[2] in [1,4] else (-.812+w*.5 if plan==1 else (-.069 if plan==0 else 0.))
	var z=-.849+d*.5
	if plan in [4,9]:
		block(-.422,z,.793,d,floor_y,y,CLAY,UMBER)
		block(.422,-.849+(.34 if plan==9 else d*.5),.797,.68 if plan==9 else d,floor_y,y-(.27 if plan==9 else .09),EARTH,LINEN)
	else: block(x,z,w,d,floor_y,y,CLAY,home.CLAY_TONES[plan])
	match plan:
		0: cover(-.508,.433,.784,.651,.0,.615,OCHRE)
		1: cover(x,z,.744,1.242,y,1.186,REED_COLOR)
		2: block(-.48,-.551,.742,.606,floor_y,.484,TAN,UMBER)
		3: cover(0,.198,1.766,.771,0,.61,DARK,true)
		5:
			cover(-.542,-.241,.72,1.198,0,.624,RED)
			cover(-.348,.367,1.022,.532,0,.569,RED)
		6: cover(0,z,1.568,.881,y,1.096,LINEN,true)
		7: block(-.572,-.214,.534,1.331,floor_y,.455,TAN,WOOD)
		8:
			cover(-.069,z,1.129,.805,y,1.09,VINE)
			cover(.515,.406,.692,.706,0,.56,REED_COLOR)
		9: cover(-.425,z,.702,1.158,y,1.214,DARK)
		10: cover(-.49,-.117,.731,1.442,0,.689,VINE)
		11:
			cover(.353,z,.927,.902,y,1.175,RED)
			cover(-.435,.381,.841,.591,0,.546,LINEN,true)
func courtyard():
	gate(1.299)
	var a=home.STONE[plan] if plan else [2.597,.926,2,4,.893]
	var x=-.26 if plan in [3,5,9] else (.157 if plan==11 else 0.)
	var z=-1.326+a[1]*.5
	var y=a[4]
	block(x,z,a[0],a[1],floor_y,y,STONE,home.FINISH[3][plan])
	for s in [-1,1]:
		var k=a[2 if s<0 else 3]
		var end=1.081 if s<0 else (.492 if plan in [2,7,11] else .326)
		var start=-1.326+a[1]
		if absf(x-s*1.054)>a[0]*.5: start=-1.267
		var m=(start+end)*.5
		var d=end-start
		if k==2: block(s*.991,m,.617,d,floor_y,.838 if s<0 else .553,EARTH,UMBER if plan in [1,7,11] else TAN)
		elif k in [3,4]: cover(s*.991,m,.612,d,0,.67,VINE if k==4 else REED_COLOR)
		elif k==5: mass(s*.975,m,.64,d,0,.31,TAN,DARK)
	match plan:
		0: cover(.779,-.151,.84,1.374,0,.934,RED,true)
		1: cover(-.984,.427,.604,1.06,.831,1.16,DARK)
		2: cover(0,z,2.377,.635,y,1.257,OCHRE)
		3: cover(-.34,z,1.692,.966,y,1.218,VINE)
		4:
			for s in [-1,1]: cover(.884*s,z,.638,.603,y,1.326,LINEN)
			cover(0,-.299,1.451,.545,0,.73,REED_COLOR)
		5: cover(-.706,z,.785,1.106,y,1.369,RED)
		6: cover(.672,z,.682,.681,y,1.422,DARK)
		7: mass(0,-1.244,2.497,.155,y,y+.256,CHALK)
		8:
			cover(.482,z,1.318,1.023,y,1.271,LINEN)
			cover(0,.071,1.478,.541,0,.764,CHALK)
		9: cover(-.345,z,1.472,.829,y,1.356,DARK)
		10: cover(0,z,2.281,.915,y,1.337,DARK,true)
		11: cover(0,-.258,1.863,.719,0,.769,RED,true)



func upper():
	var a=home.UPPER[plan] if plan else [1.951,1.639,-.24,0,1,1.625]
	var x=a[2]
	var z=-1.277+a[1]*.5
	var y=a[5]
	var end=.55 if plan==8 else .726
	block(-.24,(end-1.295)*.5,2.081,1.295+end,floor_y,.81,EARTH,TAN)
	steps(1.057,.071,.857)
	mass(1.047,-.168,.484,.469,.004,.867,STONE)
	if plan==6:
		block(x-.539,z,.941,a[1],.833,y,CHALK,LINEN)
		block(x+.539,z-.21,.928,a[1]-.416,.833,y-.27,CLAY,WOOD)
	else:
		block(x,z,a[0],a[1],.824,y,home.UPPER_TONES[plan],home.UPPER_TONES[plan])
	var edge=end+(.183 if a[4]>0 else 0.)
	mass(-.245,(edge+end)*.5,2.092,edge-end+.104,.761,.874,WOOD)
	mass(-.245,edge,2.014,.083,1.061,1.122,WOOD)
	for j in 5: mass(-1.201+j*.472,edge,.066,.061,.84,1.114,WOOD)
	match plan:
		0: cover(.024,1.093,.812,.497,0,.673,REED_COLOR)
		1: cover(.293,-.676,.875,1.097,.84,1.44,LINEN)
		2: mass(-.219,.224,1.479,.744,.864,.959,WOOD,DARK)
		3:
			cover(-.755,-.381,.862,1.759,.846,1.53,DARK)
			cover(.006,.683,.785,.489,.849,1.616,RED,true)
		4:
			block(-.879,.216,.767,.743,.864,1.423,TAN,UMBER)
			cover(.249,z,.842,.96,y,2.088,LINEN,true)
		5: cover(x,z,1.212,1.202,y,2.012,VINE)
		7:
			for s in [-1,1]: cover(x+s*.511,z,.777,1.374,y,y+(.524 if s<0 else .334),OCHRE if s<0 else LIGHT)
		8: cover(-.895,-.443,.761,1.592,.841,1.543,RED)
		9: cover(-.217,.408,2.058,1.107,.868,1.552,RED,true)
	if plan in [0,2,4,5,6,7]: mass(-.62,edge+.049,.664,.049,.69,1.109,RED if plan!=4 else OCHRE)
func gallery():
	gate(1.307)
	var a=home.COURT[plan] if plan else [4,.089,2,2,2.03,0]
	var y=a[4]
	var z=a[1]
	var tone=home.FINISH[5][plan]
	block(0,-.939,2.67,.794,floor_y,y,CHALK,tone)
	mass(0,(z-.53)*.5,2.673,z+.69,.828,.957,WOOD,EARTH)
	mass(0,(z-.557)*.5,2.715,z+.89,y-.123,y+.061,WOOD,tone)
	for j in a[0]:
		var x=2.47*(j*1./(a[0]-1)-.5)
		if absf(x)>.23: mass(x,z,.16,.16,0,.879,STONE)
		mass(x,z,.104,.128,.952,y,WOOD)
	for s in [-1,1]:
		mass(.64*s,z+.044,1.19,.075,1.156,1.238,WOOD)
		mass(s*.664,z+.094,.937 if plan==9 else .581,.066,.883,1.264,RED if plan not in [1,7] else DARK)
		for j in 3: opening(s*(.34+.364*j),-1.338,.239,y-.526,.278,-1)
	mass(0,-1.354,2.688,.063,y-.188,y-.074,UMBER)
	if a[2]==2: block(-1.024,.547,.636,1.191,floor_y,.844,STONE,TAN)
	elif a[2]!=0: cover(-1.024,.548,.67,1.185,0,.824,VINE if a[2]==3 else OCHRE)
	if a[3]==2: block(1.017,.547,.619,1.191,floor_y,.819,STONE,TAN)
	else: steps(1.01,z+.043,.943)
	if a[5]:
		mass(-1.021,.528,.672,1.234,.882,.97,EARTH)
		cover(-1.02,.54,.711,1.285,.956,1.9,RED if plan==5 else OCHRE,true)
	match plan:
		0: mass(0,-.751,1.472,.534,y+.056,y+.121,RED)
		1: cover(0,-.561,2.229,1.263,y,2.498,LINEN,true)
		2:
			block(-1.033,.429,.652,1.066,.823,1.702,EARTH,UMBER)
			cover(.726,-.891,.867,.724,y,2.623,RED)
		3: mass(0,-1.133,2.245,.129,y,y+.338,WOOD)
		4: cover(-.486,-.557,1.446,1.238,y,2.538,VINE)
		5: cover(-.697,-.602,1.022,1.221,y,2.57,DARK)
		6:
			for s in [-1,1]:
				cover(s*.779,-.553,.797,1.213,y,2.812,REED_COLOR)
				mass(s*.779,.068,.713,.082,2.456,2.788,RED)
		7: cover(1.023,.528,.687,1.251,.819,1.91,DARK)
		8: cover(.336,-.549,1.733,1.23,y,2.587,OCHRE)
		9: cover(0,-.589,2.298,1.136,y,2.601,RED,true)
func estate():
	gate(1.733)
	var a=home.ESTATE[plan] if plan else [1.206,2.194,1.558,0,1]
	var x=-1.785+a[0]*.5
	var z=-1.763+a[1]*.5
	var g=a[0]*.5
	var w=3.556-a[0]
	var h=[.785,.818,1.937,.822,.824,1.435][plan]
	var d=1.298 if plan==2 else .951
	var y=a[2]
	block(x,z,a[0],a[1],floor_y,y,STONE,home.FINISH[6][plan])
	block(g,-1.758+d*.5,w,d,floor_y,h,EARTH,[TAN,UMBER,LINEN,UMBER,CHALK,UMBER][plan])
	var front=-1.751+a[1]
	cover(x,front+.208,a[0],.543,.0,y-.049,LINEN if plan in [0,1,4] else OCHRE)
	mass(x,front+.216,a[0],.45,.805,.895,WOOD)
	if plan!=0: steps(x+a[0]*.5-.23,front+.338,.914)
	for j in 3: mass(.659+j*.372,.812,.392,.409,.082,.448,VINE)
	if plan==2: block(1.218,.044,.936,1.008,floor_y,.802,STONE,CLAY)
	else: cover(1.097,.02,1.122,1.14,.0,.981,VINE if a[4]==1 else LINEN,true)
	match plan:
		0: cover(x,-.861,1.187,1.58,y,2.171,LINEN,true)
		1:
			cover(x,-.959,1.27,1.534,y,2.227,VINE)
			cover(.672,-1.222,1.977,.869,h,1.36,VINE)
		2:
			for center in [x,g]: cover(center,-1.154,1.423,1.006,y,2.55,RED,true)
			cover(-1.23,.625,.833,1.036,.01,.864,VINE)
		3:
			cover(-1.23,.625,.833,1.036,.01,.864,VINE)
			mass(x,-1.634,2.292,.193,y,y+.346,CHALK)
		4:
			cover(x,z,1.072,1.785,y,2.494,DARK)
			cover(g+.154,-1.251,2.014,.821,h,1.454,LINEN,true)
		5:
			cover(x-.381,z,1.178,1.283,y,2.514,VINE)
			cover(1.034,-1.266,1.362,.864,h,1.928,VINE)
func palace():
	gate(2.184)
	mass(0,1.318,1.084,1.698,.038,.096,RED if plan!=2 else CHALK)
	if plan==2:
		for s in [-1,1]:
			mass(1.885*s,2.125,.135,.137,1.75,2.228,CHALK)
			mass(.777*s,-.352,.234,.26,.0,1.99,CHALK)
	if plan==1:
		mass(0,-.796,2.438,.649,0, .339,STONE)
		cover(0,-.768,2.384,.581,.336,1.557,EARTH)
	for i in 4: mass(0,.519-i*.224,1.792,.245,.04,.124+.081*i,CHALK)
	for s in [-1,1]:
		mass(.758*s,2.156,.287,.296,.0,1.141,CHALK)
		if plan!=1: cover(1.837*s,.877,.89,2.339,.0,.985,STONE)
	mass(0,2.162,2.044,.412,1.074,1.297,CHALK)
	match plan:
		0:
			block(0,-1.562,2.724,1.451,floor_y,1.943,CHALK,EARTH)
			for s in [-1,1]: block(1.8*s,-1.553,.899,1.429,floor_y,1.291,STONE,EARTH)
			cover(0,-1.565,2.413,1.25,1.927,2.607,RED,true)
			cover(0,-.56,4.225,.766,.3,1.593,EARTH)
		1:
			block(0,-1.686,2.44,1.221,floor_y,1.569,CHALK,UMBER)
			for s in [-1,1]:
				block(s*1.77,-.992,1.09,2.582,floor_y,2.363,STONE,LINEN)
				cover(s*1.77,-1.016,.958,2.323,2.36,2.883,OCHRE)
				mass(s*1.77,.326,.642,.064,.858,1.582,RED)
		2:
			block(0,-1.633,4.472,1.264,floor_y,2.049,CHALK,UMBER)
			cover(0,-.537,4.43,.986,.29,1.987,TAN)
			cover(0,1.911,4.433,.827,.0,1.762,CHALK)
			mass(0,2.132,4.201,.162,2.132,2.291,CHALK)
	for s in [-1,1]:
		for j in 2:
			var x=s*(.633+j*1.202)
			if plan==1 and j==1: continue
			var z=1.751 if plan==2 else (-.675 if plan==1 else -.381)
			var h=1.733 if plan==2 else 1.533
			if j==0: mass(0,z,3.965 if plan!=1 else 2.371,.198,h-.136,h-.031,WOOD)
			mass(x,z,.202,.213,.0,h,CHALK)
			mass(x,z,.419,.324,h-.291,h-.072,STONE)
			if j==0:
				mass(s*1.1,z+.076,.53,.149,h-.178,h-.106,WOOD)
				mass(s*1.1,z+.076,.452,.111,.436,h-.171,RED)
func finish_map(_arrays): pass
func make(n,small):
	home=n
	plan=n.plan
	farthest=small
	floor_y=-.125
	for s in [-1,1]:
		for t in [-1,1]: floor_y=minf(floor_y,home.ground(s*(home.side*.5-.13),t*(home.side*.5-.13)))
	match home.rank:
		1: tent()
		2: cottage()
		3: courtyard()
		4: upper()
		5: gallery()
		6: estate()
		7: palace()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[0]=vertices
	a[1]=normals
	a[3]=colors
	a[4]=uv
	a[12]=indices
	finish_map(a)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh
