extends "res://view/porch.gd"
func mineral(i):
	if i==21: return Color("247685")
	if i==22: return Color("cb832e")
	return super.mineral(i)
var kind
var crop
var wheel
var loaves
var clay_stacks=[]

func build_site(k,land):
	kind=k
	env=land
	origin2=Vector2(position.x,position.z)
	begin()
	rng.seed=917
	edge_limit89=.015
	match k:
		"warehouse","seaport","caravan123":
			base(0,0,1.96,1.94,.085)
			part=0
			box(0,.62,-.85,1.85,1.14,.17,EARTH)
			for s in [-1,1]:
				box(.85*s,.61,-.27,.17,1.13,1.28,EARTH)
				box(.85*s,1.19,-.27,.20,.07,1.29,LIME)
				box(.85*s,.24,.62,.18,.31,.55,CUT)
				for z in [-.68,.29,.8]: post(.77*s,z,.08,1.18,WOOD,.046)
			for i in 7:
				var x=-.84+i*.28
				rod(Vector3(x,1.16,-.93),Vector3(x,1.16,.43),.092,WOOD)
			box(0,1.24,-.29,1.92,.11,1.38,EARTH)
			box(0,1.34,-.92,1.94,.16,.1,LIME)
			for s in [-1,1]: box(.91*s,1.34,-.28,.11,.16,1.31,LIME)
			rod(Vector3(-.91,1.04,.81),Vector3(.91,1.04,.81),.069,WOOD)
			if k!="warehouse":
				post(-.68,-.57,1.26,2.15,WOOD,.044)
				box(-.36,1.95,-.57,.62,.32,.03,21 if k=="seaport" else 22)
				box(-.36,1.95,-.545,.48,.06,.02,LIME)
				if k=="seaport":
					for i in 21: box(.0,.14,1.05+i*.30,1.1,.09,.28,WOOD)
					for z in [1.3,2.4,3.8,5.1,6.8]:
						for x in [-.51,.51]: post(x,z,-.8,.42,WOOD,.07)
			for i in 17:
				var x=-.848+.106*i
				var cloth=(21 if k=="seaport" else 22 if k=="caravan123" else RED) if i%5<2 else FLAX
				box(x,1.15,.55,.109,.042,.69,cloth,-.24)
				box(x,1.03,.88,.109,.14,.044,cloth)
			for j in 3:
				box(0,.13+.32*j,-.31,1.48,.06,.67,WOOD)
			for x in [-.69,0,.69]: post(x,.03,.06,1.12,WOOD,.035)
			for j in 3:
				basket(.51,.28+.2*j,.09,.95)
				box(-.49,.13+j*.09,.56,.49,.08,.46,WOOD)
			for level in 3:
				part=level+2
				for j in 6:
					for z in [-.48,-.18]:
						var x=-.55+j*.22
						pole(x,.247+.32*level,z,.106,.17,BRICK,85)
						pole(x,.34+.32*level,z,.085,.048,POT,72)
			part=0
		"field":
			for row in 12:
				var x=-1.32+.24*row
				for band in 3:
					var z=(band-1)*.95
					box(x,.024+ground(x,z),z,.226,.096,.984,EARTH,0,.7+rng.randf()*.13)
			# Навес для снопов и корзины на краю пшеничной фермы.
			for a in [-1,1]:
				for b in [-1,1]: post(-.95+a*.378,1.01+b*.322,.01,.84,WOOD,.034)
				rod(Vector3(-1.40,.835,1.01+a*.326),Vector3(-.50,.835,1.01+a*.326),.071,WOOD)
			for i in 17:
				var x=-1.39+i*.055
				var y=.87+.167*sin(PI*i/16.)
				rod(Vector3(x,y,.574),Vector3(x,y,1.442),.078,REED)
			for j in 3: basket(-1.211+j*.227,1.229,.094,1.14)
			part=0
			for s in [-1,1]:
				for j in 7:
					var x=-1.24+.41*j
					box(x,.056,s*1.46,.403,.134+rng.randf()*.05,.119,NATIVE)
					post(1.445*s,x,-.04,.24,WOOD,.027)
				rod(Vector3(s*1.445,.16,-1.31),Vector3(s*1.445,.16,1.31),.029,REED)
		"granary":
			base(0,0,1.95,1.94,.08)
			for s in [-1,1]:
				var x=.435*s
				pole(x,.18,-.25,.45,.24,CUT)
				pole(x,.71,-.25,.422,1.04,EARTH,91)
				for y in [.39,1.09,1.196]: pole(x,y,-.25,.427-y*.029,.056,BRICK)
				for i in 10: pole(x,1.245+i*.043,-.25,.48-i*.043,.067,REED,91)
				box(x,.369,.16,.234,.32,.05,WOOD)
				for i in 3: box(x-.071+i*.071,.369,.192,.012,.3,.02,REED)
			for i in 4: basket(-.71+.281*i,.55+.08*sin(i),.08,1.21)
			for s in [-1,1]: post(.65+s*.119,.42,.08,1.28,WOOD,.021)
			for j in 7: rod(Vector3(.53,.18+.154*j,.42),Vector3(.77,.18+.154*j,.42),.029,WOOD)
		"quern":
			base(0,0,1.973,1.963,.088)
			# Мельница с открытым двором и круглым жерновом.
			for a in [-1,1]:
				box(a*.874,.395,-.182,.188,.724,1.486,EARTH)
				box(a*.874,.78,-.182,.208,.071,1.52,LIME)
				for z in [-.754,.047]: post(a*.788,z,.067,1.493,WOOD,.065)
				rod(Vector3(-.918,1.438,a*.44-.37),Vector3(.918,1.438,a*.44-.37),.094,WOOD)
			box(0,.69,-.86,1.82,1.292,.17,EARTH)
			box(0,1.39,-.86,1.936,.136,.23,CUT)
			for i in 19:
				var x=-.918+i*.102
				var y=1.51-.092*sin(PI*i/18.)
				box(x,y,-.394,.107,.076,1.088,REED if i%7>1 else RED)
				box(x,y-.081,.154,.107,.146,.038,REED if i%7>1 else RED)
			for j in 3:
				basket(-.632+.29*j,-.446,.082,1.32)
				pole(.557,.243,-.518+j*.269,.143,.326,FLAX,77)
			part=0
			pole(0,.244,.214,.563,.332,BRICK)
			pole(0,.436,.214,.578,.125,CUT)
			pole(0,.519,.214,.507,.076,ASH)
			part=3
			pole(0,.643,0,.488,.179,NATIVE)
			pole(0,.736,0,.129,.026,SHADE)
			pole(0,.753,0,.064,.041,REED)
			for j in 14:
				var a=j*TAU/14.
				var axis=Vector3(cos(a),0,sin(a))
				rod(axis*.158+Vector3.UP*.734,axis*.461+Vector3.UP*.734,.014,BRICK)
			post(.38,0,.697,1.107,WOOD,.048)
			rod(Vector3(.38,1.056,0),Vector3(.778,1.056,0),.055,WOOD)
		"shop":
			base(0,0,.976,.963,.065)
			for a in [-1,1]:
				for z in [-.374,.36]: post(.423*a,z,.036,.91,WOOD,.031)
				rod(Vector3(.423*a,.888,-.412),Vector3(.423*a,.752,.433),.062,WOOD)
			box(0,.376,-.387,.871,.636,.07,EARTH)
			for i in 11:
				var dye=FLAX if i%4 in [1,2] else RED
				for z in 7:
					box(-.44+i*.088,.934-.025*z-.04*sin(PI*z/6.),-.39+z*.136,.092,.047,.149,dye)
				box(-.44+i*.088,.742,.434,.088,.104,.035,dye)
			box(0,.231,.258,.882,.339,.317,WOOD)
			box(0,.421,.258,.942,.05,.351,REED)
			for x in [-.32,0,.32]: box(x,.455,.26,.018,.061,.297,WOOD)
			for j in 4: pole(.12+j*.07,.49,.316,.045,.115,POT,66)
			part=2
			for i in 8: pole(-.265+.072*(i%4),.473,.196+.116*(i/4),.051,.055,REED,64)
		"bakery":
			base(0,0,.98,.98,.068)
			box(0,.185,-.076,.803,.255,.723,BRICK)
			for j in 14:
				var r=.39*sqrt(1.-pow(j/14.,2.))
				pole(0,.32+j*.029,-.096,r,.055,POT,94)
			pole(-.168,.73,-.249,.093,.434,BRICK)
			pole(-.168,.959,-.249,.111,.054,LIME)
			pole(-.168,.99,-.249,.076,.012,SHADE)
			box(0,.396,.298,.302,.198,.065,SHADE)
			for j in 9:
				var a=PI*j/8.
				box(.194*cos(a),.404+.177*sin(a),.294,.084,.085,.097,LIME,a)
			box(0,.212,.387,.873,.055,.187,WOOD)
			for s in [-1,1]: post(.382*s,.387,.03,.21,WOOD,.024)
			part=2
			for i in 5: pole(-.295+i*.15,.259,.389,.066,.043,REED,67)
	finish_prop()
	for ch in get_children():
		ch.material_override=silk
		ch.visibility_range_end=0.
		if ch.name=="Roof_details" and k=="quern": wheel=ch
		if ch.name=="Furnishings" and k in ["bakery","shop"]: loaves=ch
		if k in ["warehouse","seaport","caravan123"] and ch.name in ["Furnishings","Roof_details","Interior"]: clay_stacks.append(ch)

	if k=="field": wheat()

func strip(st,a,b,r1,r2,tint):
	var axis=(b-a).normalized()
	var right=axis.cross(Vector3.FORWARD).normalized()
	for dir in [right,axis.cross(right)]:
		for corner in [a-dir*r1,a+dir*r1,b+dir*r2,a-dir*r1,b+dir*r2,b-dir*r2]:
			st.set_color(tint)
			st.set_normal((axis.cross(dir)+Vector3.UP*.48).normalized())
			st.add_vertex(corner)

func wheat():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		for i in 53:
			if i>36 and j<4: continue
			var x=-1.32+.24*j+rng.randf_range(-.081,.081)
			var z=-1.32+i*.051
			var p=Vector3(x,.018,z)
			var top=p+Vector3(rng.randf_range(-.07,.07),rng.randf_range(.34,.53),rng.randf_range(-.069,.069))
			var tone=rng.randf_range(.8,1.)
			strip(st,p,top,.016,.009,Color(.24,tone,0))
			var stem=p.lerp(top,.4)
			strip(st,stem,stem+Vector3(.115*sin(i*7.),.124,.083*cos(i)),.023,.002,Color(.43,tone,0))
			var tip=top+(top-p).normalized()*.13
			strip(st,top,tip,.031,.009,Color(.91,tone,0))
			strip(st,tip,tip+Vector3(.016,.053,.007),.009,.001,Color(.99,tone,0))
	crop=MeshInstance3D.new()
	crop.mesh=st.commit()
	crop.material_override=ShaderMaterial.new()
	crop.material_override.shader=preload("res://view/wheat91.gdshader")
	crop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crop)

func animate_site(b,m,t):
	if kind in ["warehouse","seaport","caravan123"]:
		var capacity=preload("res://sim/warehouse119.gd").CAP if kind=="warehouse" else preload("res://sim/foreign123.gd").CAP
		var filled=preload("res://sim/warehouse119.gd").total(b)
		for i in clay_stacks.size(): clay_stacks[i].visible=filled*clay_stacks.size()>i*capacity
	if crop:
		crop.visible=b.sown
		var phase=(posmod(m-9,12)+t/15.)/7.
		crop.scale.y=clampf(.17+phase,.2,1.1)
		crop.material_override.set_shader_parameter("season",phase)
		crop.material_override.set_shader_parameter("wet",env.saturation)
		crop.material_override.set_shader_parameter("clock_s",env.rain_clock)
	if wheel:
		wheel.position.z=.214
		wheel.rotation.y=(b.rotation_steps+b.processing)*TAU*.125
	if loaves: loaves.visible=b.stock>0
var stalls=[]
func show_stalls(active):
	for i in stalls.size(): stalls[i].visible=(i+1) in active

func square125():
	set_meta("variant",true)
	for i in range(-1,4):
		var unit=preload("res://view/market126.gd").new()
		add_child(unit)
		if i>=0:
			stalls.append(unit)
			unit.position=Vector3(-1. if i%2==0 else 1.,0,-1. if i<2 else 1.)
			if i>=2: unit.rotation.y=PI
		unit.assemble(i,env)

func royal125():
	set_meta("variant",true)
	var a=preload("res://view/stage99.gd").new()
	add_child(a)
	for x in [-.81,.81]:
		a.drum(x,1.43,-.35,.033,.87,"915533")
		a.box(x+.22,1.71,-.35,.43,.29,.04,"734064")
		a.box(x+.22,1.71,-.313,.14,.14,.03,"edc577").rotation.z=PI/4
