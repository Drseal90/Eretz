extends RefCounted
# A loose patch, not a radial fan. Normalised height is scaled per instance,
# horizontal spread is in map cells. A shared breeze bows the upper third.
static var cache:Dictionary={}
static func mesh(variant:int,far:bool)->ArrayMesh:
	var key:=Vector2i(variant,int(far))
	if cache.has(key): return cache[key]
	var rng:=RandomNumberGenerator.new()
	rng.seed=672391+variant
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var n:=13 if far else 34
	var arcs:=2 if far else 5
	for b in n:
		var angle:=b*2.39996+rng.randf_range(-.32,.32)
		var root:=Vector3(cos(angle),0,sin(angle))*sqrt(rng.randf())*.239
		var direction:=rng.randf_range(-2.9,2.9)
		var d:=Vector3(cos(direction),0,sin(direction))
		var across:=d.cross(Vector3.UP)
		var tall:=rng.randf_range(.58,1.09)
		var reach:=rng.randf_range(.049,.164)*tall
		var breadth:=rng.randf_range(.0036,.0078)* (2.15 if far else 1.)
		var hue:=rng.randf()
		var twist:=rng.randf_range(-1.25,1.25)
		var curl:=rng.randf_range(.145,.515)
		var offset:=pos.size()
		for j in arcs+1:
			var u:=float(j)/arcs
			var center:=root+across*(.018*sin(PI*u)*twist)+d*reach*(.15*u+.85*u*u)+Vector3.UP*tall*(u-curl*u*u*u)
			var edge:=across.rotated(Vector3.UP,twist*u)*breadth*(1.-.977*pow(u,1.35))
			for s in [-1.,1.]:
				pos.append(center+edge*s)
				normals.append(Vector3.UP)
				uv.append(Vector2(hue,u))
			if j>0:
				var i:=offset+2*(j-1)
				indices.append_array([i,i+1,i+2,i+1,i+3,i+2])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	cache[key]=m
	return m

