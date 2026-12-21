extends RefCounted
const Sea=preload("res://view/sea.gd")
const RES=1920
const SCALE=RES/96.
const PERIOD=.09
const MAX_PACKETS=1536
var previous={}
var packets=[]
var target:SubViewport
var instances:MultiMesh
var mat:ShaderMaterial
var active=false
var chart

func setup(h):
	target=SubViewport.new()
	target.name="WakeField84"
	target.size=Vector2i(RES,RES)
	target.disable_3d=true
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	h.land.add_child(target)
	var clear=ColorRect.new()
	clear.color=Color.BLACK
	clear.size=target.size
	target.add_child(clear)
	var layer=MultiMeshInstance2D.new()
	mat=ShaderMaterial.new()
	mat.shader=preload("res://view/wake84.gdshader")
	layer.material=mat
	instances=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_2D
	instances.use_custom_data=true
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	instances.mesh=quad
	instances.instance_count=MAX_PACKETS
	instances.visible_instance_count=0
	layer.multimesh=instances
	target.add_child(layer)
	bind_water(h)

func bind_water(h):
	chart=h.land._sea_map
	mat.set_shader_parameter("bathymetry",chart)
	for water in h.land._sea_mats.values():
		water.set_shader_parameter("wake_map84",target.get_texture())
		water.set_shader_parameter("wake_live84",active)

func clear(h):
	previous.clear()
	packets.clear()
	instances.visible_instance_count=0
	active=false
	bind_water(h)

func emit_packet(p,forward,t,speed,weight,kind):
	if packets.size()>=MAX_PACKETS: return
	packets.append([p,forward,t,speed,weight,kind])

func trace(key,pos,dt,raft,blade=null):
	var p=Vector2(pos.x,pos.z)
	var prev=previous.get(key)
	if prev==null or dt<=0. or p.distance_to(prev.pos)>2.9*dt+.08:
		previous[key]={pos=p,rem=0.,blade=blade}
		return
	var d=p-prev.pos
	var speed=d.length()/dt
	if speed>.045:
		var dir=d.normalized()
		var t=PERIOD-prev.rem
		var strength=smoothstep(.04,1.75,speed)*.68+minf(speed,1.9)*.39
		while t<=dt+.00001:
			emit_packet(prev.pos.lerp(p,clampf(t/dt,0.,1.)),dir,maxf(0.,dt-t),speed,strength,1. if raft else 0.)
			t+=PERIOD
		prev.rem=maxf(0.,dt+PERIOD-t)
		if raft and blade!=null and prev.blade!=null and prev.blade.y>0. and blade.y<=0.:
			var hit=prev.blade.lerp(blade,prev.blade.y/(prev.blade.y-blade.y))
			emit_packet(Vector2(hit.x,hit.z),dir,0.,speed,minf(1.,strength),2.)
	else: prev.rem=0.
	prev.pos=p
	prev.blade=blade

func step(h,ships,dt):
	if chart!=h.land._sea_map: bind_water(h)
	if dt<=0.: return
	var write=0
	for packet in packets:
		packet[2]+=dt*(h.rate if packet[5]>0. else 1.)
		if packet[2]>=(2.1 if packet[5]==2. else 6.): continue
		packets[write]=packet
		write+=1
	packets.resize(write)
	for i in ships.size():
		var s=ships[i]
		if s.phase in ["sail","launch","surf"]: trace(i,s.pos,dt,false)
		else: previous.erase(i)
	for j in h.port.hulls.size():
		var boat=h.port.hulls[j]
		var blade=boat[2].to_global(Vector3(.383,-.506,-.83))
		blade.y-=h.land._sea_level+h.land.wave_height80(blade)
		trace(-1-j,boat[0].position,dt*h.rate,true,blade)
	var visible_now=not packets.is_empty()
	if active!=visible_now:
		active=visible_now
		bind_water(h)
	if not active:
		instances.visible_instance_count=0
		return
	var drift=h.game.wind.dir()*.035*h.game.wind.power
	instances.visible_instance_count=packets.size()
	for i in packets.size():
		var a=packets[i]
		var v=a[1]
		a[0]+=(drift+h.fleet.hydro.ocean.flow(a[0])*.58)*dt*minf(1.,a[2])
		var p=a[0]
		instances.set_instance_transform_2d(i,Transform2D(Vector2(v.y,-v.x)*SCALE*4.45,v*SCALE*4.45,p*SCALE))
		instances.set_instance_custom_data(i,Color(a[2],a[3],a[4],a[5]))
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
