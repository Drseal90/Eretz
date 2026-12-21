extends RefCounted
const River=preload("res://view/east_river.gd")
const Sea=preload("res://view/sea.gd")

# Use the water surface's distance field for both ground and pebble placement.
static func sculpt(parent,high:PackedFloat32Array,nx:int,sub:int,field:Dictionary,level:float):
	for j in range(8*sub,25*sub):
		for i in range(60*sub,75*sub):
			var p=Vector2(i,j)/sub
			var b=River.bend(p)
			if absf(b)<.01: continue
			var d=-Sea.at(field,p)[0]
			if d<-.37 or d>1.4: continue
			var at=j*nx+i
			var ramp=smoothstep(.0,.28+.10*sin(p.y*3.+p.x),d)*(1.-smoothstep(.41,1.09,d))
			var rim=.226+.058*sin(p.y*4.)+.032*cos(p.x*6.+p.y)+.045*sin(p.y*1.7+.9*p.x)
			if b<0.:
				high[at]+=rim*ramp*(-b)
			else:
				var sand=level+.062*smoothstep(-.045,.75,d)
				high[at]=lerpf(high[at],sand,b*ramp)
	var rng=RandomNumberGenerator.new()
	rng.seed=240176
	var poses=[]
	var colors=[]
	var palette=[Color("ad906f"),Color("947553"),Color("b59878"),Color("887768"),Color("ab8761")]
	var occupied=[]
	var variations=[]
	# Broken lenses of sorted shingle, elongated along the waterline.
	for k in 88:
		var z=rng.randf_range(8.3,24.)
		var dir=Vector2(1 if k%2 else -1,0)
		var center=Vector2(River.axis(z),z)
		if k<24:
			center=Vector2(12.5,9.5) if k<10 else River.SPRING
			dir=Vector2.from_angle(rng.randf()*TAU)
		var lo=0.
		var hi=5.
		for j in 10:
			var r=(lo+hi)*.5
			if Sea.at(field,center+dir*r)[0]>0.: lo=r
			else: hi=r
		center+=dir*(lo+rng.randf_range(-.14,.32))
		if River.bend(center)<-.32: continue
		var n=Vector2(Sea.at(field,center+Vector2.LEFT*.1)[0]-Sea.at(field,center+Vector2.RIGHT*.1)[0],Sea.at(field,center+Vector2.UP*.1)[0]-Sea.at(field,center+Vector2.DOWN*.1)[0]).normalized()
		var tangent=n.orthogonal()
		var span=rng.randf_range(.23,.67)
		var tone=palette[rng.randi_range(0,4)]
		var base=rng.randf_range(.049,.108)
		for j in rng.randi_range(9,23):
			var offset=Vector2.ZERO if j==0 else Vector2(rng.randfn()*.55,rng.randfn()*.23)
			var p=center+span*(offset.x*tangent+offset.y*n)
			var d=-Sea.at(field,p)[0]
			if d<-.24 or d>.56 or River.bend(p)<-.46: continue
			var size=base*.89 if not j else base*rng.randf_range(.22,.83)*exp(-.87*offset.length())
			if size<.013: continue
			var overlap=false
			for spot in occupied:
				if p.distance_squared_to(Vector2(spot.x,spot.y))<pow(.87*(spot.z+size),2.):
					overlap=true
					break
			if overlap: continue
			var grid=p*sub
			var a=int(grid.y)*nx+int(grid.x)
			var f=grid-grid.floor()
			var y=lerpf(lerpf(high[a],high[a+1],f.x),lerpf(high[a+nx],high[a+nx+1],f.x),f.y)
			var dx=lerpf(high[a+1]-high[a],high[a+nx+1]-high[a+nx],f.y)*sub
			var dz=lerpf(high[a+nx]-high[a],high[a+nx+1]-high[a+1],f.x)*sub
			if absf(y-level)>.14 or dx*dx+dz*dz>.42: continue
			var up=Vector3(-dx,1.,-dz).normalized()
			var b=Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,-tangent.angle()+rng.randfn()*.62)
			var scale=Vector3(size,size*rng.randf_range(.32,.61),size*rng.randf_range(.51,.89))
			var pos=Vector3(p.x,y,p.y)-up*scale.y*rng.randf_range(.17,.48)
			poses.append(Transform3D(b.scaled_local(scale),pos))
			occupied.append(Vector3(p.x,p.y,size))
			var wet=1.-smoothstep(-.09,.29,d)
			colors.append(tone.lerp(palette[rng.randi_range(0,4)],rng.randf_range(.12,.66)).darkened(.21*wet+rng.randf_range(.01,.11)))
			variations.append(Color(rng.randf(),rng.randf(),rng.randf(),wet))
	var stone=SphereMesh.new()
	stone.height=2.
	stone.radius=1.
	stone.radial_segments=24
	stone.rings=13
	var mat=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""shader_type spatial;
uniform float wet_film=0.;
varying vec3 local;
varying vec4 grain;
void vertex(){
 grain=INSTANCE_CUSTOM;
 vec3 p=VERTEX;
 float power=2.28+grain.x*.96;
 float radius=pow(dot(pow(abs(p),vec3(power)),vec3(1.)),1./power);
 p/=max(radius,.001);
 p.xz*=1.+vec2(.32*(grain.y-.5)*p.z,.35*(grain.z-.5)*p.x);
 p.y+=.11*p.x*(grain.z-.5)+.059*sin(p.z*3.+grain.y*6.)*p.x;
 NORMAL=normalize(sign(p)*pow(abs(p),vec3(power-1.)));
 VERTEX=p;
 local=p;
}
void fragment(){
 float fleck=sin(local.x*6.+grain.x*8.+sin(local.z*7.))*sin(local.z*4.+local.y*7.);
 float vein=sin(local.y*10.+local.x*3.+grain.z*5.+fleck*.6);
 ALBEDO=COLOR.rgb*(.76+.24*smoothstep(.18,.84,local.y))*(1.+.038*fleck+.036*vein);
 float film=wet_film*(.66+.34*smoothstep(-.2,.65,local.y));
 ALBEDO*=mix(vec3(1.),vec3(.54,.61,.7),film);
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 ALBEDO=mix(ALBEDO,vec3(.48,.57,.64),edge*.48*film);
 ROUGHNESS=mix(.87-.26*grain.w,.097,film);
 SPECULAR=.22+.52*film;
}"""
	mat.shader=shader
	stone.material=mat
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.use_custom_data=true
	batch.mesh=stone
	batch.instance_count=poses.size()
	for i in poses.size():
		batch.set_instance_transform(i,poses[i])
		batch.set_instance_color(i,colors[i])
		batch.set_instance_custom_data(i,variations[i])
	var node=MultiMeshInstance3D.new()
	node.name="RiverPebbles"
	node.multimesh=batch
	parent.add_child(node)

