extends "res://view/porch.gd"
func dock():
	for i in 19:
		var z=i*.12-.18
		box(0,.0,z,1.036+.05*cos(i),.094,.116,WOOD if i%4 else BRICK,0,.85+.16*sin(i))
	for s in [-1,1]:
		for j in 4:
			var z=-.15+j*.71
			pole(.467*s,-.176,z,.069,.866,WOOD)
			pole(.467*s,.188,z,.074,.048,REED)
		rod(Vector3(s*.361,-.077,-.21),Vector3(s*.361,-.077,2.04),.118,WOOD)
	for j in 3: box(-.206,.16+j*.105,.197,.326,.111,.433,REED if j!=1 else RED)
	lamp(.427,1.899,.262)
func yard():
	base(0,0,2.89,2.82,.047)
	for s in [-1,1]:
		for j in [-1,1]:
			post(-.22+s*1.016,-.81+.464*j,.033,1.33,WOOD,.056)
		rod(Vector3(-.22+s*1.016,1.323,-1.37),Vector3(-.22+s*1.016,1.323,-.227),.072,WOOD)
	for i in 21:
		var x=-1.35+i*.113
		var y=1.386-.116*sin(i*PI/20.)
		var dye=RED if i%5 in [1,2] else REED
		box(x,y,-.824,.118,.057,1.214,dye)
		box(x,y-.059,-.236,.113,.144,.044,dye)
	for side_sign in [-1,1]:
		var x=.56*side_sign
		box(x,.136,.513,.11,.167,1.631,WOOD)
		for j in 4: box(x,.21,-.156+.41*j,.167,.06,.12,NATIVE)
	for j in 6:
		var y=.142+.12*(j/3)
		var z=-1.08+.139*(j%3)
		rod(Vector3(-1.04,y,z),Vector3(.47,y,z),.128,WOOD)
	for j in 5:
		var x=-1.275+.12*(j%2)
		rod(Vector3(x,.12+.1*(j/2),-.22),Vector3(x,.12+.1*(j/2),1.32),.114,REED)
	# Timber lifting frame, sling and pulley
	post(1.19,.162,.04,1.706,WOOD,.072)
	rod(Vector3(1.19,1.68,.162),Vector3(.152,1.68,.704),.098,WOOD)
	rod(Vector3(1.19,.98,.162),Vector3(.59,1.68,.476),.084,WOOD)
	rod(Vector3(.238,1.68,.661),Vector3(.238,.793,.661),.021,REED)
	pole(.238,.816,.661,.069,.132,WOOD)
	for s in [-1,1]: rod(Vector3(.238,.795,.661),Vector3(.238,.435,.661+s*.34),.018,REED)
	for j in 3: basket(.955,-.941+.26*j,.06,.987)
	plant(1.219,1.186)
	vessel(.968,1.184,1)
func log_bundle():
	rod(Vector3(0,0,-.813),Vector3(0,0,.813),.164,WOOD)
	for z in [-.53,.53]: rod(Vector3(0,0,z-.027),Vector3(0,0,z+.027),.174,REED)
func ferry(dye):
	for j in 8:
		var x=(j-3.5)*.152
		rod(Vector3(x,0,-.83),Vector3(x,0,.83),.156,WOOD if j%3 else BRICK)
	for z in [-.574,.574]:
		rod(Vector3(-.636,.116,z),Vector3(.636,.116,z),.094,WOOD)
		for s in [-1,1]:
			for i in 3:
				box(s*(.408+.031*i),.061,z,.025,.219,.131,REED)
	for j in 7: box(0,.111,-.421+.14*j,1.04,.051,.131,REED)
	for s in [-1,1]:
		post(.451*s,-.32,.125,1.023,WOOD,.025)
		post(.451*s,.222,.125,1.023,WOOD,.025)
	for j in 11:
		var y=1.067-.066*sin(PI*j/10.)
		box((j-5)*.104,y,-.055,.108,.043,.814,dye if j%4<2 else FLAX)
		box((j-5)*.104,y-.054,.345,.099,.102,.029,dye if j%4<2 else FLAX)
	for j in 3: box(-.301,.217+.117*j,-.121,.329,.116,.461,RED if j==1 else EARTH)
	basket(-.234,.48,.144,.93)
func sweep():
	rod(Vector3(-.153,.222,.18),Vector3(.323,-.428,-.712),.032,WOOD)
	rod(Vector3(.323,-.428,-.712),Vector3(.432,-.568,-.91),.095,WOOD)
func ripples():
	for s in [-1,1]:
		for j in 7:
			shape(Vector3(s*(.537+.052*j),.0,-.41-.149*j),Vector3(.037,.015,.113+.03*sin(j)),LIME,Vector3(0,-s*.335,0))
func span_unit():
	for k in 8:
		box(-.438+k*.125,-.025,0,.122,.107,.887,WOOD if k%3 else BRICK)
	for s in [-1,1]:
		rod(Vector3(-.515,-.103,s*.307),Vector3(.515,-.103,s*.307),.137,WOOD)
		pole(0,-.076,s*.389,.054,.936,WOOD)
		pole(0,.303,s*.389,.066,.074,REED)
		rod(Vector3(-.505,.316,s*.388),Vector3(.505,.316,s*.388),.062,WOOD)
		for k in [-1,1]:
			rod(Vector3(0,-.34,s*.388),Vector3(.367*k,-.059,s*.388),.053,WOOD)
