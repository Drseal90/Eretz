extends RefCounted
## Fractured limestone on the solid rock mask. Coordinates in map cells.
const Terrain=preload("res://sim/terrain.gd")
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var pockets=[]
var pieces=0
var detail:=true
var spacing:=1.12

# Match the dip of the strata in the rock material.
func dip(p:Vector2)->float:
	return .16*sin(.76*p.x+.47*p.y)+.063*sin(1.68*p.y-.31*p.x)

func triangle(a:Vector3,b:Vector3,c:Vector3,shade:Vector3,tint:float):
	var n=(c-a).cross(b-a)
	if n.length_squared()<.000000000001: return
	n=n.normalized()
	for p in [a,b,c]:
		vertices.append(p)
		normals.append(n)
	for value in [shade.x,shade.y,shade.z]:
		colors.append(Color(value,1.,tint))

# Weight by corner angle so a diagonal across a broad face does not bias
# the shared normal. Keep the original face normal at hard creases.
func soften(first:int):
	var sums:Dictionary={}
	for t in range(first,vertices.size(),3):
		for j in 3:
			var p:Vector3=vertices[t+j]
			var angle:float=(vertices[t+(j+1)%3]-p).angle_to(vertices[t+(j+2)%3]-p)
			sums[p]=sums.get(p,Vector3.ZERO)+normals[t]*angle
	for k in range(first,vertices.size()):
		var avg:Vector3=sums[vertices[k]].normalized()
		var face:Vector3=normals[k]
		var blend:=.83*smoothstep(.62,.93,face.dot(avg))
		normals[k]=face.lerp(avg,blend).normalized()

# A fractured block has a broad buried foot, variable batter, an oblique
# shoulder and an inclined cap. Adjacent blocks lean along a common fault.
func block(at:Vector2,base:float,radius:float,height:float,cap:float,lean:Vector2,chips:=false):
	pieces+=1
	var first:=vertices.size()
	var count=rng.randi_range(5,7) if chips else rng.randi_range(9,13)
	var rot=rng.randf_range(0.,TAU)
	var axis=Vector2(rng.randf_range(.72,1.21),rng.randf_range(.74,1.14))
	var tint=rng.randf_range(.12,.91)
	var rim=[]
	var shade=[]
	var slope=Vector2.from_angle(rot)*minf(height*.13,radius*.26)
	var notch=rng.randi_range(0,count-1)
	for i in count:
		var angle=rot+TAU*(i+rng.randf_range(-.19,.19))/count
		var broke=i==notch and not chips
		var r=rng.randf_range(.84,1.13)*(.70 if broke else 1.)
		rim.append(Vector2.from_angle(angle)*axis*r)
		shade.append(.55 if broke else rng.randf_range(.85,1.))
	var levels=[-.19,.48,.89] if chips else [-.14,.12,.45,.74,.90,.976]
	var scales=[1.,.89,.53] if chips else [1.25,1.10,lerpf(.70,1.01,cap),lerpf(.52,.96,cap),cap+.12,cap*.81]
	# Hard layers overhang softer beds. Use world elevation to align ledges
	# across adjacent pillars. Keep rubble placement independent of tessellation.
	var roundness:=smoothstep(-.72,.86,sin(at.x*1.27+at.y*.73)+.57*cos(at.y*2.37))
	var center:=base+height*.55+dip(at)
	var ledge:=(roundf(center/spacing-.12)+.12)*spacing
	var lip:=(ledge-center)/maxf(.01,height)+.55
	var carved:=detail and not chips and height>.81 and lip>.36 and lip<.694
	if carved:
		levels=[-.14,.12,lip-.14,lip-.044,lip,lip+.065,.845,.93,.979]
		var mid:=lerpf(1.09,cap+.09,lip)
		scales=[1.25,1.10,mid+.072,mid,mid,mid-.018,cap+.134,cap+.04,cap*.74]
	var prev=[]
	var prev_ao=[]
	for j in levels.size():
		var row=[]
		var ao=[]
		for i in count:
			var f:float=levels[j]
			var v:Vector2=rim[i]
			var extra:=carved and j in [3,4,5]
			var width:float=scales[j]*(1. if extra else rng.randf_range(.94,1.055))
			var occlusion:=1.
			if not chips:
				var pos:=at+v*radius
				var channel:=sin(6.31*pos.x+3.43*pos.y+.64*sin(4.6*pos.y)+.74*f)
				var cut:=smoothstep(.44,1.,channel)*smoothstep(.06,.45,f)
				width*=1.-.18*cut-.22*roundness*smoothstep(.67,1.,f)
				occlusion-=.14*cut
				if extra:
					var wear:=smoothstep(-.94,.72,sin(pos.x*2.33-pos.y*1.81)+.37*channel)
					var shift:=clampf((dip(at)-dip(pos))/height,-.046,.046)
					f+=shift
					width+=wear*[-.117,.09,.046][j-3]
					if j==3: occlusion*=1.-.31*wear
			var xz=at+v*radius*width+lean*maxf(f,0.)
			var jitter:=0. if extra else rng.randf_range(-.036,.036)
			if carved: jitter*=.52
			var tilt:=maxf(f,0.) if not carved else smoothstep(lip+.055,1.,f)
			var y=base+height*(f+jitter)+v.dot(slope)*tilt
			if not chips:
				y-=height*smoothstep(.61,1.,f)*(.05+.085*roundness)*smoothstep(-.78,.81,sin(3.61*xz.x+2.37*xz.y))
			# The face can overhang, but its rings must stay in vertical order.
				if j>0: y=maxf(y,prev[i].y+.012*height)
			row.append(Vector3(xz.x,y,xz.y))
			ao.append(occlusion*shade[i]*lerpf(.52,1.,smoothstep(-.06,.49,f)))
		if not chips and j>0:
			# Ease exposed shoulders, leaving the deep cut and buried foot fixed.
			var raw:=row.duplicate()
			for i in count:
				if i==notch: continue
				var mid:Vector3=(raw[(i+count-1)%count]+raw[(i+1)%count])*.5
				var eased:Vector3=raw[i].lerp(mid,.19 if j>=levels.size()-2 else .105)
				row[i]=Vector3(eased.x,raw[i].y,eased.z)
		if j>0:
			for i in count:
				var k=(i+1)%count
				triangle(prev[i],prev[k],row[k],Vector3(prev_ao[i],prev_ao[k],ao[k]),tint)
				triangle(prev[i],row[k],row[i],Vector3(prev_ao[i],ao[k],ao[i]),tint)
		prev=row
		prev_ao=ao
	var peak=Vector3(at.x+lean.x,base+height,at.y+lean.y)
	for i in count:
		var k=(i+1)%count
		triangle(prev[i],prev[k],peak,Vector3(prev_ao[i],prev_ao[k],1.),tint)
	if not chips: soften(first)
	return peak

func build(world:RefCounted,relief:RefCounted,rise:float)->ArrayMesh:
	var profile=relief.strata
	var q:int=profile.quality
	detail=q>0
	spacing=profile.profiles[profile.preset][1]
	var tall:float=profile.profiles[profile.preset][0]
	rng.seed=profile.seed_value+803
	var rubble=[]
	for y in world.height:
		for x in world.width:
			var cell=Vector2i(x,y)
			if world.terrain_at(cell)!=Terrain.ROCK: continue
			var p=Vector2(x+.5,y+.5)+Vector2(rng.randf_range(-.28,.28),rng.randf_range(-.28,.28))
			if profile.preset=="mixed":
				var mix_rock:float=profile.iron(p)
				tall=lerpf(profile.profiles.limestone[0],profile.profiles.red[0],mix_rock)
				spacing=lerpf(profile.profiles.limestone[1],profile.profiles.red[1],mix_rock)
			var h=relief.bedrock_at(p)*rise
			var sea=false
			var edge=false
			for side in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]:
				var adj=cell+side
				if not world.in_bounds(adj): continue
				var terrain=world.terrain_at(adj)
				if terrain==Terrain.SEA: sea=true
				if terrain==Terrain.PLAIN or terrain==Terrain.SAND:
					edge=true
					rubble.append(Vector2(adj)+Vector2(.5,.5)-Vector2(side)*.25)
			if h<.045: continue
			var inland=y<16
			var group=.5+.5*sin(.63*p.x+.24*p.y+sin(p.x*.49))
			var strength=(.42+1.06*group)*smoothstep(.04,1.67,h)
			var sharp=clampf(group*.74+rng.randf_range(-.12,.3),.0,1.)
			var cap=lerpf(.73,.327,sharp)
			var height=h+tall*rng.randf_range(.47,1.08)*(.46+strength)
			var radius=rng.randf_range(.74,1.22)
			if not inland:
				height=h+tall*rng.randf_range(.31,.91)*smoothstep(.0,.63,h)
				radius*=.93
			if sea: radius*=.83
			var lean=Vector2(.16*sin(p.x*.58)+rng.randf_range(-.12,.12),rng.randf_range(-.29,.08))*radius
			var foot=maxf(-.08,h-radius*1.07)
			var peak=block(p,foot,radius,height-foot,cap,lean)
			if (edge or h<.88) and not sea and h>.12 and cap>.32 and rng.randf()<.32:
				pockets.append(peak)
			if q>0 and (edge or sea or rng.randf()<.28):
				var dir=Vector2.from_angle(rng.randf_range(0.,TAU))
				var flank=p+dir*radius*.66
				var base=relief.bedrock_at(flank)*rise
				var spur=block(flank,maxf(-.09,base-.64),radius*.61,maxf(.37,height*.76-maxf(-.09,base-.64)),cap*.98,lean*.68)
				if edge and not sea and rng.randf()<.32: pockets.append(spur)
	for p:Vector2 in rubble:
		if rng.randf()>.83: continue
		for j in [4,11,16][q]:
			var a=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.07,1.92)
			if not world.in_bounds(Vector2i(a)) or world.terrain_at(Vector2i(a)) not in [Terrain.SAND,Terrain.PLAIN]: continue
			var fan=relief.apron(a)
			if fan<.065: continue
			var r=(.35+.78*fan)*(rng.randf_range(.14,.36) if j<2 else rng.randf_range(.034,.14))
			block(a,relief.height_at(a)*rise-.21*r,r,r*rng.randf_range(.65,1.49),.4,Vector2.ZERO,true)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var mesh=ArrayMesh.new()
	if not vertices.is_empty(): mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
