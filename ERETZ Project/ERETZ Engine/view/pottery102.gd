extends "res://view/workshop103.gd"
const Sim=preload("res://sim/pottery102.gd")
const MIX=Vector3(-1.02,.205,.16)
const WHEEL=Vector3(-.38,.185,.16)
const DRY=Vector3(.30,.22,.16)
const OVEN=Vector3(.98,.31,.13)
const OUT=Vector3(.67,.22,1.08)
const CART=Vector3(0,.11,1.58)
var kind="pottery"
var master
var helper
var disc
var lump
var tray
var turned
var load_tray
var stock_nodes={}
var flames=[]
var smoke=[]
var light
var batch=""
var door
var hand_log
var carried=""
var heads=[]
func build_site(_k,_land):
	position.y+=.062
	# Каменная подошва и открытый двор
	box(0,-.146,0,2.96,.26,2.96,"87725b")
	box(0,-.026,0,2.94,.052,2.94,"c9a673")
	for i in 12:
		for z in [-1.43,1.43]:
			box(-1.32+i*.24,-.05,z,.231,.115,.11,["b19978","e3c99a",S][i%3])
	for i in 48:
		var x=1.35*cos(i*4.4)*sin(i+.4)
		egg(x,.003,1.34*sin(i*6.9),.036,.009,.023,"a68759")
	# Склад под плоской крышей
	box(-.44,.415,-1.04,1.94,.83,.78,"d6a470")
	for i in 10:
		box(-1.31+.192*i,.08,-.633,.185,.16,.082,"a98869" if i%2 else S)
		drum(-1.32+i*.196,.82,-.648,.042,.24,W).rotation.x=PI*.5
	box(-.44,.9,-1.04,2.04,.124,.88,"eed3a0")
	box(-.44,.982,-1.407,2.04,.084,.115,S)
	for x in [-1.38,.5]:
		box(x,.98,-1.04,.097,.087,.77,S)
	box(-.98,.321,-.637,.42,.642,.048,D)
	for i in 6: box(-1.15+.068*i,.31,-.606,.059,.62,.036,W)
	for y in [.13,.49,.655]: box(-.98,y,-.581,.482,.048,.059,"5c392b")
	for x in [-.38,.195]:
		box(x,.49,-.64,.317,.276,.062,D)
		for j in 4: box(x-.116+.079*j,.49,-.594,.022,.29,.03,W)
		box(x,.341,-.582,.4,.058,.11,F)
	# Тканевый навес над задней частью рабочего места
	for x in [-1.38,.48]:
		drum(x,.416,-.18,.036,.84,W)
		for y in [.08,.765]: drum(x,y,-.18,.047,.05,A)
	beam(Vector3(-1.45,.805,-.18),Vector3(.55,.805,-.18),.059,W)
	for i in 17:
		var x=-1.35+i*.112
		var c=[B,B,"235a62",F][i%4]
		box(x,.874,-.431,.113,.033,.578,c).rotation.x=.205
		box(x,.769,-.153,.111,.089,.03,c)
		egg(x,.727,-.153,.11,.066,.03,c)
	for i in 6: pot(-1.23+i*.252,.96,-.92,.42+.13*sin(i))
	for i in 3:
		for j in 6-i:
			drum(-1.29+.089*j+.045*i,.052+.076*i,1.12,.046,.43,W).rotation.x=PI*.5
			drum(-1.29+.089*j+.045*i,.052+.076*i,1.34,.035,.012,S).rotation.x=PI*.5
	for x in [-1.41,1.405]:
		box(x,.098,.23,.094,.196,2.34,S)
		for j in 9: box(x,.217,-.8+j*.248,.117,.059,.237,"b47a54")
	# Вода, глина, круг
	drum(-1.208,.11,.641,.14,.22,"9b5030")
	drum(-1.208,.221,.641,.12,.01,"449598")
	drum(MIX.x,.09,MIX.z,.212,.18,"935437")
	drum(MIX.x,.179,MIX.z,.192,.017,"85503d")
	lump=egg(MIX.x,.201,MIX.z,.284,.107,.294,"9a5c42")
	drum(WHEEL.x,.086,.16,.058,.172,D)
	drum(WHEEL.x,.049,.16,.174,.05,W)
	disc=group(WHEEL.x,.16,.16)
	drum(0,0,0,.184,.049,"6b4027",disc)
	drum(0,.022,0,.175,.009,S,disc)
	for i in 6: drum(.148*cos(i*PI/3),.027,.148*sin(i*PI/3),.015,.004,D,disc)
	bench(DRY,.58,.355)
	bench(OUT,.85,.348)
	for i in 4:
		var k=Sim.GOODS[i]
		var node=group(.378+i*.191,.221,1.08)
		vessel(node,k,true)
		stock_nodes[k]=node
	# Двухъярусная печь, топка и съёмная заслонка
	for j in 11:
		var r=.386-.004*maxi(0,j-3)**2
		drum(.98,.043+.077*j,-.275,r,.081,["b5603a","c47747","bc6a3f"][j%3])
		for i in 12:
			var a=i*TAU/12.+(j%2)*.25
			beam(Vector3(.98+r*.964*sin(a),.016+.077*j,-.275+r*.964*cos(a)),Vector3(.98+r*.964*sin(a),.075+.077*j,-.275+r*.964*cos(a)),.012,"995132")
	drum(.98,.88,-.275,.164,.108,S)
	drum(.98,.937,-.275,.121,.014,D)
	for y in [.145,.414]:
		box(.98,y,.106,.318,.199,.048,"381f1b")
		for i in 9:
			var a=PI*i/8.
			box(.98+.17*cos(a),y+.068+.146*sin(a),.123,.071,.06,.07,S).rotation.z=a
	door=box(.98,.447,.165,.31,.279,.034,"83432c")
	for i in 7: flames.append(egg(.871+i*.036,.127,.149,.055,.145,.055,"ffb721" if i%2 else "ff6021"))
	for i in 8: smoke.append(egg(.98,.95,-.275,.1,.1,.1,"aaa197"))
	light=OmniLight3D.new()
	add_child(light)
	light.position=Vector3(.98,.159,.245)
	light.light_color=Color("ff7c29")
	light.omni_range=.92
	for c in [Props.RED,Props.REED]:
		var p=Carrier.new()
		add_child(p)
		p.build(c)
		p.jug.hide()
		p.scale=Vector3.ONE*1.19
		for s in [-1,1]: egg(0,0,0,.057,.055,.057,"bc7950",p)
		heads.append(p)
	master=heads[0]
	helper=heads[1]
	hand_log=drum(0,0,0,.026,.27,W)
	hand_log.rotation.x=PI*.5
	tray=group(0,0,0)
	turned=group(0,0,0)
	load_tray=group(0,0,0)
	compact()

func compact():
	# Статичные детали двора группируются по материалу и геометрии.
	var sets={}
	for p in get_children():
		if not p is MeshInstance3D or p in flames or p in smoke or p in [lump,door,hand_log]: continue
		var key=[p.mesh,p.material_override]
		if not sets.has(key): sets[key]=[]
		sets[key].append(p)
	for key in sets:
		var nodes=sets[key]
		if nodes.size()<3: continue
		var inst=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=key[0]
		mm.instance_count=nodes.size()
		for i in nodes.size():
			mm.set_instance_transform(i,nodes[i].transform)
			nodes[i].free()
		inst.multimesh=mm
		inst.material_override=key[1]
		add_child(inst)

func vessel(parent,k,fired):
	var node=Node3D.new()
	parent.add_child(node)
	var c=R if fired else "a6694d"
	if k in ["Кувшин","Сосуд"]:
		pot(0,0,0,.46 if k=="Кувшин" else .58,node)
		if k=="Сосуд": node.scale.x=.81
	elif k=="Посуда":
		for i in 4: drum(0,.012+.021*i,0,.057+.012*i,.023,c,node)
		drum(0,.087,0,.079,.006,D,node)
	else:
		egg(0,.038,0,.177,.074,.145,c,node)
		egg(.075,.047,0,.103,.046,.073,C,node)
		drum(0,.074,0,.044,.012,D,node)
	if not fired:
		for child in node.get_children(): child.material_override=material(c)
	return node

func bundle(node,k,n,fired):
	for ch in node.get_children(): ch.free()
	if n>1: box(0,.009,0,.4,.018,.266,W,node)
	for i in n:
		var a=vessel(node,k,fired)
		if n>1:
			a.scale*=.72
			a.position=Vector3((i%3-mini(2,n-1)*.5)*.13,.018,(i/3-.5*int(n>3))*.127)
func animate_site(b,_month,_elapsed):
	var t=b.processing
	var time=b.clock102
	var on=b.batch!=""
	var fire=on and t>=14. and t<17.5
	var wave=sin(time*11.)
	var loading=b.has("loading102")
	var load_u=b.loading102.time/Sim.LOAD if loading else 0.
	master.visible=b.workers>=1
	helper.visible=b.workers>=2
	disc.rotation.y=clampf(t-4.,0.,4.)*TAU*2.
	lump.visible=on and t<2.5 or b.stores.get("Глина",0)>0
	lump.scale=Vector3(.274,.099+.039*wave*int(on and t<2.5),.27)
	door.visible=not on or t<12. or (t>=14. and t<19.)
	light.visible=fire
	light.light_energy=1.28+.28*wave
	for i in flames.size():
		flames[i].visible=fire
		flames[i].scale.y=.139+.091*sin(29.*time+i*9.)
	for i in smoke.size():
		var u=fposmod(time*.66+i*.125,1.)
		var n=smoke[i]
		n.visible=fire
		n.position=Vector3(.98+.22*u+.039*sin(i+time*3.),.97+.82*u,-.275+.086*sin(i+time))
		n.scale=Vector3.ONE*(.05+.145*sin(PI*u))
	for k in stock_nodes: stock_nodes[k].visible=b.bin96.get(k,0)>0
	var v=WHEEL
	tray.visible=on and (t<14. or t>=19.)
	var count=preload("res://sim/craft96.gd").BOOK[b.batch][1] if on else 0
	var key=b.batch+str(t>=14.)
	var board=WHEEL+Vector3(0,.014,.24)
	var turn=clampf((t-4.)*.25,0.,1.)*count
	if on and batch!=key:
		batch=key
		bundle(tray,b.batch,count,t>=14.)
		bundle(turned,b.batch,1,false)
	turned.visible=on and t<8.
	turned.rotation.y=disc.rotation.y
	turned.scale=Vector3.ONE
	for i in count:
		var part=tray.get_child(i+1)
		part.visible=t>=8. or turn>=i+.995
	if on: tray.get_child(0).visible=t>=4.
	tray.scale=Vector3.ONE
	tray.rotation.y=0.
	if on:
		if t<4.:
			v=carry(MIX,WHEEL,clampf((t-2.5)/1.5,0.,1.))
			turned.scale=Vector3(1.,.22,1.)
			turned.position=v
		elif t<8.:
			var cycle=fposmod(turn,1.)
			var dest=board+tray.get_child(mini(count,1+floori(turn))).position
			var lift=smoothstep(.69,1.,cycle)
			turned.scale=Vector3(1.,.22+.78*smoothstep(0.,.65,cycle),1.)*lerpf(1.,.72,lift)
			turned.position=WHEEL.lerp(dest,lift)+Vector3.UP*.09*sin(PI*lift)
			v=board
		elif t<10.: v=carry(board,DRY,(t-8.)*.5)
		elif t<12.: v=DRY
		elif t<14.: v=carry(DRY,OVEN,(t-12.)*.5)
		elif t>=19.: v=carry(OVEN,OUT,(t-19.)*.5)
	tray.position=v
	var a=Vector3(-.38 if on else -1.02,0,-.119)
	var hand=a+Vector3(0,.226,.192)
	var walk=0.
	var lean=.075
	var span=.077
	if on and t<8.:
		a.x=turned.position.x
		hand=turned.position+Vector3(0,.035,0)
		if t<2.5:
			hand+=Vector3(.036*cos(11*t),wave*.047,.032*wave)
			lean=.32+.12*wave
		elif t<4.: walk=1.
		else:
			hand.y+=.115*turned.scale.y*(.68+.32*sin(t*6.))
			span=.063+.012*sin(t*6.)
			lean=.19+.062*wave
	if on and t>=19.:
		walk=1.
		a.x=lerpf(-.38,-1.02,smoothstep(19.,21.,t))
		hand=a+Vector3(0,.226,.192)
	pose_worker(master,a,hand,walk,time*13.,span,lean)
	var p=Vector3(lerpf(.30,-.38,smoothstep(6.7,8.,t)),0,.46+.24*smoothstep(6.7,8.,t))
	var goal=p+Vector3(0,.21,-.168)
	walk=1. if t>6.7 and t<8. else 0.
	span=.09
	hand_log.visible=fire
	if on and t>=8.:
		p=Vector3(v.x,0,v.z+.314)
		walk=1.
		goal=v+Vector3.UP*.041
		span=.132
		if t>=10. and t<12.:
			walk=0.
			goal.x+=.076*sin(t*5.)
			goal.y+=.067+.023*wave
		if t>=14. and t<19.:
			p=Vector3(.98,0,.532)
			walk=0.
			goal=Vector3(.98,.155,.294+.067*sin(time*6.)) if fire else Vector3(.98,.26,.315)
			hand_log.position=goal
			span=.038
		if t>=19.:
			var u=smoothstep(19.,21.,t)
			p=Vector3(.98-.31*u-.31*sin(u*PI),0,.45+.32*u)
	load_tray.visible=loading
	if loading:
		var k=b.loading102.k
		var n=mini(b.bin96[k],b.loading102.get("qty",1))
		if carried!=k+str(n):
			carried=k+str(n)
			bundle(load_tray,k,n,true)
		var start=stock_nodes[k].position
		var u=smoothstep(.2,.91,load_u)
		var approach=smoothstep(0.,.2,load_u)
		load_tray.position=carry(start,CART,clampf((load_u-.2)/.8,0.,1.))
		stock_nodes[k].visible=b.bin96[k]>n
		p=p.lerp(Vector3(start.x*(1.-u),0,.784+.493*u),approach)
		goal=goal.lerp(load_tray.position+Vector3.UP*.052,approach)
		walk=1.
		span=.109 if n>1 else .068
		hand_log.hide()
	pose_worker(helper,p,goal,walk,time*13.,span,.285+.095*wave if fire else .19)

