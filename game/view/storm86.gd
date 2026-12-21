extends RefCounted
const Sea=preload("res://view/sea.gd")
const SLOTS=8
const LIMIT=2600
var zones=[]
var sheets=[]
var atlas:ImageTexture
var pixels=PackedFloat32Array()
var packet=PackedFloat32Array()
var droplet:MultiMesh
var spray=[]
var mist:MultiMesh
var rng=RandomNumberGenerator.new()
var time=0.
var credit=0.
var serial=1
var next={}
var old={}
var hits=0
var rock_hits=0
var curls=0
var peak=Vector4.ZERO
var enabled=false
var wet_map
var air_active=false

func setup(h):
	enabled=h.fleet.hydro.available
	if not enabled: return
	rng.seed=860033
	packet.resize(576*576)
	pixels.resize(4096*SLOTS)
	atlas=ImageTexture.create_from_image(Image.create_from_data(32,32*SLOTS,false,Image.FORMAT_RGBAF,pixels.to_byte_array()))
	var surface=PlaneMesh.new()
	surface.size=Vector2(5.72,1.)
	surface.subdivide_depth=45
	surface.subdivide_width=74
	for i in SLOTS:
		zones.append(null)
		var node=MeshInstance3D.new()
		node.name="Plunger"+str(i)
		node.mesh=surface
		node.layers=2
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=6.
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://view/break86.gdshader")
		mat.render_priority=1
		mat.set_shader_parameter("slot86",float(i))
		mat.set_shader_parameter("foam86",h.land.Sea3D.foam_texture())
		mat.set_shader_parameter("flow86",atlas)
		node.material_override=mat
		node.hide()
		h.land.add_child(node)
		sheets.append(node)
	var cloud=MultiMeshInstance3D.new()
	droplet=MultiMesh.new()
	droplet.transform_format=MultiMesh.TRANSFORM_3D
	droplet.use_colors=true
	var ball=SphereMesh.new()
	ball.radial_segments=5
	ball.rings=3
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material=material
	droplet.mesh=ball
	droplet.instance_count=LIMIT
	droplet.visible_instance_count=0
	cloud.multimesh=droplet
	cloud.layers=2
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.custom_aabb=AABB(Vector3(0,-2,0),Vector3(96,9,96))
	h.land.add_child(cloud)
	var vapor=MultiMeshInstance3D.new()
	mist=MultiMesh.new()
	mist.transform_format=MultiMesh.TRANSFORM_3D
	mist.use_colors=true
	mist.mesh=QuadMesh.new()
	mist.instance_count=LIMIT
	mist.visible_instance_count=0
	vapor.multimesh=mist
	vapor.layers=2
	vapor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapor.custom_aabb=cloud.custom_aabb
	var haze=ShaderMaterial.new()
	haze.shader=preload("res://view/mist86.gdshader")
	haze.set_shader_parameter("spray_tex",h.land.Sea3D.foam_texture())
	haze.render_priority=2
	vapor.material_override=haze
	h.land.add_child(vapor)
	reset(h)

func reset(h):
	if not enabled: return
	for i in SLOTS:
		zones[i]=null
		sheets[i].hide()
		sheets[i].material_override.set_shader_parameter("bed86",h.land._sea_map)
	spray.clear()
	next.clear()
	old.clear()
	credit=0.
	droplet.visible_instance_count=0
	mist.visible_instance_count=0
	wet_map=h.land._sea_map
	air_active=false
	for mat in h.land._sea_mats.values():
		mat.set_shader_parameter("boil86",atlas)
		mat.set_shader_parameter("breaking86",false)

func launch(h,key,point,dir,strength,rock):
	var slot=zones.find(null)
	if slot<0: return
	var volume=h.fleet.hydro.ocean
	var current=volume.flow(point)
	strength=clampf(strength*(1.+volume.value(point,2)*.84-current.dot(dir)*.23),.05,1.12)
	dir=(dir+current*.27).normalized()
	serial=serial%900000+1
	var zone={id=serial,key=key,at=point,n=dir,age=0.,force=strength,rock=rock,hit=false,seen={},foam=0.}
	zones[slot]=zone
	var node=sheets[slot]
	node.position=Vector3(point.x,h.land._sea_level,point.y)
	node.rotation.y=atan2(dir.x,dir.y)
	var mat=node.material_override
	mat.set_shader_parameter("energy",strength)
	mat.set_shader_parameter("seed86",rng.randf()*12.)
	mat.set_shader_parameter("sea_tint",Vector3(.73,.85,.91))
	next[key]=time+1.04/(.197+.147*sqrt(h.land.sea.amp))+rng.randf()*.36

func schedule(h,ships,dt,wind,force):
	for i in ships.size():
		var s=ships[i]
		var pos=Vector2(s.pos.x,s.pos.z)
		var velocity=((pos-old.get(i,pos))/dt).limit_length(1.85)
		old[i]=pos
		if force<.24 or s.phase not in ["sail","shoal"] or time<next.get(i,0.): continue
		var axis=Vector2(sin(s.yaw),cos(s.yaw))
		var reach=.44+.78*absf(wind.dot(axis))
		var center=pos+velocity*1.24-wind*reach
		if Sea.at(h.land._sea_field,center)[0]<.08: center=pos
		launch(h,i,center,wind,force,false)
	if force<.24 or not is_instance_valid(h.land.surf80) or time<next.get("rock",0.): return
	var candidates=[]
	var focus=h.land.orbit.target
	for item in h.land.surf80.impacts:
		var point=item[0]
		var normal=item[1]
		var dot=-normal.dot(wind)
		if dot<.08: continue
		var dist=point.distance_to(Vector2(focus.x,focus.z))
		if dist>maxf(15.,h.land.orbit.dist*.72): continue
		var key=Vector2i(point*2.)
		if time<next.get(key,0.): continue
		candidates.append([dist-dot*1.8,point,normal,key,dot])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for item in candidates:
		var p=item[1]
		var free=true
		for z in zones:
			if z!=null and z.at.distance_to(p)<3.25 and z.age<2.44: free=false;break
		if not free: continue
		if zones.count(null)<2: break
		var n=(wind*.44-item[2]*.56).normalized()
		launch(h,item[3],p+item[2]*.27,n,force*(.63+.62*item[4]),true)
		next[item[3]]=time+3.35
		next["rock"]=time+.48
		break

func sample(slot,p):
	var z=zones[slot]
	var q=(p-z.at)*5.+Vector2(16.,16.)
	var i=slot*4096+4*(clampi(int(q.x),0,31)+32*clampi(int(q.y),0,31))
	return Vector3(pixels[i],-pixels[i+2],pixels[i+1])

func numerical(h,dt):
	credit+=dt
	var steps=floori(credit*30.+.000001)
	if steps<=0: return
	credit-=steps/30.
	packet[0]=-86.
	packet[1]=steps
	var centers=PackedVector4Array()
	for i in SLOTS:
		var z=zones[i]
		var k=4+i*12
		packet[k]=0.
		if z==null:
			centers.append(Vector4(-50,-50,0,0))
			continue
		packet[k]=z.id
		packet[k+1]=z.at.x
		packet[k+2]=z.at.y
		packet[k+3]=z.n.x
		packet[k+4]=z.n.y
		packet[k+5]=z.age
		packet[k+6]=z.force
		centers.append(Vector4(z.at.x,z.at.y,1.-smoothstep(2.28,3.48,z.age),0.))
	var data=ClassDB.class_call_static("EretzBasin85","solve",packet)
	pixels=data.slice(128,128+SLOTS*4096)
	atlas.update(Image.create_from_data(32,32*SLOTS,false,Image.FORMAT_RGBAF,pixels.to_byte_array()))
	for i in SLOTS:
		if zones[i]==null: continue
		var k=4+i*12
		peak=peak.max(Vector4(data[k+7],data[k+8],data[k+9],data[k+10]))
	for mat in h.land._sea_mats.values():
		mat.set_shader_parameter("centers86",centers)
		mat.set_shader_parameter("breaking86",true)

func splash(h,slot,at,amount,impact):
	var z=zones[slot]
	var n=z.n
	var tangent=Vector2(n.y,-n.x)
	var vol=sample(slot,at)
	for j in amount:
		if spray.size()>=LIMIT: break
		var spread=rng.randf_range(-1.,1.)
		var offset=tangent*spread*(.65 if impact else 1.9)
		var p=at+offset
		var r=rng.randf()
		var launch_speed=(2.15+3.66*r*r)*z.force*(1.08 if z.rock else .99)
		var dir=n*(-1. if z.rock else 1.)
		var lateral=dir*rng.randf_range(.12,1.36)+tangent*(spread*.81+rng.randf_range(-.7,.7))
		var v=Vector3(lateral.x,launch_speed,lateral.y)+vol*.24
		var y=h.land._sea_level+(.63 if impact else .88)*z.force
		var pos=Vector3(p.x,y+rng.randf_range(-.05,.18),p.y)
		var radius=rng.randf_range(.022,.073)*(1.-.44*r)
		spray.append([pos,v,radius,0.,rng.randf_range(.72,1.),j%3==0])

func step_spray(h,dt,wind):
	var total=0
	var mist_count=0
	for a in spray:
		a[3]+=dt
		var accel=Vector3(wind.x*.94,-9.81,wind.y*.94)-a[1]*.25
		a[0]+=a[1]*dt+accel*(.5*dt*dt)
		a[1]+=accel*dt
		if a[0].y<h.land._sea_level+.014 or a[3]>1.8: continue
		spray[total]=a
		var r=a[2]*(1.-.39*a[3])
		var basis=Basis(Quaternion(Vector3.UP,a[1].normalized()))*Basis.from_scale(Vector3(r,r*(1.+.23*a[1].length()),r))
		droplet.set_instance_transform(total,Transform3D(basis,a[0]))
		droplet.set_instance_color(total,Color(.85,.96,.99)*a[4])
		if a[5]:
			var size=.23+.75*a[3]+a[2]*2.4
			var opacity=.75*(1.-smoothstep(.06,.76,a[3]))*a[4]
			mist.set_instance_transform(mist_count,Transform3D(Basis.from_scale(Vector3.ONE*size),a[0]))
			mist.set_instance_color(mist_count,Color(1,1,1,opacity))
			mist_count+=1
		total+=1
	mist.visible_instance_count=mist_count
	spray.resize(total)
	droplet.visible_instance_count=total

func step(h,ships,dt):
	if not enabled: return
	if wet_map!=h.land._sea_map: reset(h)
	if dt<=0.: return
	time+=dt
	var sea=h.land.sea
	var force=smoothstep(1.16,1.9,sea.amp)
	var wind=h.fleet.pilot.wave(sea)
	if wind.length()<.8: wind=h.game.wind.dir()
	schedule(h,ships,dt,wind,force)
	if zones.count(null)==SLOTS:
		if air_active: reset(h)
		return
	air_active=true
	numerical(h,dt)
	for i in SLOTS:
		var z=zones[i]
		if z==null: continue
		z.age+=dt
		var node=sheets[i]
		node.visible=z.age<1.91
		if z.age<1.1:
			z.force=maxf(z.force,force*.91)
			node.material_override.set_shader_parameter("energy",z.force)
		node.material_override.set_shader_parameter("age",z.age)
		if z.age>3.48:
			zones[i]=null
			continue
		if z.age<.89 or z.age>1.88: continue
		var front=z.at+z.n*(2.38*(z.age-1.32)+.36)
		if z.age>=1.24 and not z.hit:
			z.hit=true
			curls+=1
			if z.rock: rock_hits+=1
			h.fleet.hydro.impacts.append(z.at)
			splash(h,i,z.at,142 if z.rock else 48,true)
		if z.age<1.49:
			z.foam+=dt*120.*z.force
			splash(h,i,front,int(z.foam),false)
			z.foam-=floor(z.foam)
		for j in ships.size():
			var s=ships[j]
			if s.phase not in ["sail","shoal","split"] or z.seen.has(j): continue
			var axis=Vector2(sin(s.yaw),cos(s.yaw))
			var p=Vector2(s.pos.x,s.pos.z)
			var rel=p-front
			var beam=.44+.81*absf(axis.dot(z.n))
			if absf(rel.dot(z.n))>beam or absf(rel.cross(z.n))>1.82: continue
			z.seen[j]=true
			var at=p-z.n*minf(beam,.82)
			var flow=sample(i,at)
			var kick=z.force*clampf(.94+.24*flow.y,.54,1.43)
			var motion=h.fleet.hydro.motion.get(j,[Vector3.ZERO,Vector3.ZERO])
			motion[1]+=Vector3(.93,axis.dot(z.n)*1.13,axis.cross(z.n)*1.74)*kick
			h.fleet.hydro.motion[j]=motion
			hits+=1
			splash(h,i,at,168,true)
	step_spray(h,dt,wind)
