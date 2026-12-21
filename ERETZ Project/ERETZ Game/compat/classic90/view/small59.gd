extends "res://view/modules59.gd"
func roof_point(i,j):
	if plan==0: return super.roof_point(i,j)
	var u=i/32.
	var v=j/16.
	var x=2.*u-1.
	var peak=[0.,1.081,.891,.854,.967,.824][plan]
	var spine=[0.,.5,.5,.5,.5,.5][plan]
	var crown=1.-absf(v-spine)*2.
	var high=peak
	match plan:
		1: high-=.668*absf(x)
		2: high-=.158*absf(sin(PI*u*4.))+.43*maxf(0.,absf(x)-.5)
		3: high-=.212*absf(x)
		4: high-=.475*absf(cos(PI*u*2.))
		5: high-=.459*u
	var lip=lerpf(.193,.523,v)-.12*x*x
	if plan==3: lip+=.178*v
	if plan==5: lip-=.188*u*v
	var y=lerpf(lip,high,pow(maxf(0.,crown),1.23))-.029*absf(sin(TAU*v))+.009*sin(PI*u*12)
	var z=-.79+v*(1.207+(.102 if plan==3 else 0.))-.069*x*x
	if plan==1: z+=.117*(1.-v)*absf(x)
	if plan==2: z-=.165*v
	if plan==5: z+=.196*v*(1.-u)
	return Vector3([.806,.662,.879,.806,.861,.796][plan]*x,y,z)
func camp():
	super.camp()
	if plan in [1,2,3]:
		var p=roof_point(16,8)
		rod(Vector3(0,ground(0,p.z),p.z),p+Vector3.UP*.037,.047,WOOD)
	if plan==3:
		for i in range(6,26):
			var a=roof_point(i,16)
			var b=roof_point(i+1,16)
			part=1
			panel(a,b,Vector3(b.x,.52,.756),Vector3(a.x,.52,.756),FLAX if i in [8,9,22,23] else WOOL)
		part=0
		for s in [-1,1]: post(s*.494,.75,.0,.553,WOOD,.022)
	if plan==4:
		part=1
		for j in 16:
			var a=roof_point(16,j)
			var b=roof_point(16,j+1)
			panel(a,b,Vector3(.0,.018,b.z),Vector3(.0,.018,a.z),WOOL)
		part=0
	if plan==5:
		reed_fence(.874,.409,.831,.379)
		drape(.468,.298,.438,.402,.383,REED,1)
# width, back depth, lean-to type, main height, roof treatment
const CLAY=[[],[.832,1.328,0,.837,0],[.898,1.21,1,.841,1],[1.754,.735,2,.713,0],
 [1.673,1.22,3,.799,1],[1.022,.932,4,.71,2],[1.661,.988,5,.674,3],
 [1.116,.812,1,.905,0],[1.212,.928,6,.721,2],[1.68,1.28,3,.857,0],
 [.922,1.291,4,.737,1],[1.65,.948,7,.707,3]]
func cottage():
	if plan==0:
		super.cottage()
		return
	var spec=CLAY[plan]
	var w=spec[0]
	var d=spec[1]
	var m=spec[2]
	var y=spec[3]
	var z=-.849+d*.5
	var front=z+d*.5
	var x=.84-w*.5 if m in [1,4] else (-.812+w*.5 if m==0 else 0.)
	var door=clampf(-x,-.137,.137)
	if m==3:
		chamber(-.415,z,.818,d,.056,y-.056,BRICK,.147,0,false,.235)
		var short=plan==9
		var other_d=.685 if short else d
		var other_y=y-(.272 if short else .091)
		var other_z=-.849+other_d*.5
		chamber(.415,other_z,.815,other_d,.056,other_y-.056,EARTH,-.147,0,false,.235)
		roof(-.415,z,.813,d,y,EARTH,.079)
		roof(.415,other_z,.808,other_d,other_y,BRICK,.077)
	else:
		chamber(x,z,w,d,.057,y-.057,BRICK,door,0,false,.259)
		roof(x,z,w,d,y,EARTH,[.08,.117,.065][plan%3])
		var window_x=x+w*.5-.239
		if absf(window_x-x-door)>.292: framed_opening(window_x,y-.232,front+.007,.181,.133)
		box(x,y-.116,front+.012,w,.051,.042,EARTH)
	match m:
		0:
			reed_fence(.789,-.266,1.215,.418)
			ladder(x+w*.5+.017,-.267,y,true)
		1:
			var left=x-w*.5
			var span=left+.851
			var depth=1.307 if plan==7 else .587
			var top=.437 if plan==7 else .54
			base(left-span*.5,-.85+depth*.5,span,depth,top)
			roof(left-span*.5,-.85+depth*.5,span,depth,top,BRICK,.058)
			box(left-span*.5,.207,depth-.844,span*.49,.286,.026,WOOD)
		2,7:
			var width=1.728 if m==2 else .77
			var sx=0. if m==2 else -.445
			if m==2: shade62(sx,front+.344,width,.706,.012,.588,WOOL)
			else: arbor59(sx,front+.289,width,.584,.01,.56,true)
		4:
			if plan==10: arbor59(-.475,-.122,.634,1.418,.006,.673,false,true)
			else: shade62(-.539,-.269,.687,1.17,.016,.615,RED)
		5:
			shade62(.0,z,1.552,.827,y+.055,.37,FLAX)
			ladder(.639,front+.024,y)
		6:
			arbor59(.506,.414,.663,.675,.015,.614)
			reed_fence(-.822,.256,.898,.298)
	if spec[4]==2: wrapped_mat(.427,y+.054,z-.093,.332)
	if spec[4]==1 or plan==4: goods59(-.41 if m==3 else x-.164,z,y+.056,plan)
	elif m!=5 and plan not in [1,7,9,11]: goods59(x-.067,z-.041,y+.056,plan+2)
	if m in [3,4,0]: bench(-.519,.468,.428,.182,.137)
	else: basket(-.47,.471,ground(-.47,.471),.81)
	workshop=Vector2(-.532,.849)
	kiln(.521,.606)
	woodpile(.834,.556)
	pot(.263,ground(.263,.761),.761,.654)
	path59(.87,front,.271)
# Rear width, depth, left bay, right bay, height, front wall, gate
# Bay codes: 1 screened wall, 2 store, 3 reed porch, 4 vine, 5 workshop.
const STONE=[[],[1.97,1.223,2,1,.958,.325,0],[2.648,.737,2,3,.839,.353,1],
 [1.936,1.175,4,1,.832,.282,0],[2.582,.732,3,3,.908,.224,0],
 [1.735,1.242,1,2,.942,.41,1],[2.173,.799,5,2,1.036,.34,0],
 [2.645,.743,2,2,.94,.377,1],[2.349,1.127,3,4,.877,.267,1],
 [1.716,.948,5,1,.889,.378,0],[2.54,1.066,1,3,.987,.409,1],
 [2.25,.748,4,2,.878,.425,0]]
func weaving_yard():
	if plan==0:
		super.weaving_yard()
		return
	var a=STONE[plan]
	var w=a[0]
	var z=-1.326+a[1]*.5
	var front=z+a[1]*.5
	var x=-.26 if plan in [3,5,9] else (.157 if plan==11 else 0.)
	var y=a[4]
	chamber(x,z,w,a[1],.067,y-.067,NATIVE,-x,0,false,.325)
	roof(x,z,w,a[1],y,EARTH,.066+.031*(plan%3))
	framed_opening(x-.514,y-.293,front+.009,.274,.193)
	goods59(x-.404,z,y+.057,plan)
	if plan in [2,6,9]: goods59(x+.534,z,y+.057,plan+1)
	else: wrapped_mat(x+.431,y+.057,z,.326)
	for s in [-1,1]:
		var kind=a[2 if s<0 else 3]
		var stop=1.087 if s<0 else (.913 if plan==7 else (.513 if plan in [2,11] else .322))
		var start=front+.018
		if absf(x-s*1.054)>w*.5: start=-1.267
		var length=stop-start
		var middle=(stop+start)*.5
		var height=.52+.055*((plan+s+2)%4)
		if plan==7: height=.868 if s<0 else .534
		if plan==1: height=.813
		screen_wall(s*1.325,.00,.091,2.583,a[5]+.036)
		match kind:
			1:
				bench(s*1.086,middle,.22,length*.8,.193)
				vines(s*1.067,stop-.147)
			2: stall59(s*.993,middle,.565,length,height,true)
			3,4: stall59(s*.993,middle,.562,length,height,false,kind==4)
			5:
				base(-.983,middle,.588,length,.245)
				for j in 3: pole(-.979,.283,middle+(j-1)*.267,.115,.077,POT,111)
	if plan in [4,8,10,11]:
		var width=1.498 if plan!=11 else 1.976
		if plan==11: shade62(0,front+.422,width,.878,.021,y-.062,RED)
		elif plan==8: shade62(0,front+.251,width,.502,.021,y-.173,FLAX)
		else: arbor59(0,front+.251,width,.502,.021,y-.173,false)
	portal(1.212,1.353,.332,a[5],a[6]==1)
	path59(1.411,front,.424)
	if plan==6: stair(.482,.619,.763,.271,.416,5)
	else: ladder(.464,front+.043,y)
	workshop=Vector2(-.479,.522)
	kiln(.956,.804)
	pot(.616,ground(.616,.885),.885,.8)
	basket(-.526,.95,ground(-.526,.95),.86)
