extends RefCounted
## Decoration outside the original 64x64 cells. The innermost row
## uses the exact coastline vertices of Land3D, including the seabed.
const Terrain=preload("res://sim/terrain.gd")
const RINGS=84
const SIZE=64

# Sun, horizon, reflected daylight. Same order as the L shortcut.
const SUN=[Color("fff8ef"),Color("ffbc86")]
const SKY=[Color("dbcfb9"),Color("c5dbe2"),Color("eaa27b")]
const WATER_LIGHT=[Vector3(1.,1.,1.),Vector3(1.02,1.04,1.05),Vector3(.94,.86,.91)]

static func horizon(phase:int,rain:float,dust:float)->Color:
	return SKY[phase].lerp(Color("9aabb9"),rain).lerp(Color("cc965e"),dust)

static func fly(group:Node3D,time:float,level:float):
	if group.get_child_count()==0:
		var wing=ImmediateMesh.new()
		var feather=StandardMaterial3D.new()
		feather.cull_mode=BaseMaterial3D.CULL_DISABLED
		feather.vertex_color_use_as_albedo=true
		feather.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		wing.surface_begin(Mesh.PRIMITIVE_TRIANGLES,feather)
		for p in [Vector3(0,0,-.09),Vector3(0,0,.038),Vector3(.19,.055,-.045),Vector3(.19,.055,-.045),Vector3(0,0,.038),Vector3(.37,-.052,.13)]:
			wing.surface_set_color(Color("394454") if p.x>.32 else Color("ede5d5"))
			wing.surface_add_vertex(p)
		wing.surface_end()
		for i in 5:
			var bird=Node3D.new()
			var body=MeshInstance3D.new()
			var torso=SphereMesh.new()
			torso.radial_segments=8
			torso.rings=4
			torso.radius=.036
			torso.height=.31
			body.mesh=torso
			body.rotation.x=PI*.5
			body.position.z=-.025
			bird.scale=Vector3.ONE*.76
			group.add_child(bird)
			for side in [-1,1]:
				var part=MeshInstance3D.new()
				part.mesh=wing
				part.scale.x=side
				bird.add_child(part)
			bird.add_child(body)
	for i in 5:
		var bird=group.get_child(i)
		var angle=time*(.25+i*.006)+i*.18
		var radius=6.+i*.51
		bird.position=Vector3(32.+radius*cos(angle),level+2.25+.38*sin(angle*3.+i),30.+radius*sin(angle))
		bird.rotation=Vector3(0,PI-angle,.17*sin(angle))
		var flap=.48*sin(time*10.+i)*smoothstep(.1,.8,sin(time*1.5+i))
		bird.get_child(0).rotation.z=-flap
		bird.get_child(1).rotation.z=flap

static func plant(x:int,y:int,kind:int,pick:int,normal:Array)->Array:
	if kind!=Terrain.PLAIN: return normal
	var p=Vector2(x+.5,y+.5)
	var r=pick%100
	var pond=p.distance_to(Vector2(12.5,9.5))
	var shore=22.5+5.0*sin(x/9.0)-p.y
	if pond<6.6 and pond>3.65:
		if Vector2i(x,y) in [Vector2i(8,10),Vector2i(9,12),Vector2i(12,14),Vector2i(15,6),Vector2i(14,5),Vector2i(7,9)]: return ["palm"]
		if r<15: return ["tamarisk"]
		if r<47: return ["oleander" if r%3==0 else "burnet"]
		return []
	var bank=absf(p.x-27.-2.3*sin(p.y*.32)-.9*sin(p.y*.64))
	if bank>.65 and bank<2.1 and shore>2. and p.y<23.:
		if r<6: return ["acacia"]
		if r<28: return ["oleander" if r%4==0 else "burnet"]
	var grove=minf(p.distance_to(Vector2(33,16)),p.distance_to(Vector2(55,12)))
	if grove<3.6 and shore>2.5:
		if r<12: return ["acacia"]
		if r<22: return ["tamarisk"]
		if r<52: return ["sage" if r%2 else "burnet"]
	if shore>2.6 and shore<5.4 and (sin(.54*x)+sin(.21*x))>.46:
		if r<8: return ["tamarisk"]
		if r<36: return ["burnet"]
	return normal

static func geometry(high:PackedFloat32Array,sub:int,sea:float,water:bool)->ArrayMesh:
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var triangles=PackedInt32Array()
	var noise=FastNoiseLite.new()
	noise.seed=7821
	noise.frequency=.073
	noise.fractal_octaves=4
	var n=SIZE*sub
	var stride=n+1
	var sides=[Vector2(0,0),Vector2(0,SIZE),Vector2(SIZE,SIZE),Vector2(SIZE,0)]
	for side in 4:
		var first=vertices.size()
		for j in RINGS+1:
			var d=.19*j+.021*j*j
			for i in stride:
				var edge:Vector2=sides[side].lerp(sides[(side+1)%4],float(i)/n)
				var p=Vector2(32,32)+(edge-Vector2(32,32))*(1.0+d/32.0)
				var y=sea
				if not water:
					var source=high[roundi(edge.y*sub)*stride+roundi(edge.x*sub)]
					var height=noise.get_noise_2d(p.x,p.y)
					var coast=22.5+5.0*sin(p.x/9.0)
					var margin=coast-p.y
					var ridge=smoothstep(4.,24.,margin)*(1.0+smoothstep(16.,56.,d))
					var ranges=pow(1.0-absf(height),2)*(.5+.5*sin(.36*p.y+.08*p.x+height*3.0))
					var valley=.38+.62*smoothstep(-.8,.75,sin(p.x*.173+p.y*.085)+height*.54)
					var rise=(.51+3.8*ranges+height*1.07)*valley*smoothstep(2.,18.,d)
					rise+=smoothstep(17.,49.,d)*(1.9+height*2.0)
					var terrain=sea+clampf(margin*.16,-2.6,.25)+ridge*rise
					y=lerpf(source,terrain,smoothstep(.0,5.,d))
				vertices.append(Vector3(p.x,y,p.y))
				colors.append(Color.BLACK if water else Color(.93,0,0))
				normals.append(Vector3.UP)
				if j>0 and i>0:
					var k=vertices.size()-1
					triangles.append_array([k-stride-1,k-stride,k,k-stride-1,k,k-1])
		if not water:
			for j in RINGS+1:
				for i in stride:
					var k=first+j*stride+i
					var u=vertices[k+int(i<n)]-vertices[k-int(i>0)]
					var v=vertices[k+stride*int(j<RINGS)]-vertices[k-stride*int(j>0)]
					normals[k]=v.cross(u).normalized()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
