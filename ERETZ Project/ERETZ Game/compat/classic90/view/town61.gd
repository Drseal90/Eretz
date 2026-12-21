extends "res://view/modular59.gd"
# Local material families follow the shore and the escarpment on Znakomstvo.
var zone=0
var wash=Color.WHITE

func build(l,n,land=null,variant=0):
	zone=1 if position.z>=42 or position.x>=71 else (2 if position.z<16 else 0)
	var clay=posmod(hash([position.x,position.z,variant,61]),4)
	wash=[Color(1,.94,.87),Color(.99,1.026,1.105),Color(.953,.99,1.051)][zone]*[Color(.97,.895,.834),Color(1.,1.028,1.06),Color(.991,.983,.973),Color(1.04,.948,.889)][clay]
	super.build(l,n,land,variant)
func mineral(mat):
	var base=super.mineral(mat)
	return base*Color.WHITE.lerp(wash,.52 if mat==CUT else 1.) if mat<=ROOF else base
func regional_roof(x,z,y,w):
	if zone==1:
		# Woven drying rack on the landward edge, ropes and linen.
		for s in [-1,1]: post(x+s*w*.46,z,y,y+.327,WOOD,.023)
		box(x,y+.318,z,w,.041,.042,WOOD)
		for j in 12: box(x+w*(j-5.5)*.075,y+.184,z,.012,.264,.012,FLAX)
		for j in 4: box(x,y+.071+j*.063,z,w*.913,.011,.014,REED)
		for j in 4: pole(x+w*(j-1.5)*.237,y+.314,z+.033,.033,.058,REED)
	elif zone==2:
		for j in 5:
			box(x+w*(j-2)*.2,y+.085,z,w*.199,.176+.015*cos(j),.122,NATIVE,0.,.89+.055*(j%3))
		box(x,y+.195,z,w+.041,.058,.149,CUT)
func pillared_house():
	super.pillared_house()
	var y=EAVES if plan==0 else COURT[plan][4]
	# Full width plaster frieze and shaded high vents on the rear elevation.
	for s in [-1,1]:
		for j in 3:
			var x=s*(.335+.362*j)
			box(x,y-.394,-1.341,.208,.223,.035,SHADE)
			for k in [-1,0,1]: box(x+.064*k,y-.394,-1.364,.022,.221,.021,WOOD)
			box(x,y-.253,-1.37,.278,.049,.078,NATIVE)
		box(s*1.337,y-.165,-.913,.056,.083,.809,BRICK)
		box(s*1.332,y-.084,-.915,.066,.065,.82,LIME)
	box(0,y-.153,-1.358,2.683,.081,.057,BRICK)
	box(0,y-.076,-1.357,2.706,.066,.078,LIME)
	# High end piers distinguish the gallery even from the side.
	for s in [-1,1]:
		box(s*1.235,y+.164,-1.234,.18,.273,.201,LIME)
		box(s*1.235,y+.311,-1.234,.211,.054,.222,CUT)
func royal_post(x,z,foot,top):
	box(x,foot+.056,z,.321,.112,.328,NATIVE)
	box(x,(top+foot-.033)*.5,z,.189,top-foot-.169,.206,CUT)
	capital(x,top-.137,z,.991)
func palace_floor():
	for i in 9:
		for j in 6:
			var z=-.411+i*.303
			var x=(j-2.5)*.422
			if i<3 and absf(x)<.849: continue
			base(x,z,.417,.297,.046+.002*cos(i+j))
	for s in [-1,1]:
		screen_wall(s*1.467,2.174,1.568,.166,.534)
		box(s*1.482,.552,2.174,1.576,.078,.222,CUT)
		for j in 2:
			box(s*(.734+.141*j),.474,2.158-.093*j,.16,.968,.319,CUT)
		box(s*.742,.967,2.181,.28,.096,.361,NATIVE)
		court_vessel(s*1.136,1.839,.05,1.)
	box(0,1.084,2.16,1.931,.158,.34,WOOD)
	box(0,1.204,2.162,2.016,.099,.405,CUT)
	box(0,1.144,2.354,1.91,.036,.05,RED)
func audience_hall():
	if plan==0:
		super.audience_hall()
		return
	palace_floor()
	if plan==1:
		# Twin side suites on a long court, lower transverse reception chamber.
		chamber(0,-1.687,2.412,1.18,.312,1.265,CUT,0.,2,false,.628)
		roof(0,-1.684,2.408,1.186,1.578,CUT,.117)
		for s in [-1,1]:
			var x=s*1.762
			chamber(x,-.99,1.068,2.543,.084,1.103,NATIVE,0.,1,false,.346)
			chamber(x,-.99,1.068,2.543,1.187,1.147,LIME,0.,0,false,.352)
			roof(x,-.99,1.098,2.561,2.334,CUT,.192)
			for j in 4:
				var z=-1.801+j*.501
				slit(s*2.301,1.937,z,s)
				slit(s*1.222,1.831,z,-s)
			for k in [-1,1]: royal_post(x+k*.364,.707,.051,1.144)
			box(x,1.184,.512,1.105,.091,.624,ROOF)
			rail(x,1.22,.767,.92)
			drape(x,1.266,.819,.492,.565,RED)
			box(x,2.218,.303,1.082,.069,.088,BRICK)
			screen_wall(s*2.192,1.268,.161,1.85,.697)
			bench(s*1.952,1.415,.26,1.017,.219)
			royal_post(s*.728,-.632,.312,1.467)
			banner(s*1.022,.941,-.492,.277,.802)
			box(s*1.022,1.376,-.492,.358,.046,.071,WOOD)
			post(s*1.022,-.492,.305,1.403,WOOD,.036)
		roof(0,-.826,2.399,.536,1.509,CUT,.091)
		base(0,-.816,2.399,.612,.311)
		stair(0,.324,.836,1.647,.309,5)
		part=2
		box(0,.053,1.218,.553,.021,1.639,RED)
		part=0
	else:
		# Broad raised hall, deep approach and galleries on both sides.
		chamber(0,-1.648,4.463,1.239,.374,1.649,CUT,0.,2,false,.817)
		roof(0,-1.648,4.482,1.244,2.023,LIME,.152)
		base(0,-.63,4.472,.839,.375)
		for s in [-1,1]:
			for j in 3:
				var x=s*(.568+j*.709)
				royal_post(x,-.322,.371,1.842)
				timber_screen(x,1.624,-1.003,.242,.281)
			banner(s*1.611,1.116,-.217,.364,1.077)
			box(s*1.611,1.681,-.234,.544,.054,.067,WOOD)
			for z in [-.071,.644,1.353,2.045]:
				post(s*1.525,z,.0,.942,CUT,.073)
			screen_wall(s*2.191,.937,.151,2.312,.945)
			roof(s*1.892,.952,.789,2.365,.978,CUT,.076)
			bench(s*1.966,.86,.254,1.434,.199)
			vines(s*1.356,1.516)
			base(s*.981,.139,.147,.823,.395)
		box(0,1.855,-.32,4.456,.127,.234,WOOD)
		roof(0,-.58,4.49,1.021,1.969,CUT,.104)
		box(0,1.984,-.047,4.459,.068,.042,BRICK)
		for s in [-1,1]: post(s*1.611,-.216,1.68,1.854,WOOD,.023)
		stair(0,.592,.806,1.821,.374,6)
		# Project the entrance across the entire front of the forecourt.
		for s in [-1,1]:
			for x in [.714,1.944]: royal_post(x*s,1.734,.039,1.596)
			box(1.328*s,1.116,2.149,1.139,1.051,.242,NATIVE)
			timber_screen(1.347*s,1.137,2.288,.372,.325)
			box(.739*s,1.418,2.153,.294,.47,.273,CUT)
			banner(1.309*s,1.092,1.626,.433,.829)
		box(0,1.63,1.738,4.356,.138,.247,WOOD)
		roof(0,1.928,4.417,.743,1.731,CUT,.152)
		box(0,1.743,2.323,4.357,.051,.044,BRICK)
		for j in 5: box(0,.057,.838+j*.271,1.131,.027,.222,NATIVE)
	part=4
	box(0,.456,-1.989,1.233,.151,.421,NATIVE)
	box(0,.612,-2.058,.607,.231,.27,WOOD)
	part=0
