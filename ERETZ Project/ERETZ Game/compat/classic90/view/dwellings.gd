extends "res://view/residence.gd"
# Plans are in grid coordinates. Wall bands, openings, beam spacing and equipment
# share a scale. Split structural and removable meshes at the last ceiling.
static var surface47
func ground(x,z):
	return super.ground(-x if style==2 and rank in [2,3,4,5,6] else x,z)

func early_dress(): return true
func middle_dress(): return true
func extra_dress(): return true

func build(l,n,land=null,variant=0):
	env=land
	rank=l
	side=n
	style=variant
	origin2=Vector2(position.x,position.z)
	rng.seed=l*2953+937*style
	stone=CUT if rank==7 else NATIVE
	for i in PARTS.size():
		bins.append([PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedInt32Array(),PackedVector2Array()])
	if not surface47 and land:
		surface47=ShaderMaterial.new()
		surface47.shader=load("res://view/dwellings.gdshader")
		surface47.set_shader_parameter("grain",land._noise_tex)
	match rank:
		1: camp()
		2: cottage()
		3: weaving_yard()
		4: stair_house()
		5: pillared_house()
		6: compound()
		7: audience_hall()
	if style==1 and ((rank<4 and early_dress()) or (rank>=4 and rank<6 and middle_dress()) or (rank>=6 and extra_dress())):
		match rank:
			1: basket(.748,.736,ground(.748,.736),.82)
			2: basket(-.764,.65,ground(-.764,.65),.78)
			3: banner(-.791,.408,1.333,.374,.282)
			4: banner(-.259,.761,1.248,.214,.319)
			5: banner(.882,.518,1.284,.381,.431)
			6: banner(.946,.536,1.779,.39,.42)
			7:
				part=2
				box(0,.052,1.15,.519,.019,1.008,RED)
		part=0
	if style==2 and rank in [2,3,4,5,6]:
		for b in bins:
			for j in b[0].size():
				b[0][j].x*=-1.
				b[1][j].x*=-1.
			for j in range(0,b[4].size(),3):
				var tmp=b[4][j]
				b[4][j]=b[4][j+1]
				b[4][j+1]=tmp
	flush()
	for child in get_children(): child.material_override=surface47

# Visible openings are recessed, with a pier on either side.
func chamber(x,z,w,d,y,h,skin,door=0.,slots=1,roof=true,entry=.29):
	var front=z+d*.5
	var rear=z-d*.5
	var top=y+h
	var thick=.14 if rank==7 else .099
	var sill=.13 if y<.11 else .045
	if y<.11:
		base(x,z,w+.016,d+.016,y)
	else: box(x,y-.027,z,w+.012,.054,d+.012,ROOF)
	for s in [-1,1]:
		var px=x+s*(w-thick)*.5
		box(px,y+sill*.5,z,thick+.012,sill,d,stone)
		box(px,y+(h+sill)*.5,z,thick,h-sill,d,skin)
		if d>1.08:
			slit(x+s*(w*.5+.003),top-.247,z+.06,s)
	box(x,y+h*.5,rear+thick*.5,w-2*thick,h,thick,skin)
	var door_h=minf(h-.098,.54 if rank<7 else .645)
	for s in [-1,1]:
		var wide=w*.5-thick-entry*.5-door*s
		var px=x+door+s*(entry+wide)*.5
		box(px,y+sill*.5,front-thick*.5,wide,sill,thick+.014,stone)
		box(px,y+(h+sill)*.5,front-thick*.5,wide,h-sill,thick,skin)
		if wide>.39 and (slots==2 or (slots==1 and s==1)):
			slit(px,top-.234,front+.005,0)
	box(x+door,top-(h-door_h)*.5,front-thick*.5,entry,h-door_h,thick,skin)
	box(x+door,y+door_h,front-thick*.43,entry+.145,.058,thick+.072,WOOD)
	box(x+door,y+door_h*.5,front-thick,entry,door_h,.022,SHADE)
	for i in 5:
		var t=entry/5.
		box(x+door+(i-2)*t,y+door_h*.47,front-.074,t*.94,door_h*.94,.025,WOOD,0.,.76+.045*i)
	for dy in [.12,.69]: box(x+door,y+dy*door_h,front-.055,entry*.94,.023,.019,ASH)
	if y<.11: threshold(x+door,front,entry+.085)
	if w>1.08:
		part=4
		box(x-w*.21,y+.155,z,.08,.31,d-.23,EARTH)
		box(x+.23,y+.082,rear+.23,.35,.164,.21,WOOD)
		part=0
	if roof: flat_top(x,z,w,d,top,skin)

func slit(x,y,z,s):
	var w=.112 if rank<6 else .154
	box(x,y,z,.016 if s else w,.154,w if s else .016,SHADE)
	for j in [-1,1]:
		box(x+s*.014,y+.087*j,z+(.0 if s else .014),.048 if s else w+.06,.031,w+.06 if s else .048,WOOD if j>0 else stone)
	if rank>=5: box(x+s*.017,y,z+(.0 if s else .018),.018,.154,.018,WOOD)

func flat_top(x,z,w,d,top,skin):
	var edge=.082 if rank<=4 else .115
	part=1
	box(x,top+.016,z,w+.046,.077,d+.046,ROOF,0.,.94+(.03*style))
	for s in [-1,1]:
		box(x,top+.052+edge*.5,z+s*(d-.063)*.5,w,edge,.073,skin)
		box(x+s*(w-.059)*.5,top+.051+edge*.5,z,.068,edge,d-.139,skin)
	var count=maxi(2,roundi(w/.24))
	for j in count:
		box(x-w*.5+(j+.5)*w/count,top-.05,z+d*.5+.022,.045,.046,.11,WOOD,0.,.91)
	part=0

func post(x,z,lo,hi,m,r=.054):
	if lo<=.1: base(x,z,r*2.6,r*2.6,lo+.066)
	else: box(x,lo+.033,z,r*2.6,.066,r*2.6,stone)
	box(x,(hi+lo)*.5,z,r*1.7,hi-lo-.085,r*1.7,m)
	box(x,hi-.033,z,r*2.5,.066,r*2.25,WOOD if m==WOOD else CUT)

func stair(x,front,length,width,high,count):
	for j in count:
		var d=length/count
		base(x,front-(j+.5)*d,width,absf(d)+.002,high*(j+1)/count)

func screen_wall(x,z,w,d,h):
	base(x,z,w,d,h)
	box(x,h+.023,z,w+.016,.052,d+.016,EARTH if rank<6 else CUT)

var fires=[]
func kiln(x,z):
	fires.append(Vector3(-x if style==2 and rank in [2,3,4,5,6] else x,ground(x,z)+.295,z))
	var y=ground(x,z)
	part=2
	pole(x,y+.032,z,.217,.094,NATIVE,97)
	pole(x,y+.151,z,.18,.188,BRICK,72)
	pole(x,y+.262,z,.135,.053,EARTH,91)
	pole(x,y+.289,z,.101,.006,ASH)
	box(x,y+.108,z+.161,.097,.092,.035,SHADE)
	for i in 4:
		rod(Vector3(x+.197,y+.036+i*.017,z-.08),Vector3(x+.242,y+.029+i*.02,z+.17),.026,WOOD)
	part=0

func basket(x,z,y,scale_b=1.):
	part=2
	var s=.103*scale_b
	pole(x,y+s*.7,z,s*.79,1.46*s,REED,131)
	for j in 3: pole(x,y+(.36+j*.5)*s,z,s*(.89+j*.093),.016,WOOD)
	pole(x,y+1.44*s,z,.936*s,.01,ASH)
	for j in 8:
		var a=TAU*j/8
		pole(x+cos(a)*s*.62,y+s*1.52,z+sin(a)*s*.62,.029,.05,POT if style==1 else REED,74)
	part=0

func loom(x,z,wide):
	part=2
	var y=ground(x,z)
	for s in [-1,1]:
		var p=Vector3(x+s*wide*.5,y-.02,z)
		rod(p,p+Vector3(0,.583,-.053),.032,WOOD)
		rod(p+Vector3(0,0,-.236),p+Vector3(0,.5,-.041),.026,WOOD)
	box(x,y+.542,z-.049,wide+.071,.037,.041,WOOD)
	for j in 13:
		var px=x+wide*(j-6)/14.
		box(px,y+.325,z-.038,.01,.401,.009,FLAX)
		pole(px,y+.113,z-.038,.018,.05,BRICK,51)
	box(x,y+.424,z-.022,wide*.89,.196,.012,RED)
	for j in 3: box(x,y+.355+j*.052,z-.012,wide*.89,.014,.01,FLAX)
	part=0

# Double-sided woven cloth. Coordinates are sampled from a sagged surface.
func panel(a,b,c,d,mat,tone=1.):
	var bucket=bins[part]
	var norm=(c-a).cross(b-a).normalized()
	if norm.y<-.01:
		var swap=b
		b=d
		d=swap
		norm=-norm
	for sign_ in [1,-1]:
		var first=bucket[0].size()
		var tint=Color(PALETTE[mat])*tone
		tint.a=1.
		for p in [a,b,c,d]:
			bucket[0].append(p)
			bucket[1].append(norm*sign_)
			bucket[2].append(tint)
			bucket[3].append(Vector2(mat,.33))
			bucket[5].append(Vector2(p.x,p.z+p.y))
		for k in ([0,1,2,0,2,3] if sign_==1 else [2,1,0,3,2,0]): bucket[4].append(first+k)

func cloth(x,z,w,d,y,fall,mat):
	part=1
	for i in 12:
		for j in 6:
			var v=[]
			for uv in [Vector2(0,0),Vector2(1,0),Vector2.ONE,Vector2(0,1)]:
				var u=(i+uv.x)/12.
				var t=(j+uv.y)/6.
				var sag=.081*sin(u*PI)*t+.031*sin(t*PI)+.008*sin(u*TAU*4)*t
				v.append(Vector3(x+(u-.5)*w,y-t*fall-sag,z+t*d))
			panel(v[0],v[1],v[2],v[3],FLAX if i in [1,10] else mat,.95+.025*(i%3))
	for s in [-1,1]:
		var px=x+s*w*.5
		var g=ground(px,z+d)
		rod(Vector3(px,g-.025,z+d),Vector3(px,y-fall+.045,z+d),.029,WOOD)
	part=0

func camp_point(i,j):
	var u=i/20.
	var t=j/10.
	var ridge=1.-absf(t-.48)*1.75
	var curve=.174*absf(sin(u*TAU))+.113*pow(absf(u-.5)*2,6)
	return Vector3((u-.5)*1.69,.36+.435*ridge-curve+.012*sin(10*PI*u),-.75+t*1.105+.045*sin(2*PI*u))
func camp():
	part=1
	for i in 20:
		for j in 10:
			var m=WOOL
			if j in [1,8]: m=ASH
			if i in [3,16]: m=REED if style!=1 else RED
			if style==2 and i in [5,14]: m=FLAX
			panel(camp_point(i,j),camp_point(i+1,j),camp_point(i+1,j+1),camp_point(i,j+1),m,.92+.045*(j%3))
	for i in 20:
		var a=camp_point(i,0)
		var b=camp_point(i+1,0)
		panel(a,b,Vector3(b.x,-.045,b.z),Vector3(a.x,-.045,a.z),WOOL)
	for s in [0,20]:
		for j in 10:
			var a=camp_point(s,j)
			var b=camp_point(s,j+1)
			panel(a,b,Vector3(b.x,-.05,b.z),Vector3(a.x,-.05,a.z),WOOL)
	part=0
	for i in [0,10,20]:
		for j in [0,5,10]:
			if j==0 and i==10: continue
			var a=camp_point(i,j)
			rod(Vector3(a.x,ground(a.x,a.z)-.03,a.z),a+Vector3.UP*.026,.036,WOOD)
			if i!=10:
				var peg=Vector3(signf(a.x)*.958,0,a.z+(.32 if j==10 else -.14))
				peg.y=ground(peg.x,peg.z)
				rod(peg,a,.012,REED)
				rod(peg,peg+Vector3.UP*.081,.026,WOOD)
	carpet(-.26,.361,.414,.83)
	jars(-.576,.624)
	basket(.658,.472,ground(.658,.472))
	part=2
	for i in 10:
		var x=.336+.143*cos(TAU*i/10)
		var z=.688+.138*sin(TAU*i/10)
		pole(x,ground(x,z)+.018,z,.051,.073,NATIVE,68)
	pole(.336,ground(.336,.688)+.012,.688,.109,.021,ASH)
	for s in [-1,1]: rod(Vector3(.22,.044,.688+.07*s),Vector3(.446,.053,.688-.07*s),.035,WOOD)
	part=0

func cottage():
	chamber(-.13,-.352,1.321,.974,.068,.658,BRICK,.106,0)
	arbor(-.433,.146,.685,.399,.543)
	kiln(.55,.565)
	basket(-.52,.733,ground(-.52,.733))
	jars(.693,-.38)
	ladder(.58,-.078,.724,true)
	part=3
	for i in 5:
		rod(Vector3(-.568,.818,-.6+i*.063),Vector3(-.178,.82,-.58+i*.063),.059,REED)
	part=0

func weaving_yard():
	chamber(-.575,-.818,1.466,1.01,.067,.714,NATIVE,-.21,1)
	chamber(-.951,.208,.711,1.029,.064,.58,EARTH,0.,0)
	screen_wall(.705,-1.257,1.11,.12,.46)
	screen_wall(1.248,-.035,.129,2.55,.421)
	screen_wall(-1.249,1.,.121,.564,.35)
	for s in [-1,1]: screen_wall(.78*s,1.246,.998,.13,.347)
	for x in [.143,1.114]: post(x,-1.13,.074,.774,WOOD,.036)
	cloth(.6285,-1.13,.971,1.416,.778,.163,RED if style!=2 else REED)
	loom(.69,.098,.65)
	jars(-.645,.929)
	mill(.799,.813)
	basket(.52,.786,ground(.52,.786))
	ladder(-.325,-.261,.737)

func stair_house():
	chamber(-.178,-.545,1.951,1.476,.07,.736,NATIVE,-.32,1,false)
	chamber(-.178,-.545,1.951,1.476,.819,.699,EARTH,.563,1)
	# Upper door opens onto a landing continuous with the stair.
	base(.386,.328,.501,.27,.815)
	stair(.386,1.384,.921,.462,.811,10)
	screen_wall(1.093,-.817,.12,.911,.309)
	jars(1.031,-.189)
	kiln(.986,.689)
	for s in [-1,1]: post(-.636+s*.408,1.14,.07,.749,WOOD)
	box(-.636,.75,1.14,.951,.08,.081,WOOD)
	part=1
	for i in 8: box(-1.064+i*.122,.806,.701,.1,.061,1.036,WOOD)
	box(-.636,.863,.701,1.008,.071,1.034,ROOF)
	part=0
	jars(-.953,.822)
	basket(-.82,1.319,ground(-.82,1.319),.85)
	ladder(-.91,.252,.69,false,.899)
	part=3
	box(-.229,1.608,-.157,.616,.02,.69,REED)
	for j in range(3): pole(-.424+j*.182,1.64,-.271,.069,.055,POT,121)
	part=0

func pillared_house():
	chamber(0,-.928,2.617,.751,.07,.692,NATIVE,0.,2)
	for s in [-1,1]:
		var x=s*.899
		var high=s==-1
		base(x,.364,.818,1.835,.065)
		box(1.259*s,.411,.36,.119,.701,1.82,NATIVE)
		box(x,.412,1.21,.821,.699,.124,EARTH)
		for j in 3:
			post(s*.52,-.396+j*.707,.065,.738,NATIVE,.075)
		box(s*.52,.739,.329,.118,.079,1.785,WOOD)
		if high:
			chamber(x,.122,.824,1.334,.785,.64,EARTH,0.,0)
			box(x,.761,1.037,.829,.062,.505,ROOF)
			box(x,.853,1.25,.816,.134,.059,EARTH)
			for k in [-1,1]: post(x+.341*k,1.182,.79,1.29,WOOD,.036)
			box(x,1.287,1.18,.824,.045,.054,WOOD)
			part=1
			box(x,1.317,1.015,.867,.036,.504,REED)
			part=0
			banner(x,.747,1.298,.384,.523)
		else: flat_top(x,.363,.837,1.81,.747,EARTH)
		for j in 4:
			part=2
			jar(x,-.303+.324*j,1.12)
			part=0
	for s in [-1,1]: screen_wall(.386*s,1.214,.239,.116,.57)
	box(0,.638,1.213,1.06,.08,.131,WOOD)
	ladder(-.481,.866,.706,true)
	loom(.302,.409,.281)
	# Half-covered central bay, rear beams sit on both lines of posts.
	part=1
	for i in 5: box(0,.756,-.46+.17*i,1.034,.059,.069,WOOD)
	box(0,.812,-.15,1.064,.067,.75,ROOF)
	box(0,.862,.192,1.066,.06,.064,EARTH)
	part=0
	part=3
	for k in 4: box(.926,.844,.09+.117*k,.424,.066,.104,REED)
	part=0

func compound():
	chamber(-1.177,-.46,1.204,2.61,.068,.763,NATIVE,.111,1,false)
	chamber(-1.177,-.46,1.204,2.61,.85,.715,LIME,-.108,1)
	chamber(.597,-1.312,2.335,.903,.073,.702,EARTH,-.352,2)
	chamber(1.297,-.176,.927,1.363,.071,.651,EARTH,0.,0)
	screen_wall(1.688,1.092,.143,1.204,.666)
	screen_wall(-1.685,1.277,.145,.86,.646)
	for s in [-1,1]: screen_wall(1.062*s,1.682,1.374,.129,.581)
	for s in [-1,1]: post(.369*s,1.682,.052,.788,CUT,.077)
	box(0,.802,1.682,.953,.104,.197,WOOD)
	arbor(.151,-.85,1.231,.527,.677,true)
	for i in 10: base(.315-i*.141,1.059,.144,.367,.083*(i+1))
	base(-1.284,1.048,.372,.394,.837)
	for i in 3: post(-1.476+.295*i,1.406,.064,.812,WOOD,.035)
	box(-1.18,.839,1.409,.722,.076,.091,WOOD)
	part=1
	box(-1.176,.882,1.159,.721,.047,.667,REED)
	part=0
	kiln(1.304,1.273)
	carpet(.141,.134,.64,.816)
	jars(.815,.965)
	basket(-.364,.196,ground(-.364,.196))
	ladder(1.527,.544,.686)
	ladder(-.536,-1.244,.75,true,.826)
	part=1
	for x in [-1.548,-.796]:
		for z in [-1.43,-.342]: post(x,z,1.62,2.099,WOOD,.036)
		box(x,2.088,-.886,.056,.058,1.256,WOOD)
	part=1
	for i in 11: box(-1.172,2.127,-1.454+i*.114,.947,.044,.082,REED,0.,.88+.04*(i%3))
	part=0
	banner(-.828,1.161,.87,.255,.536)
	part=3
	for i in 3: box(-1.205,1.66,.22+i*.107,.616,.078,.101,REED)
	part=0

func audience_hall():
	# Broad raised hall behind a deep portico. The forecourt remains open.
	base(0,-1.014,4.442,2.312,.218)
	chamber(0,-1.529,4.316,1.31,.242,1.557,CUT,0.,2,true,.552)
	for s in [-1,1]:
		chamber(s*1.738,.869,.91,1.413,.074,.742,EARTH,0.,0)
		screen_wall(s*2.11,1.88,.17,.643,.542)
		screen_wall(s*1.301,2.117,1.712,.176,.558)
		post(s*.473,2.119,.062,.871,CUT,.098)
		for i in 2:
			var x=s*(.603+i*1.154)
			post(x,-.069,.219,1.142,CUT,.114)
			box(x,1.129,-.069,.369,.085,.255,CUT)
			box(x,1.188,-.069,.434,.053,.279,EARTH)
		banner(s*1.181,.839,.062,.367,.758)
		box(s*1.181,1.225,.055,.459,.044,.051,WOOD)
		for k in 3:
			var x=s*(.358+.616*k)
			box(x,1.593,-.864,.32,.155,.027,SHADE)
			for j in 3: box(x+(j-1)*.075,1.594,-.841,.024,.165,.037,WOOD)
			box(x,1.489,-.849,.377,.052,.072,EARTH)
		box(s*.659,.407,2.114,.25,.826,.256,CUT)
		box(s*.659,.876,2.114,.311,.109,.326,EARTH)
	box(0,.959,2.12,1.649,.094,.342,WOOD)
	box(0,1.058,2.12,1.707,.116,.391,CUT)
	box(0,1.039,2.321,1.639,.042,.012,RED)
	box(0,1.74,-.851,4.326,.055,.056,RED)
	box(0,1.222,.03,4.318,.043,.027,RED)
	box(0,1.234,-.069,4.306,.105,.169,WOOD)
	part=1
	for i in 19: box(-2.042+i*.227,1.283,-.417,.092,.075,1.082,WOOD)
	box(0,1.339,-.413,4.37,.067,1.057,ROOF)
	box(0,1.414,.078,4.366,.108,.087,CUT)
	part=0
	stair(0,.573,.433,1.814,.219,4)
	for i in 4:
		for s in [-1,1]:
			base(.252*s,.756+i*.338,.486,.321,.029+rng.randf()*.007)
	for s in [-1,1]:
		for i in 3:
			var z=.356+i*.517
			post(1.052*s,z,.056,.761,CUT,.061)
		box(1.05*s,.785,.842,.101,.079,1.566,WOOD)
		part=1
		box(1.183*s,.848,.846,.411,.071,1.552,REED)
		part=0
	jars(-.786,1.746)
	jars(.978,1.736)








