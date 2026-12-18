extends Node3D
var mats={}
var wall="dfbf8e"
const WOOD="654334"
const DARK="382a25"
const TRIM="f6deb0"

func block(x,y,z,a,b,d,color):
	var node=MeshInstance3D.new()
	node.mesh=BoxMesh.new()
	node.mesh.size=Vector3(a,b,d)
	if color not in mats:
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.96
		mats[color]=mat
	node.material_override=mats[color]
	add_child(node)
	node.position=Vector3(x,y,z)
	return node

func wing(x,z,a,d,floors):
	var top=floors*.94
	block(x,top*.5,z,a,top,d,wall)
	block(x,.085,z,a+.04,.17,d+.04,"ad8765")
	block(x,top,z,a+.09,.09,d+.09,TRIM)
	for s in [-1,1]:
		block(x,top+.11,z+s*(d/2-.04),a,.18,.085,wall)
		block(x+s*(a/2-.04),top+.11,z,.085,.18,d,wall)
		for f in floors:
			var y=f*.94
			if f: block(x,y,z,a+.045,.06,d+.045,"a47651")
			for j in range(1,ceili(a/.55)):
				var px=x-a/2+a*j/ceili(a/.55)
				block(px,y+.85,z+s*d/2,.065,.065,.17,WOOD)
				if absf(px-x)>.3 or f:
					block(px,y+.57,z+s*d/2,.16,.24,.024,DARK)
					block(px,y+.43,z+s*d/2,.23,.045,.08,TRIM)
			block(x+s*a/2,y+.56,z,.024,.24,.18,DARK)
	block(x,.34,z+d/2,.34,.68,.05,WOOD)
	block(x,.7,z+d/2,.47,.075,.12,DARK)

func build(l,n):
	block(0,-.41,0,n-.14,.82,n-.14,"b6966e")
	block(0,0,0,n-.1,.05,n-.1,"d6b580")
	if l<=2:
		# Keep the foundation at plot size and scale only the superstructure.
		var base=get_child_count()
		build_small(l)
		for i in range(base,get_child_count()):
			var part=get_child(i)
			part.position*=0.666667
			part.scale*=0.666667
		return
	build_large(l,n)

func build_small(l):
	if l==1:
		for s in [-1,1]:
			block(s*.52,.69,-.18,1.25,.055,1.86,"704538").rotation.z=-s*.48
			block(s*.52,.69,.48,1.26,.065,.11,"d2a373").rotation.z=-s*.48
			block(s*1.04,.23,-.18,.055,.46,1.8,"56372d")
			block(s*.81,.29,.71,.44,.58,.04,"996948")
			block(0,.55,s*.87-.18,.065,1.1,.065,WOOD)
		block(0,.41,-1.07,1.2,.82,.05,"53352c")
		block(0,.04,.7,.87,.04,1.1,"a6452c")
		return
	wing(0,-.24,2.24,1.76,1)
	for i in 4: block(.8,.05+i*.08,1.2-i*.14,.46,.1+i*.16,.16,"cba47a")

func build_large(l,n):
	if l==4:
		wing(0,-.24,2.24,1.76,2)
		for i in 4: block(.8,.05+i*.08,1.2-i*.14,.46,.1+i*.16,.16,"cba47a")
		return
	wall="d6c5a4" if l<6 else "f2d9a6"
	var r=n*.5-.22
	var floors=1 if l==3 else 2
	wing(0,-r+.56,2*r,1.12,floors)
	wing(-r+.41,.56,.82,2*r-1.12,1 if l<6 else 2)
	if l>=6: wing(r-.41,.56,.82,2*r-1.12,2)
	else: block(r-.06,.31,.56,.12,.62,2*r-1.12,wall)
	for s in [-1,1]:
		block(s*(r+.32)/2,.31,r,r-.32,.62,.14,wall)
		block(s*.36,.43,r,.15,.86,.24,TRIM)
	block(0,.86,r,.94,.12,.26,WOOD)
	if l>=6:
		for s in [-1,1]:
			block(s*.53,.49,-r+1.55,.14,.98,.14,TRIM)
			block(s*.53,.89,-r+1.55,.22,.13,.22,"b58641")
		block(0,1.,-r+1.38,1.46,.12,.62,"984535")
		block(0,.05,.84,.66,.04,1.28,"954032")
	if l==7:
		for s in [-1,1]:
			wing(s*(r-.52),-r+.52,1.04,1.04,3)
			block(s*(r-.52),2.66,-r+.52,1.08,.13,1.08,"a35d35")
		block(0,1.65,-r+1.14,.44,.8,.04,"245568")
		block(0,1.32,-r+1.17,.44,.08,.04,"e6b756")
