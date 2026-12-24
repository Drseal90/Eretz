extends MultiMeshInstance3D
# Рисуем стаю по часам симуляции. Движение и освещение не меняют данные промысла.
const Sim=preload("res://sim/shoals101.gd")
const Z=[.151,.144,.128,.101,.068,.03,-.012,-.054,-.093,-.126,-.146]
const W=[.002,.012,.021,.03,.035,.036,.033,.027,.017,.009,.008]
const H=[.002,.012,.023,.035,.043,.046,.042,.034,.024,.014,.01]
const SHADE=["315e63","376765","477b79","7ea69a","b7c7a6","dbd6ac","a6beb2","729e94","4b817a","315f61","214857","234959"]
var shine
var surface
var strokes
var count=0
func vertex(p,c):
	surface.set_uv(Vector2(c.r,c.g))
	surface.add_vertex(p)
func triangle(a,b,c,col):
	vertex(a,col)
	vertex(b,col)
	vertex(c,col)
func ring(j,k):
	var a=TAU*k/12.
	return Vector3(cos(a)*W[j],sin(a)*H[j],Z[j])
func model():
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in Z.size()-1:
		for k in 12:
			var a=ring(j,k)
			var b=ring(j+1,k)
			var c=ring(j+1,k+1)
			var d=ring(j,k+1)
			var l=Color(SHADE[k])
			var r=Color(SHADE[(k+1)%12])
			# Более тёмная спина и светлая боковая линия.
			var factor=.93+.06*cos(j*.94)
			if k in [1,4]: factor=1.27
			if k in [2,3]: factor=.57
			if k in [0,5]: factor=1.38
			l*=factor
			r*=factor
			vertex(a,l)
			vertex(b,l)
			vertex(c,r)
			vertex(a,l)
			vertex(c,r)
			vertex(d,r)
	for side in [-1.,1.]:
		var fin=Color("397477")
		var root=Vector3(.024*side,.011,.073)
		triangle(root,Vector3(.034*side,-.013,.036),Vector3(.062*side,-.019,-.013),fin)
		triangle(Vector3(.019*side,-.017,-.048),Vector3(.044*side,-.02,-.083),Vector3(.018*side,.006,-.068),fin)
		for j in 8:
			var a=j*TAU/8.
			var b=(j+1)*TAU/8.
			var eye=Vector3(side*.025,.019,.109)
			triangle(eye,eye+Vector3(0,cos(a),sin(a))*.007,eye+Vector3(0,cos(b),sin(b))*.007,Color("101f27"))
		# Две лопасти хвоста вокруг выемки.
		var start=Vector3(0,.012*side,-.122)
		var tip=Vector3(.003,.053*side,-.214)
		var notch=Vector3(0,0,-.176)
		triangle(start,tip,notch,Color("346568"))
		triangle(start,notch,Vector3(0,0,-.123),Color("568688"))
		triangle(start,Vector3(0,.034*side,-.168),tip,Color("74948b"))
	triangle(Vector3(0,.039,.052),Vector3(0,.075,-.024),Vector3(0,.028,-.079),Color("326266"))
	var mesh=surface.commit()
	surface=null
	return mesh
func _init():
	shine=ShaderMaterial.new()
	shine.shader=preload("res://view/fish_scales101.gdshader")
	shine.render_priority=3
	material_override=shine
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=model()
	multimesh.instance_count=92
	multimesh.visible_instance_count=0
	strokes=MeshInstance3D.new()
	add_child(strokes)
	strokes.mesh=ImmediateMesh.new()
	strokes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority=4
	strokes.material_override=mat

func swim(s,t,k,seed,origin):
	var lag=.18*sin(seed*2.1)
	var time=t+lag
	var a=k*2.39996+.16*t+s.phase
	var radius=sqrt((k+.45)/s.capacity)
	var wave=.14*sin(time*1.07+s.phase)+.035*sin(time*1.9+seed)
	var d=radius*(.96+.05*cos(.88*time+seed))
	var offset=Vector3(d*cos(a+wave),0,.83*d*sin(a+wave))
	var glide=Vector3(.19*sin(time*1.57+s.phase),0,.16*cos(time*1.24+s.phase))
	return origin+offset+glide+Vector3(.039*sin(time*2.3+seed),0,.046*cos(time*1.9+seed))

func put_fish(pos,heading,seed,dive,bank,beat,scale_f):
	var basis_f=Basis(Vector3.UP,heading).scaled(Vector3.ONE*scale_f)
	multimesh.set_instance_transform(count,Transform3D(basis_f,pos))
	multimesh.set_instance_custom_data(count,Color(seed,beat,dive,bank))
	count+=1
func ringlets(mesh,p,age):
	for k in 32:
		var a=k*TAU/32.
		var b=(k+1)*TAU/32.
		var col=Color(.81,.98,.91,(.20+.12*sin(a*3.+age))*sin(PI*age))
		var radius=.026+.194*age
		var d=Vector3(cos(a),0,sin(a))
		var e=Vector3(cos(b),0,sin(b))
		mesh.surface_set_color(col)
		for v in [p+d*radius,p+d*(radius+.007),p+e*radius,p+e*radius,p+d*(radius+.007),p+e*(radius+.007)]:
			mesh.surface_add_vertex(v)
func update_fish(b):
	var t=b.sea_clock
	shine.set_shader_parameter("clock",t)
	count=0
	var mist=strokes.mesh
	mist.clear_surfaces()
	var ripples=false
	for idx in b.shoals.size():
		var s=b.shoals[idx]
		var g=b.gear[s.zone]
		var time=b.voyages[s.zone]
		var active=g.school==idx and g.cast
		var drop=clampf((time-11.96)*1.85,0.,1.) if active else 0.
		var panic=sin(PI*drop)
		var pull=smoothstep(14.25,17.91,time) if active else 0.
		var caught=g.aboard if active and g.checked and time<17.64 else 0
		var trend=Sim.location(s,t+.9)-Sim.location(s,t-.9)
		var current=Vector3(.31*cos(t*1.57+s.phase),0,-.20*sin(t*1.24+s.phase))+trend*.52
		var side=Vector3(current.z,0,-current.x).normalized()
		var origin=Sim.location(s,t)
		var ahead=Sim.location(s,t+.24)
		var behind=Sim.location(s,t-.24)
		var positions=[]
		for k in s.n+caught:
			var seed=fposmod(1.784*k+idx*.97,TAU)
			var p=swim(s,t,k,seed,origin)
			var delta=swim(s,t+.24,k,seed,ahead)-swim(s,t-.24,k,seed,behind)
			var dir=current.normalized().rotated(Vector3.UP,clampf(delta.dot(side)*2.6,-.79,.79)+.13*sin(seed+2.*t))
			var bank=sin(t*2.4+seed)*.64+sin(t*1.46+s.phase)*.32
			var pulse=.5+.5*cos(t*1.56+seed)
			var beat=t*(10.8+1.44*sin(seed))+seed+1.85*sin(t*1.56+seed)+drop*5.
			var dive=.22+.177*sin(t*1.35+seed)+.108*sin(t*2.06+seed*2.)
			var size=.76+.14*cos(seed*4.7)
			if active:
				# При стягивании сети оставляем рыб по ту же сторону обода, что и в расчёте улова.
				var natural=Sim.fish_pos(s,t,k)
				var edge=natural.distance_to(g.aim)-Sim.RADIUS
				if time<14.25:
					p=p.lerp(natural,smoothstep(11.45,14.22,time)*(1.-minf(.13,absf(edge))))
					if p.distance_to(g.aim)>0.01: p+=(p-g.aim).normalized()*panic*.11
					dive+=.35*panic
				elif k>=s.n:
					var center=g.aim.lerp(get_parent().boats[s.zone].sea,pull)
					p=center+(natural-g.aim)*(1.-pull)
					dive+=.39*pull
					size*=1.-smoothstep(.69,.985,pull)
				else:
					var escape=(p-g.aim).normalized()
					p+=escape*.49*sin(PI*pull)
					dir+=escape*.42*sin(PI*pull)
					dive+=.42*sin(PI*pull)
			if not active or time<11.5:
				for other in positions:
					var separation=p-other
					if separation.length_squared()<.080:
						p+=separation.normalized()*(.283-separation.length())*.83
				positions.append(p)
			p.y=.058-.049*dive+.012*pulse
			put_fish(p,atan2(dir.x,dir.z),seed,clampf(dive,0.,1.),bank,beat,size)
			var age=fposmod(t+seed*6.78+k*1.27,17.)
			if age<.79 and dive<.36 and not active:
				if not ripples:
					mist.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					ripples=true
				var center=swim(s,t-age,k,seed,Sim.location(s,t-age))
				center.y=.071
				ringlets(mist,center,age/.79)
	multimesh.visible_instance_count=count
	if ripples: mist.surface_end()
