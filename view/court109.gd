extends "res://view/stage99.gd"

var leader
var canopy=[]
var scroll
var pointer
var worship=false
var traces=[]
var pens=[]
var glow=[]

var category=0
func build(prayer,kind=0):
	category=kind
	worship=prayer
	box(0,-.04,0,1.97,.22,1.97,S)
	for row in 4:
		for col in 4:
			box(-.735+col*.49,.076,-.735+row*.49,.48,.035,.48,F if (col+row)%3 else "edd3a1")
	box(0,.54,-.86,1.93,1.,.2,S)
	for side in [-1,1]:
		box(.88*side,.24,0,.14,.31,1.76,S)
		box(.88*side,.41,0,.17,.06,1.76,F)
	if category>=6:
		build_public()
		return
	if category>=4:
		build_leisure()
		return
	if category==3:
		for x in [-.76,.76]:
			box(x,.64,-.76,.4,1.24,.42,S)
			for dx in [-.13,.13]: box(x+dx,1.34,-.76,.13,.21,.41,F)
			drum(x,.59,.72,.061,1.05,W)
			box(x,.95,.74,.26,.37,.02,RED)
			box(x,.96,.756,.04,.34,.01,A)
			for z in [-.39,-.13,.13]: drum(x,.46,z,.026,.86,D)
		box(0,.55,-.73,.58,.91,.06,W)
		for x in [-.18,0,.18]: box(x,.55,-.688,.034,.88,.035,S)
		leader=preload("res://view/citizen109.gd").new()
		add_child(leader)
		leader.dress(6,3)
		leader.scale=Vector3.ONE*1.25
		pointer=leader.link(leader.P.WOOD,.013)
		return
	if prayer:
		for n in 3: box(0,.13+n*.08,-.22-n*.12,1.42,.08,1.4-n*.24,F)
		box(0,.78,-.69,1.66,1.26,.25,"edd4a7")
		box(0,.82,-.549,.67,.98,.05,RED)
		for x in [-.25,.25]: box(x,.82,-.51,.03,.98,.03,A)
		for x in [-.62,.62]:
			drum(x,.88,.17,.085,1.06,F)
			for y in [.37,1.34]:
				box(x,y,.17,.245,.1,.245,S)
				drum(x,y+.06,.17,.12,.04,A)
			drum(x,.31,.72,.052,.43,W)
			drum(x,.52,.72,.112,.085,A)
			glow.append(egg(x,.62,.72,.082,.183,.082,"ff8c28"))
		box(0,1.46,-.22,1.96,.14,1.39,F)
		box(0,1.55,-.22,1.98,.06,1.41,RED)
		for i in 9: box((i-4)*.207,1.625,-.22,.16,.1,1.24,S)
		box(0,1.42,.5,.52,.24,.05,RED)
		for i in 3: drum(.099*(i-1),1.435,.54,.019,.14 if i==1 else .09,A)
	else:
		for x in [-.77,.77]:
			drum(x,.64,.05,.045,1.12,W)
			beam(Vector3(x,1.17,.18),Vector3(x,1.32,-.92),.08,W)
		for i in 11:
			var cloth=("384c92" if category==2 else B) if i%2==0 else F
			box((i-5)*.166,1.26,-.37,.17,.045,1.13,cloth).rotation.x=.14
			box((i-5)*.166,1.117,.19,.17,.126,.04,cloth)
		box(0,.78,-.745,1.1,.48,.06,W)
		# Группы счётных палочек на доске.
		for i in 3:
			for j in i+1:
				box(-.37+.32*i+.068*j,.785,-.705,.022,.164,.012,F).rotation.z=-.12
			box(-.37+.355*i,.675,-.704,.12+.06*i,.012,.012,S)
		for z in [-.12,.52]:
			for x in [-.43,.43]:
				box(x,.173,z,.56,.158,.18,W)
				box(x,.27,z,.63,.05,.26,C)
				box(x,.30,z,.24,.018,.166,F).rotation.y=x*.35
				for side in [-1,1]: beam(Vector3(x+.118*side,.315,z-.096),Vector3(x+.118*side,.315,z+.096),.043,F)
		pot(.69,.09,-.47,.79)

	if category==2:
		box(0,1.42,-.84,1.97,.34,.21,F)
		box(0,1.6,-.84,2.,.08,.26,A)
		for x in [-.68,.68]:
			drum(x,.68,-.56,.078,1.22,F)
			drum(x,1.17,-.56,.12,.08,A)
		for i in 5:
			box((i-2)*.18,1.43,-.713,.12,.22,.06,"384c92")
			drum((i-2)*.18,1.43,-.666,.025,.14,A)
	for part in get_children():
		if part.position.y>=1.1: canopy.append(part)
	leader=preload("res://view/citizen109.gd").new()
	add_child(leader)
	leader.dress(5 if prayer else 4,7)
	leader.scale=Vector3.ONE*1.21
	if prayer:
		leader.position=Vector3(0,.332,-.24)
		scroll=group(0,.644,.015)
		box(0,0,0,.32,.014,.18,F,scroll)
		for i in 4: box(0,.009,i*.032-.049,.205-i*.013,.004,.008,W,scroll)
		for side in [-1,1]:
			beam(Vector3(side*.15,0,-.123),Vector3(side*.15,0,.123),.048,S,scroll)
		box(0,.484,.016,.09,.303,.08,W)
		box(0,.624,.016,.35,.02,.19,W)
	else:
		leader.position=Vector3(-.13,.095,-.467)
		pointer=leader.link(leader.P.WOOD,.009)
		for i in 4:
			var group_marks=group([-.43,.43][i%2],.313,-.12+.64*(i/2))
			for j in 3: box(0,0,.032*j,.128,.004,.009,W,group_marks)
			traces.append(group_marks)
			var pen=leader.link(leader.P.WOOD,.006)
			pen.reparent(self,false)
			pens.append(pen)

func conduct(site,t,clock,nearby):
	for part in canopy: part.visible=not nearby
	leader.visible=site.worker>=0
	for flame in glow: flame.scale.y=.135+.035*sin(clock*14.+flame.position.x)
	for pen in pens: pen.hide()
	for marks in traces:
		for line in marks.get_children(): line.hide()
	if category>=6:
		if leader.visible:
			leader.stride(0.,0.)
			leader.body.rotation.x=.12*sin(t*PI)
			leader.gesture(1,Vector3(.13,.24+.17*sin(t*PI),.19))
		return
	if category>=4:
		host_evening(site,t,clock)
		return
	if not leader.visible: return
	if category==3:
		leader.position=Vector3(.52*sin(clock*1.1),.1,.18)
		leader.rotation.y=1.35*tanh(4.*cos(clock*1.1))
		leader.stride(clock*8.,absf(cos(clock*1.1)))
		var grip=leader.gesture(1,Vector3(.12,.23,.145))
		leader.span(pointer,grip-Vector3.UP*.2,grip+Vector3.UP*.55)
		return
	leader.stride(0.,0.)
	var active=t>0. and t<1.
	var beat=sin(clock*3.)
	var read_text=smoothstep(.12,.28,t)*(1.-smoothstep(.43,.57,t))
	var raise_arms=smoothstep(.44,.65,t)*(1.-smoothstep(.78,.9,t))
	var bow=smoothstep(.72,.81,t)*(1.-smoothstep(.84,.94,t))
	if worship:
		leader.body.rotation.x=.08+.29*read_text+.47*bow+.025*beat
		scroll.rotation.x=.16*read_text
		for i in 2:
			var side=2*i-1
			leader.gesture(i,Vector3(side*(.128+.047*raise_arms),.257+.173*raise_arms,.148-.052*raise_arms))
	else:
		var turn=smoothstep(.12,.24,t)*(1.-smoothstep(.43,.55,t))
		leader.rotation.y=-2.34*turn+.28*raise_arms
		leader.body.rotation.x=.075+.17*raise_arms+.026*beat
		var hand=leader.gesture(1,Vector3(.12,.153+.216*turn+.17*raise_arms,.055+.115*turn))
		leader.gesture(0,Vector3(-.14,.17+.187*raise_arms,.085+.067*raise_arms))
		var tip=Vector3(.17,.024,.067)
		if active:
			var board=leader.to_local(to_global(Vector3(-.05+.30*sin(t*25.),.795+.06*cos(t*31.),-.695)))
			tip=tip.lerp(board,turn)
		leader.span(pointer,hand,tip)

func participate(person,v,t,gate):
	var n=v.seat
	var enter=smoothstep(0.,.18,t)
	var leave=smoothstep(.85,1.,t)
	var inside=enter-leave
	var dest=Vector3((n%3-1)*.32,.177 if n<3 else .096,.36+.377*(n/3)) if worship else Vector3(-.43 if n%2==0 else .43,.098,.096+.64*(n/2))
	if category>=4: dest=Vector3(-.44 if n%2==0 else .44,.098,.07+.55*(n/2))
	var p=to_local(gate)
	var aisle=Vector3(.02*signf(dest.x),dest.y,dest.z)
	var target=p.lerp(aisle,minf(1.,inside*1.6)).lerp(dest,smoothstep(.55,1.,inside))
	person.position=to_global(target)
	person.rotation.y=rotation.y+PI*(1.-leave)
	person.stride(inside*15.,1.-smoothstep(.7,1.,inside))
	if inside<.9: return
	if category>=4:
		var beat=sin(t*TAU*5.+n*.5)
		person.body.rotation.z=beat*(.18 if category==5 else .06)
		person.body.rotation.x=.085+.055*cos(t*TAU*4.)
		for j in 2:
			var x=(2*j-1)*(.08+.066*beat)
			person.gesture(j,Vector3(x,.28+.065*beat,.14))
		return
	if worship:
		var blessing=smoothstep(.41,.6,t)*(1.-smoothstep(.68,.8,t))
		var bow=smoothstep(.67,.78,t)*(1.-smoothstep(.81,.87,t))
		person.body.rotation.x=.115+.65*bow
		for i in 2: person.gesture(i,Vector3((2*i-1)*(.052+.071*blessing),.276+.139*blessing,.136))
	else:
		var answer=smoothstep(.54,.64,t)*(1.-smoothstep(.71,.78,t))
		person.body.rotation.x=.23-.31*answer
		person.gesture(0,Vector3(-.055,.218,.213))
		var hand=person.gesture(1,Vector3(.068+.048*sin(64.*t),.24+.22*answer,.186-.147*answer))
		var grip=to_local(person.to_global(hand))
		var tip=traces[n].position+Vector3(.067*sin(64.*t),.002,.053*(t-.25))
		pens[n].show()
		leader.span(pens[n],tip.lerp(grip+Vector3(0,-.09,0),answer),grip+Vector3(.012,.044,.022))
		for j in 3: traces[n].get_child(j).visible=t>.25+.093*j

var lyre
var beverage=[]
var serving
func build_leisure():
	var wine=category==4
	var dye="852945" if wine else "167568"
	for x in [-.83,.83]:
		drum(x,.66,-.02,.044,1.2,W)
		for y in [.43,1.13]: drum(x,y,-.02,.062,.075,A)
		for z in [.12,.66]: box(x*.9,.25,z,.125,.17,.19,dye)
	for j in 11:
		var shade=dye if j%3 else F
		var x=(j-5)*.171
		canopy.append(box(x,1.25,-.38,.174,.05,1.18,shade))
		canopy.append(box(x,1.17,.19,.172,.13,.028,shade))
		canopy.append(egg(x,1.105,.19,.168,.12,.04,shade))
	box(0,.86,-.73,1.25,.36,.065,dye)
	for i in 9:
		box((i-4)*.132,.86,-.68,.089,.089,.021,A if i%2 else F).rotation.z=.785
	for x in [-.74,.74]:
		drum(x,.64,-.61,.037,.56,W)
		drum(x,.91,-.61,.095,.065,A)
		glow.append(egg(x,1.02,-.61,.075,.19,.075,"ffab39"))
	leader=preload("res://view/citizen109.gd").new()
	add_child(leader)
	leader.dress(7,6 if wine else 8)
	leader.scale=Vector3.ONE*1.18
	leader.position=Vector3(0,.14,-.49)
	if wine:
		for x in [-.57,.57]:
			pot(x,.1,-.51,.96)
			pot(x*1.27,.1,-.32,.61)
		box(0,.224,-.216,1.22,.243,.221,W)
		box(0,.358,-.216,1.27,.052,.252,C)
		for j in 6:
			var x=(j-2.5)*.18
			drum(x,.435,-.216,.06,.102,F)
			beverage.append(drum(x,.488,-.216,.049,.01,"741733" if j<3 else A))
		serving=group(.14,.5,-.27)
		pot(0,0,0,.39,serving)
	else:
		box(0,.133,-.46,1.54,.08,.52,C)
		box(0,.179,-.46,1.34,.016,.47,dye)
		for x in [-.59,.59]:
			drum(x,.316,-.48,.135,.29,W)
			for y in [.212,.434]: drum(x,y,-.48,.142,.043,A)
			drum(x,.47,-.48,.14,.036,F)
		lyre=group(0,.443,-.276)
		egg(0,-.08,0,.34,.16,.095,C,lyre)
		for side in [-1,1]: beam(Vector3(side*.116,-.092,0),Vector3(side*.174,.217,0),.04,A,lyre)
		box(0,.19,0,.395,.043,.045,W,lyre)
		for j in 7: box((j-3)*.037,.066,0,.009,.242,.009,F,lyre)

func host_evening(site,t,clock):
	var active=site.worker>=0 and t>0.
	var beat=sin(clock*10.)
	for j in beverage.size(): beverage[j].visible=(site.wine>j if j<3 else site.beer>j-3)
	if serving: serving.visible=site.worker>=0
	if lyre: lyre.visible=site.worker>=0
	if not leader.visible: return
	leader.stride(0.,0.)
	leader.body.rotation.z=.08*beat if active else .0
	if lyre:
		lyre.rotation.z=.1*beat if active else .0
		leader.gesture(0,Vector3(-.135,.32,.158))
		leader.gesture(1,Vector3(.062+(.072*beat if active else .0),.28,.201))
	else:
		var pour=sin(t*PI) if active else 0.
		leader.position.x=.33*sin(clock*1.8) if active else 0.
		serving.position=leader.position+Vector3(.117,.344+.12*pour,.205)
		serving.rotation.z=1.46*pour
		leader.gesture(1,Vector3(.1,.31+.11*pour,.169))
		leader.gesture(0,Vector3(-.12,.24,.19))

func build_public():
	var tint=["507b46","348a9a","a84f32","634677"][category-6]
	leader=preload("res://view/citizen109.gd").new()
	add_child(leader)
	leader.dress(7,category+3)
	leader.position=Vector3(0,.12,-.51)
	for x in [-.79,.79]:
		for z in [-.68,.36]:
			drum(x,.71,z,.052,1.24,S)
			for y in [.16,1.26]: drum(x,y,z,.09,.13,F)
		box(x,.22,.5,.14,.21,.67,C)
		box(x,.342,.5,.17,.04,.69,tint)
	box(0,1.25,-.84,1.92,.51,.24,S)
	box(0,1.54,-.84,1.98,.09,.28,F)
	for j in 11:
		var x=(j-5)*.17
		canopy.append(box(x,1.38,-.16,.173,.06,1.29,tint if j%4!=0 else F))
		canopy.append(box(x,1.305,.46,.17,.12,.04,tint if j%4!=0 else F))
	for side in [-1,1]:
		var x=side*.55
		match category:
			6:
				box(x,.24,-.26,.36,.27,.75,W)
				box(x,.4,-.26,.39,.09,.78,F)
				box(x,.475,-.54,.34,.08,.15,tint)
				pot(side*.22,.11,-.18,.42)
				for j in 5: egg(side*.22+.065*cos(j*1.26),.32,.065*sin(j*1.26)-.18,.08,.16,.07,G)
			7:
				for z in [-.66,-.03]: box(x,.23,z,.55,.24,.075,F)
				for dx in [-.24,.24]: box(x+dx,.23,-.345,.065,.24,.6,F)
				box(x,.277,-.35,.44,.031,.54,"5fc6c0")
				drum(x,.44,-.66,.035,.27,A)
				box(x,.56,-.57,.06,.057,.21,A)
				drum(x,.41,-.48,.013,.28,"91e1da")
			8:
				for j in 3:
					box(x,.21+.08*j,-.105-j*.21,.44,.2+j*.15,.19,S)
					box(x,.321+.155*j,-.105-j*.21,.45,.032,.19,tint)
				drum(x,.84,-.68,.04,.62,W)
				box(x,.98,-.63,.26,.36,.034,tint)
				box(x,.98,-.6,.135,.135,.024,A).rotation.z=PI/4
			9:
				for dx in [-.255,.255]: box(x+dx,.63,-.59,.045,1.08,.24,W)
				for j in 4:
					box(x,.23+.256*j,-.59,.51,.044,.24,W)
					for n in 5:
						var xx=x+(n-2)*.089
						drum(xx,.345+.256*j,-.57,.038,.196,F if n%2 else S)
						drum(xx,.345+.256*j,-.57,.04,.033,tint)
	if category in [8,9]:
		box(0,.24,-.12,.43,.27,.25,W)
		box(0,.397,-.12,.52,.06,.29,C)
		box(0,.434,-.12,.31,.016,.22,F)
