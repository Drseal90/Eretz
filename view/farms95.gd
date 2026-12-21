extends "res://view/food91.gd"
const LEAF=21
const OLIVE=22
const GRAPE=23
const MILK=24
const SEA=25
const SUN=26
var moving
func mineral(mat):
	if mat>=21: return Color(["62823c","93a064","73456c","faf1cd","579296","ebba4f"][mat-21])
	return super.mineral(mat)

func canopy(dye):
	for x in [-.81,.81]:
		for z in [-.81,-.1]: post(x,z,.06,1.016,WOOD,.041)
		rod(Vector3(x,1.02,-.92),Vector3(x,.917,.037),.08,WOOD)
	for i in 17:
		var x=-.883+i*.11
		var y=1.066-.095*sin(PI*i/16.)
		var cloth=dye if i%6<3 else FLAX
		box(x,y,-.449,.112,.052,1.,cloth)
		box(x,y-.07,.047,.107,.113,.028,cloth)
	box(0,.235,-.661,1.815,.29,.35,BRICK)
	for i in 5: pole(-.65+i*.315,.475,-.67,.094,.228,POT,64)

func farm_fence():
	for s in [-1,1]:
		for j in 5:
			post(.945*s,-.9+j*.45,-.024,.35,WOOD,.031)
		for y in [.132,.299]:
			rod(Vector3(.945*s,y,-.93),Vector3(.945*s,y,.93),.042,WOOD)
			rod(Vector3(-.93,y,.93*s),Vector3(.93,y,.93*s),.042,WOOD)

func tree(x,z,shade,fruit):
	post(x,z,-.045,.838,WOOD,.083)
	for i in 5:
		var a=i*2.4
		var dx=cos(a)*.23
		var dz=sin(a)*.23
		var y=.854+.087*(i%3)
		rod(Vector3(x,.39,z),Vector3(x+dx,y,z+dz),.073,WOOD)
		pole(x+dx,y,z+dz,.263,.375,shade,71)
		pole(x+dx*.85,y+.143,z+dz*.85,.208,.223,shade,65)
		for j in 3:
			var u=a-.44+.44*j
			pole(x+dx+.231*cos(u),y-.057,z+dz+.235*sin(u),.04,.083,fruit,77)
	pole(x,1.165,z,.269,.274,shade,58)

func sheep(x,z,tint):
	for a in [-1,1]:
		for d in [-1,1]:
			post(x+a*.079,z+.141*d,.045,.254,WOOL,.025)
	box(x,.289,z,.267,.247,.446,tint)
	box(x,.341,z+.224,.146,.161,.154,WOOL)
	for a in [-1,1]:
		box(x+a*.099,.375,z+.221,.083,.052,.065,BRICK,a*.4)
		pole(x+a*.046,.354,z+.299,.012,.027,SHADE)

func build_site(k,land):
	kind=k
	env=land
	origin2=Vector2(position.x,position.z)
	begin()
	rng.seed=953
	edge_limit89=.014
	base(0,0,1.97,1.97,.062)
	match k:
		"trees","olives":
			tree(-.448,-.397,LEAF if k=="trees" else OLIVE,RED if k=="trees" else WOOL)
			tree(.424,.293,OLIVE if k=="olives" else LEAF,WOOL if k=="olives" else GRAPE)
			tree(.47,-.565,OLIVE,WOOL if k=="olives" else SUN)
			for i in 3: basket(-.735+i*.251,.725,.067)
		"vine":
			for row in 3:
				var x=-.65+row*.65
				for z in [-.86,.86]: post(x,z,.03,.84,WOOD,.036)
				rod(Vector3(x,.742,-.89),Vector3(x,.742,.89),.052,WOOD)
				for j in 6:
					var z=-.715+.277*j
					rod(Vector3(x,.042,z),Vector3(x+.064,.677,z+.053),.052,WOOD)
					pole(x,.704,z,.199,.182,LEAF if j%2 else OLIVE,84)
					for n in 3: pole(x+.154,.631-n*.055,z,.069-.015*n,.079,GRAPE)
		"barley","garden":
			for i in 7:
				var x=-.821+i*.274
				box(x,.094,0,.241,.09,1.87,BRICK)
				if k=="garden":
					for j in 8:
						var z=-.777+j*.217
						pole(x,.199,z,.114,.181,LEAF if i%2 else OLIVE,72)
						pole(x+.066,.268,z,.049,.08,[SUN,FLAX,LEAF][i%3])
			for s in [-1,1]: box(.952*s,.115,0,.085,.132,1.912,CUT)
		"herd":
			farm_fence()
			for i in 5: sheep(-.636+i*.319,-.423+.64*(i%2),MILK if i%3 else BRICK)
			box(.24,.19,.68,.821,.276,.263,WOOD)
			box(.24,.327,.68,.765,.023,.211,SEA)
		"hives":
			for row in 3:
				for col in 5:
					var x=-.673+.332*col+.052*(row%2)
					for band in 2:
						var y=.226+row*.284
						var z=-.89+.851*band
						rod(Vector3(x,y,z),Vector3(x,y,z+.708),.293,EARTH)
						rod(Vector3(x,y,z+.707),Vector3(x,y,z+.745),.239,BRICK)
						rod(Vector3(x,y,z+.74),Vector3(x,y,z+.752),.045,SHADE)
		"press":
			canopy(RED)
			pole(0,.184,.391,.544,.258,CUT)
			pole(0,.332,.391,.461,.044,WOOL)
			pole(0,.409,.391,.317,.131,WOOD)
			for x in [-.612,.612]: post(x,.391,.07,1.003,WOOD,.055)
			box(0,.851,.391,1.57,.132,.16,WOOD)
			post(0,.391,.47,1.058,WOOD,.073)
			basket(.744,.737,.07)
		"dry","fish":
			if k=="fish": canopy(SEA)
			for row in (1 if k=="fish" else 2):
				var z=.451-row*.945
				for x in [-.76,.76]:
					for edge in [-1,1]: post(x,z+.293*edge,.064,.511,WOOD,.033)
				for i in 10: box(-.765+i*.17,.502,z,.161,.056,.781,REED)
				for i in 8:
					for j in 3:
						var x=-.675+i*.189
						if k=="fish" or i<3:
							box(x,.56,z-.236+j*.238,.096,.054,.218,SEA)
							box(x,.562,z-.324+j*.238,.125,.038,.048,OLIVE)
						else: pole(x,.568,z-.236+j*.238,.068,.079,GRAPE if row else RED)
		"cook","milkroom":
			canopy(RED if k=="cook" else SEA)
			if k=="cook":
				for i in 3:
					var x=-.595+i*.603
					pole(x,.171,.417,.267,.211,CUT)
					pole(x,.298,.417,.179,.106,RED)
					pole(x,.461,.417,.221,.29,POT,72)
					pole(x,.608,.417,.161,.027,REED)
					rod(Vector3(x,.592,.417),Vector3(x+.18,.791,.421),.029,WOOD)
			else:
				box(.345,.281,.468,1.039,.396,.711,WOOD)
				for j in 2:
					for i in 3:
						pole(.004+i*.337,.556,.299+.327*j,.144,.143,MILK)
				for i in 2: pole(-.584,.384,.164+.48*i,.203,.612,BRICK,63)
	finish_prop()
	for ch in get_children():
		ch.material_override=silk
		ch.visibility_range_end=0.
	if k=="barley":
		wheat()
		crop.scale=Vector3(.67,.9,.67)

func animate_site(b,m,t):
	if crop:
		crop.visible=m<=3 or m>=9
		var phase=clampf((posmod(m-9,12)+t/15.)/6.,0.,1.)
		crop.scale.y=.29+phase*.73
		crop.material_override.set_shader_parameter("season",phase)
		crop.material_override.set_shader_parameter("clock_s",env.rain_clock)
