extends "res://view/range69.gd"
# Level V. Rear chamber carries a shaded upper walk; the street side stays open to the sky.
const COURT_CAP=["e2b676","8c482a","f9dda3","f9e2ae","b56b3d","edc488","ab512c","f4dcb1","a55430","dbac76"]
const COURT_FLOOR=["ac6238","ca8951","ad693b","dfb579","925133","bd7543","c7955a","874625","d5a462","ae6234"]
func yard_stair(z,turn):
	var run=1.17-z
	var count=6 if farthest else 10
	for j in count:
		if turn and j*1./count>=.58: break
		mass(1.017,z+run*(j+.5)/count,.498,run/count+.009,.036,.964*(1.-j*1./count),TAN,SLIP)
	if turn:
		mass(1.017,z+.76*run,.496,.39*run,.033,.445,STONE,SLIP)
		for i in 4: mass(.682-.126*i,z+.76*run,.131,.364*run,.031,.37-.084*i,TAN,CHALK)
func gallery():
	var a=home.COURT[plan] if plan else [4,.008,2,2,2.03,0,0]
	var z=a[1]
	var y=a[4]
	var top=y+.074
	var tone="a35b35" if plan==7 else COURT_CAP[plan]
	var ht=.481 if plan in [2,6,8] else .343
	mass(0,0,2.664,2.536,floor_y,.036,COURT_FLOOR[plan])
	for s in [-1,1]:
		mass(s*1.326,.534,.168,1.584,floor_y,ht,STONE,CHALK)
		mass(s*.867,1.287,1.076,.191,floor_y,ht,STONE,CHALK)
		mass(s*.368,1.287,.165,.23,floor_y,ht+.221,WOOD,EARTH)
	if a[6]: mass(0,1.287,.991,.299,ht+.164,ht+.326,WOOD,REED_COLOR)
	# Two floors and a continuous shadow under the eaves.
	mass(0,-.938,2.669,.802,floor_y,.942,STONE)
	var finish=[SLIP,SLIP,EARTH,CHALK,"d7b379","b9754d",SLIP,"c18a4f","af6942","d69055"][plan]
	mass(0,-.938,2.669,.802,.942,y,finish,tone)
	mass(0,-1.342,2.681,.089,.813,.941,WOOD)
	mass(0,-1.343,2.693,.085,y-.213,y-.116,UMBER)
	if plan in [1,4,6,9]:
		for s in [-1,1]:
			mass(1.197*s,-1.359,.192,.101,.88,y+.097,STONE if plan!=9 else WOOD)
	if plan in [5,7,8]:
		mass(0,-1.353,2.69,.097,1.018,1.213,EARTH if plan==7 else WOOD)
	opening(0,-.533,.353,.032,.612)
	opening(.106,-.533,.342,.968,.612)
	for s in [-1,1]:
		for j in 3: opening(s*(.311+j*.389),-1.341,.214,y-.61,.302,-1)
		opening(s*.734,-.533,.342,1.342,.301)
	var depth=1.466+z
	mass(0,(z-.508)*.5,2.716,z+.739,.834,.962,WOOD,EARTH)
	mass(0,-1.344+depth*.5,2.754,depth,y-.126,top,WOOD,tone)
	for s in [-1,1]:
		mass(s*1.317,-1.344+depth*.5,.126,depth,top-.014,top+.112,STONE,SLIP)
	for j in a[0]:
		var x=2.45*(float(j)/(a[0]-1)-.5)
		if absf(x)>.24: mass(x,z,.184,.19,.036,.876,STONE)
		mass(x,z,.134,.142,.951,y,WOOD)
		mass(x,z,.259,.165,y-.219,y-.107,TAN)
	for s in [-1,1]:
		mass(.63*s,z+.044,1.228,.097,1.216,1.297,WOOD)
		if plan!=3 or s<0: mass(s*.654,z+.105,.999 if plan==9 else .611,.079,.799,1.298,MADDER if plan not in [1,7] else FLEECE)
	var length=1.177-z
	var mid=z+length*.5
	if a[2]==2: block(-1.019,mid,.731,length,.034,.851,STONE,FIRED if plan==7 else EARTH)
	elif a[2]!=0: cover(-1.019,mid,.729,length,.033,.851,VINE if a[2]==3 else BASKET)
	if a[3]==2: block(1.019,mid,.719,length,.033,.824,STONE,FIRED if plan==7 else TAN)
	else: yard_stair(z+.051,a[3]==1)
	if a[5]:
		mass(-1.019,mid,.72,length,.865,.973,WOOD,EARTH)
		# Upper return replaces the short canopy.
	match plan:
		0:
			mass(0,-.722,1.977,.893,top,top+.071,MADDER)
			for s in [-1,1]: mass(.724*s,-.722,.152,.887,top+.068,top+.089,SLIP)
		1:
			span68(0,-.553,2.613,1.487,top,2.518,SLIP,false)
			for s in [-1,1]: mass(.743*s,z+.118,.94,.127,.65,1.411,FLEECE)
			mass(0,-1.34,2.568,.119,1.269,1.461,WOOD)
		2:
			block(-1.015,.466,.756,1.194,.867,1.849,EARTH,"823a22")
			span68(.742,-.822,1.119,1.041,top,2.738,MADDER)
		3:
			mass(0,-1.194,2.529,.184,top,top+.364,WOOD)
			mass(0,-1.102,2.544,.194,top+.318,top+.409,CHALK)
			mass(0,-.526,1.996,.452,top,top+.071,REED_COLOR)
		4:
			span68(-.469,-.56,1.719,1.497,top,2.573,VINE)
			mass(.614,-.559,.189,1.401,top,top+.327,EARTH,SLIP)
		5:
			span68(-.678,-.671,1.344,1.302,top,2.688,FLEECE)
			mass(.627,-1.163,1.066,.213,top,top+.316,WOOD)
			mass(-1.349,.512,.129,1.219,1.793,1.89,WOOD)
			mass(-1.36,.512,.114,1.207,1.354,1.803,MADDER)
		6:
			for s in [-1,1]:
				span68(s*.797,-.493,.771,1.186,top,2.697,REED_COLOR)
				mass(s*.797,.119,.746,.097,2.442,2.702,MADDER)
		7:
			mass(0,-1.223,2.644,.193,top,top+.238,STONE,CHALK)
			mass(1.019,mid,.728,length,.817,.983,WOOD,EARTH)
			# Right gallery roof above the walk.
		8:
			span68(.348,-.507,1.859,1.504,top,2.685,"ae692b")
			mass(-.896,-.534,.208,1.434,top,top+.374,FIRED)
		9:
			span68(0,-.606,2.672,1.394,top,2.734,MADDER,false)
			mass(0,-1.285,2.592,.126,2.391,2.771,MADDER)
			for s in [-1,1]:
				mass(1.171*s,-.606,.131,1.412,2.751,2.803,SLIP)
				mass(.839*s,z+.112,.728,.129,1.414,2.07,MADDER)
