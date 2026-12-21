extends SceneTree
const Home=preload("res://view/living_home.gd")
const Labels=["limestone_native","limestone_dressed","clay_mudbrick","earth_plaster","lime_plaster","roof_packed_clay","timber_aged","reed_dry","textile_wool","textile_madder","textile_flax","ceramic_terracotta","recess","hearth"]
const SIZES=[0,2,2,3,3,3,4,5]
var materials={}
var noise
func _init():
	var gen=FastNoiseLite.new()
	gen.seed=1020
	gen.frequency=.042
	gen.fractal_octaves=4
	noise=gen.get_seamless_image(256,256)
	for i in range(1,8):
		export_one(i)
		for v in range(3):
			var item=Home.new()
			item.build(i,SIZES[i],null,v)
			var r=SIZES[i]*.5
			for ch in item.get_children():
				var bounds=ch.get_aabb()
				assert(bounds.position.x>=-r and bounds.end.x<=r and bounds.position.z>=-r and bounds.end.z<=r)
			item.free()
	print("CHECKED 21 VARIANTS")
	quit()

func material(k):
	if materials.has(k): return materials[k]
	var m=StandardMaterial3D.new()
	m.resource_name=Labels[k]
	m.vertex_color_use_as_albedo=true
	m.metallic=0.
	m.roughness=.89
	var img=Image.create(256,256,false,Image.FORMAT_RGB8)
	var rows=[9,7,12][k] if k<3 else 1
	var cols=[4,3,5][k] if k<3 else 1
	for y in 256:
		for x in 256:
			var a=noise.get_pixel(x,y).r-.5
			var b=noise.get_pixel(x*6%256,y*6%256).r-.5
			var v=.88+.17*a+.16*b
			if k<3:
				var row=y*rows/256.+.031*b
				var col=x*cols/256.+floorf(row)*.5+.029*a
				var edge=minf((.5-absf(fposmod(col,1.)-.5))*2,.5-absf(fposmod(row,1.)-.5))
				v-=.2*(1.-smoothstep(.01,.08,edge))
			if k==6 or k==7: v+=.15*(noise.get_pixel(x,29*y%256).r-.5)
			img.set_pixel(x,y,Color(v,v,v))
	m.albedo_texture=ImageTexture.create_from_image(img)
	materials[k]=m
	return m

func export_one(i):
	var node=Home.new()
	node.name="H0"+str(i)
	node.build(i,SIZES[i])
	var bounds=AABB()
	for ch in node.get_children():
		var old=ch.mesh.surface_get_arrays(0)
		var groups={}
		for j in old[12]:
			var k=roundi(old[5][j].x)
			if not groups.has(k): groups[k]=[]
			groups[k].append(j)
		var mesh=ArrayMesh.new()
		for k in groups:
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(material(k))
			for j in groups[k]:
				var uv=old[4][j]
				if k==6 and old[5][j].y>.5: uv=Vector2(uv.y,uv.x)
				st.set_uv(uv)
				st.set_color(old[3][j].srgb_to_linear())
				st.set_normal(old[1][j])
				st.add_vertex(old[0][j]*4.)
			st.index()
			st.commit(mesh)
		ch.mesh=mesh
		ch.material_override=null
		ch.visibility_range_end=0.
		bounds=bounds.merge(mesh.get_aabb())
	var path="user://"+str(node.name)+".glb"
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	assert(doc.append_from_scene(node,state)==OK)
	assert(doc.write_to_filesystem(state,path)==OK)
	var test=GLTFState.new()
	assert(doc.append_from_file(path,test)==OK)
	var loaded=doc.generate_scene(test)
	assert(loaded and loaded.find_child("Roofs",true,false))
	print("GLB ",node.name," ",bounds," triangles ",node.tris," groups ",loaded.get_child_count())
	loaded.free()
	node.free()








