extends Node3D
# Учебная сцена не меняет экономические запасы и не использует игровой календарь.
const Carrier=preload("res://view/carrier89.gd")
const Cart=preload("res://view/cart92.gd")
const Props=preload("res://view/dock_props.gd")
const W="75482e"
const D="47342b"
const R="b95736"
const C="de9059"
const S="dbbd8e"
const F="fff0c4"
const G="728040"
const B="398382"
const A="f1b544"
const K="91918a"
const MILK="eee3cd"
const RED="9c3335"
var mats={}
var shapes={}
var moving=[]
var op
var product
var actor
var rig
var tool
var cargo
var style
var pigment
func material(hex):
	if not mats.has(hex):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=.88
		mats[hex]=m
	return mats[hex]

func piece(form,pos,dim,tint,parent=null):
	if not shapes.has(form):
		var mesh
		if form==0: mesh=BoxMesh.new()
		elif form==1:
			mesh=CylinderMesh.new()
			mesh.radial_segments=18
			mesh.height=1.
		else:
			mesh=SphereMesh.new()
			mesh.radial_segments=12
			mesh.rings=6
		shapes[form]=mesh
	var p=MeshInstance3D.new()
	p.mesh=shapes[form]
	p.material_override=material(tint)
	if not parent: parent=self
	parent.add_child(p)
	p.position=pos
	p.scale=dim
	return p
# Each primitive keeps its transform and full-precision linear albedo.
# Group only opaque parts made by piece(), with one shared roughness.
static var batch_material: ShaderMaterial
func batch_static(excluded=[],parent=null):
	if not parent: parent=self
	batch_rigid(parent,excluded,shapes.values(),mats.values(),.88)

static func batch_rigid(parent,excluded,meshes,materials,roughness):
	if not batch_material:
		batch_material=ShaderMaterial.new()
		var shader=Shader.new()
		shader.code="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying flat vec4 tint;
void vertex() {
	vec3 scale_sq = vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),
		dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),
		dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
	NORMAL = normalize(NORMAL / max(scale_sq,vec3(1e-12)));
	tint=INSTANCE_CUSTOM;
}
void fragment() {
	ALBEDO=tint.rgb;
	ROUGHNESS=tint.a;
}
"""
		batch_material.shader=shader
	var groups={}
	for p in parent.get_children():
		if not p is MeshInstance3D or not p.visible or p in excluded: continue
		if p.get_child_count() or not meshes.has(p.mesh) or not materials.has(p.material_override): continue
		if not groups.has(p.mesh): groups[p.mesh]=[]
		groups[p.mesh].append(p)
	for mesh in groups:
		var parts=groups[mesh]
		if parts.size()<2: continue
		var data=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.use_custom_data=true
		data.mesh=mesh
		data.instance_count=parts.size()
		for i in parts.size():
			data.set_instance_transform(i,parts[i].transform)
			var color=parts[i].material_override.albedo_color.srgb_to_linear()
			color.a=roughness
			data.set_instance_custom_data(i,color)
			parts[i].free()
		var node=MultiMeshInstance3D.new()
		node.multimesh=data
		node.material_override=batch_material
		parent.add_child(node)

func box(x,y,z,w,h,d,c,parent=null):
	return piece(0,Vector3(x,y,z),Vector3(w,h,d),c,parent)
func drum(x,y,z,r,h,c,parent=null):
	return piece(1,Vector3(x,y,z),Vector3(r*2,h,r*2),c,parent)
func egg(x,y,z,w,h,d,c,parent=null):
	return piece(2,Vector3(x,y,z),Vector3(w,h,d),c,parent)
func beam(a,b,w,c,parent=null):
	var p=piece(1,(a+b)*.5,Vector3(w,a.distance_to(b),w),c,parent)
	p.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	return p
func group(x,y,z):
	var p=Node3D.new()
	add_child(p)
	p.position=Vector3(x,y,z)
	return p
func mark(p,kind):
	moving.append([p,kind,p.position,p.scale,p.rotation])

func pot(x,y,z,s,parent=null):
	egg(x,y+.18*s,z,.35*s,.38*s,.35*s,R,parent)
	drum(x,y+.35*s,z,.087*s,.13*s,C,parent)
	drum(x,y+.416*s,z,.112*s,.035*s,R,parent)
	drum(x,y+.436*s,z,.085*s,.008*s,D,parent)
	drum(x,y+.21*s,z,.176*s,.028*s,S,parent)
	for side in [-1,1]:
		beam(Vector3(x+.09*side*s,y+.35*s,z),Vector3(x+.195*side*s,y+.272*s,z),.033*s,C,parent)
		beam(Vector3(x+.195*side*s,y+.272*s,z),Vector3(x+.154*side*s,y+.175*s,z),.033*s,C,parent)
func basket(x,z,s):
	drum(x,.125*s,z,.204*s,.25*s,"be8342")
	for i in 4: drum(x,(.056+i*.061)*s,z,.213*s,.014*s,S)
	for i in 8: egg(x+.1*s*sin(i),.26*s,z+.1*s*cos(i),.106*s,.094*s,.102*s,pigment)
func furnace():
	for i in 9: drum(.35,.055+i*.088,-.04,.47-.005*i*i,.108,C if i%2 else R)
	drum(.35,.84,-.04,.154,.12,S)
	box(.35,.21,.397,.34,.36,.037,D)
	for i in 5: mark(egg(.24+i*.055,.152,.428,.078,.18,.055,A if i%2 else "f07326"),"fire")
	for i in 4: mark(egg(.35,.92,-.04,.143,.113,.125,"b9aca0"),"steam")
func worker():
	actor=Carrier.new()
	add_child(actor)
	actor.build(Props.RED)
	actor.position=Vector3(-.74,0,.24)
	actor.rotation.y=1.5
	actor.scale=Vector3.ONE*2.6
	actor.jug.hide()
func load_stage(key,title,on_map=false):
	op=key
	product=title
	pigment={"Виноград":"65405c","Изюм":"5f4143","Оливки":"819439","Инжир":"9c536b","Гранат":"b13426","Лук":"b76257","Чеснок":F,"Дыни":A,"Огурцы":G,"Горох":"8da846","Финики":"9f5027","Вино":"70293e","Оливковое масло":"d7a51d","Молоко":MILK,"Рыба":B}.get(title,"d29a46")
	if not on_map:
		drum(0,-.126,0,1.83,.21,W)
		drum(0,-.048,0,1.85,.084,S)
		drum(0,-.106,0,1.842,.022,C)
		for i in 29:
			var a=i*2.4
			var r=.91+.78*absf(sin(i*21.))
			egg(r*cos(a),.002,r*sin(a),.048,.018,.046,"ae8b64")
	if key in ["cart","foodrun","transfer","trade","sail"]:
		transport()
		return
	worker()
	style="work"
	match op:
		"sow","grow","reap","barley","garden","straw","reed":
			for i in 5:
				var x=-.26+.323*i
				box(x,.026,0,.28,.069,1.87,"a77048")
				for j in 7:
					var z=-.82+j*.27
					if op=="garden":
						egg(x,.127,z,.27,.19,.27,G)
						egg(x+.065,.21,z,.11,.12,.115,pigment)
					elif op=="sow": mark(egg(x,.08,z,.036,.036,.06,A),"seed")
					else:
						var a=group(x,.062,z)
						for n in [-1,1]:
							beam(Vector3.ZERO,Vector3(.06*n,.51,.035*n),.022,G if op=="reed" else "bd8b2e",a)
							egg(.06*n,.53,.035*n,.068,.185,.071,G if op=="reed" else A,a)
						mark(a,"grow" if op=="grow" else "cut")
			basket(-1.03,-.53,1.15)
			if op in ["reap","barley","reed","straw"]: style="sickle"
		"fruit","olives","vine","wood":
			drum(.39,.56,-.28,.102,1.14,W)
			if op=="vine":
				for x in [-.29,1.04]: drum(x,.55,-.28,.04,1.1,W)
				box(.37,.93,-.28,1.66,.052,.066,W)
			for i in 7:
				var x=.39+.51*cos(i*1.9)
				var y=1.25+.18*sin(i*3.4)
				var z=-.27+.35*sin(i*1.9)
				beam(Vector3(.39,.52,-.28),Vector3(x,y,z),.049,W)
				egg(x,y,z,.61,.48,.53,G if i%2 else "899541")
				if op!="wood":
					mark(egg(x,y-.217,z+.098,.122,.2 if op=="vine" else .132,.127,"68355a" if op=="vine" else ("58702f" if op=="olives" else pigment)),"fall")
			if op=="wood": style="axe"
			else:
				style="high"
				basket(.36,.63,1.6)
		"mill":
			drum(.19,.19,.05,.524,.38,K)
			rig=group(.19,.4,.05)
			drum(0,.071,0,.473,.16,"676154",rig)
			for j in 12:
				var a=j*PI/6
				beam(Vector3(.116*cos(a),.153,.116*sin(a)),Vector3(.45*cos(a),.153,.45*sin(a)),.014,S,rig)
			drum(-.346,.281,0,.039,.286,W,rig)
			drum(0,.16,0,.085,.021,D,rig)
			basket(.86,-.52,1.33)
			mark(egg(.22,.08,.685,.48,.18,.35,F),"pulse")
			style="mill"
		"knead","mix","brick","flat","sew","pack","meat","load","sell","relay","home":
			box(.25,.397,.12,1.19,.086,.64,W)
			for x in [-.24,.734]:
				for z in [-.113,.362]: box(x,.2,z,.065,.41,.075,D)
			if op in ["sell","home","relay"]:
				for x in [-.46,1.]:
					drum(x,.694,-.314,.034,1.39,W)
				for i in 12: box(-.446+i*.132,1.36,-.236,.134,.057,.627,RED if i%4<2 else F)
				for j in 5: drum(.64,.457+j*.021,.31,.064,.02,A)
			if op=="brick":
				for x in [-.282,.397]: box(x,.51,.12,.044,.148,.495,W)
				for z in [-.12,.36]: box(.06,.51,z,.687,.148,.041,W)
			for i in 3:
				var x=-.126+.346*i
				if op in ["sew","pack","load","meat","brick","mix"]:
					mark(box(x,.519,.115,.297,.141,.369,RED if op in ["sew","meat"] else C),"press")
				else: mark(egg(x,.496,.123,.286,.119,.265,pigment if op in ["sell","home"] else F),"press")
			basket(.893,-.586,1.14)
		"bake","kiln","lime":
			furnace()
			for i in 4:
				var x=-.015+i*.239
				if op=="kiln": pot(x,.01,.8,.59)
				elif op=="bake": mark(egg(x,.06,.79,.228,.121,.236,A),"pulse")
				else: egg(x,.079,.81,.28,.21,.25,F)
			style="poker"
		"boil","roast","syrup","butter","sour","cheese","wine":
			drum(.18,.132,.075,.347,.267,K)
			egg(.18,.399,.075,.681,.525,.681,R)
			drum(.18,.594,.075,.332,.096,C)
			drum(.18,.651,.075,.296,.026,MILK if op in ["butter","sour","cheese"] else ("70293e" if op=="wine" else A))
			for i in 6: mark(egg(.18+.19*cos(i),.675,.075+.19*sin(i),.073,.043,.073,F),"bubble")
			if op in ["boil","syrup","roast"]:
				for j in 5: mark(egg(.18+.132*sin(j),.666,.075+.104*cos(j),.128,.165,.128,MILK),"steam")
			if op in ["sour","cheese"]: mark(drum(.18,.734,.075,.335,.079,W),"lid")
			else: style="stir"
			if op=="cheese":
				for j in 3: drum(.89,.075+.14*j,.36,.232,.139,F)
			else: pot(.86,.01,-.4,1.37)
		"press","pour":
			for x in [-.24,1.07]: drum(x,.675,-.255,.066,1.35,W)
			drum(.42,.141,-.255,.508,.28,K)
			for j in 3: drum(.42,.308+.072*j,-.255,.37,.066,"c99547")
			rig=group(.42,.832,-.255)
			box(0,0,0,1.77,.13,.144,W,rig)
			drum(0,-.124,0,.318,.211,W,rig)
			mark(rig,"plunge")
			drum(.42,.069,.651,.302,.133,C)
			mark(drum(.42,.148,.651,.261,.019,pigment),"pulse")
			mark(beam(Vector3(.42,.36,.147),Vector3(.42,.147,.655),.041,pigment),"stream")
			style="high"
		"pot","vessel","weave":
			drum(.132,.116,.104,.284,.232,D)
			rig=group(.132,.24,.104)
			drum(0,.025,0,.34,.052,W,rig)
			if op=="weave":
				for i in 12:
					var a=i*PI/6
					drum(.225*cos(a),.28,.225*sin(a),.012,.44,W,rig)
				for i in 10: mark(drum(0,.08+i*.039,0,.24,.034,S if i%2 else A,rig),"layer")
			elif product=="Светильник":
				drum(0,.146,0,.228,.161,R,rig)
				drum(0,.23,0,.182,.01,D,rig)
				egg(.21,.19,0,.186,.09,.12,C,rig)
			else: pot(0,.052,0,1.48 if product=="Сосуд" else 1.1,rig)
			pot(.97,0,-.25,1.22)
			style="pot"
		"spin","wick","loom":
			for x in [-.126,1.053]: drum(x,.62,-.12,.043,1.24,W)
			for y in [.196,1.14]: box(.464,y,-.12,1.38,.095,.079,W)
			for i in 20:
				var x=-.07+i*.056
				beam(Vector3(x,.164,-.12),Vector3(x,1.138,-.12),.013,F)
				if op=="loom": box(x,.398,-.09,.055,.396,.03,RED if i%5<2 else B)
			if op=="loom":
				mark(box(.44,.644,.012,.256,.059,.065,W),"shuttle")
			else:
				rig=group(.081,.568,.36)
				drum(0,0,0,.018,.674,W,rig)
				drum(0,-.18,0,.147,.057,R,rig)
				for i in 5: drum(0,-.108+i*.046,0,.078,.04,F if i%2 else S,rig)
				beam(Vector3(0,-.196,0),Vector3(.128,-.196,0),.032,F,rig)
			egg(.839,.181,.51,.478,.35,.453,F)
			style="high"
		"rock","limepit","clay","split":
			for j in 8:
				var x=.25+(j%3)*.311
				var z=-.7+(j/3)*.356
				if op=="split":
					beam(Vector3(x-.27,.111,z),Vector3(x+.261,.111,z),.217,W)
				else:
					var a=box(x,.17,z,.369,.347,.343,C if op=="clay" else (F if op=="limepit" else K))
					a.rotation.y=sin(j)*.29
			drum(.01,.177,.328,.214,.355,W if op=="split" else K)
			for j in 5: mark(box(.029,.37,.36,.049,.059,.044,S),"chip")
			style="axe"
		"build","road","store","barn","sun","raft":
			if op=="barn":
				drum(.707,.524,-.382,.48,1.048,C)
				for j in 6: drum(.707,1.098+.066*j,-.382,.544-.073*j,.083,S)
				box(.707,.517,.107,.248,.397,.054,W)
			for i in 12:
				var x=-.202+(i%4)*.367
				var y=.1+.173*(i/4)
				var z=.207
				if op in ["road","sun","raft"]: z=-.416+(i/4)*.459; y=.1
				if op=="raft":
					if i<8: mark(beam(Vector3(-.431,.103,-.683+i*.183),Vector3(1.12,.103,-.683+i*.183),.179,W),"place")
				else:
					mark(box(x,y,z,.342,.17,.421,K if op=="road" or (op=="build" and i<4) else S if op=="barn" else R if op=="sun" else C),"place")
			if op=="build":
				for j in 5: mark(box(-.263+.426*j,.61,.207,.126,.124,.824,W),"place")
			style="hammer"
		"milk","meat_ready","wool":
			var animal=group(.434,.043,-.02)
			for x in [-.234,.234]:
				for z in [-.136,.136]: drum(x,.19,z,.041,.38,W,animal)
			var fleece=egg(0,.495,0,.91,.561,.523,MILK,animal)
			if op=="wool": mark(fleece,"shear")
			var head=egg(-.42,.62,.06,.32,.336,.312,W,animal)
			mark(head,"nod")
			for z in [-.12,.12]: egg(-.411,.735,z+.052,.133,.11,.145,S,animal)
			egg(-.492,.657,.196,.038,.04,.043,D,animal)
			drum(.13,.11,.52,.178,.22,C)
			if op=="milk":
				mark(beam(Vector3(.242,.377,.2),Vector3(.13,.219,.52),.024,F),"stream")
				drum(.13,.218,.52,.148,.018,F)
			else: mark(egg(.173,.335,.53,.36,.293,.315,MILK),"pulse")
		"honey":
			for i in 3:
				for j in 3:
					var x=.012+i*.339
					var y=.187+j*.313
					beam(Vector3(x,y,-.712),Vector3(x,y,.206),.334,C)
					beam(Vector3(x,y,.205),Vector3(x,y,.244),.249,S)
					beam(Vector3(x,y,.244),Vector3(x,y,.26),.058,D)
			for i in 12: mark(egg(.297,.694,.383,.061,.04,.047,D if i%2 else A),"bee")
			pot(.855,.01,.642,1.07)
		"catch","fishdry","dry":
			if op=="catch": drum(.16,.007,-.137,1.214,.043,B)
			if op!="catch":
				for x in [-.249,1.02]: drum(x,.418,-.032,.043,.836,W)
			var net=group(.389,.776,-.057)
			if op=="catch": mark(net,"lift")
			for i in 11: box(-.606+i*.12,0,0,.032,.036,.573,S,net)
			for i in 5: box(0,.006,-.26+i*.13,1.367,.038,.025,W,net)
			for i in 5:
				if op=="dry":
					for j in 3: mark(egg(-.516+i*.25,.064,-.17+j*.17,.153,.096,.144,pigment,net),"layer")
				else:
					var x=-.481+.248*i
					mark(egg(x,-.152,.193,.136,.372,.101,"7aa6a6",net),"fish")
					box(x,-.326,.193,.156,.085,.065,B,net)
					egg(x,-.051,.222,.038,.032,.03,D,net)
			style="high"
		"rain","water","fuelwater","drink":
			for i in 22:
				var a=i*TAU/22
				box(.303+.58*cos(a),.233,.58*sin(a),.208,.451,.206,K).rotation.y=-a
			mark(drum(.303,.297,0,.532,.051,B),"pulse")
			if op=="rain":
				for j in 30: mark(box(.303+.48*cos(j*3.1),1.264,.5*sin(j*4.),.013,.118,.013,"88c9db"),"rain")
			else:
				rig=group(.04,.346,.059)
				pot(0,0,0,.928,rig)
				mark(rig,"lift")
		"light":
			drum(.126,.244,.081,.349,.468,W)
			drum(.126,.544,.081,.214,.124,C)
			drum(.126,.606,.081,.177,.022,D)
			mark(egg(.185,.724,.101,.116,.227,.111,"ffd250"),"fire")
			var light=OmniLight3D.new()
			add_child(light)
			light.position=Vector3(.213,.865,.171)
			light.light_color=Color("ffba57")
			light.omni_range=2.
			mark(light,"glow")
			pot(.858,.008,-.32,1.18)
	decorate104(key,title)
	if style in ["sickle","axe","hammer","stir","poker"]:
		tool=group(0,0,0)
		box(.13,0,0,.539,.039,.042,W,tool)
		if style=="axe" or style=="hammer": box(.319,-.065,0,.122,.179,.104,K,tool)
		elif style=="sickle":
			for i in 7:
				var a=PI*i/7.
				box(.268+.143*sin(a),0,.122*cos(a),.082,.027,.035,K,tool).rotation.y=a
		elif style=="stir": egg(.39,0,0,.133,.062,.069,W,tool)

func decorate104(_key,_title): pass

func transport():
	rig=group(0,0,0)
	if op=="sail":
		drum(0,-.002,0,1.784,.055,B)
		for j in 7: beam(Vector3(-.76,.113,-.57+.19*j),Vector3(.76,.113,-.57+.19*j),.173,W,rig)
		for x in [-.514,.514]: box(x,.198,0,.083,.079,1.23,S,rig)
		box(0,.35,0,.56,.326,.543,C,rig)
	elif op=="trade":
		for i in 2:
			var p=Props.new()
			rig.add_child(p)
			p.begin()
			p.beast(0)
			p.finish_prop()
			p.rotation.y=PI*.5
			p.scale=Vector3.ONE*1.93
			p.position.x=-.66+1.286*i
			for j in 4:
				var x=p.position.x+(-.241 if j<2 else .241)
				mark(box(x,.157,.146*(1 if j%2 else -1),.087,.312,.085,D,rig),"leg")
	else:
		cargo=Cart.new()
		rig.add_child(cargo)
		cargo.assemble("shop" if op=="transfer" or product=="Хлеб" else "bakery")
		cargo.rotation.y=-PI*.5
		cargo.position.x=.645
		cargo.scale=Vector3.ONE*1.681
		if product!="Хлеб":
			for j in 3:
				if product in ["Посуда","Сосуд","Кувшин","Светильник"]: pot(-.109,.372,-.232+j*.23,.626,rig)
				else: box(-.115,.412+j*.081,0,.414,.078,.548,pigment if j!=1 else F,rig)

func animate(t):
	var a=t*TAU
	var u=.5-.5*cos(a)
	if cargo:
		cargo.roll(a*2.,1.,1 if product=="Хлеб" else 0)
	if not actor:
		rig.position.x=-.59+1.18*u
		rig.position.y=.016*sin(a*3.)
		rig.rotation.y=PI*smoothstep(.45,.55,t)
		if op=="sail": rig.rotation.y=0.; rig.rotation.z=.035*sin(a)
	else:
		var wave=sin(2*a)
		var lift=.5+.5*wave
		var press=.5-.5*cos(2*a)
		var pivot=Vector3(-.133,.546+.093*wave,.214)
		match style:
			"axe","hammer": pivot=Vector3(-.303,.54+.418*press,.313)
			"sickle": pivot=Vector3(-.18,.36+.077*wave,.223+.276*cos(2*a))
			"stir": pivot=Vector3(-.124+.096*cos(a*2.),.842,.155+.157*wave)
			"poker": pivot=Vector3(-.185+.093*wave,.318,.46)
			"high": pivot=Vector3(-.197,.714+.196*wave,.049)
			"mill": pivot=Vector3(-.169+.091*wave,.693,.05+.154*cos(2*a))
			"pot": pivot=Vector3(-.047,.436+.145*lift,.108)
		if tool:
			tool.position=pivot
			tool.rotation.z=(-.23+1.42*press) if style in ["axe","hammer"] else (-.483 if style=="stir" else -.058)
		actor.pose(a,0.,-1.,0.,0.)
		actor.body.rotation.x=clampf((.94-pivot.y)*.697,0.,.48)
		for j in 2:
			var s=j*2-1
			var hand=actor.transform.affine_inverse()*(pivot+Vector3(0,0,s*.073))
			var shoulder=actor.body.transform*Vector3(.075*s,.111,0)
			var offset=hand-shoulder
			var normal=offset.normalized()
			var axis=Vector3(.55*s,-1.,.02)
			var elbow=(hand+shoulder)*.5+axis.slide(normal).normalized()*sqrt(maxf(.0001,.148*.148-offset.length_squared()*.25))
			actor.span(actor.arms[j][0],shoulder,elbow)
			actor.span(actor.arms[j][1],elbow,hand)
		if rig and op in ["spin","wick","mill","pot","weave","vessel"]: rig.rotation.y=a*(4. if op in ["spin","wick"] else 1.)
	for i in moving.size():
		var pair=moving[i]
		var p=pair[0]
		var q=fposmod(t+i*.379,1.)
		var b=q*TAU
		p.position=pair[2]
		p.scale=pair[3]
		p.rotation=pair[4]
		match pair[1]:
			"grow": p.scale.y=.12+.88*smoothstep(0.,.84,t); p.rotation.z=.09*sin(a+i)
			"cut": p.scale.y=.156+.844*(1.-smoothstep(.0,.17,t-.75*i/moving.size()))
			"seed": p.position.y+=.713*pow(1.-q,2.)
			"fall": p.position.y=maxf(.175,p.position.y-1.08*q*q)
			"fire": p.scale.y=.862+.375*sin(5*b); p.position.x+=.019*sin(7*b)
			"steam": p.position.y+=.67*q; p.position.x+=.109*sin(b); p.scale*=.02+sin(PI*q)
			"glow": p.light_energy=1.36+.236*sin(a*7)
			"fish": p.rotation.z=.164*sin(b)
			"bubble": p.position.y+=.022*sin(b*4.)
			"shuttle": p.position.x+=.46*sin(2*a)
			"place","layer": p.visible=t>.85*i/moving.size()
			"leg": p.rotation.z=.39*sin(a*3.+(PI if i%4 in [1,2] else 0.))
			"press": p.scale.y*=.783+.217*sin(b*2.); p.scale.x*=1.076-.076*sin(b*2.)
			"plunge": p.position.y-=.105*u
			"lid": p.position.y+=.214*u
			"stream": p.visible=u>.26
			"pulse": p.scale.y*=1.+.318*sin(a)
			"shear": p.scale*=1.-.167*u
			"nod": p.position.y+=.048*sin(a*2.)
			"lift": p.position.y+=.336*u
			"bee": p.position+=Vector3(.62*sin(2*b),.33*cos(3*b),.381*sin(b))
			"rain": p.position.y-=.95*fposmod(3*q,1.)
			"sweep": p.position.x+=.19*sin(a*2.)
			"turn": p.rotation.x=a*2.
			"foot": p.position.y+=.112*maxf(0.,sin(2.*a+i*PI))
			"chip": p.position+=Vector3(q*.23,.26*sin(PI*q),q*.316); p.visible=q<.859
