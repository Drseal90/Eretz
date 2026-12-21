extends "res://view/two_storeys.gd"
# Three domestic settings in cell units. South (+Z) is the street.
func early_dress(): return false

func tether(at,foot):
	var peg=Vector3(foot.x,ground(foot.x,foot.y)+.057,foot.y)
	rod(at,peg,.011,REED)
	rod(peg-Vector3.UP*.096,peg+Vector3(signf(peg.x)*.018,.042,.011),.027,WOOD)

func woodpile(x,z):
	part=2
	var h=ground(x,z)
	for j in 3:
		for i in 4-j:
			var p=Vector3(x+(i-(3-j)*.5)*.048,h+.025+.039*j,z)
			rod(p+Vector3(.007,0,-.181),p+Vector3(rng.randf_range(-.014,.014),.002,.147+rng.randf_range(-.031,.031)),rng.randf_range(.032,.049),WOOD)
	part=0

func pot(x,y,z,s):
	part=2
	pole(x,y+.047*s,z,.062*s,.094*s,POT,176)
	pole(x,y+.117*s,z,.109*s,.055*s,BRICK,76)
	pole(x,y+.155*s,z,.089*s,.025*s,POT,108)
	pole(x,y+.169*s,z,.079*s,.005*s,SHADE)
	for k in [-1,1]:
		rod(Vector3(x+.083*s*k,y+.14*s,z),Vector3(x+.13*s*k,y+.108*s,z),.018*s,POT)
	part=0

func hearth(x,z):
	fires.append(Vector3(x,ground(x,z)+.262,z))
	var h=ground(x,z)
	part=2
	pole(x,h+.009,z,.179,.016,ASH)
	for j in 11:
		var a=TAU*j/11.
		var px=x+cos(a)*.165
		var pz=z+sin(a)*.165
		shape(Vector3(px,ground(px,pz)+.023,pz),Vector3(.101,.079,.092),NATIVE,Vector3(.13,a,.12),74,.76+rng.randf()*.21)
	for s in [-1,1]:
		rod(Vector3(x-.119,h+.042,z+s*.09),Vector3(x+.116,h+.039,z-s*.082),.04,ASH)
	for j in 3:
		pole(x+.092*cos(j*TAU/3),h+.056,z+.092*sin(j*TAU/3),.042,.116,NATIVE,89)
	pot(x,h+.106,z,.99)

func roof_point(i,j):
	# Two high poles, a low seam between them, and a lifted entrance.
	var u=i/32.
	var v=j/16.
	var ridge=1.-absf(v-.5)*2.
	var distance=minf(absf(u-.25),absf(u-.75))*4.
	var height=.746-.206*sqrt(distance)+.055*(.5-u)
	var rim=lerpf(.225,.505,v)-.164*pow(absf(u*2.-1.),2.)
	var h=lerpf(rim,height,pow(maxf(0.,ridge),1.34))-.049*absf(sin(v*TAU))
	h+=.008*sin(PI*12*u)+.008*cos(PI*9*v)
	return Vector3((u-.5)*(1.606-.084*ridge),h,-.786+v*1.172+.054*cos(4*PI*u)*v)

func camp():
	part=1
	for i in 32:
		for j in 16:
			var m=WOOL
			var value=.865+.031*(i%4)
			if i in [4,27]: m=REED
			if i in [6,25]: m=RED if style==1 else FLAX
			if i in [0,31] or j in [0,15]: m=ASH
			panel(roof_point(i,j),roof_point(i+1,j),roof_point(i+1,j+1),roof_point(i,j+1),m,value)
	for i in 32:
		var a=roof_point(i,0)
		var b=roof_point(i+1,0)
		panel(a,b,Vector3(b.x,-.064,b.z),Vector3(a.x,-.064,a.z),WOOL,.79)
		# Narrow hem sewn along the front. Leave a wide, usable opening.
		a=roof_point(i,16)
		b=roof_point(i+1,16)
		panel(a,b,b-Vector3.UP*.034,a-Vector3.UP*.034,REED if i%6==0 else ASH)
		if i<5 or i>=27:
			var c=Vector3(b.x,-.038,b.z-.06)
			var d=Vector3(a.x,-.038,a.z-.06)
			panel(a,b,c,d,WOOL if i%3 else ASH,.83)
	for s in [0,32]:
		for j in 16:
			var a=roof_point(s,j)
			var b=roof_point(s,j+1)
			panel(a,b,Vector3(b.x,-.059,b.z),Vector3(a.x,-.059,a.z),WOOL,.84)
	for j in [1,2,14,15]:
		for i in range(0,32,2):
			rod(roof_point(i,j)+Vector3.UP*.009,roof_point(i+2,j)+Vector3.UP*.009,.009,WOOD)
	part=0
	for i in [8,24]:
		for j in [8,16]:
			var p=roof_point(i,j)
			rod(Vector3(p.x,ground(p.x,p.z)-.026,p.z),p+Vector3.UP*.041,.034,WOOD)
			pole(p.x,p.y+.012,p.z,.026,.023,REED)
		tether(roof_point(i,16),Vector2(-.921 if i==8 else .922,.786))
	for i in [0,32]:
		for j in [0,8,16]:
			var p=roof_point(i,j)
			var x=signf(p.x)*.96
			tether(p,Vector2(x,p.z+(.168 if j==16 else -.124)))
			rod(Vector3(p.x,ground(p.x,p.z)-.02,p.z),p,.024,WOOD)
	carpet(-.198,.302,.389,.982)
	part=2
	box(.311,.021,-.195,.417,.023,.692,REED)
	for i in 2:
		rod(Vector3(-.607,.061,-.631+i*.131),Vector3(-.123,.061,-.631+i*.131),.113,REED)
	storage(-.567,.0,-.216,.83)
	storage(.608,ground(.608,.494),.494,.92)
	part=0
	basket(-.574,.594,ground(-.574,.594),.908)
	woodpile(-.746,.772)
	hearth(.301,.705)
	dish(-.052,ground(-.052,.806)+.013,.806,.081)
	if style==2: basket(.726,.251,ground(.726,.251),.79)

func clay_edge(x,z,w,d,y):
	# Short runs of fresh earth on the lip of the roof.
	for s in [-1,1]:
		for j in 9:
			box(x-w*.5+(j+.5)*w/9.,y+rng.randf_range(-.007,.007),z+s*d*.5,w/9.+.002,.073,.085,EARTH,rng.randf_range(-.016,.016),.92+rng.randf_range(0,.068))
		for j in 6:
			box(x+s*(w-.075)*.5,y+rng.randf_range(-.006,.006),z-d*.5+(j+.5)*d/6.,.082,.074,d/6.+.002,EARTH,0.,rng.randf_range(.91,.976))

func reed_fence(x,z,length,h):
	for s in [-1,1]:
		post(x,z+s*length*.5,0,h,WOOD,.022)
	for i in 18:
		var p=z+length*((i+.5)/18.-.5)
		box(x,h*.47,p,.024,h*.96+rng.randf_range(-.032,.027),length/18.*.94,REED,0.,rng.randf_range(.77,1.))
	for a in [.29,.74]: box(x+.012,h*a,z,.023,.021,length+.055,WOOD)

func cottage():
	# Compact mudbrick cell over a fieldstone socle. No enclosed stone court.
	chamber(-.069,-.347,1.391,1.016,.068,.617,BRICK,.105,0,false,.268)
	var top=.685
	for s in [-1,1]:
		var x=-.069+s*.667
		box(x,.452,.133,.089,.479,.102,EARTH,0.,.92)
		box(-.069+s*.699,.604,-.35,.017,.082,1.016,EARTH,0.,.973)
		box(-.069+s*.699,.265,-.35,.022,.115,1.016,EARTH,0.,.888)
	for i in 4:
		box(.362+.058*i,.485,.172,.033,.131,.028,SHADE)
	box(.451,.561,.194,.292,.043,.071,WOOD)
	box(.45,.408,.194,.284,.031,.076,EARTH)
	for j in 8:
		var x=-.697+j*.18
		box(x,.651,.182,.052,.052,.123,WOOD)
	part=1
	box(-.069,top+.014,-.347,1.444,.079,1.063,ROOF,0.,.93)
	clay_edge(-.069,-.349,1.405,.97,.769)
	part=3
	# Small batches of earth bricks and a tamping roller.
	for i in 3:
		for j in 3:
			box(-.557+i*.196,.778,-.69+j*.127,.176,.071,.108,BRICK,0.,rng.randf_range(.92,1.1))
	rod(Vector3(-.62,.798,-.021),Vector3(-.186,.798,-.021),.119,NATIVE)
	rod(Vector3(-.686,.798,-.021),Vector3(-.111,.798,-.021),.029,WOOD)
	part=0
	wrapped_mat(.29,.74,-.635,.378)
	ladder(.652,-.182,.641,true)
	# A light work shelter, cooking corner and stacked wood.
	for x in [-.787,-.212]:
		base(x,.692,.096,.097,.053)
		pole(x,.319,.692,.022,.579,WOOD)
	box(-.501,.572,.689,.713,.046,.046,WOOD)
	part=1
	for j in 6: box(-.799+.119*j,.611,.419,.036,.035,.672,WOOD)
	for j in 15:
		var z=.153+j*.041
		box(-.501,.642+rng.randf_range(-.004,.004),z,.73,.026,.039,REED,0.,rng.randf_range(.802,1.012))
	part=0
	reed_fence(-.842,.445,.547,.367)
	bench(-.537,.318,.457,.163,.123)
	dish(-.627,.126,.317,.079)
	pot(-.425,.126,.324,.657)
	basket(-.396,.709,ground(-.396,.709),.999)
	mill(-.636,.565)
	kiln(.54,.538)
	woodpile(.858,.568)
	pot(.29,ground(.29,.759),.759,.71)
	for j in 3: base(.038+.014*cos(j),.476+j*.158,.248+rng.randf_range(-.021,.023),.137,.02)
	part=4
	storage(-.521,.071,-.411,.878)
	storage(-.528,.071,-.631,.89)
	box(.247,.081,-.187,.31,.024,.434,REED)
	part=0
	if style==1: basket(-.676,.848,ground(-.676,.848),.736)

func rough_wall(x,z,len,h,along=false):
	var old=part
	part=0
	base(x,z,.125 if along else len,len if along else .125,h-.067)
	for i in roundi(len/.187):
		var step=len/roundi(len/.187)
		var off=-len*.5+(i+.5)*step
		shape(Vector3(x if along else x+off,h-.035+rng.randf_range(-.009,.009),z+off if along else z),Vector3(.161 if along else step*.965,.096,step*.965 if along else .161),NATIVE,Vector3(.037,rng.randf_range(-.068,.068),.035),0,rng.randf_range(.827,.989))
	part=old

func canopy_point(i,j):
	var u=i/18.
	var t=j/10.
	return Vector3(.394+u*.934,.985-.176*t-.103*sin(u*PI)-.04*sin(t*PI)+.009*sin(10.*u*PI),-1.173+1.841*t)
func weaver_shade():
	for i in [0,18]:
		for j in [0,10]:
			var p=canopy_point(i,j)
			post(p.x,p.z,.047,p.y+.036,WOOD,.034)
		var a=canopy_point(i,0)
		var b=canopy_point(i,10)
		rod(a-Vector3.UP*.058,b-Vector3.UP*.058,.039,WOOD)
	part=1
	for i in 18:
		for j in 10:
			var m=RED if rank==3 or style!=2 else REED
			if i in [1,3,14,16]: m=FLAX
			if i in [0,17]: m=WOOL
			var a=canopy_point(i,j)
			var b=canopy_point(i+1,j)
			var c=canopy_point(i+1,j+1)
			var d=canopy_point(i,j+1)
			panel(a,b,c,d,m,.874+.051*(i%3))
			if j==9:
				panel(d,c,c-Vector3.UP*.054,d-Vector3.UP*.054,m)
				rod((c+d)*.5-Vector3.UP*.04,(c+d)*.5-Vector3.UP*.091,.011,FLAX)
	part=0

func weaving_yard():
	# One stone dwelling, a lower storage bay and a shaded weaving station.
	chamber(-.472,-.852,1.71,.922,.069,.778,NATIVE,.351,1,false)
	flat_top(-.472,-.852,1.711,.932,.853,EARTH)
	framed_opening(-.852,.529,-.384,.241,.172)
	for s in [-1,1]:
		for j in 6:
			box(-.472+s*.798,.139+j*.123,-.416,.15 if j%2 else .117,.118,.109,NATIVE,0.,rng.randf_range(.891,1.033))
	box(-.47,.755,-.374,1.703,.042,.077,WOOD)
	# Beams carry the lower stone-and-earth store roof.
	rough_wall(-1.255,.265,1.302,.575,true)
	rough_wall(-.985,.897,.651,.545)
	for z in [-.316,.224,.778]: post(-.672,z,.042,.598,NATIVE,.062)
	box(-.672,.607,.24,.095,.075,1.244,WOOD)
	part=1
	for j in 7: box(-.947,.642,-.299+j*.179,.764,.053,.057,WOOD)
	box(-.967,.69,.251,.728,.071,1.324,ROOF)
	box(-1.277,.771,.251,.084,.104,1.306,EARTH)
	box(-.964,.772,.861,.686,.095,.091,EARTH)
	part=0
	# Pottery and supplies are under cover along the side wall.
	for i in 4:
		part=2
		storage(-.967,ground(-.967,-.172+.247*i),-.172+.247*i,.866+.09*i)
		part=0
	rough_wall(.826,-1.255,.945,.43)
	rough_wall(1.302,.015,2.511,.325,true)
	rough_wall(-1.249,1.063,.337,.27,true)
	for s in [-1,1]:
		rough_wall(.788*s,1.233,1.037,.254)
		base(.305*s,1.233,.14,.166,.417)
		box(.305*s,.439,1.233,.179,.211*.23,.203,NATIVE)
	# Low timber gate folded into the yard.
	for j in 5: box(-.267,.189,1.112-j*.078,.037,.374,.07,WOOD)
	for y in [.076,.297]: box(-.247,y,.952,.031,.041,.427,WOOD)
	weaver_shade()
	loom(.843,.363,.559)
	bench(.877,-.773,.568,.238,.157)
	dish(.733,.159,-.774,.103)
	dish(1.012,.159,-.782,.089,EARTH)
	basket(.554,.869,ground(.554,.869),1.01)
	basket(.82,.932,ground(.82,.932),.824)
	pot(1.084,ground(1.084,.835),.835,.849)
	mill(-.495,.608)
	jar(-.819,1.061,.93)
	jar(-1.032,1.063,.77)
	ladder(.256,-.298,.846)
	for i in 7:
		base(-.026+.021*sin(i*1.91),-.062+i*.195,.245+.03*cos(i),.181,.025+.005*sin(i))
	# On the roof: woven mats, wool drying on a frame and a covered water jar.
	part=3
	box(-.702,.919,-.859,.763,.024,.556,REED)
	for j in 4: box(-.968+.166*j,.938,-.864,.128,.02,.476,FLAX if j%2 else WOOL)
	storage(-.021,.91,-.958,.813)
	pole(-.021,1.201,-.958,.055,.019,EARTH)
	part=0
	wrapped_mat(-.991,.729,.061,.451)
	wrapped_mat(-.991,.729,.219,.431)
	drape(-.938,.532,.987,.328,.387,RED if style==1 else REED)
	part=4
	box(-1.034,.084,-.833,.266,.029,.561,REED)
	storage(-.644,.07,-.974,.819)
	part=0
