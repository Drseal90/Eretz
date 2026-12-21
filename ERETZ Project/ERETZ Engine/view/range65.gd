extends "res://view/range64.gd"
# Strengthen the same load-bearing shapes and cloth panels at map scale.
func tent():
	var stride=2
	for i in range(0,32,stride):
		for j in range(0,16,stride):
			var a=cloth(i,j)
			var b=cloth(i+stride,j)
			var c=cloth(i+stride,j+stride)
			var d=cloth(i,j+stride)
			var col=DARK
			match plan:
				0: col="70402c" if i in [6,8,22,24] else "321d19"
				1: col=LINEN if i>=8 and i<24 else ("a73922" if i in [6,24] else DARK)
				2: col=LINEN if i in [4,6,8,22,24,26] else "38201b"
				3: col=RED if j>=4 else LIGHT
				4: col=DARK if i<16 else REED_COLOR
				5: col=REED_COLOR if j<6 else (LINEN if j==6 else DARK)
			face(a,b,c,d,col,(d-a).cross(b-a).normalized())
			if j==0: face(a,b,Vector3(b.x,floor_y,b.z),Vector3(a.x,floor_y,a.z),col,Vector3.FORWARD)
			if j==14: face(d,c,c-Vector3.UP*.114,d-Vector3.UP*.114,col,Vector3.BACK)
			if i==0 or i==30:
				var p=a if i==0 else b
				var q=d if i==0 else c
				face(p,q,Vector3(q.x,floor_y,q.z),Vector3(p.x,floor_y,p.z),WOOD,Vector3.LEFT if i==0 else Vector3.RIGHT)
	for s in [-1,1]:
		var p=cloth(8 if s<0 else 24,16)
		mass(p.x,p.z,.07,.072,floor_y,p.y,WOOD)
	if plan==3: cover(0,.605,1.316,.493,0,.685,RED,true)
	if plan==5:
		for s in [-1,1]: mass(.868*s,.044,.122,1.508,floor_y,.619,REED_COLOR)
func cloth(i,j):
	var p=home.roof_point(i,j)
	var scale=1. if farthest else .55
	p.x*=1.+scale*[.141,.096,.066,.093,.078,.027][plan]
	p.z=-.8+(p.z+.8)*(1.+scale*[.197,.216,.33,.072,.198,.08][plan])
	p.y*=1.+scale*[.143,.138,.198,.094,.21,.112][plan]
	if plan==4: p.y-=.103*scale*(1.-absf(i-16.)/16.)*sin(PI*j/16.)
	return p
func block(x,z,w,d,bottom,top,wall,cap):
	if home.rank>3:
		super.block(x,z,w,d,bottom,top,wall,cap)
		return
	var stone=home.rank==3
	var lip=.103 if farthest else .078
	mass(x,z,w,d,bottom,top-.079,STONE if stone else "bb7046",cap,.11)
	mass(x,z,w,d,top-.08,top+.006,WOOD,cap)
	for s in [-1,1]:
		mass(x,z+s*(d-lip)*.5,w,lip,top,top+.127 if stone else top+.086,STONE if stone else CLAY,CHALK if stone else EARTH)
		if stone: mass(x+s*(w-lip)*.5,z,lip,d-.1,top,top+.117,STONE,CHALK)
	opening(x,z+d*.5,minf(.37,w*.39),.0,minf(top-.093,.56))
	if w>1.45:
		for s in [-1,1]: opening(x+s*w*.346,z+d*.5,.19,top-.397,.212)
func cottage():
	var a=home.CLAY[plan] if plan else [1.39,1.016,-1,.685]
	var y=a[3]
	var z=-.849+a[1]*.5
	match plan:
		0:
			block(-.069,z,1.438,1.016,floor_y,y,CLAY,"97452e")
			cover(-.477,.422,.887,.776,0,.726,"e8a04a")
			mass(.491,.526,.592,.562,0,.342,CLAY,DARK,.23)
			mass(.491,.526,.326,.322,.342,.424,TAN,DARK,.15)
		1:
			block(-.396,z,.878,1.409,floor_y,y,CLAY,TAN)
			cover(-.396,z,.866,1.466,y,1.293,REED_COLOR)
			mass(.784,-.16,.114,1.459,floor_y,.488,WOOD,REED_COLOR)
		2:
			block(.391,z,.955,1.268,floor_y,y,CLAY,LINEN)
			block(-.493,-.523,.764,.683,floor_y,.539,TAN,UMBER)
			mass(.39,-.782,.918,.177,y,1.138,TAN,STONE)
		3:
			block(0,z,1.795,.737,floor_y,y,CLAY,EARTH)
			mass(0,-.782,1.774,.166,y,1.047,CLAY,LIGHT)
			cover(0,.281,1.846,.924,0,.683,"422322")
		4:
			for s in [-1,1]: block(.467*s,z,.828,1.341,floor_y,y-(.148 if s>0 else 0.),CLAY,LINEN if s>0 else "813720")
		5:
			block(.359,z,1.026,.966,floor_y,y,CLAY,LINEN)
			cover(-.533,-.247,.75,1.297,0,.806,RED)
			cover(-.323,.469,1.169,.602,0,.732,RED)
		6:
			block(0,z,1.677,.988,floor_y,y,CLAY,UMBER)
			cover(0,z,1.801,1.081,y,1.212,LINEN,true)
		7:
			block(.282,z,1.156,.842,floor_y,y,CLAY,OCHRE)
			mass(.28,-.772,1.168,.17,y,1.246,UMBER,TAN)
			block(-.594,-.173,.562,1.39,floor_y,.462,TAN,WOOD)
			mass(-.594,-.379,.507,.886,.463,.534,REED_COLOR)
		8:
			block(0,z,1.314,.965,floor_y,y,CLAY,EARTH)
			cover(-.051,z,1.465,.971,y,1.143,VINE)
			cover(.506,.413,.791,.81,0,.689,REED_COLOR)
		9:
			block(-.426,z,.839,1.318,floor_y,y,CLAY,WOOD)
			block(.439,-.487,.823,.725,floor_y,.553,EARTH,LINEN)
			cover(-.426,z,.824,1.381,y,1.306,DARK)
		10:
			block(.379,z,.972,1.368,floor_y,y,CLAY,"a24f31")
			cover(-.496,-.104,.761,1.552,0,.773,VINE)
		11:
			block(0,z,1.693,.979,floor_y,y,CLAY,EARTH)
			cover(.367,z,1.047,1.026,y,1.257,RED)
			cover(-.439,.443,.911,.746,0,.67,LINEN)
func gate(r):
	for s in [-1,1]:
		mass(s*r,0,.184,r*2.,floor_y,.428,STONE,CHALK)
		mass(s*(r+.267)*.5,r,r-.263,.205,floor_y,.428,STONE,CHALK)
		mass(s*.357,r,.191,.249,floor_y,.715,STONE,LINEN)
	mass(0,r,.924,.262,.609,.748,WOOD)
	mass(0,0,2.553,2.56,floor_y,.032,"9e6442","a66d49")


func courtyard():
	gate(1.299)
	var a=home.STONE[plan] if plan else [2.597,.926,2,4,.893]
	var x=-.26 if plan in [3,5,9] else (.157 if plan==11 else 0.)
	var z=-1.326+a[1]*.5
	var y=a[4]
	block(x,z,a[0],a[1],floor_y,y,STONE,home.FINISH[3][plan])
	for s in [-1,1]:
		var k=a[2 if s<0 else 3]
		var end=1.139 if s<0 else (.492 if plan in [2,7,11] else .326)
		var start=-1.326+a[1]
		if absf(x-s*1.054)>a[0]*.5: start=-1.267
		var m=(start+end)*.5
		var d=end-start
		if k==2: block(s*.991,m,.704,d,floor_y,.838 if s<0 else .553,EARTH,UMBER if plan in [1,7,11] else TAN)
		elif k in [3,4]: cover(s*.991,m,.703,d,0,.67,VINE if k==4 else REED_COLOR)
		elif k==5: mass(s*.975,m,.64,d,0,.31,TAN,DARK)
	match plan:
		0: cover(.811,-.064,.943,1.561,0,1.041,RED,true)
		1: cover(-.987,.318,.743,1.503,.818,1.242,DARK)
		2: cover(0,z,2.578,.722,y,1.372,OCHRE)
		3: cover(-.312,z,1.964,1.192,y,1.205,VINE)
		4:
			for s in [-1,1]: cover(.899*s,z,.779,.755,y,1.418,LINEN)
			cover(0,-.272,1.568,.616,0,.788,REED_COLOR)
		5:
			cover(-.774,z,.921,1.26,y,1.433,RED)
			mass(.125,-1.227,.895,.201,y,1.181,CLAY,LIGHT)
		6:
			cover(.666,z,.813,.787,y,1.47,DARK)
			mass(-.382,-1.221,1.415,.226,y,1.401,EARTH,CHALK)
			steps(-.956,-.303,.854)
		7:
			mass(0,-1.209,2.593,.241,y,y+.324,STONE,CHALK)
			for s in [-1,1]: mass(s*.976,-.113,.632,1.012,.57,.883 if s<0 else .668,CLAY,"87402b")
		8:
			cover(.504,z,1.423,1.139,y,1.374,LINEN)
			cover(-.167,.124,1.718,.663,0,.81,CHALK)
		9: cover(-.373,z,1.601,.969,y,1.407,"49281e")
		10: cover(0,z,2.469,1.098,y,1.445,DARK,true)
		11: cover(0,-.076,2.047,.937,0,.932,RED,true)

