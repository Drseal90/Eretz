extends "res://view/workshop103.gd"
const Sim=preload("res://sim/weaver103.gd")
const BLUE="244967"
const ROSE="b93837"
const HONEY="efa943"
const WOOL="fff3da"
const TABLE=Vector3(.56,.222,.825)
const GATE=Vector3(0,.126,1.58)
const SPIN=Vector3(-.22,.298,.05)
const FRAME=Vector3(.67,.59,-.31)
var kind="weaver"
var spinner
var weaver
var wool
var card
var spindle
var skein
var warp
var shuttle
var bar
var fabric
var folding
var parcel
var bundles={}
var drops=[]
var thread
var needle
var raw
var packed=""
func worker103(c):
	var p=Carrier.new()
	add_child(p)
	p.build(c)
	p.jug.hide()
	p.scale=Vector3.ONE*1.23
	for s in [-1,1]: egg(0,0,0,.057,.055,.057,"bf825d",p)
	return p

func bale(node,k):
	var tone={"Пряжа":WOOL,"Фитиль":S,"Накидка":ROSE,"Ткань":BLUE}[k]
	if k in ["Пряжа","Фитиль"]:
		for i in 3:
			egg(-.058+i*.058,.05,0,.078,.095,.163,tone,node)
			box(-.058+i*.058,.05,0,.079,.096,.022,W,node)
	else:
		for i in 3: box(0,.022+.034*i,0,.221,.033,.164,tone if i!=1 else F,node)
		for s in [-1,1]: box(s*.069,.054,0,.018,.113,.17,HONEY,node)
		box(0,.056,0,.224,.113,.012,S,node)

func rug(x,y,z,w,h,tone,parent=null):
	box(x,y-h*.5,z,w,h,.019,tone,parent)
	for s in [-1,1]:
		box(x+s*w*.43,y-h*.5,z+.012,.017,h,.009,F,parent)
		for j in 2: box(x,y-h*(.5+s*(.32+.06*j)),z+.013,w,.014,.007,HONEY if j else F,parent)
	for i in 3:
		var a=box(x+(i-1)*w*.235,y-h*.5,z+.016,w*.143,w*.143,.008,F,parent)
		a.rotation.z=PI*.25
		box(a.position.x,a.position.y,z+.022,w*.082,w*.082,.007,ROSE,parent).rotation.z=PI*.25
	for i in 11: box(x+w*(i/10.-.5),y-h-.037,z,.01,.075,.012,F,parent)

func bin_at(x,z,tint):
	drum(x,.102,z,.167,.201,"ac672e")
	for i in 6: drum(x,.024+.034*i,z,.173,.014,S if i%2 else "df9a45")
	for i in 12:
		var a=TAU*i/12.
		drum(x+.17*cos(a),.103,z+.17*sin(a),.009,.21,W)
	for i in 8:
		var c=tint if tint!=A else [ROSE,BLUE,A][i%3]
		egg(x+.093*cos(i*2.4),.209+.052*sin(i*1.6),z+.083*sin(i*2.4),.116,.125,.119,c)

func build_site(_k,_land):
	position.y+=.062
	box(0,-.135,0,2.96,.25,2.96,"897059")
	box(0,-.024,0,2.94,.048,2.94,"d8b786")
	for i in 12:
		for s in [-1,1]:
			box(1.409*s,.099,-1.31+i*.236,.122,.204,.227,[S,"cda476","bd946c"][i%3])
			box(-1.31+i*.236,-.045,1.41*s,.224,.105,.122,S)
	box(0,.44,-1.075,2.789,.88,.69,"cea278")
	box(0,.925,-1.075,2.87,.103,.775,"f1d39f")
	for i in 14:
		box(-1.301+i*.20,.093,-.708,.193,.185,.077,S if i%2 else "bb8c60")
		drum(-1.301+i*.20,.843,-.723,.042,.216,W).rotation.x=PI*.5
		box(-1.30+i*.2,1.015,-1.397,.194,.099,.12,S)
	box(-1.038,.333,-.718,.424,.666,.06,D)
	for i in 6: box(-1.216+i*.07,.328,-.683,.06,.65,.025,W)
	box(-1.035,.673,-.659,.51,.059,.097,D)
	for x in [-1.32,1.31]:
		drum(x,.48,-.137,.039,.96,W)
		for y in [.08,.87]: drum(x,y,-.137,.05,.081,S)
	beam(Vector3(-1.407,.936,-.14),Vector3(1.406,.936,-.14),.072,D)
	for i in 36:
		var x=-1.351+i*.077
		beam(Vector3(x,1.,-.838),Vector3(x,.955,-.115+.026*sin(i)),.078,"cd883d" if i%3==0 else "e2b35f")
	for i in 17:
		var x=-1.262+i*.158
		box(x,.887,-.092,.157,.103,.032,[ROSE,ROSE,F,ROSE][i%4])
		box(x,.848,-.073,.153,.013,.006,HONEY)
	rug(-.529,.738,-.683,.364,.428,BLUE)
	rug(-.093,.738,-.683,.364,.428,ROSE)
	bin_at(-1.14,.072,WOOL)
	bin_at(-1.127,.967,A)
	pot(-1.075,0,.574,.63)
	pot(-1.218,0,1.304,.43)
	raw=group(-1.13,.24,.07)
	for i in 6: egg(.073*sin(i),.026+.04*cos(i*2.),.076*cos(i),.118,.12,.118,WOOL,raw)
	drum(-.703,.096,.06,.182,.192,W)
	for y in [.036,.165]: drum(-.703,y,.06,.189,.019,"c48b49")
	drum(-.703,.194,.06,.167,.009,"55b9c8")
	for i in 6: drops.append(egg(0,0,0,.023,.032,.023,"9be5ed"))
	bench(Vector3(-.233,.212,.058),.448,.307)
	bench(TABLE,.913,.389)
	for x in [.174,1.156]:
		drum(x,.359,-.372,.028,.718,W)
		drum(x,.594,-.372,.035,.052,S)
	beam(Vector3(.103,.661,-.366),Vector3(1.224,.661,-.366),.058,W)
	warp=group(.67,.632,-.351)
	for i in 29:
		var x=(i-14)*.029
		box(x,-.224,0,.009,.45,.008,F,warp)
		if i%3==0:
			beam(Vector3(x,-.445,0),Vector3(x,-.494,0),.011,W,warp)
			egg(x,-.527,0,.051,.079,.052,C,warp)
	fabric=group(.67,.625,-.329)
	rug(0,0,0,.814,.402,BLUE,fabric)
	bar=box(.67,.453,-.294,.914,.029,.027,W)
	shuttle=egg(0,0,0,.19,.042,.052,HONEY)
	card=group(0,0,0)
	box(0,0,0,.161,.028,.084,W,card)
	for j in 8: box(-.072+.02*j,-.026,0,.006,.045,.013,S,card)
	wool=group(0,0,0)
	for j in 6: egg(.054*sin(j),.02*cos(j*3.),.041*cos(j),.113,.083,.098,WOOL,wool)
	spindle=group(0,0,0)
	drum(0,0,0,.012,.232,W,spindle)
	drum(0,-.068,0,.059,.021,C,spindle)
	egg(.018,0,0,.061,.109,.062,F,spindle)
	thread=box(0,0,0,.006,.13,.006,F)
	skein=group(0,0,0)
	bale(skein,"Пряжа")
	folding=group(0,0,0)
	bale(folding,"Ткань")
	needle=box(0,0,0,.015,.093,.015,HONEY)
	for i in 4:
		var k=Sim.GOODS[i]
		bundles[k]=group(-.126-i*.234,.014,1.186)
		bale(bundles[k],k)
	parcel=group(0,0,0)
	spinner=worker103(Props.REED)
	weaver=worker103(Props.RED)
	batch_static(drops+[bar,shuttle,thread,needle])
	for part in [raw,warp,fabric,card,wool,spindle,skein,folding]+bundles.values():
		batch_static([],part)
func animate_site(b,_month,_elapsed):
	var t=b.processing
	var k=b.batch
	var active=k!=""
	var ph=Sim.phase(t,k) if active else -1
	var wave=sin(t*13.)
	var loading=b.has("loading102")
	spinner.visible=b.workers>0
	weaver.visible=b.workers>1
	raw.visible=b.stores.get("Руно",0)>0
	var wash=Vector3(-.703,.211,.06)
	var comb=Vector3(-.23,.246,.06)
	var v=Vector3(-1.14,.27,.072)
	var walk=0.
	if ph==0:
		v.y+=.036*wave
		v=carry(v,wash,smoothstep(.9,1.6,t))
		walk=smoothstep(.8,1.2,t)
	elif ph==1: v=wash+Vector3(0,.038*wave,.032*cos(t*13.))
	elif ph==2:
		var u=(t-3.6)/1.6
		v=carry(wash,comb,u)+Vector3.UP*(.103+.025*wave)*sin(u*PI)
		walk=1.
	elif ph==3: v=comb+Vector3(.025*wave,0,0)
	else: v=SPIN
	wool.visible=ph>=0 and ph<=4
	wool.position=v
	wool.scale=Vector3.ONE*(1.-.88*smoothstep(7.5,10.5,t))
	for i in drops.size():
		var u=fposmod(t*2.+i*.167,1.)
		drops[i].visible=ph==1 or ph==2
		drops[i].position=v+Vector3(.119*cos(i),.122*sin(PI*u)-u*.084,.1*sin(i))
	card.visible=ph==3
	card.position=v+Vector3(.056*wave,.056,0)
	spindle.visible=ph==4 or ph==5
	spindle.position=SPIN+Vector3(.085,.013+.046*sin(t*6.),.062)
	spindle.rotation.y=t*16.
	thread.visible=spindle.visible
	thread.position=spindle.position+Vector3.UP*.109
	skein.visible=ph==5 or ph==6 or ph==11
	skein.position=carry(SPIN,Vector3(.23,.338,-.063),smoothstep(10.5,12.,t))
	skein.scale=Vector3.ONE*maxf(.05,smoothstep(10.5,11.75,t))
	var a=Vector3(v.x,0,-.208)
	var hand=v+Vector3.UP*.042
	if ph==3: hand=card.position
	if ph==4: hand=spindle.position+Vector3.UP*.062
	if ph==5:
		hand=skein.position
		a.x=hand.x
		walk=1.
	if ph<0 or ph>=6:
		a.x=-.22+.45*(1.-smoothstep(12.,13.,t)) if active else -.22
		hand=a+Vector3(0,.254,.194)
		walk=1. if ph==6 and t<13. else 0.
	pose_worker(spinner,a,hand,walk,t*14.,.069,.192+.084*wave if ph in [0,1,3] else .09)
	var weave=ph==7
	var u=smoothstep(14.,19.,t)
	var loom=ph in [6,7,8]
	warp.scale.x=maxf(.015,smoothstep(12.,14.,t)) if ph==6 else 1.
	warp.rotation.x=.108*wave if weave else 0.
	fabric.visible=ph in [7,8]
	fabric.scale.y=maxf(.03,u)
	fabric.position=FRAME+Vector3.UP*.035
	fabric.position.z=-.329
	bar.position.y=.58-.368*u+.035*wave if loom else .362
	shuttle.visible=weave
	shuttle.position=Vector3(.67+.359*sin((t-14.)*TAU),bar.position.y-.029,-.243)
	var p=Vector3(.595,0,.065)
	if not active:
		p=Vector3(-.126,0,.905)
	var goal=p+Vector3(0,.31,-.203) if active else p+Vector3(0,.22,.177)
	walk=0.
	if ph==5:
		p.x=lerpf(.595,.322,smoothstep(10.5,12.,t))
		goal=p+Vector3(-.09,.344,-.163)
	elif ph==6:
		p.x=lerpf(.322,.67,smoothstep(12.,14.,t))
		goal=Vector3(p.x,.347+.147*sin((t-12.)*PI),-.226)
		walk=1.
	elif weave:
		p.x=.67+.245*sin((t-14.)*TAU)
		goal=shuttle.position
		walk=.52
	elif ph==8:
		var s=smoothstep(19.,20.5,t)
		fabric.position=carry(Vector3(.67,.625,-.329),TABLE+Vector3.UP*.099,s)
		fabric.scale=Vector3(1.-.56*s,1.-.8*s,1.)
		fabric.rotation.x=-PI*.5*s
		p=Vector3(.67-.397*sin(s*PI)-.11*s,0,.065+.463*s)
		goal=fabric.position-Vector3.UP*.083
		walk=1.
	else: fabric.rotation.x=0.
	if ph!=8: fabric.scale.x=1.
	if ph in [9,12,11]:
		var z=clampf((t-(12. if ph==11 else 20.5))/.75,0.,1.) if ph==11 else 1.
		p=p.lerp(Vector3(.56,0,.528),z)
		goal=TABLE+Vector3(.092*wave,.104+.029*sin(19.*t),0.)
		if ph==11:
			skein.position=skein.position.lerp(goal,z)
			goal=skein.position
	needle.visible=ph==12
	needle.position=goal
	folding.visible=ph in [9,12]
	folding.position=TABLE
	folding.scale=Vector3(1.62-.63*smoothstep(Sim.duration(k)-3.5,Sim.duration(k)-2.,t),1.,1.24)
	for item in bundles: bundles[item].visible=b.bin96.get(item,0)>0
	parcel.visible=loading or ph==10
	if parcel.visible:
		var item=b.loading102.k if loading else k
		if packed!=item:
			packed=item
			for child in parcel.get_children(): child.free()
			bale(parcel,item)
		var start=bundles[item].position+Vector3.UP*.008
		if loading:
			var s=b.loading102.time/Sim.Pottery.LOAD
			var approach=smoothstep(0.,.36,s)
			var move=smoothstep(.36,1.,s)
			parcel.position=carry(start,GATE,move)+Vector3.UP*(.129*sin(PI*move))
			bundles[item].visible=b.bin96[item]>b.loading102.qty or s<.36
			parcel.visible=s>=.36
			p=p.lerp(Vector3(start.x*(1.-move),0,.923+.358*move),approach)
			goal=goal.lerp(parcel.position+Vector3.UP*.058,approach)
		else:
			var s=clampf((t-Sim.duration(k)+2.)*.5,0.,1.)
			var origin=Vector3(.23,.338,-.063) if k=="Пряжа" else TABLE
			parcel.position=carry(origin,start,s)
			p=parcel.position-Vector3(.142*sin(PI*s),0,.276)
			p.y=0.
			goal=parcel.position+Vector3.UP*.058
		walk=1.
	pose_worker(weaver,p,goal,walk,t*13.+(b.loading102.time*14. if loading else 0.),.088,.28 if goal.y<.24 else .084)

