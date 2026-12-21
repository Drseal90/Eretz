extends "res://view/early_homes.gd"
# V only. Transverse rear rooms, two side bays and open central court.
# Upper gallery and decorative pattern are a conjectural game reconstruction.
const DECK=.957
const EAVES=2.030

func pillared_house():
	chamber(0,-.952,2.667,.766,.066,.875,NATIVE,0.,0,false)
	chamber(0,-.952,2.667,.766,DECK,EAVES-DECK,LIME,-.768,0,false)
	for x in [-.04,.748]:
		framed_opening(x,1.403,-.56,.313,.286)
	box(0,1.912,-.55,2.664,.044,.07,WOOD)
	box(0,.924,-.546,2.681,.069,.09,WOOD)
	for s in [-1,1]:
		box(s*1.3,1.436,-.589,.117,.953,.136,EARTH)
		box(s*1.337,1.482,-.924,.028,.229,.209,SHADE)
		for j in [-1,0,1]: box(s*1.353,1.482,-.924+j*.065,.023,.241,.016,WOOD)
		box(s*1.336,1.62,-.924,.078,.045,.303,WOOD)
	# Girders under the gallery carry its four timber uprights.
	for x in [-.715,.715]:
		post(x,.006,.028,.878,NATIVE,.065)
	box(0,.856,.006,2.642,.086,.104,WOOD)
	for j in 15:
		box((j-7)*.176,.885,-.255,.052,.07,.724,WOOD)
	box(0,.925,-.251,2.661,.064,.647,ROOF)
	for x in [-1.218,-.406,.406,1.218]:
		post(x,.008,DECK,1.931,WOOD,.053)
		for s in [-1,1]:
			if absf(x+.21*s)<1.3:
				rod(Vector3(x,1.673,.008),Vector3(x+.217*s,1.902,.008),.048,WOOD)
	box(0,1.939,.008,2.692,.093,.125,WOOD)
	for x in [-.67,.812]:
		box(x,1.235,.019,.531 if x<0 else .812,.044,.049,WOOD)
		for j in range(-2,3): box(x+j*(.088 if x<0 else .132),1.095,.019,.023,.261,.025,WOOD)
	# Open side access from the right terrace.
	for s in [-1,1]:
		var cloth_x=.811 if s>0 else -.664
		drape(cloth_x,1.031,.118,.465,.45,RED if style!=1 else WOOL)
		box(cloth_x,1.256,.068,.465,.018,.125,RED if style!=1 else WOOL)
		for i in range(-2,3):
			shape(Vector3(cloth_x+i*.076,1.092,.148),Vector3(.047,.047,.009),FLAX,Vector3(0,0,.785),0,1.)
	# Flat roof spans both the back rooms and the covered walkway.
	flat_top(0,-.581,2.694,1.51,EAVES,EARTH)
	part=1
	for j in 13: box((j-6)*.209,2.006,-.227,.059,.056,.911,WOOD)
	part=0
	for s in [-1,1]:
		var x=s*1.027
		var roof_y=.838
		var length=1.721 if s<0 else 1.012
		var zc=-.562+length*.5
		var end=zc+length*.5
		base(x,zc,.601,length,.049)
		box(1.282*s,roof_y*.5,zc,.114,roof_y,length,NATIVE)
		for j in 3:
			var z=-.328+j*(length-.408)*.5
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
			box(x,.739,1.098,.594,.196,.113,EARTH)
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
	ladder(.25,.105,.844)
	ladder(-1.077,.216,.989,false,.957)
	# Paved path and side strips. Leave a clear line between the door and gate.
	for j in 8:
		var z=1.301-j*.221
		base(0,z,.418,.215,.03+.004*(j%2))
		for side_sign in [-1,1]:
			if j>1: base(side_sign*.259,z,.088,.213,.026)
	# Domestic work and seating face each other across the path.
	loom(-.506,.275,.286)
	mill(-.517,.799)
	basket(-.495,.536,ground(-.495,.536),.8)
	kiln(.99,.805)
	pot(.603,ground(.603,.912),.912,.76)
	for i in 3:
		part=2
		storage(-1.038,.049,-.307+.371*i,1.03+.115*i)
	part=0
	bench(1.076,-.045,.316,.74,.168)
	part=2
	dish(1.073,.17,.135,.108)
	storage(1.072,.169,-.199,.847)
	part=0
	# Shallow fixed bench at the street and a pair of water jars.
	bench(.855,1.295,.879,.176,.16)
	part=2
	box(.826,.171,1.294,.515,.017,.168,REED)
	storage(-1.054,ground(-1.054,1.285),1.285,.912)
	storage(-.828,ground(-.828,1.269),1.269,.675)
	part=0
	wrapped_mat(-1.004,.962,.782,.388)
	wrapped_mat(-1.004,.962,.944,.388)
	drying_tray(.75,2.088,-.44,.674,.396)
	wrapped_mat(-.715,2.089,-.923,.606)
	wrapped_mat(-.715,2.089,-.758,.606)
	part=3
	for i in 3:
		var px=.269+i*.258
		var z=-.919+sin(i*1.96)*.094
		for j in 12:
			var angle=TAU*j/12.
			var dx=.079*cos(angle)
			var dz=.079*sin(angle)
			rod(Vector3(px+dx,2.086,z+dz),Vector3(px-dx*.61,2.407+.034*cos(j*2.),z-dz*.61),.031,REED)
		pole(px,2.247,z,.04,.04,WOOD)
	part=4
	storage(.592,DECK,-.988,.961)
	storage(.823,DECK,-.988,.865)
	box(-.864,DECK+.015,-.955,.459,.028,.473,REED)
	part=0




