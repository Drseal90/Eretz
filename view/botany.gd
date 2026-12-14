extends RefCounted
# Normalised plant meshes shared by every instance of a shape. Negative
# UV.x marks solid leaves for the wind shader, positive UVs use the atlas.
var rng:=RandomNumberGenerator.new()
var parts:Dictionary
var flora
var spec:Dictionary
var far:bool
var species:String
static var meshes:Dictionary={}

func plant(lib,kind:String,shape:int,distant:bool)->ArrayMesh:
	var key=[kind,shape,distant]
	if meshes.has(key): return meshes[key]
	flora=lib
	spec=lib.SPECIES[kind]
	species=kind
	far=distant
	rng.seed=hash([species,shape,139])
	parts={"verts":PackedVector3Array(),"normals":PackedVector3Array(),"colors":PackedColorArray(),"uv":PackedVector2Array(),"uv2":PackedVector2Array(),"order":PackedInt32Array()}
	if kind=="palm": palm()
	else: branches()
	meshes[key]=lib._mesh(parts)
	return meshes[key]

func spoke(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

func stem(points:Array,r:float,end:float,sides:=5):
	# Round major limbs without moving any attachment point.
	if r>=.011 and species!="palm" and points.size()>2:
		var path:Array=[]
		for j in points.size()-1:
			var a:Vector3=points[j]
			path.append(a)
			path.append(a.cubic_interpolate(points[j+1],points[maxi(0,j-1)],points[mini(points.size()-1,j+2)],.5))
		path.append(points.back())
		points=path
		sides+=2
	var first:int=parts.verts.size()
	flora._limb(parts,points,r,end,sides,spec.bark,1.13)
	# Length along the branch, radius and a continuous circumferential
	# coordinate. Bark follows the bend independently of world orientation.
	var dist:=0.
	for ring in points.size():
		if ring>0: dist+=points[ring].distance_to(points[ring-1])
		var radius:=lerpf(r,end,float(ring)/(points.size()-1))
		for j in sides:
			var k:=first+ring*sides+j
			parts.uv[k]=Vector2(radius,dist)
			if species=="palm" and r>.02:
				var radial:Vector3=parts.normals[k]
				parts.verts[k]+=radial*radius*(.085*sin(ring*2.45)+.038*sin(j*4.21+ring))

# Folded blade with a pale tip and a shaded base.
func leaf(p:Vector3,axis:Vector3,side:Vector3,col:Color,normal:Vector3,flutter:float):
	var k:int=parts.verts.size()
	if not far and species not in ["palm","acacia"]:
		blade(p,axis,side,col,normal,flutter)
		return
	if not far:
		var ridge:=Vector3.UP*axis.length()*(.082+.078*normal.y)
		var a:=p+axis*.31+ridge*.76
		var b:=p+axis*.72+ridge
		var taper:=.49 if species=="palm" else .82
		var points:=[p,a-side*.89,b-side*taper,p+axis,b+side*taper,a+side*.89,p+axis*.51+ridge*1.27]
		for j in 7:
			var value:float=[.65,.84,.975,1.13,1.04,.89,1.095][j]
			parts.verts.append(points[j])
			parts.normals.append((normal+side.normalized()*(.0 if j==6 else (.23 if j>3 else -.23))).normalized())
			parts.colors.append(Color(col.r*value,col.g*value,col.b*value,.012+flutter*[0.,.33,.74,1.,.74,.33,.51][j]))
			parts.uv.append(Vector2(-2.+[0.,-.88,-taper,0.,taper,.88,0.][j],[0.,.31,.72,1.,.72,.31,.51][j]))
			parts.uv2.append(Vector2.ZERO)
		parts.order.append_array([k,k+1,k+6,k+1,k+2,k+6,k+2,k+3,k+6,k+3,k+4,k+6,k+4,k+5,k+6,k+5,k,k+6])
		return
	var mid:=p+axis*.44+Vector3.UP*axis.length()*.094
	for i in 4:
		var v:Vector3=[p,mid-side,p+axis,mid+side][i]
		var shade:float=[.64,.93,1.13,1.][i]
		parts.verts.append(v)
		parts.normals.append((normal+Vector3.UP*(.09*i)).normalized())
		parts.colors.append(Color(col.r*shade,col.g*shade,col.b*shade,.012+flutter*[0.,.42,1.,.42][i]))
		parts.uv.append(Vector2(-2.+[0.,-.9,0.,.9][i],[0.,.44,1.,.44][i]))
		parts.uv2.append(Vector2.ZERO)
	parts.order.append_array([k,k+1,k+2,k,k+2,k+3])

# Curved lamina with a central ridge and two tapered margins.
func blade(p:Vector3,axis:Vector3,side:Vector3,col:Color,n:Vector3,flutter:float):
	var start:int=parts.verts.size()
	var slender:=species in ["tamarisk","oleander","broom"]
	var up:=side.cross(axis).normalized()
	if up.y<0: up=-up
	var twist:=sin(p.x*43.+p.z*57.)*.48
	# Cosine spacing resolves the curvature at the petiole and at the tip.
	var steps:=8 if slender else 10
	var skew:=.12*sin(p.x*81.+p.y*33.)
	for j in steps+1:
		var t:=.5-.5*cos(PI*j/steps)
		var width:=pow(maxf(.0001,sin(PI*t)),.81 if slender else .56)*(1.+skew*(t-.5))
		var across:=side.rotated(axis.normalized(),twist*(t-.25))
		var center:=p+axis*t+up*axis.length()*(.105*sin(t*PI)-.12*t*t)+side*(skew*sin(t*PI))
		for s in [-1.,0.,1.]:
			var shade:float=(.71+.34*t+.042*sin(t*PI))*(1. if s==0. else .946+.042*s)
			parts.verts.append(center+across*s*width-up*absf(s)*side.length()*.26*width)
			parts.normals.append((n*.62+up*.47+across.normalized()*s*.26+axis.normalized()*(t-.5)*.39).normalized())
			parts.colors.append(Color(col.r*shade,col.g*shade,col.b*shade,.009+flutter*t*t))
			parts.uv.append(Vector2(-2.+s*width,t))
			parts.uv2.append(Vector2.ZERO)
		if j==0: continue
		for lane in 2:
			var a:=start+3*(j-1)+lane
			parts.order.append_array([a,a+1,a+3,a+1,a+4,a+3])

# Short paired leaflets along the two sides of a curved rachis.
func feather(p:Vector3,axis:Vector3,side:Vector3,tint:Color,n:Vector3):
	var mid:=p+axis*.51+Vector3.UP*axis.length()*(.082+.078*n.y)*1.27
	leaf(p,axis,side*.064,tint*.82,n,.12)
	for j in 4:
		var t:float=.175+.213*j
		var origin:=p.lerp(mid,t/.51) if t<.51 else mid.lerp(p+axis,(t-.51)/.49)
		for sign_side in [-1.,1.]:
			var reach:Vector3=(side*sign_side+axis*(.12+.13*t))*(1.-.24*t)
			var variation:=sin(origin.x*121.+origin.z*146.+sign_side*2.)
			reach=reach.rotated(axis.normalized(),variation*.41)*(1.+.16*variation)
			var edge:=reach.cross(Vector3.UP).normalized()*axis.length()*.082
			leaflet(origin,reach,edge,tint*(.82+.23*t+.075*variation),n)

func leaflet(p:Vector3,axis:Vector3,edge:Vector3,col:Color,n:Vector3):
	var k:int=parts.verts.size()
	var normal:Vector3=(n+edge.cross(axis).normalized()*.36).normalized()
	var roll:=sin(80.*p.z+62.*p.x)
	var tilt:=edge.normalized()
	for j in 10:
		var t:=.5-.5*cos(PI*j/9.)
		var radius:=sqrt(maxf(.0001,4.*t*(1.-t)))*(.85+.25*t+.06*roll)
		var center:=p+axis*t+Vector3.UP*axis.length()*(.106*sin(t*PI)-(.106+.09*roll)*t*t)+edge*.19*roll*sin(PI*t)
		for s in [-1.,1.]:
			var value:float=.72+.36*t+.06*s
			parts.verts.append(center+edge.rotated(axis.normalized(),.46*t*roll)*s*radius)
			parts.normals.append((normal+tilt*.16*s*radius+Vector3.UP*(.29-.41*t)).normalized())
			parts.colors.append(Color(col.r*value,col.g*value,col.b*value,.01+.16*t*t))
			parts.uv.append(Vector2(-2.+s*radius,t))
			parts.uv2.append(Vector2.ZERO)
		if j>0:
			var a:=k+2*(j-1)
			parts.order.append_array([a,a+1,a+2,a+1,a+3,a+2])

func palm():
	var lean:=spoke(rng.randf()*TAU)*rng.randf_range(.026,.109)
	var top:=lean+Vector3.UP*.776
	var trunk=[]
	for i in 17:
		var u:=i/16.
		trunk.append(top*u+lean*.39*sin(u*PI))
	stem(trunk,.028,.021,10)
	stem([top-Vector3.UP*.072,top-Vector3.UP*.021,top],.027,.047,9)
	# Spiral phyllotaxis. Mature fronds arch below the fresh upright spears.
	var phase:=rng.randf()*TAU
	for i in 24:
		var age:=i/23.
		var d:=spoke(phase+i*2.39996+rng.randf_range(-.12,.12))
		var cross_dir:=d.cross(Vector3.UP)
		var radius:float=(.115+.322*sin(age*2.32))*rng.randf_range(.87,1.07)
		var rise:=.324-.10*age+rng.randf_range(-.05,.06)
		var bend:=.053+.402*age+rng.randf_range(-.048,.047)
		var spine=[]
		var n:=15 if far else 32
		var saved:=rng.state
		var hue:=Color(.404,.538,.229).lerp(Color(.152,.281,.183),age)
		if i>21: hue=hue.lerp(Color(.49,.332,.112),.57)
		for j in n+1:
			var u:=(float(j)+(rng.randf_range(-.31,.31) if j>0 and j<n else 0.))/n
			var base:=top+d*(radius*u)+Vector3.UP*(rise*u-bend*u*u)
			spine.append(base)
			if u<.11: continue
			var reach:float=(.013+.076*sin(PI*pow(u,1.23)))*rng.randf_range(.85,1.15)
			for s in [-1.,1.]:
				var axis:Vector3=(cross_dir*s+d*(.34+.7*u+rng.randf_range(-.13,.13))+Vector3.UP*(.31-.6*age-.52*u+rng.randf_range(-.16,.16)))*reach*rng.randf_range(.82,1.09)
				var width:Vector3=(d+Vector3.UP*(rise-2.*bend*u)/radius).normalized()*(.012 if far else .0058)*(.71+.38*sin(u*PI))
				leaf(base,axis,width.rotated(axis.normalized(),rng.randf_range(-.38,.38)),hue*rng.randf_range(.83,1.12),(Vector3.UP*.74+d*(age+.24)+cross_dir*s*.42).normalized(),.33)
		stem(spine,.004,.0008,3)
		rng.state=saved


# The same scaffold is sampled at both viewing distances. Leaf density
# changes independently so a distant crown keeps its forks and gaps.
func branches():
	var bush:bool=spec.get("bush",false)
	var flat:=species=="acacia"
	var phase:=rng.randf()*TAU
	var width:float=spec.wide*(.99 if flat else .86)
	var thick:=.027 if bush else .046
	var trunk:=[Vector3.ZERO]
	var tilt:=spoke(phase)*(.032 if bush else .103)
	for i in range(1,7):
		var f:=i/6.
		trunk.append(Vector3.UP*f*(.126 if bush else (.50 if flat else .344))+tilt*f+spoke(phase+1.52)*sin(5.1*f)*thick*.61)
	stem(trunk,thick,.49*thick,8)
	var leaders:=6 if bush else 4
	for i in leaders:
		var az:=phase+TAU*(i+rng.randf_range(-.19,.19))/leaders
		var d:=spoke(az)
		var start:Vector3=trunk[6-i]
		if bush: start=d*width*.145-Vector3.UP*.015
		var elbow:=start+d*width*rng.randf_range(.20,.42)+Vector3.UP*rng.randf_range(.095,.205)
		var high:=rng.randf_range(.71,.89) if flat else rng.randf_range(.51,.82)
		if bush:
			high*=.59+.48*absf(sin(az*1.6+phase))
			if species=="burnet": high*=.77
			if species=="oleander": high*=1.18
		var end:=d*width*rng.randf_range(.47,.77)+Vector3.UP*high
		if bush: end+=d*width*.19
		var joint:=elbow.lerp(end,.55)+spoke(az+1.57)*rng.randf_range(-.08,.08)
		stem([start,start.lerp(elbow,.43)+Vector3.UP*.031,elbow,joint,end],thick*.67,.009,6)
		for j in 3:
			var root:Vector3=[joint,elbow,end][j]
			var a:float=az+[-1.04,1.03,.0][j]+rng.randf_range(-.27,.27)
			var tip:=end+spoke(a)*width*rng.randf_range(.18,.50)
			if j==0:
				tip=end*.52+spoke(a)*width*.31
				tip.y=high+.095
			tip.y+=rng.randf_range(-.069,.102)
			var bend:=root.lerp(tip,.48)+spoke(a)*.046+Vector3.UP*rng.randf_range(-.051,.034)
			stem([root,bend,tip],.012,.004,4)
			spray(tip,a,bush,flat)

func spray(tip:Vector3,az:float,bush:bool,flat:bool):
	var cloud:=.193 if flat else (.28 if bush else .181)
	var fine:=species in ["tamarisk","oleander","broom"]
	for j in (6 if bush else 7):
		var outward:=spoke(j*2.4+az+rng.randf_range(-.26,.26))
		var shoot:=tip+outward*cloud*rng.randf_range(.35,1.13)
		shoot.y+=rng.randf_range(-.125,.123)*(.53 if flat else 1.)
		var middle:=tip.lerp(shoot,.54)+Vector3.UP*.034
		if species=="tamarisk": shoot.y-=rng.randf_range(.045,.138)
		stem([tip,middle,shoot],.0055,.0014,3)
		var sun:=clampf(shoot.y*.78+.14*(shoot-tip).y+rng.randf_range(-.16,.21),.0,1.)
		var hue:=Color(.108,.187,.074).lerp(Color(.453,.564,.185),sun)
		if species in ["tamarisk","sage"]: hue=hue.lerp(Color(.265,.399,.224),.57)
		if species=="burnet": hue=hue.lerp(Color(.413,.382,.114),.37)
		var blades:=8 if far else (6 if flat else (17 if bush else 19))
		var saved:=rng.state
		for b in blades:
			var u:=(float(b)+rng.randf())/blades
			var side:=outward.rotated(Vector3.UP,(1. if b%2 else -1.)*rng.randf_range(.55,1.81))
			var axis:Vector3=(side*.85+outward*.39+Vector3.UP*rng.randf_range(-.64,.89)).normalized()
			if species=="tamarisk": axis.y-=.43
			var origin:=tip.lerp(middle,2.*u) if u<.5 else middle.lerp(shoot,2.*u-1.)
			var span:=cloud*rng.randf_range(.294,.596)*(1.33 if far else 1.)
			if fine: span*=1.21
			if bush and not fine: span*=1.12
			var normal:Vector3=(outward*.39+side*.245+Vector3.UP*.72+(tip-Vector3.UP*.68)*.67).normalized()
			var tint:=hue*rng.randf_range(.81,1.12)*lerpf(.71,1.1,u)
			if b==blades-1 and j%3==0 and species in ["broom","oleander"]:
				tint=Color(.98,.39,.265) if species=="oleander" else Color(.98,.72,.115)
				for petal in 5:
					var ray:=spoke(az+TAU*petal/5.)
					leaf(shoot,(ray+Vector3.UP*.52)*.054,ray.cross(Vector3.UP)*.022,tint,Vector3.UP,.12)
				continue
			var wide:float=(.46 if far else (.157 if fine else .276))
			var edge:=axis.cross(Vector3.UP).normalized().rotated(axis.normalized(),rng.randf_range(-.68,.68))
			if flat and not far:
				feather(origin,axis*span*1.52,edge*span*.455,tint,normal)
			else:
				leaf(origin,axis*span,edge*span*wide*.95,tint,normal,.23)
		rng.state=saved

