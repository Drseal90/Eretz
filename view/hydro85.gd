extends RefCounted
# Surface heights are in map cells. One basin per active quarter.
const N=576
const HZ=48
var buffer=PackedFloat32Array()
var field=PackedFloat32Array()
var texture:ImageTexture
var terrain
var elapsed=0.
var previous={}
var motion={}
var live=false
var quiet=0.
var impacts=[]
var pending=0.
var available=false
var ocean=preload("res://view/ocean87.gd").new()

# Единственный писатель нативной сетки. Между отправкой и complete()
# главный поток читает только предыдущую высоту воды.
var task=-1
var solved=[]
var exchange_host:WeakRef
func solve_async(input,exchange):
	# Ocean87 и Basin85 используют одну нативную сетку, порядок важен.
	if exchange: ocean.solve_exchange()
	if input==null: return
	var next=ClassDB.class_call_static("EretzBasin85","solve",input)
	solved=[next,Image.create_from_data(N,N,false,Image.FORMAT_RF,next.to_byte_array())]

func complete():
	if task<0: return
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	if exchange_host:
		var host=exchange_host.get_ref()
		exchange_host=null
		if host: ocean.commit_exchange(host)
	if solved.is_empty(): return
	field=solved[0]
	texture.update(solved[1])
	solved=[]

func setup(h):
	if not ClassDB.class_exists("EretzBasin85"):
		GDExtensionManager.load_extension("res://hydro85/basin85.gdextension")
	available=ClassDB.class_exists("EretzBasin85")
	if not available:
		push_error("Модуль гидродинамики EretzBasin85 недоступен")
		return
	buffer.resize(N*N)
	reset(h)

func reset(h):
	complete()
	if not available: return
	impacts.clear()
	previous.clear()
	motion.clear()
	terrain=h.land._sea_map
	elapsed=0.
	pending=0.
	quiet=0.
	var grid=h.land._sea_field
	var rock=grid.rock.duplicate()
	for i in rock.size():
		if h.w.terrain[i]==h.w.Terrain.ROCK: rock[i]=1.
		elif grid.shore[i]>0. and grid.shore[i]<2.:
			var c=h.w.cell_of(i)
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if h.w.in_bounds(c+d) and h.w.terrain_at(c+d)==h.w.Terrain.ROCK: rock[i]=1.
	buffer[0]=-1.
	for j in 9216:
		buffer[2+j]=grid.shore[j]
		buffer[9218+j]=grid.depth[j]
		buffer[18434+j]=rock[j]
		buffer[27650+j]=h.land.relief.original89(Vector2(j%96+.5,floori(j/96.)+.5))*h.land.RISE-h.land._sea_level
	field=ClassDB.class_call_static("EretzBasin85","solve",buffer)
	if "--dump88" in OS.get_cmdline_user_args():
		var file=FileAccess.open("user://bed88.bin",FileAccess.WRITE)
		file.store_buffer(buffer.slice(2,36866).to_byte_array())
		file.close()
	ocean.reset(h)
	var img=Image.create_from_data(N,N,false,Image.FORMAT_RF,field.to_byte_array())
	texture=ImageTexture.create_from_image(img)
	live=false
	for mat in h.land._sea_mats.values():
		mat.set_shader_parameter("basin85",texture)
		mat.set_shader_parameter("use85",true)

func height(p:Vector2)->float:
	return local_height(p)+ocean.value(p,2)

func local_height(p:Vector2)->float:
	if not live: return 0.
	var q=p*6.-Vector2(.5,.5)
	var x=clampi(floori(q.x),0,N-2)
	var z=clampi(floori(q.y),0,N-2)
	var i=z*N+x
	var t=clampf(q.x-x,0.,1.)
	return lerpf(lerpf(field[i],field[i+1],t),lerpf(field[i+N],field[i+N+1],t),clampf(q.y-z,0.,1.))

func add(a,b,kind,energy):
	var i=2+int(buffer[1])*6
	if i>=770: return
	buffer[i]=a.x
	buffer[i+1]=a.y
	buffer[i+2]=b.x
	buffer[i+3]=b.y
	buffer[i+4]=kind
	buffer[i+5]=energy
	buffer[1]+=1.

func trace(id,pos,dt,rate):
	var p=Vector2(pos.x,pos.z)
	var old=previous.get(id,p)
	previous[id]=p
	var speed=p.distance_to(old)/(dt*rate)
	if speed>.012 and speed<3.1 and p.distance_to(old)<3.95:
		add(old,p,1. if id<0 else 0.,smoothstep(.05,.95,speed))

func response(id,p,yaw,dt):
	var raft=id<0
	var axis=Vector2(sin(yaw),cos(yaw))
	var bow=axis*(.67 if raft else 1.09)
	var right=Vector2(axis.y,-axis.x)*(.51 if raft else .43)
	var a=height(p+bow)
	var b=height(p-bow)
	var c=height(p+right)
	var d=height(p-right)
	var target=Vector3((a+b+c+d+height(p))*.2,atan((b-a)/(2.*bow.length())),atan((c-d)/(2.*right.length())))
	var pair=motion.get(id,[Vector3.ZERO,Vector3.ZERO])
	# Damped heave, pitch and roll. The lighter raft follows short waves sooner.
	var omega=9.5 if raft else 6.6
	var steps=maxi(1,ceili(dt*96.))
	var sub=dt/steps
	for i in steps:
		pair[1]+=((target-pair[0])*omega*omega-1.12*omega*pair[1])*sub
		pair[0]+=pair[1]*sub
	motion[id]=pair

func tilt(id):
	return motion[id][0] if motion.has(id) else Vector3.ZERO

func step(h,ships,dt):
	complete()
	if not available: return
	if terrain!=h.land._sea_map: reset(h)
	if dt<=0.: return
	var exchange=ocean.prepare_exchange(h,dt)
	if exchange: exchange_host=weakref(h)
	var waves=false
	elapsed+=dt
	pending+=dt
	var ticks=floori(elapsed*HZ+.000001)
	if ticks>0:
		elapsed-=float(ticks)/HZ
		buffer[0]=float(ticks)/HZ
		buffer[1]=0.
		for j in ships.size():
			var s=ships[j]
			if s.phase in ["sail","launch","surf"]: trace(j,s.pos,pending,1.)
			else:
				if s.phase=="split" and previous.has(j):
					var loc=previous[j]
					add(loc,loc+Vector2(.01,0),2.,1.)
				previous.erase(j)
		for j in h.port.hulls.size():
			trace(-1-j,h.port.hulls[j][0].position,pending,maxi(1,h.rate))
		for pos in impacts: add(pos,pos+Vector2(.01,0.),2.,1.)
		impacts.clear()
		pending=0.
		if buffer[1]>0.:
			quiet=0.
			live=true
		else: quiet+=buffer[0]
		if live:
			waves=true
	if waves or exchange:
		task=WorkerThreadPool.add_task(solve_async.bind(buffer if waves else null,exchange),true,"Basin85")
		if waves and quiet>30.:
			complete()
			buffer[0]=-2.
			field=ClassDB.class_call_static("EretzBasin85","solve",buffer)
			texture.update(Image.create_from_data(N,N,false,Image.FORMAT_RF,field.to_byte_array()))
			live=false
	for j in ships.size():
		var s=ships[j]
		if s.phase in ["sail","split","wreck"] and not s.landed:
			response(j,Vector2(s.pos.x,s.pos.z),s.yaw,dt)
		else: motion.erase(j)
	for j in h.port.hulls.size():
		var boat=h.port.hulls[j][0]
		response(-1-j,Vector2(boat.position.x,boat.position.z),boat.rotation.y,dt)
