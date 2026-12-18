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

static func geometry(high:PackedFloat32Array,sub:int,sea:float,water:bool,backdrop:=true,size:=SIZE)->ArrayMesh:
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var triangles=PackedInt32Array()
	var noise=FastNoiseLite.new()
	noise.seed=7821
	noise.frequency=.073
	noise.fractal_octaves=4
	var n=size*sub
	var half_size=Vector2.ONE*size*.5
	var stride=n+1
	var sides=[Vector2(0,0),Vector2(0,size),Vector2(size,size),Vector2(size,0)]
	for side in 4:
		var first=vertices.size()
		for j in RINGS+1:
			var d=.19*j+.021*j*j
			for i in stride:
				var edge:Vector2=sides[side].lerp(sides[(side+1)%4],float(i)/n)
				var p=half_size+(edge-half_size)*(1.0+d/half_size.x)
				var y=sea
				if not water:
					var source=high[roundi(edge.y*sub)*stride+roundi(edge.x*sub)]
					var height=noise.get_noise_2d(p.x,p.y)
					var coast=(22.5+5.0*sin(p.x/9.0))*(2.27 if size==87 else 1.)
					var margin=coast-p.y
					if size==87 and p.x>75.: margin=minf(margin,82.-p.x-.108*p.y)
					var ridge=smoothstep(4.,24.,margin)*(1.0+smoothstep(16.,56.,d))
					var ranges=pow(1.0-absf(height),2)*(.5+.5*sin(.36*p.y+.08*p.x+height*3.0))
					var valley=.38+.62*smoothstep(-.8,.75,sin(p.x*.173+p.y*.085)+height*.54)
					var rise=(.51+3.8*ranges+height*1.07)*valley*smoothstep(2.,18.,d)
					rise+=smoothstep(17.,49.,d)*(1.9+height*2.0)
					var terrain=sea+clampf(margin*.16,-2.6,.25)+(ridge*rise*.78 if backdrop else smoothstep(1.,8.,margin)*height*.045)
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




