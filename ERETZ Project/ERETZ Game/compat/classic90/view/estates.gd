extends "res://view/dwellings.gd"
# Two independent plans. Shared scale, materials and south-facing street approach.
func extra_dress(): return false

func dish(x,y,z,r,clay=POT):
	pole(x,y+r*.255,z,r*.53,r*.51,clay,187)
	pole(x,y+r*.534,z,r*.85,.006,ASH)
	pole(x,y+r*.572,z,r*.66,.012,REED)

func storage(x,y,z,s):
	for a in [[.046,.048,.092,182],[.161,.088,.146,113],[.258,.101,.052,51],[.307,.044,.047,100],[.338,.055,.017,100]]:
		pole(x,y+a[0]*s,z,a[1]*s,a[2]*s,POT,a[3])
	pole(x,y+.349*s,z,.042*s,.006,ASH)
	for j in [-1,1]:
		rod(Vector3(x+j*.049*s,y+.289*s,z),Vector3(x+j*.105*s,y+.238*s,z),.018*s,WOOD)
		rod(Vector3(x+j*.105*s,y+.238*s,z),Vector3(x+j*.096*s,y+.177*s,z),.017*s,POT)

func table(x,z,w,d,h):
	for sx in [-1,1]:
		for sz in [-1,1]:
			var px=x+sx*(w*.5-.043)
			var pz=z+sz*(d*.5-.043)
			var bottom=ground(px,pz)-.016
			box(px,(bottom+h)*.5,pz,.049,h-bottom,.049,WOOD)
	box(x,h,z,w,.049,d,WOOD)
	for i in 3:
		dish(x+w*(i-1)*.307,h+.027,z+.02,.078 if i==1 else .059,EARTH if i==0 else POT)

func bench(x,z,w,d,top):
	base(x,z,w,d,top-.046)
	box(x,top-.023,z,w+.025,.047,d+.021,CUT)

func leaf(pos,angle,length_,drop):
	var axis=Vector3(cos(angle)*length_,drop,sin(angle)*length_)
	var crosswise=Vector3(-sin(angle),.08,cos(angle))*length_*.51
	var tip=pos+axis
	var mid=pos+axis*.41
	var b=bins[part]
	var start=b[2].size()
	var fold=mid+Vector3.UP*.032
	panel(pos,mid+crosswise,tip,fold,REED)
	panel(pos,fold,tip,mid-crosswise,REED)
	var color=Color(["616b36","818547","93924c","656828","75813d"][rng.randi_range(0,4)])
	for i in range(start,b[2].size()): b[2][i]=color

func vine_arbor():
	# Leaf clusters follow the planted stem and cross rails.
	for x in [.633,1.588]:
		for z in [-.711,.463]: post(x,z,.042,.774,WOOD,.038)
		box(x,.779,-.125,.049,.058,1.367,WOOD)
	part=1
	for j in 8:
		var z=-.713+.171*j
		box(1.10,.825,z,1.172,.047,.039,WOOD)
	var foot=Vector3(1.545,ground(1.545,.439),.439)
	var elbow=Vector3(1.46,.431,.51)
	rod(foot,elbow,.064,WOOD)
	rod(elbow,Vector3(1.561,.864,.443),.041,WOOD)
	for j in 6:
		var z=.438-j*.206
		var end=Vector3(.602,.86,z-.141)
		var root_pos=Vector3(1.555,.854,z)
		rod(root_pos,end,.027,WOOD)
		for k in 8:
			var p=root_pos.lerp(end,k/7.)+Vector3(.0,rng.randf_range(.0,.065),.0)
			for a in 3:
				leaf(p,rng.randf_range(-PI,PI),rng.randf_range(.108,.189),rng.randf_range(-.06,.106))
			if k in [0,7] and j%2==0:
				rod(p,p-Vector3.UP*.257,.012,WOOD)
				for a in 5: leaf(p-Vector3.UP*a*.05,a*2.743,.121,-.095)
	part=0

func timber_screen(x,y,z,w,h):
	for j in [-1,1]:
		box(x,y+h*.5*j,z,w+.028,.033,.048,WOOD)
	for i in range(1,ceili(w/.061)):
		var px=x-w*.5+i*w/ceili(w/.061)
		box(px,y,z,.018,h,.025,WOOD,0.,.89+float(i%3)*.057)

func compound():
	# Private L-shaped house. The two-storey arm looks down into a working court.
	chamber(-1.166,-.652,1.206,2.194,.068,.74,NATIVE,.22,0,false)
	chamber(-1.166,-.652,1.206,2.194,.83,.728,EARTH,-.1,1)
	chamber(.606,-1.292,2.323,.902,.069,.697,EARTH,-.396,1)
	# Parapets are lowest by the working yard.
	screen_wall(-1.701,1.081,.139,1.284,.469)
	screen_wall(1.682,.428,.139,2.581,.398)
	for s in [-1,1]:
		var h=.475 if s<0 else .338
		screen_wall(s*1.015,1.687,1.364,.148,h)
		box(s*1.017,h*.68,1.766,1.307,.084,.023,BRICK)
		post(s*.351,1.683,.0,.692,WOOD,.072)
		base(s*.399,1.682,.186,.243,.36)
		box(s*.399,.387,1.682,.216,.063,.273,EARTH)
	box(0,.688,1.685,.929,.092,.175,WOOD)
	part=1
	for j in 8: box(-.423+j*.121,.758,1.683,.056,.043,.411,WOOD)
	box(0,.799,1.687,.997,.053,.357,REED)
	part=0
	# External stair to a timber landing. Passage to the lower door stays open.
	for j in 10: base(-.336-j*.094,1.175,.096,.323,.082*(j+1))
	for x in [-1.532,-.771]: post(x,.949,.035,.793,WOOD,.053)
	box(-1.165,.799,.744,1.154,.065,.633,WOOD)
	box(-1.403,.805,1.177,.289,.054,.336,WOOD)
	timber_screen(-1.32,.96,1.319,.444,.235)
	timber_screen(-.917,.96,1.036,.307,.234)
	for x in [-1.55,-.755]:
		post(x,.926,.831,1.423,WOOD,.04)
	box(-1.146,1.431,.921,.993,.065,.065,WOOD)
	part=1
	for j in 10: box(-1.644+j*.111,1.468,.687,.078,.043,.628,REED)
	part=0
	# Long, woven shade across the upper domestic terrace.
	for x in [-1.633,-.716]:
		for z in [-1.529,-.422]: post(x,z,1.61,2.071,WOOD,.037)
		box(x,2.06,-.973,.045,.047,1.251,WOOD)
	part=1
	for j in [0,8]:
		var z=-1.562+j*.146
		box(-1.174,2.103,z,1.067,.033,.055,WOOD)
	for j in 14:
		var x=-1.702+j*.081
		var y=2.143-.012*sin(j*PI/13.)
		box(x,y,-.968,.086,.025,1.288,FLAX if j not in [1,2,11,12] else WOOL)
	part=3
	box(-1.173,1.621,-.846,.587,.014,.874,RED)
	dish(-1.374,1.635,-.154,.102)
	dish(-1.098,1.635,-.213,.086)
	part=0
	# A plastered horizontal belt and shaded timber grilles, not royal regalia.
	for s in [-1,1]:
		box(-1.166+s*.61,.829,-.652,.03,.061,2.181,WOOD)
		box(-1.166+s*.61,1.452,-.652,.03,.039,2.201,BRICK)
		for j in 3:
			var z=-1.383+j*.675
			box(-1.166+s*.61,1.264,z,.025,.234,.246,SHADE)
			for a in [-1,0,1]: box(-1.166+s*.63,1.265,z+a*.062,.025,.246,.017,WOOD)
			box(-1.166+s*.644,1.412,z,.112,.051,.343,WOOD)
	ladder(-.516,-1.34,.724,true,.806)
	ladder(1.41,-.816,.745)
	vine_arbor()
	part=2
	table(1.092,-.327,.66,.285,.192)
	bench(1.127,.012,.721,.158,.142)
	storage(.853,ground(.853,.346)-.006,.346,1.14)
	storage(1.181,ground(1.181,.337)-.004,.337,.96)
	part=0
	kiln(1.345,1.248)
	mill(.669,1.322)
	basket(.963,1.426,ground(.963,1.426),.89)
	jars(-1.32,1.484)
	loom(-.319,-.389,.335)
	carpet(.061,.242,.53,.688)
	if style==1: basket(1.423,.81,ground(1.423,.81))
	else: jars(.743,.847)

# Relief carved as a pair of outward curls with a central triangular field.
func capital(x,y,z,k):
	box(x,y,z,.427*k,.186*k,.231*k,CUT)
	box(x,y+.108*k,z,.493*k,.044*k,.271*k,NATIVE)
	box(x,y-.111*k,z,.242*k,.043*k,.218*k,NATIVE)
	part=2
	for s in [-1,1]:
		var prev=Vector3(x,y-.074*k,z+.122*k)
		for j in 17:
			var a=2.5-j*.412
			var radius=(.093-.0039*j)*k
			var p=Vector3(x+s*(.115*k+cos(a)*radius),y+sin(a)*radius-.009*k,z+.125*k)
			var axis=p-prev
			shape((p+prev)*.5,Vector3(.021*k,axis.length()+.005*k,.027*k),NATIVE,Basis(Quaternion(Vector3.UP,axis.normalized())).get_euler(),0,.77)
			prev=p
		shape(prev+Vector3(0,0,.006),Vector3(.036*k,.029*k,.036*k),CUT,Vector3(PI/2,0,0),100)
		box(x+.038*s*k,y+.016*k,z+.128*k,.013*k,.119*k,.021*k,NATIVE,-.48*s,.78)
	part=0

func court_vessel(x,z,y,s):
	storage(x,y,z,s)
	pole(x,y+.358*s,z,.062*s,.021*s,EARTH,74)

func audience_hall():
	# A raised transverse hall and advancing portico. The low side galleries
	# expose the forecourt when viewed from the street.
	base(0,-1.229,4.51,2.106,.295)
	chamber(0,-1.569,2.688,1.403,.323,1.609,CUT,0.,0,true,.676)
	for s in [-1,1]:
		chamber(s*1.798,-1.571,.881,1.397,.314,.961,CUT,0.,0)
		# Tall recessed door jambs with a stepped reveal.
		for j in 3:
			box(s*(.39+j*.061),.797,-.842+j*.028,.063,.951-.066*j,.129,CUT)
		box(s*.401,.68,-.749,.05,.716,.058,WOOD)
		for j in 2:
			var x=s*(.565+1.195*j)
			base(x,-.403,.317,.359,.377)
			box(x,.815,-.403,.195,.888,.217,CUT)
			capital(x,1.293,-.403,1.07)
		for j in 2:
			var x=s*(.229+j*.522)
			box(x,1.737,-.857,.294,.191,.043,SHADE)
			timber_screen(x,1.737,-.827,.302,.205)
		box(s*1.198,1.695,-.841,.127,.503,.105,NATIVE)
		# Lateral transition to the court, with broad benches under timber beams.
		screen_wall(s*2.153,.978,.185,2.314,.805)
		for i in 4:
			var z=.035+i*.615
			post(s*1.409,z,.048,.813,CUT,.081)
			box(s*2.044,.494,z,.096,.898,.145,CUT)
		box(s*1.41,.828,.942,.139,.084,2.143,WOOD)
		part=1
		for i in 12: box(s*1.81,.881,-.031+.179*i,.978,.067,.071,WOOD)
		box(s*1.814,.953,.946,.926,.094,2.204,ROOF)
		box(s*2.201,1.049,.946,.121,.125,2.201,CUT)
		part=0
		bench(s*1.881,.677,.279,1.354,.193)
		# Symmetric gateway, with stepped returns and a deep wooden lintel.
		screen_wall(s*1.437,2.063,1.542,.231,.588)
		for j in 3:
			box(s*(.654+.141*j),.483-j*.038,2.165-j*.065,.171,.974-.076*j,.318,CUT)
		capital(s*.705,1.021,2.185,1.079)
		box(s*1.854,.487,2.103,.397,.957,.297,CUT)
		box(s*1.854,.989,2.103,.442,.086,.353,NATIVE)
		box(s*1.39,.664,2.101,.795,.071,.283,EARTH)
		# Two open door leaves, pinned back against the reveals.
		for j in 6: box(s*.536,.467,1.705+j*.081,.044,.851,.078,WOOD,0.,.79+.032*j)
		for y in [.16,.52,.799]: box(s*.51,y,1.911,.031,.046,.477,ASH)
		for x in [1.147,1.531]:
			box(x*s,.38,2.188,.167,.278,.033,EARTH)
			box(x*s,.38,2.205,.125,.226,.029,NATIVE)
		# Receipt and storage at the sides, never on the central stair.
		part=2
		court_vessel(s*1.86,1.652,ground(s*1.86,1.652),1.196)
		court_vessel(s*1.601,1.528,ground(s*1.601,1.528),.927)
		if s<0: table(-.989,1.348,.45,.29,.232)
		else:
			court_vessel(1.106,1.364,.051,1.1)
			court_vessel(.846,1.541,.051,.825)
		part=0
		# Low stone foot with an open bowl at each side of the stair.
		var foot_x=.956*s
		part=2
		box(foot_x,.086,.939,.256,.084,.252,CUT)
		pole(foot_x,.219,.939,.096,.189,NATIVE,75)
		pole(foot_x,.327,.939,.102,.059,CUT,127)
		dish(foot_x,.354,.939,.157,POT)
		for j in 3: court_vessel(s*(1.568+j*.207),-1.991,.314,.854+.06*j)
		part=0
		# Narrow hangings flank the shaded main entrance.
		banner(s*1.135,.943,-.311,.385,.912)
		box(s*1.135,1.421,-.31,.521,.037,.046,WOOD)
		for j in [-1,0,1]:
			box(s*1.135+j*.078,.767,-.294,.047,.047,.015,FLAX,PI/4)
	box(0,1.477,-.403,4.216,.109,.188,WOOD)
	box(0,1.188,2.178,1.986,.1,.298,WOOD)
	box(0,1.279,2.177,2.106,.097,.381,CUT)
	box(0,1.212,2.337,1.972,.032,.021,RED)
	part=1
	for j in 19: box(-2.002+j*.222,1.545,-.629,.083,.061,.807,WOOD)
	box(0,1.607,-.629,4.177,.08,.743,ROOF)
	box(0,1.662,-.292,4.201,.086,.107,CUT)
	box(0,1.604,-.247,4.133,.043,.04,RED)
	part=0
	box(0,1.934,-.846,2.767,.079,.141,CUT)
	box(0,1.865,-.809,2.672,.046,.046,WOOD)
	box(0,1.254,-.791,1.149,.095,.223,CUT)
	# Flagstones and raised stair are separate from the underlying map.
	for i in 8:
		for j in 6:
			var x=(j-2.5)*.438
			var z=-.013+i*.284
			if absf(x)<1.087 and i<3: continue
			base(x,z,.431,.279,.043+rng.randf_range(0,.004))
	stair(0,.714,.896,2.193,.296,5)
	for s in [-1,1]:
		base(s*1.139,.243,.118,.858,.313)
		box(s*1.139,.346,.243,.139,.073,.914,NATIVE)
		part=2
		court_vessel(s*1.238,-.619,.302,.957)
		part=0
	# Raised dais and low seats inside the hall, visible in cutaway.
	part=4
	box(0,.378,-1.976,1.107,.093,.452,CUT)
	box(0,.503,-2.032,.454,.166,.219,WOOD)
	for s in [-1,1]: box(s*.892,.431,-1.58,.218,.214,.753,NATIVE)
	part=0
	part=2
	box(0,.056,1.377,.978,.016,1.179,RED)
	for side in [-1,1]: box(side*.387,.067,1.377,.047,.014,1.18,REED)
	for i in [-1,1]:
		box(0,.068,1.377+.503*i,.978,.01,.048,FLAX)
		for j in 17: box((j-8)*.056,.059,1.377+.613*i,.022,.012,.064,FLAX)
		if style==1: court_vessel(1.602*i,1.795,.0,.882)
	part=0
