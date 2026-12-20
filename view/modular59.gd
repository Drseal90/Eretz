extends "res://view/upper59.gd"
# Private estates use a high domestic wing and an open reception garden.
# Palace plans keep their raised dais and the volute portico exclusively.
const ESTATE=[[],[1.323,1.627,1.739,0,1,0],[1.659,1.14,1.958,1,2,1],
 [2.478,1.197,1.947,0,0,2],[1.177,1.886,1.944,2,1,0],[2.068,1.467,1.988,1,0,1]]
func compound():
	if plan==0:
		super.compound()
		return
	var a=ESTATE[plan]
	var w=a[0]
	var d=a[1]
	var x=-1.785+w*.5
	var z=-1.763+d*.5
	var front=z+d*.5
	var top=a[2]
	var deck=.882
	var end=x+w*.5
	var width=1.784-end
	var mid=end+width*.5
	chamber(x,z,w,d,.071,deck-.071,NATIVE,0.,0,false,.316)
	chamber(x,z,w,d,deck,top-deck,LIME,-.111,0,false,.294)
	roof(x,z,w,d,top,EARTH,.14)
	framed_opening(x+.329,1.388,front+.02,.226,.211)
	facade(x,deck-.043,front+.019,w,WOOD)
	# Side block has an independent roof level.
	var lower=.822
	var back_d=1.284 if plan==2 else .954
	var back_z=-1.747+back_d*.5
	chamber(mid,back_z,width,back_d,.062,lower-.062,EARTH,0.,0,false,.334)
	var upper=lower
	if a[3]==1:
		upper=1.942 if plan==2 else 1.429
		chamber(mid,back_z,width,back_d,lower,upper-lower,EARTH,.094,1,false)
	roof(mid,back_z,width,back_d,upper,EARTH,.127)
	goods59(mid-.178,back_z,upper+.056,plan)
	if plan==2:
		for center in [x,mid]:
			shade62(center,-1.126,1.497,1.041,top+.055 if center==x else upper+.055,.697 if center==x else .395,RED)
	elif plan==4:
		shade62(x,z,1.113,1.804,top+.055,.525,WOOL)
		arbor59(mid+.104,back_z,2.036,.821,upper+.056,.621,false,true)
	elif plan==5:
		arbor59(x-.377,z,1.229,1.327,top+.055,.472,false,true)
	else:
		goods59(x-.21,z,top+.058,plan+1)
		wrapped_mat(x+.31,top+.058,z+.233,.327)
	var porch=front+.385
	for s in [-1,1]:
		var px=x+s*(w*.5-.111)
		post(px,porch,.0,deck-.042,NATIVE,.064)
		post(px,porch,deck,top-.104,WOOD,.05)
	box(x,deck-.012,front+.213,w,.068,.467,ROOF)
	rail(x-.253,deck,porch,w-.591)
	reed_top(x,front+.208,w,.546,top-.098,plan in [1,4,5])
	for s in [-1,1]:
		var pier=x+s*(w*.5-.111)
		box(pier,deck+.093,porch,.159,.174,.162,CUT)
		box(pier,top-.166,porch,.182,.079,.181,CUT)
		box(pier,top-.223,porch,.119,.034,.125,BRICK)
		box(s*1.122,.536,1.673,1.158,.065,.159,CUT)
	box(x,top+.125,front+.013,w,.041,.041,BRICK)
	drape(x-.203,deck+.118,porch+.06,w*.347,.38,WOOL)
	var stair_x=end-.235
	if plan==3:
		stair(stair_x,porch+1.085,1.087,.579,deck,9)
	else: step_flight(stair_x,porch,deck,1 if plan==5 else 0)
	screen_wall(-1.749,(front+1.677)*.5,.135,1.677-front,.493)
	screen_wall(1.749,.409,.134,2.552,.442)
	portal(1.673,1.787,.386,.507,true)
	for s in [-1,1]:
		box(1.123*s,.382,1.738,1.142,.054,.041,BRICK)
		vines(s*1.581,1.436)
	if plan!=3: path59(1.818,-.713,.472)
	else: path59(1.831,.945,.486)
	var light=1.18 if plan==3 else 1.097
	if "--quarter" in OS.get_cmdline_user_args():
		pass
	elif a[4]==2: stall59(1.225,.061,.853,.911,.744,true)
	else:
		arbor59(light,.015,1.123,1.138,.033,.978,a[4]==0,a[4]==1)
		table(light,-.09,.716,.267,.204)
		bench(light,.26,.712,.183,.152)
	if not "--quarter" in OS.get_cmdline_user_args():
		for j in 3: vines(.672+j*.372,.748)
	if plan in [2,3]: arbor59(-1.247,.577,.814,1.042,.045,.855,false,true)
	elif plan==1:
		base(-1.344,.858,.796,1.073,.218)
		box(-1.344,.235,.858,.746,.039,1.032,EARTH)
		arbor59(-1.344,.858,.741,1.009,.243,.786,false,true)
	elif plan!=4: bench(-1.485,.716,.235,.784,.194)
	if plan==4: ladder(.387,-.702,lower)
	elif plan!=1: basket(-1.266,1.379,ground(-1.266,1.379),1.)
	kiln(1.089,1.237)
	pot(.578,.015,1.342,1.1)
	mill(-.69,1.312)
func audience_hall():
	super.audience_hall()
	if plan==0: return
	for s in [-1,1]:
		var x=s*1.79
		if plan==1:
			# Upper end rooms above the low side chambers.
			chamber(x,-1.573,.865,1.32,1.392,.858,CUT,.0,0,false,.237)
			roof(x,-1.573,.893,1.359,2.25,CUT,.149)
			timber_screen(x,1.809,-.889,.241,.364)
			facade(x,2.169,-.893,.854,WOOD)
			drape(x,1.746,-.191,.334,.496,WOOL)
			rod(Vector3(x-.214,2.005,-.205),Vector3(x+.214,2.005,-.205),.04,WOOD)
			for dx in [-.193,.193]: rod(Vector3(x+dx,2.002,-.214),Vector3(x+dx,1.997,-.921),.044,WOOD)
		else:
			# A second line of columns shelters the upper landing.
			for px in [s*.811,s*1.741]:
				base(px,.027,.29,.288,.374)
				box(px,.793,.027,.171,.891,.172,CUT)
				capital(px,1.326,.027,.917)
			drape(s*1.246,.96,.144,.374,.793,RED)
			box(s*1.842,1.086,.953,.811,.124,2.1,CUT)
			for k in 5:
				box(s*1.827,1.168,.143+k*.412,.677,.052,.285,NATIVE)
			vines(s*1.17,1.873)
	if plan==2:
		box(0,1.479,.029,4.166,.107,.174,WOOD)
		roof(0,-.044,4.186,.616,1.569,CUT,.124)
		box(0,1.572,.281,4.103,.043,.042,RED)
		for s in [-1,1]: post(s*1.15,2.071,.0,1.179,CUT,.098)
		roof(0,2.137,2.687,.521,1.304,CUT,.144)
		for k in 6:
			box((k-2.5)*.351,1.402,2.407,.155,.055,.024,BRICK)
	part=0
