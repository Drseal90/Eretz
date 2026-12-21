extends "res://view/porch.gd"

func hull82(side,city=false):
	begin()
	# Cross-sections taper and rise towards both stems.
	for j in 22:
		var u=(j+.5)/22.
		var z=u*1.52*side
		var beam=.98*(1.-.965*pow(u,2.35))
		var sheer=.22*pow(u,4.)
		for k in 6:
			box(0.,-.16+k*.092+sheer,z,beam*[.45,.69,.86,.97,1.,1.04][k],.099,.075,WOOD if k!=4 else RED,0.,.69+.095*k)
		box(0.,.34+sheer,z,beam,.041,.074,REED,0.,.82+.12*(j%2))
		for s in [-1,1]:
			box(s*beam*.5,.38+sheer,z,.054,.067,.083,WOOD)
			box(s*beam*.5,.42+sheer,z,.056,.022,.083,FLAX)
	rod(Vector3(0,.21,1.41*side),Vector3(0,.77,1.61*side),.097,WOOD)
	pole(0,.78,1.61*side,.073,.09,REED)
	for s in [-1,1]:
		for j in 3:
			box(.234*s,.455,side*(.42+.224*j),.208,.18,.199,WOOD,0.,1.28)
			box(.234*s,.55,side*(.42+.224*j),.033,.015,.206,FLAX)
	if side>0:
		part=1
		pole(0,1.52,.049,.057,2.44,WOOD)
		for y in [.96,2.48]:
			rod(Vector3(-1.19,y,.119),Vector3(1.19,y,.119),.061,WOOD)
		for s in [-1,1]:
			rod(Vector3(0,2.69,.05),Vector3(s*1.12,2.48,.119),.018,REED)
			rod(Vector3(0,2.64,.05),Vector3(s*.434,.41,.32),.017,REED)
		rod(Vector3(0,2.67,.05),Vector3(0,.69,1.59),.017,REED)
		# Woven panels with a convex, reefed lower edge.
		part=2
		for j in 18:
			var x=(j-8.5)*.121
			for k in 14:
				var v=(k+.5)/14.
				var y=.98+1.49*v+.09*(1.-v)*x*x
				var arch=.311-.096*x*x
				var z=.133+arch*sin(PI*v)+.013*cos(j*2.)
				var dye=RED if j in [0,2,8,9,15,17] or k in [0,13] else FLAX
				shape(Vector3(x,y,z),Vector3(.124,.125,.033),ASH if city and dye==RED else dye,Vector3(atan(arch*PI*cos(PI*v)/1.49),0,0),0,.96+.05*(j%2))
	else:
		rod(Vector3(.42,.83,-.71),Vector3(.42,-.17,-1.74),.049,WOOD)
		shape(Vector3(.42,.014,-1.57),Vector3(.084,.51,.154),WOOD,Vector3(.8,0,0))
	complete()

func signal_post():
	begin()
	for side in [-1,1]:
		for z in [-.92,.0,.92]:
			post(side*.43,z,-.35,.72,WOOD,.085)
		rod(Vector3(side*.41,.42,-1.14),Vector3(side*.41,.42,1.14),.1,WOOD)
	for j in 19: box(0,.49,(j-9)*.12,1.08,.095,.112,REED)
	for z in [-.85,.85]:
		for side in [-1,1]:
			post(side*.47,z,.52,1.55,WOOD,.056)
			rod(Vector3(side*.47,1.51,z),Vector3(0,1.91,z),.084,WOOD)
	for j in 17:
		for side in [-1,1]:
			box(.306*side,1.71,(j-8)*.128,.81,.06,.132,RED if j%4==0 else FLAX,-side*.62)
	pole(0,1.52,-1.21,.064,2.22,WOOD)
	for j in 5: pole(0,2.49+j*.061,-1.21,.16+.027*j,.058,WOOD)
	for j in 7: pole(.09*cos(j*2.),2.84+.039*(j%3),-1.21+.09*sin(j*2.),.061,.23+.066*(j%3),REED if j%2 else RED,36)
	complete()
	var light=OmniLight3D.new()
	light.position=Vector3(0,2.97,-1.21)
	light.light_color=Color("ffad50")
	light.omni_range=3.3
	add_child(light)

func debris(loaded):
	begin()
	for i in 7:
		shape(Vector3(.41*sin(i*2.),.061,.77*cos(i*2.)),Vector3(.102,.117,.72),WOOD,Vector3(0,i*.82,0),0,.96+i*.06)
	if loaded:
		for j in 3:
			var x=(j-1)*.45
			var z=.29 if j==1 else -.21
			box(x,.16,z,.403,.36,.388,REED)
			for s in [-1,1]:
				box(x+s*.128,.16,z,.044,.385,.412,WOOD)
			box(x,.16,z,.416,.053,.409,RED)
			box(x,.348,z,.137,.032,.125,FLAX)
	complete()

func complete():
	finish_prop()
	for ch in get_children():
		ch.visibility_range_end=0.
		ch.material_override=silk
