extends "res://view/porch.gd"

func hull82(side):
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
		pole(0,1.52,.049,.057,2.44,WOOD)
		for y in [.96,2.48]:
			rod(Vector3(-1.19,y,.119),Vector3(1.19,y,.119),.061,WOOD)
		for s in [-1,1]:
			rod(Vector3(0,2.69,.05),Vector3(s*1.12,2.48,.119),.018,REED)
			rod(Vector3(0,2.64,.05),Vector3(s*.434,.41,.32),.017,REED)
		rod(Vector3(0,2.67,.05),Vector3(0,.69,1.59),.017,REED)
		# Woven panels with a convex, reefed lower edge.
		for j in 18:
			var x=(j-8.5)*.121
			for k in 14:
				var v=(k+.5)/14.
				var y=.98+1.49*v+.09*(1.-v)*x*x
				var arch=.311-.096*x*x
				var z=.133+arch*sin(PI*v)+.013*cos(j*2.)
				var dye=RED if j in [0,2,8,9,15,17] or k in [0,13] else FLAX
				shape(Vector3(x,y,z),Vector3(.124,.125,.033),dye,Vector3(atan(arch*PI*cos(PI*v)/1.49),0,0),0,.96+.05*(j%2))
	else:
		rod(Vector3(.42,.83,-.71),Vector3(.42,-.17,-1.74),.049,WOOD)
		shape(Vector3(.42,.014,-1.57),Vector3(.084,.51,.154),WOOD,Vector3(.8,0,0))
	complete()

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
