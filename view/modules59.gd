extends "res://view/living_home.gd"
# Coordinates are plot-local. The rear is -Z and the entrance is +Z.
var plan=0
var plaster=0
var workshop=Vector2.ZERO
var pitch=0.
func build(l,n,land=null,variant=0):
	plan=variant
	if land:
		var lo=INF
		var hi=-INF
		for sx in [-1,1]:
			for sz in [-1,1]:
				var p=Vector2(position.x,position.z)+Vector2(sx,sz)*(n*.5-.09)
				var y=land.relief.height_at(p)*land.RISE
				lo=minf(lo,y)
				hi=maxf(hi,y)
		pitch=hi-lo
	plaster=posmod(hash([int(position.x*2),int(position.z*2),l,variant]),3)
	# The old mirror is now one finishing choice and never an architectural id.
	var finish_id=2 if l in [2,3,4,5,6] and variant in [2,5,8,10] else variant%2
	super.build(l,n,land,finish_id)
	if style==2: workshop.x*=-1.
func shape(pos,dims,mat,rot=Vector3.ZERO,key=0,tone=1.):
	if mat in [EARTH,BRICK,LIME,NATIVE,CUT,ROOF]:
		tone*=[1.035,.965,.918][plaster]
		if plaster==2 and key==0 and dims.y>.38 and mat in [BRICK,EARTH,LIME] and dims.x>.22:
			# Small patches at the base of the plaster.
			for k in 3:
				var h=.044+.037*absf(sin(17.*pos.z+k+pos.x))
				super.shape(pos+Vector3((k-1)*dims.x*.197,(h-dims.y)*.5+.04,dims.z*.5),Vector3(dims.x*.2,h,.012),EARTH,rot,0,.80+k*.03)
	super.shape(pos,dims,mat,rot,key,tone)
func flush():
	if pitch>.057 and rank>=2:
		# Individual footings follow the terrain at each end of the sill.
		part=0
		var r=side*.5
		for j in 3:
			var z=r-.083-.15*j
			var y=ground(0,z)
			base(0,z,.52-.038*j,.164,lerpf(y,.067,(j+1)/3.))
		for s in [-1,1]:
			for j in side*3:
				var z=(j+.5)/3.-r
				var x=(r-.093)*s
				if ground(x,z)<-.08: base(x,z,.117,.322,.025)
	super.flush()
func roof(x,z,w,d,y,material,lip=.108):
	part=1
	box(x,y+.014,z,w+.034,.081,d+.037,ROOF)
	for s in [-1,1]:
		box(x,y+.049+lip*.5,z+s*(d-.065)*.5,w,lip,.075,material)
		box(x+s*(w-.064)*.5,y+.049+lip*.5,z,.075,lip,d-.12,material)
	for j in maxi(2,int(w/.21)):
		var dx=w*((j+.5)/maxi(2,int(w/.21))-.5)
		box(x+dx,y-.058,z+d*.5+.026,.055,.054,.108,WOOD)
	part=0
func reed_top(x,z,w,d,y,dyed=false):
	part=1
	for s in [-1,1]: box(x+s*(w*.5-.05),y,z,.056,.06,d,WOOD)
	var count=ceili(w/.085)
	for j in count:
		var m=REED if not dyed else (RED if j%6 in [1,2] else FLAX)
		if dyed and rank==6: m=WOOL if j in [1,count-2] else FLAX
		var at=x+w*((j+.5)/count-.5)
		var top=y+.049-.024*sin(PI*(j+.5)/count)
		box(at,top,z,w/count+.002,.039,d,m,0.,.904+.043*(j%4))
		if dyed:
			motion=3.
			top_y=top
			drop_len=.136
			box(at,top-.05,z+d*.5,w/count,.113+.012*cos(j),.016,m)
			motion=0.
	part=0
func arbor59(x,z,w,d,bottom,height,dyed=false,green=false):
	for s in [-1,1]:
		var px=x+s*(w*.5-.056)
		for t in [-1,1]:
			var pz=z+t*(d*.5-.052)
			post(px,pz,bottom,bottom+height,WOOD,.033)
		box(px,bottom+height-.017,z,.06,.07,d,WOOD)
	for s in [-1,1]: box(x,bottom+height,z+s*(d*.5-.053),w,.056,.052,WOOD)
	if not green: reed_top(x,z,w,d,bottom+height+.025,dyed)
	else:
		part=1
		for i in 7:
			var px=x+(i-3)*w*.148
			box(px,bottom+height+.047,z,.035,.043,d,WOOD)
			for k in 6:
				var at=Vector3(px,bottom+height+.074,z+(k-2.5)*d*.157)
				for j in 3: leaf(at,j*2.09+i+k,.141+rng.randf()*.046,.039+.072*sin(i+j))
		part=0
		rod(Vector3(x-w*.45,bottom,z+d*.405),Vector3(x-w*.44,bottom+height,z+d*.4),.046,WOOD)
func goods59(x,z,y,k):
	match k%4:
		0: drying_tray(x,y,z,.374,.248)
		1: wrapped_mat(x,y,z,.366)
		2:
			part=3
			for j in 2: storage(x+(j-.5)*.183,y,z,.78-j*.16)
		3:
			part=3
			for j in 3:
				for i in 2: box(x+(j-1)*.132,y+.036,z+(i-.5)*.119,.125,.07,.103,BRICK,0.,.92+.06*j)
	part=0
func vines(x,z):
	part=2
	pole(x,.103,z,.113,.211,POT,85)
	for j in 12: leaf(Vector3(x,.19,z),j*2.4,.15+.053*cos(j),.156+.107*sin(j))
	part=0
func path59(front,end,w):
	var n=maxi(1,ceili((front-end)/.185))
	var d=(front-end)/n
	for j in n:
		base(.009*sin(j),front-(j+.5)*d,w,d-.006,.022+.004*cos(j))
func portal(z,r,gap,height,lintel):
	for s in [-1,1]:
		screen_wall(s*(gap+r)*.5,z,r-gap,.109,height)
		post(s*gap,z,.01,height+.152 if not lintel else .759,WOOD if rank<6 else CUT,.073)
		box(s*gap,.17,z,.163,.311,.168,NATIVE)
	if lintel:
		box(0,.765,z,gap*2+.215,.082,.172,WOOD)
		rei_gate(z,gap)
func rei_gate(z,gap):
	part=1
	box(0,.841,z,gap*2+.278,.077,.307,REED)
	for j in 5: box((j-2)*gap*.5,.806,z,.049,.044,.381,WOOD)
	part=0
func rail(x,y,z,w):
	box(x,y+.295,z,w,.052,.054,WOOD)
	var n=maxi(2,ceili(w/.143))
	for j in n+1: box(x+(float(j)/n-.5)*w,y+.148,z,.029,.289,.037,WOOD)
func facade(x,y,z,w,material):
	box(x,y,z,w,.062,.07,material)
	var n=maxi(2,roundi(w/.294))
	for j in n: box(x+w*((j+.5)/n-.5),y-.058,z,.054,.062,.087,WOOD)
func step_flight(x,z,h,mode):
	# Start is the high landing. The lower flight can turn across the facade.
	var turns=mode==1
	var count=6 if turns else 10
	for i in count:
		base(x,z+.059+.117*i,.365,.119,h*(1.-i*.1))
		if i%2==0: box(x,h*(1.-i*.1),z+.089+.117*i,.358,.018,.067,CUT)
	if turns:
		base(x,z+.872,.365,.353,h*.46)
		for i in 4: base(x-signf(x)*(.238+.113*i),z+.872,.115,.353,h*(.4-.1*i))
	if mode==2:
		for j in 5: base(x+signf(x)*.215,z+.117+.234*j,.093,.238,h*(1.1-.175*j))
func stall59(x,z,w,d,y,closed,green=false):
	if closed:
		chamber(x,z,w,d,.043,y-.043,NATIVE,0.,0,false,.214)
		roof(x,z,w,d,y,EARTH,.085)
		if d>.81: goods59(x,z,y+.056,plan+1)
	else:
		arbor59(x,z,w,d,.012,y,false,green)
		bench(x,z,w*.72,.192,.178)
		part=2
		dish(x,.179,z,.092)
		part=0


# A stretched wool or linen cover, with a weighted hem and two narrow selvedges.
func shade62(x,z,w,d,foot,h,cloth):
	var y=foot+h
	var prior=part
	if foot>.64: part=1
	for s in [-1,1]:
		var at=x+s*(w*.5-.058)
		for t in [-1,1]: post(at,z+t*(d*.5-.047),foot,y,WOOD,.029)
		box(at,y,z,.06,.056,d,WOOD)
	part=1
	for j in 18:
		var u=(j+.5)/18.
		var at=x+(u-.5)*w
		var top=y+.042-.053*sin(u*PI)
		var m=cloth
		if j in [1,16]: m=FLAX if cloth!=FLAX else RED
		if rank==5 and foot>1.9:
			if plan==1 and j in [3,4,13,14]: m=RED
			if plan==5 and j in [7,8,9,10]: m=FLAX
		if rank==5 and plan==9 and foot>1.95 and (j<5 or j>12): m=FLAX
		box(at,top,z,w/18.+.004,.038,d,m,0.,.94+.05*(j%2))
		motion=3.
		top_y=top
		drop_len=.149
		box(at,top-.057,z+d*.5,w/18.,.129+.017*sin(6.*PI*u),.018,m)
		motion=0.
	part=prior
