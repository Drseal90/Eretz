extends "res://view/living_home.gd"
# District props are independent from the seven static models.
func begin():
	style=0
	stone=NATIVE
	rng.seed=311
	for i in PARTS.size(): bins.append([PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedInt32Array(),PackedVector2Array()])
func finish_prop():
	flush()
	for ch in get_children():
		ch.material_override=warm
		ch.visibility_range_end=58
func vessel(x,z,pattern):
	part=0
	storage(x,.016,z,.82)
	for j in pattern+1:
		pole(x,.141+.023*j,z,.084+j*.003,.017,[FLAX,WOOL,RED][pattern])
func lamp(x,z,y):
	part=0
	pole(x,y+.028,z,.07,.055,POT,125)
	pole(x,y+.074,z,.049,.067,SHADE,41)
func craft(job,x,z):
	match job:
		0: loom(x,z,.31)
		1:
			box(x,.113,z,.343,.227,.187,WOOD)
			for j in 9:
				pole(x+.09*(j%3-1),.251,z+.053*(j/3-1),.043,.072,WOOL if j%3 else RED)
			for j in 6: leaf(Vector3(x,.288,z),j*1.04,.143,.042)
		2:
			for i in 9:
				var d=Vector3(cos(i*.698),0,sin(i*.698))*.118
				rod(Vector3(x,0,z)+d,Vector3(x,.415,z)-d*.45,.043,REED)
			pole(x,.234,z,.073,.055,WOOD)
		3:
			vessel(x-.103,z,1)
			vessel(x+.109,z,0)
		4:
			box(x,.142,z,.323,.271,.184,WOOD)
			for j in 3: box(x,.301+.05*j,z,.306-.031*j,.053,.18,RED if j==1 else FLAX)
func plant(x,z):
	pole(x,.095,z,.115,.19,POT,121)
	for j in 10: leaf(Vector3(x,.162,z),j*2.39,.15+.048*cos(j),.121+.066*sin(j))
func family(l,variant,f,evening,work=Vector2.ZERO,plan_id=0):
	var n=[0,2,2,3,3,3,4,5][l]
	var sign_x=-1. if variant==2 and l in [2,3,4,5,6] else 1.
	var front=n*.5-.085
	var yard_right=l==4 and plan_id==3 and "--quarter" in OS.get_cmdline_user_args() and not "--town-only" in OS.get_cmdline_user_args()
	if f.age>0:
		if f.job<5 and f.stock>0:
			# Different products are displayed beside the gate. The centre aisle stays free.
			var u=sign_x*(n*.5-.365)
			var v=front-.292
			if yard_right:
				u=-1.226*sign_x
				v=1.259
			var dye=[RED,WOOD,REED,POT,FLAX][f.job]
			box(u,.046,v,.448,.054,.332,EARTH)
			match f.job:
				0,4:
					for j in 3:
						box(u,.099+j*.053,v,.401-.034*j,.05,.242,dye if j!=1 else WOOL)
					box(u-.114,.236,v,.045,.018,.243,FLAX if f.job==0 else RED)
				1:
					box(u,.14,v,.394,.15,.261,WOOD)
					for j in 3:
						pole(u-.116+j*.116,.232,v,.059,.096,WOOL if (plan_id+j)%2 else RED)
				2:
					for j in 3:
						pole(u-.113+j*.113,.219,v,.061,.33,REED)
						pole(u-.113+j*.113,.247,v,.066,.043,WOOD)
				3:
					for j in 2: storage(u-.103+j*.206,.078,v,.76+.15*((j+plan_id)%2))
			var at=[Vector2.ZERO,Vector2(.62,.785),Vector2(-.63,.885),Vector2(.831,.371),Vector2(-1.,1.331),Vector2(-.506,.275),Vector2(.864,1.609),Vector2(1.56,1.81)][l]
			if l==4 and "--quarter" in OS.get_cmdline_user_args(): craft(f.job,(-.667 if yard_right else .61)*sign_x,1.38)
			elif work!=Vector2.ZERO: craft(f.job,work.x,work.y)
			else: craft(f.job,sign_x*at.x,at.y)
		if l>=3 and f.stock>=2:
			plant(sign_x*(n*.5-.236),front-.148)
		for i in f.pots.size():
			var px=sign_x*(.368+.196*i)
			if l==2: px=sign_x*(.476+.183*i)
			if l==4: px=sign_x*(.411+.202*i)*(-1. if yard_right else 1.)
			vessel(px,front+.012,f.pots[i].pattern)
	if f.age>1 and f.stock>0 and l!=4:
		for j in mini(1 if l<3 else 2,f.stock/2):
			basket(-sign_x*(.254+.162*j),front+.025,0,.61)
	if f.scar:
		for j in 3: box(-sign_x*(.27+.119*j),.019,front-.064,.104,.04,.104,BRICK)
	if evening and f.age>=3 and f.stock:
		lamp(sign_x*.234,front,.01)
		if l>2: lamp(-sign_x*.221,front,.01)
func lamps87(l,variant):
	var front=[0,2,2,3,3,3,4,5][l]*.5-.085
	var sign_x=-1. if variant==2 and l in [2,3,4,5,6] else 1.
	lamp(sign_x*.234,front,.01)
	if l>2: lamp(-sign_x*.221,front,.01)

func bench_site():
	base(0,0,.914,.864,.016)
	for side_sign in [-1,1]:
		bench(side_sign*.306,-.066,.131,.545,.158)
		for z in [-.361,.28]: pole(side_sign*.351,.379,z,.023,.754,WOOD)
	for i in 9:
		box(0,.78+.034*cos(i*.785),-.37+i*.084,.829,.046,.087,REED if i%4 else RED)
	pole(0,.151,-.118,.117,.267,NATIVE)
	pole(0,.295,-.118,.143,.055,CUT)
	dish(.0,.327,-.118,.089)
func shelter():
	for s in [-1,1]:
		for z in [-.288,.288]: pole(s*.291,.235,z,.019,.485,WOOD)
	for j in 7: box(-.285+.095*j,.506+.034*sin(j*.524),0,.099,.037,.731,REED)
	basket(.0,.0,0.,.939)
func paving():
	var origin=position
	rng.seed=hash(Vector2i(origin.x,origin.z))
	var n=rng.randi_range(3,5)
	for j in n:
		var x=(j+.5)/n-.5
		var z=.046*sin(3.3*(origin.x+x))+rng.randf_range(-.015,.015)
		shape(Vector3(x,-.014,z),Vector3(.93/n,.057,rng.randf_range(.198,.328)),CUT,Vector3(.029,rng.randf_range(-.121,.121),.019),0,rng.randf_range(.98,1.16))
		for i in 2:
			var rad=rng.randf_range(.015,.047)
			pole(x+.061*i,-.006,z+(.155 if i else -.162),rad,.024,NATIVE,72)
	if rng.randf()>.52:
		var at=Vector3(.28,0,-.204)
		for j in 6: leaf(at,j*1.163,rng.randf_range(.042,.099),rng.randf_range(.04,.103))
func stage(age):
	# Foundation, columns, steps, then temporary scaffold in front of the hall.
	if age<3:
		base(0,-1.229,4.51,2.106,.295)
		for i in 7: box(-1.65+.55*i,.373,-1.92,.505,.15,.498,CUT)
		for s in [-1,1]:
			for j in 3: box(1.621*s,.092+j*.187,.792,.572,.183,.879,CUT)
			if age>0:
				for i in 2:
					post(s*(.565+1.195*i),-.403,.295,1.35,CUT,.116)
				box(s*1.116,1.394,-.403,1.61,.115,.259,WOOD)
		if age>1: stair(0,.836,1.015,1.622,.301,6)
	else:
		for s in [-1,1]:
			for j in 4:
				var x=s*(.51+j*.424)
				pole(x,1.09,-.204,.033,1.818,WOOD)
			for y in [.658,1.308,1.919]: box(s*1.133,y,-.208,1.457,.046,.238,WOOD)
func gate():
	for j in 12: box((j-5.5)*.083,.434,2.168,.079,.864,.057,WOOD)
	for y in [.2,.678]: box(0,y,2.204,1.02,.054,.043,ASH)
func visitor(color,cargo):
	for s in [-1,1]:
		box(s*.038,.054,0,.062,.095,.089,WOOD)
		rod(Vector3(.074*s,.274,0),Vector3(.105*s,.177,.029),.05,color)
		pole(.105*s,.164,.029,.025,.056,BRICK)
	pole(0,.17,0,.099,.231,color,69)
	pole(0,.259,0,.082,.082,color,78)
	pole(0,.188,0,.086,.024,WOOD)
	box(0,.344,0,.144,.137,.147,BRICK)
	for s in [-1,1]:
		box(.03*s,.352,.073,.014,.018,.009,ASH)
	pole(0,.404,0,.086,.058,FLAX,82)
	pole(0,.386,0,.09,.025,REED)
	if cargo: box(.004,.223,-.121,.214,.176,.148,CUT)






# Communal well, a paved apron and a shaded place to sit. Origin at the
# centre of the 3 by 3 square, the four edges are open to pedestrians.
func cistern_square(kind=0):
	rng.seed=1581+kind*17
	edge_limit89=.033
	if "--town-only" in OS.get_cmdline_user_args():
		for j in 14:
			for i in 12:
				var x=(i-5.5)*.286+.028*(j%2)
				var z=(j-6.5)*.231
				if absf(x)<1.21 and absf(z)<1.19: continue
				if absf(x)+absf(z)>2.94: continue
				box(x,-.006,z,.282,.068+rng.randf_range(-.006,.005),.228,NATIVE,0,rng.randf_range(.76,.99))
	edge_limit89=1.
	storage(-1.38,.032,.89,1.17)
	storage(-1.57,.032,.77,.79)
	storage(.96,.032,1.35,.91)
	storage(1.17,.032,1.33,.68)

	part=0


func apron(east):
	rng.seed=314 if east else 97
	for j in range(-6,7):
		for i in range(-5,6):
			var x=i*.252+.046*(j%2)
			var z=j*.211
			if (x<-.48 and z>.45) or (x>.61 and z<-.47) or (east and x>.54 and z>.65): continue
			if absf(x)+absf(z)>rng.randf_range(2.,2.54): continue
			shape(Vector3(x,-.012,z),Vector3(.246,.066,.207),NATIVE if rng.randf()<.82 else EARTH,Vector3(0,rng.randf_range(-.064,.064),0),0,rng.randf_range(.85,1.11))
	if east:
		kiln(-.92,-.83)
		woodpile(-.47,-.92)
		plant(-1.16,-.347)
		vessel(.23,-1.05,0)
		for i in 6:
			pole(1.284,.221,-1.155+i*.259,.039,.445+.046*cos(i),WOOD)
		for y in [.14,.34]: rod(Vector3(1.285,y,-1.251),Vector3(1.285,y,.24),.052,REED)
		for s in [-1,1]:
			box(.884+s*.126,.099,.236,.054,.184,.754,CUT)
			box(.884,.099,.236+s*.363,.26,.184,.056,CUT)
		box(.884,.113,.236,.214,.046,.685,SHADE)
		plant(.968,-.344)
		for i in 4: basket(.13+i*.168,-.712,.02,.78)
		for i in 3: box(-.689+.184*i,.062,-.491,.164,.091,.163,REED)
	else:
		plant(-1.216,.287)
		vessel(.97,.352,2)
		vessel(1.19,.272,1)
		plant(.402,-1.086)
		basket(-1.02,-1.131,.016,1.1)
func stall(dye):
	for s in [-1,1]:
		for z in [-.31,.31]: post(s*.476,z,.024,.897,WOOD,.026)
		rod(Vector3(s*.476,.89,-.38),Vector3(s*.476,.89,.38),.046,WOOD)
		box(s*.336,.105,.171,.071,.181,.336,WOOD)
	part=1
	for j in 13:
		var x=(j-6)*.086
		var y=.909-.073*cos(x*3.)
		var cloth=FLAX if j in [1,2,6,10,11] else dye
		box(x,y,0,.088,.045,.841,cloth)
		motion=3.
		top_y=y
		drop_len=.145
		box(x,y-.062,.417,.086,.136+.022*cos(j*2.),.027,cloth)
		motion=0.
	part=0
	box(0,.199,.18,.902,.05,.364,WOOD)
	box(0,.114,.35,.87,.159,.03,dye)
	part=2
	for i in 3:
		var x=(i-1)*.273
		pole(x,.253,.186,.123,.079,REED,106)
		for j in 8:
			pole(x+.069*cos(j*.898),.309+.05*(j/7),.186+.067*sin(j*.898),.036,.071,[POT,WOOL,REED][i],86)
func beast(kind):
	var hide=ASH if kind==0 else FLAX
	box(0,.241,0,.234,.213,.416,hide)
	rod(Vector3(0,.215,.136),Vector3(0,.373,.225),.135,hide)
	box(0,.389,.241,.16,.154,.199,hide)
	box(0,.349,.343,.139,.102,.093,EARTH)
	for s in [-1,1]:
		box(.075*s,.412,.281,.022,.027,.026,SHADE)
		if kind==0:
			rod(Vector3(.044*s,.446,.207),Vector3(.09*s,.601,.186),.049,hide)
			box(s*.134,.266,-.021,.114,.174,.213,REED)
			box(s*.134,.286,-.021,.12,.031,.218,WOOD)
		else:
			rod(Vector3(.043*s,.443,.251),Vector3(.067*s,.558,.166),.034,WOOD)
			rod(Vector3(.052*s,.405,.209),Vector3(.141*s,.372,.211),.051,EARTH)
	if kind==0:
		box(0,.358,-.03,.253,.05,.248,RED)
		for z in [-.116,.038]: box(0,.385,z,.253,.011,.024,FLAX)
		rod(Vector3(0,.301,-.203),Vector3(0,.112,-.263),.04,WOOL)
	else:
		rod(Vector3(0,.277,-.183),Vector3(0,.358,-.254),.048,FLAX)
		box(0,.313,.309,.059,.119,.052,WOOL)
func stride(kind,s):
	for k in [-1,1]:
		var x=.072*k*s
		var z=.141*k
		box(x,-.083,z,.052,.167,.054,ASH if kind==0 else EARTH)
		box(x,-.173,z,.057,.047,.069,WOOL)


func join_wall(span,low,high):
	var ht=[0.,.39,.67,.78,1.56,1.84,1.77,1.8][low]
	# A one-storey shared service bay. Keep the ridge below both rooflines.
	if low in [4,5] and high in [4,5]:
		var w=span-.34
		box(0,.403,0,w,.928,.202,NATIVE)
		for s in [-1,1]:
			box(s*(w-.11)*.5,.397,0,.113,.891,1.327,NATIVE)
			box(0,.826,s*.34,w,.115,.688,WOOD)
			box(0,.892,s*.34,w,.039,.674,EARTH,0.,.83)
		return
	var width=span-.36
	var depth=.76 if low<3 else .56
	box(0,ht*.5-.04,0,width,ht+.08,depth,NATIVE)
	for k in span*4:
		box(((k+.5)/(span*4)-.5)*width,ht+.039,0,width/(span*4)-.005,.096,depth+.03,CUT,0,.94+.04*cos(k))
	for s in [-1,1]:
		for j in ceili(ht/.18):
			box(s*width*.5,j*.18+.042,0,.055,.171,depth-.036,EARTH if j%3 else NATIVE)


# An extension borne by the masonry shared by two adjoining households.
func joint_bay(span,low,kind,high=0):
	if low in [4,5] and high in [4,5]:
		var width=span-.315
		for j in 3: box(0,.934,(j-1)*.074,width,.054,.071,WOOD)
		return
	var y=[0.,.39,.67,.78,1.56,1.84,1.77,1.8][low]+.085
	var w=minf(span-.51,1.62)
	if kind==0:
		for s in [-1,1]: box(s*w*.469,y+.167,0,.067,.344,.427,BRICK)
		box(0,y+.163,-.181,w,.336,.066,EARTH)
		box(0,y+.348,0,w+.074,.069,.47,ROOF)
		for j in 4: storage((j-1.5)*.222,y,.031,.618)
	else:
		for s in [-1,1]:
			for z in [-.176,.176]: post(s*w*.452,z,y,y+.374,WOOD,.024)
			box(s*w*.451,y+.368,0,.061,.059,.527,WOOD)
		for j in 7: box(0,y+.406,(j-3)*.078,w,.038,.078,REED if kind==1 else FLAX)
		wrapped_mat(0,y,.016,w*.54)

func vine_bridge():
	for s in [-1,1]:
		for z in [-.273,.273]: post(s*.404,z,.024,1.072,WOOD,.034)
		box(s*.404,1.065,0,.066,.075,.734,WOOD)
		rod(Vector3(.397*s,.02,.26),Vector3(.425*s,1.11,.19),.046,WOOD)
	for j in 7:
		var z=(j-3)*.101
		box(0,1.115,z,1.118,.045,.042,WOOD)
		for i in 6:
			var p=Vector3((i-2.5)*.17,1.152,z)
			for k in 3: leaf(p,i+j+k*2.09,.128+.044*sin(i+k),.051+.053*cos(j+k))
			if (i+j*3)%11==0:
				for k in 3: pole(p.x,1.08-.038*k,z,.054-.011*k,.057,WOOL)
func local_trade(zone):
	match zone:
		1:
			# Coastal drying rack, floats and coiled mooring line.
			for s in [-1,1]: post(s*.232,0,0,.39,WOOD,.026)
			box(0,.368,0,.559,.042,.043,WOOD)
			for i in 9: box((i-4)*.05,.241,0,.009,.252,.014,FLAX)
			for j in 5: box(0,.147+j*.042,0,.43,.011,.013,REED)
			for j in 3: pole(-.156+j*.156,.382,.025,.043,.052,REED)
		2:
			for i in 3:
				for j in 2: box((j-.5)*.22,.052+i*.097,0,.214,.103,.237,NATIVE,0.,.91+.04*i)
			basket(.0,.009,.291,.635)
		0:
			table(0,0,.512,.27,.197)
			for i in 4: box(0,.226+.039*i,0,.386-i*.022,.044,.214,RED if i==2 else FLAX)
func carrier61(kind):
	visitor([REED,WOOL,FLAX][kind],false)
	if kind==1:
		pole(0,.484,0,.122,.1,REED,125)
		for i in 5: pole(.076*cos(i*1.257),.542,.076*sin(i*1.257),.047,.055,POT)
	elif kind==2:
		storage(.139,.152,.074,.681)
	else:
		for i in 3: box(0,.19+i*.039,.139,.221,.041,.106,FLAX if i!=1 else RED)
func well_square(kind=0):
	rng.seed=1581+kind*17
	for j in 12:
		for i in 10:
			var x=(i-4.5)*.286+.05*(j%2)
			var z=(j-5.5)*.233
			if absf(x)+absf(z)>2.38: continue
			var radial=Vector2(x,z).length()
			var trim=(radial>.62 and radial<.85) if kind==0 else (absf(x)<.18 or absf(z)<.18 if kind==1 else absf(x)+absf(z)>1.65)
			box(x,-.01,z,.278,.072+rng.randf_range(-.007,.007),.223,CUT if trim else NATIVE,0,rng.randf_range(.83,1.09))
	for j in 2:
		for i in 16:
			var a=TAU*(i+.5*j)/16.
			shape(Vector3(.342*sin(a),.108+.158*j,.342*cos(a)),Vector3(.135,.156,.135),CUT,Vector3(0,a,0),0,rng.randf_range(.92,1.05))
	for i in 16:
		var a=TAU*i/16.
		shape(Vector3(.346*sin(a),.394,.346*cos(a)),Vector3(.139,.101,.168),EARTH,Vector3(0,a,0))
	pole(0,.16,0,.309,.04,SHADE)
	for s in [-1,1]:
		post(.46*s,0,.03,1.198,WOOD,.052)
		rod(Vector3(s*.46,.859,0),Vector3(s*.254,1.14,0),.052,WOOD)
	rod(Vector3(-.593,1.183,0),Vector3(.593,1.183,0),.113,WOOD)
	for i in 6:
		rod(Vector3(-.056+.019*i,1.183,0),Vector3(-.038+.019*i,1.183,0),.144,REED)
	rod(Vector3(.013,1.18,.059),Vector3(.013,.542,.059),.016,WOOD)
	pole(.013,.526,.059,.103,.16,POT,116)
	pole(.013,.605,.059,.098,.013,SHADE)
	for x in [-1.167,-.075]:
		for z in [-1.26,-.684]: post(x,z,.02,.85,WOOD,.031)
		box(x,.86,-.965,.049,.047,.735,WOOD)
	for j in 13:
		box(-1.23+j*.102,.907-.061*sin(j*PI/12.),-.983,.105,.038,.814,FLAX if j in [1,2,6,10,11] else [RED,REED,WOOL][kind])
		box(-1.23+j*.102,.843-.061*sin(j*PI/12.),-.576,.101,.125,.03,FLAX if j in [1,2,6,10,11] else [RED,REED,WOOL][kind])
	bench(-.626,-1.147,.878,.21,.203)
	bench(1.167,-.214,.22,1.165,.217)
	plant(1.148,.574)
	plant(-1.2,.51)
	plant(.989,-1.111)
	vessel(-1.03,.847,1)
	vessel(-.8,.875,0)
	basket(.624,-.966,.03,.95)
	basket(.851,-.849,.03,.815)
