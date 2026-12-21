extends "res://view/estates.gd"
# IV and V keep the original entry side (+Z) and the three-cell square.
func middle_dress(): return false

func framed_opening(x,y,z,w,h):
	box(x,y,z,w,h,.026,SHADE)
	for s in [-1,1]:
		box(x+s*w*.5,y,z+.012,.032,h+.065,.054,WOOD)
		box(x,y+s*h*.5,z+.024,w+.117,.048,.097,WOOD if s>0 else NATIVE)
	for j in range(1,5):
		box(x+w*(j/5.-.5),y,z+.024,.013,h,.018,WOOD)
	box(x,y-.03,z+.03,w,.016,.024,WOOD)

func wrapped_mat(x,y,z,span):
	part=3
	rod(Vector3(x-span*.5,y+.061,z),Vector3(x+span*.5,y+.061,z),.118,REED)
	for s in [-1,1]:
		var p=x+s*span*.291
		rod(Vector3(p-.014,y+.061,z),Vector3(p+.014,y+.061,z),.124,WOOD)
	part=0

func drying_tray(x,y,z,w,d):
	part=3
	box(x,y+.012,z,w,.024,d,REED)
	for s in [-1,1]:
		box(x+s*w*.5,y+.038,z,.019,.049,d,WOOD)
		box(x,y+.038,z+s*d*.5,w+.015,.049,.02,WOOD)
	for i in 6:
		for j in 4:
			var px=x+w*((i+.5)/6.-.5)+rng.randf_range(-.01,.01)
			var pz=z+d*((j+.5)/4.-.5)+rng.randf_range(-.009,.009)
			pole(px,y+.038,pz,.033,.032,POT if (i+j+style)%3 else BRICK,76)
	part=0

func drape(x,y,z,w,h,m,group=2):
	part=group
	for i in 12:
		var px=x+w*((i+.5)/12.-.5)
		var depth=z+sin(i*1.62)*.012
		var hem=.012*cos(i*1.16)
		box(px,y+hem*.5,depth,w/12.+.002,h-hem,.021,m,0.,.925+.064*cos(i*1.61))
		for dy in [.055,.093]:
			box(px,y-h*.5+dy+hem,depth+.013,w/12.+.002,.015,.012,FLAX if m==RED else WOOD)
		box(px,y-h*.5+hem-.021,depth,.011,.052,.01,m)
	part=0

func stair_house():
	# Front gallery and short return on the right join both parts of the stair.
	chamber(-.24,-.234,1.951,2.015,.071,.775,NATIVE,.192,0,false)
	chamber(-.24,-.422,1.951,1.639,.863,.762,EARTH,.57,0,false)
	flat_top(-.24,-.422,1.962,1.651,1.625,EARTH)
	for s in [-1,1]:
		var x=-.24+s*.983
		box(x,.836,-.234,.049,.084,2.032,WOOD)
		box(x,1.523,-.425,.043,.043,1.635,BRICK)
		for z in [-.936,.117]:
			box(x+s*.008,1.36,z,.024,.203,.195,SHADE)
			for j in [-1,0,1]: box(x+s*.027,1.36,z+j*.052,.027,.205,.014,WOOD)
			box(x+s*.025,1.479,z,.09,.048,.283,WOOD)
		for i in 5:
			box(-.24+s*.913,.158+.148*i,.74,.147 if i%2 else .188,.135,.115,NATIVE,0.,.88+.025*i)
	framed_opening(-.528,1.282,.405,.329,.261)
	framed_opening(-.792,.422,.779,.174,.17)
	box(-.238,.843,.836,1.996,.071,.291,ROOF)
	box(-.238,.792,.963,2.011,.069,.068,WOOD)
	for i in 10:
		var px=-1.131+i*.199
		box(px,.787,.879,.057,.073,.278,WOOD)
		if i%3==0: rod(Vector3(px,.57,.772),Vector3(px,.768,.961),.05,WOOD)
	# Low wooden rail, interrupted at the stair.
	for px in [-1.174,-.595,.047,.674]:
		post(px,.954,.86,1.109,WOOD,.027)
	box(-.249,1.11,.954,1.966,.042,.055,WOOD)
	for j in 11: box(-1.084+j*.155,.997,.951,.024,.237,.029,WOOD)
	drape(-.572,.869,1.046,.484,.508,RED)
	box(-.572,1.117,.991,.489,.017,.121,RED)
	base(1.014,.252,.553,.493,.852)
	stair(1.013,1.408,.916,.502,.851,11)
	box(.747,.813,.609,.052,.081,.361,WOOD)
	for i in 11:
		var z=1.366-i*.0833
		var top=.851*(i+1)/11.
		base(1.276,z,.087,.085,top+.096)
	for z in [.026,.408]: post(1.262,z,.85,1.105,WOOD,.031)
	box(1.262,1.122,.208,.055,.05,.491,WOOD)
	# Shade for the entrance, attached to front beam.
	for px in [-.257,.324]: post(px,1.289,.035,.671,WOOD,.03)
	box(.033,.676,1.286,.699,.053,.055,WOOD)
	part=1
	for j in 9: box(-.274+j*.077,.708,1.12,.063,.039,.436,REED)
	part=0
	bench(-.852,1.153,.606,.245,.159)
	dish(-.943,.16,1.158,.085)
	jars(.574,1.089)
	basket(-.455,1.213,ground(-.455,1.213),.85)
	# Flat packed earth roof, drying produce, stone roller and a line of cloth.
	ladder(-1.006,.437,.799,false,.876)
	part=3
	box(-.639,1.693,-.605,.625,.021,.838,REED)
	for j in range(5): box(-.885+.121*j,1.705,-.598,.016,.007,.788,WOOD,0.,1.27)
	dish(-.648,1.716,-.658,.129)
	dish(-.815,1.716,-.383,.072)
	rod(Vector3(-.683,1.745,.082),Vector3(-.242,1.745,.082),.133,NATIVE)
	rod(Vector3(-.763,1.745,.082),Vector3(-.166,1.745,.082),.034,WOOD)
	part=0
	drying_tray(.21,1.685,-.478,.577,.361)
	wrapped_mat(.212,1.682,.05,.481)
	part=1
	for x in [-1.042,.554]: pole(x,1.926,-1.024,.022,.498,WOOD)
	rod(Vector3(-1.04,2.12,-1.025),Vector3(.553,2.12,-1.025),.016,REED)
	drape(-.71,1.957,-1.014,.446,.327,FLAX,3)
	drape(-.106,1.983,-1.014,.462,.275,RED if style!=2 else REED,3)
	part=4
	box(-.71,.878,-.544,.429,.024,.665,REED)
	storage(.372,.863,-.798,.863)
	part=0

func pillared_house():
	# Three long bays backed by a single transverse block. Keep open sky over
	# the work area and concentrate the upper rooms at the back.
	chamber(0,-.952,2.667,.766,.066,.689,NATIVE,0.,0,false)
	chamber(0,-.952,2.667,.766,.771,.607,EARTH,-.768,0,false)
	flat_top(0,-.952,2.675,.777,1.378,BRICK)
	framed_opening(.224,1.125,-.561,.202,.202)
	framed_opening(.714,1.125,-.561,.187,.197)
	box(0,1.318,-.55,2.664,.039,.061,WOOD)
	box(0,.753,-.546,2.681,.069,.09,WOOD)
	for s in [-1,1]:
		var x=s*1.027
		var roof_y=.764 if s<0 else .687
		var length=1.721 if s<0 else 1.012
		var zc=-.562+length*.5
		var end=zc+length*.5
		base(x,zc,.601,length,.049)
		box(1.282*s,roof_y*.5,zc,.114,roof_y,length,NATIVE)
		for j in 3:
			var z=-.455+j*(length-.292)*.5
			post(s*.727,z,.05,roof_y-.026,NATIVE,.069)
			box(s*.727,roof_y-.054,z,.168,.053,.155,WOOD)
		box(s*.727,roof_y-.007,zc,.095,.061,length+.04,WOOD)
		part=1
		for j in ceili(length/.18):
			box(s*1.004,roof_y+.042,-.495+j*.18,.748,.045,.054,WOOD)
		box(s*1.019,roof_y+.089,zc,.652,.06,length+.03,ROOF)
		box(s*1.284,roof_y+.173,zc,.106,.121,length+.025,EARTH)
		box(x,roof_y+.168,end-.041,.62,.105,.089,EARTH)
		part=0
		if s<0:
			box(x,.233,1.098,.594,.412,.113,EARTH)
			box(x,.701,1.098,.594,.116,.113,EARTH)
			for j in [-1,1]: box(x+j*.239,.531,1.098,.115,.294,.113,NATIVE)
			timber_screen(x,.538,1.157,.361,.208)
			screen_wall(-.526,1.122,.474,.125,.257)
		else:
			screen_wall(1.276,.804,.111,.716,.3)
			screen_wall(.819,1.122,1.018,.125,.235)
		base(s*.313,1.122,.126,.163,.416)
		box(s*.313,.441,1.122,.152,.059,.193,EARTH)
		for j in 2:
			box(s*.313,.107+j*.161,1.217,.127,.043,.023,BRICK)
	# Low, open gate leaves an uninterrupted approach from the street.
	for j in 5:
		box(-.323,.225,.609+j*.095,.033,.417,.078,WOOD,0.,.9+.031*j)
	for h in [.113,.362]: box(-.298,h,.794,.025,.038,.489,ASH)
	# Partially roofed rear bay, visible from the upper door.
	part=1
	for i in 5: box(0,.742,-.526+i*.096,1.526,.061,.046,WOOD)
	for i in 13: box((i-6)*.112,.798,-.335,.109,.061,.464,WOOD,0.,.99+.05*(i%2))
	part=0
	# Separate access to the upper gallery and the roof.
	ladder(.402,-.076,.781)
	ladder(1.092,-.528,.631,false,.808)
	# Cooking and weaving stations, separated by a clear central path.
	kiln(.864,.768)
	part=2
	storage(.517,ground(.517,.754),.754,.862)
	part=0
	mill(-.536,.779)
	basket(-.546,.438,ground(-.546,.438),.866)
	loom(-.466,.204,.292)
	for i in 3:
		part=2
		storage(-1.038,.049,-.307+.371*i,1.03+.115*i)
		part=0
	bench(1.01,-.056,.366,.741,.173)
	part=2
	dish(.987,.176,.177,.099)
	storage(1.031,.174,-.171,.823)
	part=0
	for i in 5:
		var z=.978-i*.196
		base(.013*sin(i*3.),z,.316+(i%2)*.044,.185,.014+rng.randf_range(0,.008))
	# Loose roof objects belong to the roof group, not the permanent walls.
	wrapped_mat(-1.014,.888,.592,.388)
	wrapped_mat(-1.012,.888,.769,.388)
	wrapped_mat(1.004,.808,.186,.371)
	part=3
	for i in 3:
		var px=.269+i*.258
		var z=-.919+sin(i*1.96)*.094
		for j in 12:
			var angle=TAU*j/12.
			var dx=.079*cos(angle)
			var dz=.079*sin(angle)
			rod(Vector3(px+dx,1.437,z+dz),Vector3(px-dx*.61,1.747+.034*cos(j*2.),z-dz*.61),.031,REED)
		pole(px,1.593,z,.04,.04,WOOD)
	box(-.551,1.449,-.936,.789,.025,.419,REED)
	for j in 3: dish(-.806+j*.24,1.463,-.953,.097,POT if j==1 else EARTH)
	part=0
	# Small reed shade over the weaving bay. Main yard stays uncovered.
	part=1
	for x in [-.663,-.226]: post(x,.302,.026,.702,WOOD,.023)
	for x in [-.663,-.226]: box(x,.703,.072,.038,.033,.557,WOOD)
	for i in 8: box(-.444,.739,-.145+i*.065,.534,.034,.052,REED)
	part=0
	part=2
	storage(-1.054,ground(-1.054,1.285),1.285,.912)
	storage(-.828,ground(-.828,1.269),1.269,.675)
	part=0
	part=4
	storage(.592,.772,-.988,.961)
	storage(.823,.772,-.988,.865)
	part=0



