extends RefCounted
const GOLD="f8b31c"
const SILVER="bad9f6"
const CHALK="efd39d"
const LAVA="49445a"
const WHITE="fff1de"
const RED="c65322"
const WOOD="824522"
const DARK="39282a"
const ROSE="c1784d"

static func color(k):
	if k=="Песок": return "edbb66"
	if "олот" in k: return GOLD
	if "еребр" in k: return SILVER
	if k in ["Известняк","Тёсаный блок"]: return CHALK
	if k in ["Базальт","Базальтовая плита"]: return LAVA
	if k in ["Охра","Пигмент"]: return RED
	return WHITE

static func facade(y,k):
	var c=y.hue
	if k in ["salt","claybank","sand"]:
		var water="68bfd0" if k=="salt" else "429493"
		for ix in 3:
			var x=-.553+ix*.55
			y.box(x,.108,-.523,.541,.173,.522,WOOD)
			y.box(x,.204,-.522,.484,.033,.471,water if ix==0 else c)
			for j in 4:
				if ix>0: y.egg(x-.134+.09*j,.253,-.523+.105*sin(j),.182,.096+.08*ix,.139,WHITE if k=="salt" else c)
			y.box(x,.474,-.647,.48,.385,.108,"669796" if ix==0 else c)
		for x in [-.736,.736]:
			y.drum(x,.443,-.442,.032,.86,WOOD)
		for j in 13:
			y.box(-.777+.13*j,.868,-.643,.129,.046,.65,WHITE if j%3==0 else c).rotation.x=.188
		return
	var metal=k in ["gold","silver"]
	var stone=k in ["ashlar","basalt"]
	var rock=("714633" if k=="gold" else "4d5164") if metal else c
	# Stepped rock face and inset adit
	for i in 8:
		var x=-.77+i*.22
		var h=.68+.12*cos(2.*i)+(.4 if metal and i<6 else .18)
		y.box(x,h*.5,-.789,.234,h,.365,rock).rotation.z=.036*sin(i*7.)
		y.egg(x,h,-.79,.224,.163,.324,rock)
		for j in 2:
			y.box(x+.04*j,h-.105-j*.24,-.601,.15,.063,.05,c if metal else ROSE if k=="ochre" else "998676").rotation.z=.38*sin(i)
	if metal:
		y.box(-.282,.395,-.59,.786,.78,.053,"251d23")
		for side in [-1,1]:
			y.box(-.28+side*.38,.414,-.537,.079,.847,.114,WOOD)
			y.beam(Vector3(-.28+side*.38,.52,-.47),Vector3(-.28+side*.14,.79,-.47),.057,ROSE)
			y.box(-.28+side*.38,.231,-.532,.091,.072,.135,c)
		y.box(-.28,.832,-.508,.946,.108,.157,WOOD)
		y.box(-.28,.876,-.41,.22,.125,.047,c)
		for x in [-.58,-.02]:
			y.drum(x,.552,-.397,.046,.123,"ffb632")
			y.drum(x,.635,-.397,.061,.045,DARK)
	if metal or k=="gypsum":
		for i in 7:
			y.drum(.622,.064+i*.134,-.414,.249-.017*i,.14,ROSE if i%2 else "ae4b32")
		y.drum(.622,.966,-.414,.154,.084,c)
		y.drum(.622,1.012,-.414,.104,.016,DARK)
		y.box(.622,.16,-.172,.193,.268,.047,DARK)
		if k=="gypsum":
			for j in 5: y.egg(-.57+j*.16,.129,-.42,.259,.306,.223,c)
	elif stone:
		for i in 3:
			for j in 3-i:
				y.box(-.66+j*.365+.181*i,.098+i*.2,-.397,.352,.179,.316,c)
		# Timber lifting frame, suspended pulley and block
		for s in [-1,1]: y.beam(Vector3(.58+s*.23,.03,-.424),Vector3(.58,1.15,-.42),.088,WOOD)
		y.box(.58,1.15,-.253,.112,.114,.638,WOOD)
		y.egg(.58,1.06,.068,.184,.184,.092,ROSE)
		y.drum(.58,.769,.069,.016,.558,DARK)
		y.box(.58,.417,.069,.412,.194,.232,c)
		for s in [-1,1]:
			y.beam(Vector3(.58,.53,.069),Vector3(.58+.14*s,.318,.069),.019,WOOD)
	else:
		for j in 5:
			y.box(-.655+.328*j,.78,-.44,.331,.049,.682,["b63725","f1af46","e96b26"][j%3]).rotation.x=.16
			y.pot(-.64+.313*j,.009,-.417,.84)
			y.drum(-.64+.313*j,.356,-.417,.069,.02,RED)
	for j in 6:
		y.egg(-.77+.105*(j%2),.083+.063*(j%3),.405+.079*j,.155,.168,.166,c if j%2 else rock)

static func stage(s,op,k):
	var c=color(k)
	match op:
		"brine107","sun107","rake107":
			s.box(.292,.204,.144,1.24,.406,.798,WOOD)
			s.mark(s.box(.29,.424,.147,1.162,.034,.729,"59b7c5"),"brine")
			if op=="brine107":
				s.style="high"
				s.mark(s.beam(Vector3(-.17,.721,.089),Vector3(.15,.436,.132),.087,"89dbe8"),"stream")
				s.mark(s.drum(-.15,.779,.078,.151,.225,ROSE),"tip106")
			else:
				for i in 20:
					var x=-.118+i%5*.212
					var z=-.124+i/5*.167
					s.mark(s.egg(x,.453,z,.166,.134,.151,WHITE),"place" if op=="sun107" else "salt")
				if op=="sun107":
					for i in 4: s.mark(s.egg(.136+i*.156,.464,.145,.088,.181,.079,WHITE),"steam")
				else:
					s.mark(s.box(.051,.584,.144,.488,.044,.047,DARK),"sweep")
					s.mark(s.box(.297,.536,.144,.062,.132,.599,CHALK),"sweep")
		"vein","wedge","dig106","stamp","chisel","leaf","engrave":
			s.style="hammer"
			var rough=op in ["vein","wedge","dig106","stamp"]
			s.drum(.07,.189,.265,.31,.378,WOOD if not rough else DARK)
			s.box(.081,.406,.27,.66,.101,.431,"686474")
			if rough:
				for i in 7:
					var x=.056+.157*i
					var h=.276+.409*sin(i*.46)
					s.egg(x,h*.51,-.183,.364,h,.437,DARK if op=="vein" else c)
					s.egg(x,h*.81,-.059,.116,.11,.121,c)
				s.mark(s.egg(.078,.484,.284,.459,.219,.275,c),"shear")
			elif op=="chisel":
				s.box(.273,.51,.251,.786,.149,.368,c)
				for i in 3: s.box(.335+i*.129,.595,.251,.015,.018,.352,WOOD)
			elif op=="leaf": s.mark(s.box(.092,.493,.269,.226,.092,.211,c),"flatten")
			else:
				s.drum(.104,.481,.268,.224,.054,c)
				for j in 10:
					s.mark(s.egg(.104+.156*cos(j*.628),.516,.268+.156*sin(j*.628),.044,.019,.044,DARK),"place")
			for j in 6: s.mark(s.egg(.045,.547,.31,.059,.058,.057,c),"spark106")
		"refine","calcine":
			s.furnace()
			s.style="poker"
			for i in 6: s.egg(.581+i*.08,.077,.545+.112*(i%2),.188,.151,.168,DARK if op=="refine" else WHITE)
			s.mark(s.beam(Vector3(.368,.21,.449),Vector3(.312,.089,.811),.091,"ff9817"),"stream")
			s.drum(.313,.052,.826,.207,.102,DARK)
		"ingot":
			s.style="high"
			var crucible=s.group(.045,.775,.11)
			s.drum(0,0,0,.228,.249,DARK,crucible)
			s.drum(0,.13,0,.192,.023,"ff9a11",crucible)
			s.box(-.238,0,0,.345,.042,.046,WOOD,crucible)
			s.mark(crucible,"tip106")
			s.mark(s.drum(.288,.443,.11,.033,.56,"ff9817"),"flow106")
			s.box(.285,.078,.11,.668,.156,.383,DARK)
			s.mark(s.box(.281,.155,.11,.579,.121,.281,c),"fill106")
			for j in 3: s.box(.821,.061,-.27+.262*j,.429,.122,.201,c)
		"sluice":
			s.style="stir"
			s.drum(.192,.223,.103,.529,.446,WOOD)
			s.drum(.192,.455,.103,.491,.029,"3eacab")
			for j in 15: s.mark(s.egg(.194+.363*cos(j*2.4),.478,.096+.323*sin(j*2.4),.082,.068,.078,c if j%3 else DARK),"wash106")
		"grind106":
			s.style="mill"
			s.drum(.158,.156,.104,.45,.312,"846c60")
			s.drum(.158,.325,.104,.409,.043,c)
			s.mark(s.drum(.158,.406,.104,.341,.134,"bda594"),"spin106")
			s.mark(s.box(.03,.508,.104,.566,.081,.069,WOOD),"spin106")
		"sortore","sieve","slab","hone","bag106","jar106","bind106":
			for x in [-.14,.788]:
				for z in [-.163,.41]: s.box(x,.186,z,.091,.372,.091,DARK)
			s.box(.302,.392,.137,1.224,.08,.764,WOOD)
			if op in ["slab","hone"]:
				s.box(.306,.489,.155,.934,.111,.493,c)
				s.mark(s.box(.11,.598,.194,.734,.143,.042 if op=="slab" else .243,"a29d8b"),"sweep")
				for i in 5: s.mark(s.egg(.205,.541,.319,.047,.043,.064,c),"chip")
			elif op in ["bag106","jar106"]:
				for i in 3:
					var x=.039+i*.321
					s.egg(x,.573,.179,.29,.306,.278,CHALK if op=="bag106" else ROSE)
					s.drum(x,.707,.179,.119,.048,WOOD)
					s.mark(s.drum(x,.741,.179,.096,.031,c),"place")
				s.mark(s.egg(.087,.678,.189,.201,.124,.148,c),"sweep")
			elif op=="bind106":
				for i in 3: s.box(.27,.473+.077*i,.179,.729,.074,.415,c)
				for x in [.043,.501]: s.mark(s.box(x,.559,.18,.043,.266,.435,WOOD),"place")
				s.mark(s.box(.207,.702,.183,.377,.032,.039,CHALK),"sweep")
			else:
				for z in [-.121,.409]: s.mark(s.box(.244,.538,z,.789,.119,.055,CHALK),"sweep")
				for i in 10: s.mark(s.egg(.084+.098*(i%5),.505,.049+.19*(i/5),.118,.097,.112,c if i%3 else DARK),"sweep")
				if op=="sieve":
					for i in 9: s.mark(s.egg(.719,.555,.516,.054,.042,.055,c),"fall")
					s.drum(.736,.077,.532,.215,.154,ROSE)

static func animate(s,t):
	for pair in s.moving:
		var p=pair[0]
		var a=t*TAU
		match pair[1]:
			"salt": p.position.x+=.26*t; p.position.y+=.031*sin(a*2.)
			"brine": p.position.y+=.077*(t-1.) if s.op=="brine107" else -.045*t
			"spin106": p.rotation.y=a*2.
			"tip106": p.rotation.z=-1.19*sin(t*PI)
			"flow106": p.visible=t>.24 and t<.78
			"fill106": p.scale.y*=.03+.97*smoothstep(.24,.78,t)
			"flatten":
				p.scale.y*=1.-.82*t
				p.scale.x*=1.+1.8*t
				p.scale.z*=1.+.61*t
			"wash106":
				p.position=Vector3(.192,0,.103)+(pair[2]-Vector3(.192,0,.103)).rotated(Vector3.UP,-a*2.)
				p.position.y+=.024*sin(a*5.+pair[2].x*11.)
			"spark106":
				var q=fposmod(t*2.,1.)
				p.visible=q<.48
				var i=p.get_index()
				p.position+=Vector3(q*cos(i),.27*sin(q*TAU),q*sin(i))
