extends "res://view/range68.gd"
# Street stairs remain outside the upper room. No enclosed court on level IV.
func flight(mode):
	var x=1.042
	var turn=mode==1
	var start=.414 if plan==0 else .038
	var length=.987 if plan==0 else 1.21
	mass(x,start-.21,.547,.479,floor_y,.864,STONE,SLIP)
	var count=6 if farthest else 10
	var depth=length/count
	for i in count:
		if turn and i*1./count>=.59: break
		var z=start+(i+.5)*depth
		var h=.853*(1.-i*1./count)
		mass(x,z,.492,depth+.008,floor_y,h,TAN,SLIP)
		if mode==2 or plan==0: mass(1.322,z,.123,depth+.008,floor_y,h+.154,STONE,CHALK)
	if turn:
		mass(x,.967,.492,.472,floor_y,.396,STONE,SLIP)
		for j in 4: mass(.706-j*.144,.967,.149,.473,floor_y,.341-j*.079,TAN,SLIP)
func top_room(x,z,w,d,y,wall,cap):
	block(x,z,w,d,.82,y,wall,cap)
	for s in [-1,1]:
		mass(x+s*(w-.098)*.5,z,.103,d,y-.012,y+.116,wall,STONE)
		mass(x,z+s*(d-.093)*.5,w,.102,y-.131,y-.057,WOOD)
	# Deep beam and a sheltered rear opening.
	opening(x,z-d*.5,minf(.347,w*.31),1.09,.311,-1)
func upper():
	var a=home.UPPER[plan] if plan else [1.951,1.639,-.24,0,1,1.625]
	var x=a[2]
	var z=-1.277+a[1]*.5
	var y=a[5]
	var end=.55 if plan==8 else .726
	var edge=end+(.207 if a[4]>0 else 0.)
	block(-.24,(end-1.295)*.5,2.113,1.295+end,floor_y,.833,STONE,EARTH)
	flight(a[3])
	mass(-.246,(edge+end)*.5,2.154,edge-end+.136,.747,.864,WOOD,EARTH)
	mass(-.247,edge,2.126,.103,1.054,1.157,WOOD)
	for j in 5: mass(-1.249+j*.497,edge,.091,.096,.846,1.137,WOOD)
	match plan:
		0:
			top_room(-.24,-.422,2.013,1.707,1.681,EARTH,SLIP)
			cover(.011,1.11,.953,.572,.014,.742,BASKET)
			mass(-.654,-.562,.542,.613,1.683,1.715,LINEN)
			for s in [-1,1]: mass(-.246+s*.794,-1.024,.053,.053,1.681,2.129,WOOD)
			mass(-.246,-1.024,1.641,.054,2.085,2.141,WOOD)
			mass(-.197,-1.024,.532,.064,1.818,2.108,MADDER)
			mass(-.781,1.013,.738,.103,.551,1.16,MADDER)
		1:
			top_room(-.735,-.389,1.156,1.853,1.88,CLAY,"723922")
			span68(.314,-.637,.983,1.264,.854,1.537,SLIP,true)
			mass(-.692,.802,.813,.119,.561,1.097,FLEECE)
		2:
			top_room(-.229,-.854,2.119,.932,1.659,CHALK,SLIP)
			for s in [-1,1]: mass(x+s*.969,z,.19,.921,1.65,2.014,STONE,LINEN)
			mass(-.236,.223,1.832,.967,.862,.911,FLEECE)
			for j in 2: mass(-.888+j*.237,.223,.109,.961,.91,.928,REED_COLOR)
		3:
			top_room(.184,-.383,1.122,1.845,1.868,TAN,BASKET)
			span68(-.823,-.374,.928,1.843,.864,1.574,FLEECE)
			mass(.173,-1.179,1.078,.227,1.866,2.137,CLAY,EARTH)
			cover(.015,.755,.88,.538,.866,1.688,MADDER)
		4:
			top_room(-.27,-.724,2.053,1.182,1.731,TAN,"8d4124")
			top_room(-.87,.231,.862,.852,1.473,CLAY,FIRED)
			span68(.259,-.735,1.,1.178,1.731,2.164,FLEECE,true)
			mass(-.766,-1.206,.972,.179,1.729,2.003,CLAY,LIGHT)
		5:
			top_room(-.607,-.613,1.391,1.394,1.655,EARTH,STONE)
			span68(-.607,-.604,1.499,1.488,1.655,2.001,VINE)
			mass(-1.297,.511,.1,.898,1.052,1.16,WOOD)
			mass(-.802,.983,.914,.081,.626,1.147,LINEN)
		6:
			top_room(-.77,-.466,1.052,1.689,1.899,STONE,LINEN)
			top_room(.339,-.689,1.03,1.214,1.469,CLAY,"7b351e")
			mass(-.224,-.691,.159,1.238,.84,1.409,WOOD)
			for j in 3: mass(.045+j*.285,-.786,.242,.442,1.469,1.669,CLAY,DARK,.106)
		7:
			top_room(-.322,-.514,1.903,1.604,1.623,EARTH,DARK)
			for s in [-1,1]:
				var sx=-.322+s*.532
				var h=2.169 if s<0 else 1.986
				span68(sx,-.501,.862,1.532,1.623,h,BASKET if s<0 else LIGHT)
				for j in [-1,1]: mass(sx,-.501+j*.461,.866,.141,h+.039,h+.064,WOOD)
		8:
			top_room(.093,-.784,1.264,1.034,1.769,CHALK,SLIP)
			span68(-.904,-.449,.882,1.746,.843,1.594,MADDER)
			mass(.094,-1.183,1.247,.234,1.766,2.101,EARTH,LINEN)
			mass(.34,.602,.537,.109,.651,1.124,FLEECE)
		9:
			top_room(-.221,-.695,2.073,1.274,1.68,EARTH,"813820")
			mass(-.217,-.897,1.694,.386,1.682,1.735,BASKET)
			cover(-.217,.475,2.19,1.192,.865,1.612,MADDER,true)
	if plan in [2,4,6,7]: mass(-.587,edge+.069,.709,.079,.692,1.15,RED if plan!=4 else OCHRE)
