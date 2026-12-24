extends RefCounted
const R=preload("res://sim/rain89.gd")
const Props=preload("res://view/dock_props.gd")
const TANK=Vector2i(15,20)
const FOCUS=Vector2i(14,24)
var net=preload("res://view/network90.gd").new()
var systems={}
var walkers=[]
var hud_due=0.
var clock=0.
var label
var collect_root
var public_level
var basin_mat
var stream89
var inlet_mat=ShaderMaterial.new()
var cascade_mat=ShaderMaterial.new()
var spray=[]
var dip_z=.52
var dip_time=-10.
var selected=FOCUS
var offshore101=false


func attach(parent,mesh,mat):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=mat
	parent.add_child(obj)
	return obj

func strip(parent,points,width,mat):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dist=0.
	for i in range(1,points.size()):
		var p=points[i-1]
		var q=points[i]
		var len=p.distance_to(q)
		for v in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x,dist+len*v.y))
			st.add_vertex(p.lerp(q,v.y)+Vector3.RIGHT*(v.x-.5)*width)
		dist+=len
	var obj=attach(parent,st.commit(),mat)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func install(h,c):
	var n=h.homes.nodes[c]
	var cap=Vector3.ZERO
	match n.rank:
		4: cap=Vector3(.434,0,1.311) if n.plan==3 else Vector3(-.627,0,1.327)
		5: cap=Vector3(.39,0,.813)
		6: cap=Vector3(1.19,0,.274)
		7: cap=Vector3(-.967,0,.943)
		_: return
	var root=Node3D.new()
	n.add_child(root)
	if n.style==2: root.scale.x=-1.
	var bowl=preload("res://view/home_basin89.gd").new()
	root.add_child(bowl)
	bowl.position=cap+Vector3.UP*.182
	bowl.scale=Vector3(.252,.261,.244)
	bowl.build_home(n)
	var stone_mat=Props.silk.duplicate()
	stone_mat.set_shader_parameter("courtyard_bowl",true)
	for child in bowl.get_children(): child.material_override=stone_mat
	var mirror=ShaderMaterial.new()
	mirror.shader=preload("res://view/cistern89.gdshader")
	var plane=PlaneMesh.new()
	plane.size=Vector2(2.18,2.032)
	mirror.set_shader_parameter("domestic",true)
	mirror.set_shader_parameter("inner_core",bowl.core)
	mirror.set_shader_parameter("inner_bend",bowl.bend-.109)
	mirror.set_shader_parameter("eight_sides",bowl.octagon)
	mirror.set_shader_parameter("dip_age",10.)
	var level=attach(bowl,plane,mirror)
	level.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n.rank==4:
		var flora=preload("res://view/flora.gd")
		var herb_mat=flora.material("burnet",h.land.wind)
		herb_mat.set_shader_parameter("miniature",true)
		var botany=preload("res://view/botany.gd").new()
		for site in [Vector3(.413,.091,.133),Vector3(.345,.226,.078),Vector3(.386,-.165,.105)]:
			var plant=attach(root,botany.plant(flora,"burnet",int(site.x*100.)%3,false),herb_mat)
			plant.scale=Vector3.ONE*site.z
			plant.position=cap+Vector3(signf(cap.x)*site.x,.022,site.y)
			plant.rotation.y=site.x*31.
	var f=h.homes.life.families[c]
	if not f.has("rain89"): f.rain89=R.fresh()
	systems[c]={node=n,base=root,stone=stone_mat,level=level,cap=cap,kind=bowl.kind}

func build_public(h,center90):
	collect_root=Node3D.new()
	h.land.add_child(collect_root)
	collect_root.position=h.ground(h.w.index_of(center90))
	var basin=preload("res://view/cistern89.gd").new()
	collect_root.add_child(basin)
	basin.build_basin(center90 in net.water.WELLS)
	basin_mat=Props.silk.duplicate()
	for ch in basin.get_children(): ch.material_override=basin_mat
	var flora=preload("res://view/flora.gd")
	var olive_mat=flora.material("olive",h.land.wind)
	olive_mat.set_shader_parameter("miniature",true)
	var olive=attach(collect_root,flora.tree("olive",1),olive_mat)
	olive.position=Vector3(-1.49,.017,-1.30)
	olive.scale=Vector3.ONE*1.38
	var botany=preload("res://view/botany.gd").new()
	for spec in ["burnet","sage"]:
		var foliage=flora.material(spec,h.land.wind)
		foliage.set_shader_parameter("miniature",true)
		var plants=[Vector4(-1.41,.03,1.27,.137),Vector4(-1.54,.01,1.16,.083),Vector4(1.58,.025,.84,.113),Vector4(1.437,.017,-.91,.19),Vector4(-.87,.198,-1.322,.144),Vector4(1.51,.048,-.63,.093)] if spec=="burnet" else [Vector4(-1.433,.03,-.941,.209),Vector4(-1.35,.041,-.778,.109),Vector4(1.33,.021,1.021,.153),Vector4(1.27,.096,-1.44,.213),Vector4(.684,.219,-1.31,.114),Vector4(-1.65,.024,.12,.079)]
		for i in plants.size():
			var site=plants[i]
			var herb=attach(collect_root,botany.plant(flora,spec,i%3,false),foliage)
			herb.position=Vector3(site.x,site.y,site.z)
			herb.scale=Vector3.ONE*site.w
			herb.rotation.y=i*2.39
	inlet_mat.shader=preload("res://view/spill89.gdshader")
	cascade_mat.shader=inlet_mat.shader
	cascade_mat.set_shader_parameter("falling",true)
	strip(collect_root,[Vector3(0,.255,-1.82),Vector3(0,.246,-1.22),Vector3(0,.242,-.785)],.17,inlet_mat)
	var arc=[]
	for j in 19:
		var u=j/18.
		arc.append(Vector3(0,-u*u,-.786+.123*u))
	stream89=strip(collect_root,arc,.173,cascade_mat)
	var bead=SphereMesh.new()
	bead.radius=.0064
	bead.height=.015
	bead.radial_segments=6
	bead.rings=3
	var spray_mat=StandardMaterial3D.new()
	spray_mat.albedo_color=Color("b2dadd")
	spray_mat.roughness=.18
	for i in 15:
		var drop=attach(collect_root,bead,spray_mat)
		drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spray.append(drop)
	stream89.position.y=.243
	var plane=PlaneMesh.new()
	plane.size=Vector2(2.18,2.032)
	var mirror=ShaderMaterial.new()
	mirror.shader=preload("res://view/cistern89.gdshader")
	public_level=attach(collect_root,plane,mirror)
	public_level.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func setup(h):
	if "--depth89" in OS.get_cmdline_user_args(): h.homes.life.shared89.stock=108.
	label=Label.new(); h.add_child(label)
	label.position=Vector2(24,22)
	label.add_theme_font_size_override("font_size",17)
	label.add_theme_color_override("font_color",Color("fff0ce"))
	var style=StyleBoxFlat.new()
	style.bg_color=Color("182420e5")
	style.set_content_margin_all(14)
	style.set_corner_radius_all(7)
	label.add_theme_stylebox_override("normal",style)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.homes.life.shared89.basins={TANK:R.fresh(h.homes.life.shared89.stock),Vector2i(32,21):R.fresh(84.),Vector2i(37,14):R.fresh(108.),Vector2i(26,14):R.fresh(108.),Vector2i(4,29):R.fresh(72.),Vector2i(4,33):R.fresh(72.),Vector2i(41,29):R.fresh(72.),Vector2i(28,36):R.fresh(72.)}
	net.sync(h)
	net.setup(h)
	if '--zone90' in OS.get_cmdline_user_args(): net.show=true
	focus(h,3)
	for c in h.homes.nodes:
		if R.eligible(h.homes.plots[c]): install(h,c)
	if "--jug89" in OS.get_cmdline_user_args() and FOCUS in systems:
		var demo=h.homes.life.families[FOCUS].rain89
		if not demo.has("used"):
			demo.stock=3.
			demo.used=3.76
			demo.per_day=3.6+.1*posmod(FOCUS.x+3*FOCUS.y,9)
	print("HOME_BASINS89 ",systems.size()," / ",h.homes.plots.size())
	if "--courts89" in OS.get_cmdline_user_args():
		for c in systems: h.homes.life.families[c].rain89.stock=18.
		next_court(h)
	elif "--tank89" in OS.get_cmdline_user_args(): focus(h,2)
	elif "--close89" in OS.get_cmdline_user_args(): focus(h,0)
	if "--clean89" in OS.get_cmdline_user_args(): label.hide()


const VIEWS=[Vector3(-.38,35.,2.44),Vector3(.18,36.,2.62),Vector3(-1.58,34.,1.85),Vector3(2.97,47.,1.81),Vector3(-.31,43.,2.29)]
const STYLES=["Терракота","Каменные ступени","Лоджия","Сад","Колоннада"]
var last_court=-1
func next_court(h):
	for i in VIEWS.size():
		last_court=(last_court+1)%VIEWS.size()
		for c in systems:
			var sys=systems[c]
			if sys.kind!=last_court: continue
			selected=c
			var o=h.land.orbit
			var view=VIEWS[last_court]
			h.land.follow_bird=false
			o.goal_target=sys.base.to_global(sys.cap+Vector3.UP*.174)
			h.land.offset89=o.goal_target.y-h.land.relief.height_at(Vector2(o.goal_target.x,o.goal_target.z))*h.land.RISE
			o.goal_yaw=sys.node.rotation.y+view.x-PI*.25
			o.goal_tilt=deg_to_rad(view.y)
			o.goal_dist=view.z
			o.snap()
			return

func focus(h,mode):
	if mode<2: selected=FOCUS
	var o=h.land.orbit
	var n=h.homes.nodes.get(FOCUS,h.land)
	var choices=[[n.position+Vector3(-.15,0,.68),-.33,36,6.56,1.036],[n.position+Vector3(-.627,0,1.327),-.36,51,2.17,.158],[h.ground(h.w.index_of(net.current))+Vector3(-.09,0,.35),.55,52,6.9,.04],[Vector3(15,0,25),.58,54,46.,0.]]
	if mode==2 and "--depth89" in OS.get_cmdline_user_args():
		choices[2]=[h.ground(h.w.index_of(net.current))+Vector3(-.053,0,.502),-1.68,48.,5.7,-.056]
	var a=choices[mode]
	h.land.follow_bird=false
	h.land.offset89=a[4]
	o.goal_target=a[0]+Vector3.UP*a[4]
	o.goal_yaw=a[1]-PI*.25
	o.goal_tilt=deg_to_rad(a[2])
	o.goal_dist=a[3]
	o.snap()

func handle(h,event):
	if not event is InputEventKey or not event.pressed or event.echo or event.ctrl_pressed: return false
	if event.shift_pressed and event.keycode==KEY_8:
		if net.food.university.visible: net.food.university.close()
		else: net.food.university.open()
		return true
	if net.food.university.visible and event.keycode==KEY_ESCAPE:
		net.food.university.close()
		return true
	if h.mode==9 and net.food.kind in net.food.Civic.TYPES and event.keycode==KEY_R:
		net.food.street.turn=(net.food.street.turn+1)%4
		net.food.preview={}
		return true
	if event.shift_pressed and event.keycode==KEY_7:
		if net.food.community.visible: net.food.community.close()
		else: net.food.community.open()
		return true
	if event.keycode==KEY_ESCAPE and net.food.community.visible:
		net.food.community.close()
		return true
	if event.shift_pressed and event.keycode==KEY_6:
		net.food.street.focus(h)
		return true
	if event.shift_pressed and event.keycode==KEY_1:
		h.rate={1:5,5:20,20:1}.get(h.rate,1)
		net.timer=0.
		return true
	if event.keycode!=KEY_9: offshore101=false
	if h.mode==9 and event.keycode==KEY_G and net.food.kind in net.food.Works.MINES:
		net.food.next_deposit(h)
		return true
	if event.keycode==KEY_5 and event.shift_pressed:
		var f=net.food
		f.roster.refresh(h,f)
		var mines=f.roster.ids.filter(func(id): return f.buildings[id].type in f.Works.MINES)
		if mines: f.roster.visit(f.roster.ids.find(mines[(mines.find(f.selected)+1)%mines.size()]))
		return true
	if event.keycode==KEY_3 and event.shift_pressed:
		if net.units:
			var points=net.units.keys()
			net.current=points[(points.find(net.current)+1)%points.size()]
			selected=null
			net.food.selected=null
			net.food.districts105=false
			net.food.market.expanded=false
			net.food.due=0.
			h.choose(0)
			net.show=true
			focus(h,2)
			h.land.orbit.goal_dist=9.7
			h.land.orbit.goal_yaw=-PI*.25
			h.land.orbit.goal_tilt=.85
			h.land.orbit.snap()
		return true
	if event.keycode==KEY_F10:
		var town=net.food
		town.districts105=not town.districts105
		town.market.expanded=false
		town.selected=null
		selected=null
		town.due=0.
		h.choose(0)
		return true
	if event.keycode==KEY_4 and event.shift_pressed:
		var cam=h.land.orbit
		h.land.offset89=0.
		h.land.follow_bird=false
		cam.goal_target=Vector3(32.,0.,25.5)
		cam.goal_yaw=-.66
		cam.goal_tilt=.94
		cam.goal_dist=36.
		if Vector2i(32,21) in net.units: net.current=Vector2i(32,21)
		net.food.due=0.
		cam.snap()
		selected=null
		net.food.selected=null
		h.choose(0)
		return true
	if event.keycode==KEY_F6:
		net.food.roster.jump(h,net.food,-1 if event.shift_pressed else 1)
		return true
	if event.keycode==KEY_0:
		var weaving=event.shift_pressed
		var f=net.food
		for id in f.models:
			if f.buildings[id].type!=("weaver" if weaving else "pottery"): continue
			h.choose(0)
			selected=null
			f.selected=id
			f.due=0.
			var o=h.land.orbit
			h.land.follow_bird=false
			h.land.offset89=.24
			o.goal_target=f.models[id].to_global(Vector3(.17,.24,.38))
			o.goal_yaw=f.models[id].rotation.y-PI*.25+(-.51 if weaving else .51)
			o.goal_tilt=.645 if weaving else .74
			o.goal_dist=6.5
			o.snap()
			return true
		h.hint.text="Постройте ткацкую мастерскую" if weaving else "Постройте гончарную мастерскую"
		return true
	if event.keycode==KEY_8 or event.keycode==KEY_9:
		var o=h.land.orbit
		o.goal_target=Vector3(17,0,37.5) if event.keycode==KEY_8 else Vector3(25,0,47.5)
		o.goal_yaw=-.18
		o.goal_tilt=deg_to_rad(48.)
		o.goal_dist=22. if event.keycode==KEY_8 else 10.
		h.land.offset89=0.
		h.land.follow_bird=false
		o.snap()
		selected=null
		net.food.selected=null
		if event.keycode==KEY_9:
			for id in net.food.piers:
				var pier=net.food.piers[id]
				if not pier.rigged: continue
				o.goal_target=pier.to_global(Vector3(-2.58,0.,8.05)) if offshore101 else pier.target
				o.goal_yaw=pier.rot
				o.goal_dist=14.4 if offshore101 else 10.
				if offshore101: o.goal_tilt=deg_to_rad(61.)
				offshore101=not offshore101
				o.snap()
				net.food.selected=id
				net.food.due=0.
				break
		h.choose(0)
	elif event.keycode==KEY_7:
		var example=Vector2i(24,20)
		if not example in h.homes.plots: return false
		var o=h.land.orbit
		o.goal_target=Vector3(24,0,22)
		o.goal_yaw=-.45
		o.goal_tilt=deg_to_rad(44.)
		o.goal_dist=21.
		h.land.offset89=0.
		h.land.follow_bird=false
		o.snap()
		selected=example
		net.food.selected=null
		net.food.due=0.
		h.choose(0)
	elif event.keycode==KEY_6:
		var o=h.land.orbit
		o.goal_target=Vector3(19.5,0,29.5)
		o.goal_dist=10.2
		o.goal_tilt=deg_to_rad(53.)
		o.goal_yaw=-.49
		h.land.offset89=0.
		o.snap()
	elif event.keycode==KEY_5:
		var o=h.land.orbit
		o.goal_target=Vector3(15,0,32)
		o.goal_dist=17.
		o.goal_tilt=deg_to_rad(41.)
		o.goal_yaw=-.32
		h.land.offset89=0.
		o.snap()
	elif event.shift_pressed and event.keycode==KEY_2:
		next_court(h)
	elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
		focus(h,event.keycode-KEY_1)
	elif event.keycode==KEY_P:
		h.game.weather.end_demo()
		h.game.weather.force="calm" if h.game.weather.force=="rain" else "rain"
	elif event.keycode==KEY_H: label.visible=not label.visible
	elif event.keycode==KEY_F5: h.save()
	elif event.keycode==KEY_F9: h.restore()
	else: return false
	return true

const Carrier=preload("res://view/carrier89.gd")
const GAP=.42
const HOLD=1.35
var last_draw=0.
var flash_time=0.
var waiting=0
var serving=false

func road_point(h,x,z):
	return Vector3(x,h.land.relief.height_at(Vector2(x,z))*h.land.RISE+.039,z)

func itinerary(h,c,path,t):
	var house=h.homes.nodes[c]
	var out=Vector3.BACK.rotated(Vector3.UP,house.rotation.y)
	var door=house.position+out*[0.,.35,.32,.02,.88,.36,.68,.75][h.homes.plots[c]]
	if house.rank==4 and c in systems: door=systems[c].base.to_global(Vector3(-.033,.067,.674))
	var src=[door]
	var back=[door]
	var tank=t.origin
	for i in range(path.size()-1):
		var d=(path[i+1]-path[i]).normalized()
		var side=Vector3(d.z,0,-d.x)*.24
		src.append(path[i]+side+Vector3.UP*.035)
		back.append(path[i]-side+Vector3.UP*.035)
	if path.size()>1 and path[-2].x>tank.x:
		src.append(road_point(h,tank.x+.75,tank.z+2.68))
		src.append(road_point(h,tank.x-.65,tank.z+2.68))
	src.append(road_point(h,tank.x-.65,tank.z+1.80))
	t.gate=src.size()
	src.append(road_point(h,tank.x-.27,tank.z+1.84))
	t.stairs=src.size()
	t.exit=t.stairs
	if path.size()>1 and path[-2].x>tank.x:
		src.append(road_point(h,tank.x+.48,tank.z+1.79))
	else:
		src.append(road_point(h,tank.x+.28,tank.z+2.27))
	back.reverse()
	src.append_array(back)
	t.path=src
	plan_steps(t,0)
	t.pos=door
	t.index=1
	t.order=0
	t.elapsed=0.
	t.phase=0.
	t.facing=house.rotation.y
	t.pause=0.

func plan_steps(t,level):
	var tank=t.origin
	# Путь от порога до самой нижней сухой ступени и обратно.
	var way=t.path.slice(0,t.stairs)
	way.append(tank+Vector3(-.27,.034,1.384))
	way.append(tank+Vector3(-.27,.043,1.107))
	for i in range(level+1): way.append(tank+Vector3(-.27,R.step_y(i)+.005,R.step_z(i)))
	var apex=way.size()-1
	way.append(way[apex]+Vector3.RIGHT*.54)
	for j in range(apex-1,t.stairs-1,-1): way.append(way[j]+Vector3.RIGHT*.54)
	way.append_array(t.path.slice(t.exit))
	t.path=way
	t.exit=apex+2+(apex-t.stairs)
	t.rim=apex
	t.level=level
	t.pit=true

func refresh_stairs(t,stock):
	var level=R.tread(stock)
	if level==t.level: return
	plan_steps(t,level)
	t.index=mini(t.rim,t.index)
	t.elapsed=0.

# Порог, проход через двор и сухая площадка у борта.
func yard_path(sys,t):
	var points=[]
	var cap=sys.cap
	match sys.node.rank:
		4:
			points=[Vector3(-.033,.067,.674),Vector3(-.034,.058,1.087),Vector3(cap.x-signf(cap.x)*.479,.043,cap.z)]
		5:
			points=[Vector3(-.058,.067,-.29),Vector3(-.071,.043,.338),Vector3(cap.x-.478,.033,cap.z)]
		6:
			points=[Vector3(1.35,.059,-.853),Vector3(1.35,.043,-.521),Vector3(cap.x,.035,cap.z-.48)]
		7:
			points=[Vector3(0,.408,-.612)]
			for i in 5: points.append(Vector3(0,.052+.072*(4-i),-.39+i*.176))
			points.append(Vector3(-.077,.05,.802))
			points.append(Vector3(cap.x+.48,.048,cap.z))
	var path=[]
	for p in points: path.append(sys.base.to_global(p))
	t.rim=path.size()-1
	var aim=sys.base.to_global(cap)-path.back()
	t.aim=atan2(aim.x,aim.z)
	for i in range(t.rim-1,-1,-1): path.append(path[i])
	t.path=path
	t.pos=path[0]
	t.index=1
	t.elapsed=0.
	t.phase=0.
	t.facing=sys.node.rotation.y
	t.order=0

func visit_yard(h,a,dt):
	var s=a.state
	var t=s.trip
	var actor=a.actor
	if not systems.has(a.home):
		if t.drawn: R.deliver(s)
		else: s.erase("trip")
		remove_carrier(a)
		return
	var sys=systems[a.home]
	var step=0.
	var action=-1.
	var heading=t.aim
	var water_y=sys.level.global_position.y
	if t.index==t.rim+1 and t.elapsed<2.18:
		t.elapsed+=dt
		action=clampf((t.elapsed-.32)/.91,0.,2.)
		if action>=1. and not t.drawn:
			t.contact=water_y
			var amount=R.scoop(s,h.homes.life.shared89)
			if amount>0.:
				sys.hit_time=clock
				var point=sys.level.to_local(t.pos+Vector3(sin(t.aim),0,cos(t.aim))*.408)
				sys.level.material_override.set_shader_parameter("yard_hit",Vector2(point.x,point.z))
			print("YARD89 ",a.home," filled=",amount," left=",s.stock)
	else:
		var goal=t.path[t.index]
		var dir=goal-t.pos
		heading=atan2(dir.x,dir.z)
		var speed=.61 if t.drawn else .68
		var next=t.pos.move_toward(goal,speed*dt)
		if free_at(a,next) and absf(angle_difference(t.facing,heading))<.96:
			step=t.pos.distance_to(next)
			t.pos=next
		if t.pos.distance_to(goal)<.0001:
			t.index+=1
			if t.index>=t.path.size():
				R.deliver(s)
				print("INDOORS89 ",a.home," own=",s.own," need=",s.lack)
				remove_carrier(a)
				return
	t.facing=lerp_angle(t.facing,heading,1.-exp(-dt*11.))
	t.phase+=step*16.
	actor.rotation.y=t.facing
	actor.position=t.pos
	if pose109: actor.pose(t.phase,minf(1.,step/dt),action,t.get("contact",water_y)-t.pos.y,t.cargo,true)

func spawn(h,c,s,path):
	var t=s.trip
	if t.get("domestic",false):
		if not t.has("path"):
			if not systems.has(c):
				s.erase("trip")
				return
			yard_path(systems[c],t)
	elif not t.has("path"):
		if path.is_empty():
			if t.drawn: R.deliver(s)
			else: s.erase("trip")
			return
		itinerary(h,c,path,t)
		if t.drawn:
			t.pos=t.path[t.rim+1]
			t.index=t.rim+2
	if not t.get("domestic",false) and not t.has("pit"):
		var previous=t.rim
		var returning=t.index>previous+1
		t.exit=previous+7
		plan_steps(t,R.tread(h.homes.life.shared89.basins[t.site].stock))
		if t.index>=t.stairs:
			if returning or t.drawn:
				t.index=t.exit+maxi(0,t.index-previous-7)
			else: t.index=t.stairs
			t.pos=t.path[t.index-1]
	var n=Carrier.new()
	h.land.add_child(n)
	n.build([Props.RED,Props.FLAX,Props.REED,Props.WOOL][posmod(c.x*3+c.y,4)])
	n.position=t.pos
	n.rotation.y=t.facing
	walkers.append({actor=n,home=c,state=s})
	print("WALK89 ",c," at ",snappedf(clock,.01)," order=",t.order)

func free_at(a,p):
	for b in walkers:
		if b.actor==a.actor: continue
		var diff=b.actor.position-p
		if diff.x*diff.x+diff.z*diff.z<GAP*GAP: return false
	return true

func remove_carrier(a):
	a.actor.queue_free()
	walkers.erase(a)

func advance(h,a,dt,front):
	var n=a.actor
	var s=a.state
	var t=s.trip
	var common=h.homes.life.shared89.basins[t.site]
	var action=-1.
	var step=0.
	var heading=t.facing
	if front==n and t.index>=t.stairs+2 and t.index<=t.rim+1 and not t.drawn and t.elapsed<HOLD*.5:
		refresh_stairs(t,common.stock)
	if t.index==t.rim+1 and t.level<0: t.elapsed=HOLD
	if t.index==t.rim+1 and t.elapsed<HOLD:
		t.elapsed=minf(HOLD,t.elapsed+dt)
		action=t.elapsed*2./HOLD
		heading=PI
		if action>=1. and not t.drawn:
			last_draw=R.scoop(s,common)
			if last_draw>0.:
				net.units[t.site].dip_time=clock
				net.units[t.site].dip_z=R.step_z(t.level)-.344
			print("STEP89 ",t.level+1," y=",t.pos.y," water=",R.water_y(common.stock+last_draw))
			flash_time=.8
			print("DRAW89 ",t.order," ",a.home," at ",snappedf(clock,.01)," volume=",last_draw," remaining=",common.stock)
	else:
		var goal=t.path[t.index]
		var dir=goal-t.pos
		var queued=t.index>=t.gate and t.index<=t.rim
		var climbing=t.index>=t.stairs and t.index<=t.exit-1
		var speed=.97 if climbing else 1.54
		var stop=t.index==t.stairs+1 and front!=n
		# Занимаем очередь перед слиянием встречных потоков.
		if t.index==t.gate-1 and dir.length()<1.08:
			if t.order==0:
				common.serial=common.get("serial",0)+1
				t.order=common.serial
			for b in walkers:
				var other=b.state.trip
				if other.domestic or other.site!=t.site: continue
				if other.order>0 and other.order<t.order and other.index<=other.gate:
					stop=true
					break
			if not stop and dir.length()<.34:
				t.index+=1
				t.pause=0.
				return
		# Перед поворотом пропускаем поднимающихся с более глубокой ступени.
		if t.index==t.rim+1 and t.pos.x<goal.x-.5:
			for b in walkers:
				if b.actor==n: continue
				var other=b.state.trip
				if other.get("domestic",false) or other.site!=t.site: continue
				if other.index>other.rim and other.index<=other.exit and other.pos.z<goal.z+.45:
					stop=true
					break
		var next=t.pos.move_toward(goal,dt*speed)
		if not stop and free_at(a,next):
			step=next.distance_to(t.pos)
			t.pos=next
			t.pause=0.
		else:
			t.pause+=dt
			# На встречной полосе один человек уступает, второй идёт по дуге.
			if not stop and not queued and not climbing and t.pause>.24 and (t.index<t.gate or t.index>t.exit-1):
				if dir.length()<.74 and t.index+1<t.path.size() and (t.index<t.gate-1 or (t.index>t.exit and t.index<t.path.size()-1)):
					t.index+=1
					t.pause=0.
					return
				var tangent=Vector3(dir.z,0,-dir.x).normalized()
				for angle in [.66,1.14,1.56,-.66,-1.14,-1.56]:
					var bypass=t.pos+(dir.normalized()*cos(angle)+tangent*sin(angle))*dt
					if free_at(a,bypass):
						t.pos=bypass
						step=dt
						break
		if dir.length_squared()>.000001: heading=atan2(dir.x,dir.z)
		if t.pos.distance_to(goal)<.0001:
			t.index+=1
			if t.index==t.gate and t.order==0:
				common.serial=common.get("serial",0)+1
				t.order=common.serial
				print("JOIN89 ",t.order," ",a.home," at ",snappedf(clock,.01))
			if t.index>=t.path.size():
				if t.drawn: R.deliver(s)
				else:
					s.erase("trip")
					s.retry=1.5
				print("RETURN89 ",a.home," delivered=",s.fetched)
				remove_carrier(a)
				return
	t.facing=lerp_angle(t.facing,heading,1.-exp(-dt*18.))
	n.rotation.y=t.facing
	n.position=t.pos
	if t.index>t.stairs+1 and t.index<t.exit-1:
		var prev=t.path[t.index-1]
		var dest=t.path[t.index]
		var dy=dest.y-prev.y
		if absf(dy)>.035:
			var f=clampf((t.pos.y-prev.y)/dy,0.,1.)
			n.position.y=lerpf(prev.y,dest.y,smoothstep(.38,.91,f) if dy<0. else smoothstep(.09,.62,f))
	t.phase+=step*15.
	var height=t.origin.y+R.water_y(common.stock)-t.pos.y
	if pose109: n.pose(t.phase,minf(1.,step/dt),action,height,t.cargo)

func traffic(h,dt):
	net.water.book(h)
	var life=h.homes.life
	for a in walkers.duplicate():
		if not life.families.has(a.home) or not a.state.has("trip"):
			remove_carrier(a)
	for c in life.families:
		var s=life.families[c].rain89
		s.spare96=life.families[c].get("pantry",{}).get("wear96",{}).has("Кувшин")
		if R.demand(s,c,dt):
			var need=s.lack if s.lack>.00001 else minf(12.,s.used)
			var site=net.nearest(h,c,need) if s.stock<=.00001 else null
			if site==null and s.stock<=.00001:
				s.retry=.35+posmod(7*c.x+c.y,13)*.031
				continue
			R.request(s,site!=null)
			if s.has("trip") and not s.trip.domestic:
				s.trip.site=site
				net.water.busy[site]=net.water.busy.get(site,0)+1
				net.water.reservations[site]=net.water.reservations.get(site,0.)+s.lack
		if s.has("trip") and not walkers.any(func(a): return a.home==c):
			spawn(h,c,s,[] if s.trip.domestic or s.trip.has("path") else net.route(h,c,s.trip))
	var front={}
	var first={}
	waiting=0
	serving=false
	for a in walkers:
		var t=a.state.trip
		if t.order==0 or t.index>t.rim+1: continue
		if t.index>=t.rim and t.index<=t.rim+1: serving=true
		elif t.site==net.current: waiting+=1
		if t.order<first.get(t.site,INF):
			front[t.site]=a.actor
			first[t.site]=t.order
	for a in walkers.duplicate():
		if a.state.trip.get("domestic",false): visit_yard(h,a,dt)
		else: advance(h,a,dt,front.get(a.state.trip.site))

var pose109=true
func update(h,dt,budget=null):
	var rain=h.game.weather.rain()
	if rain<.001: rain=0.
	var life=h.homes.life
	clock+=dt
	for c in systems.keys():
		if not is_instance_valid(systems[c].node) or h.homes.nodes.get(c)!=systems[c].node or not R.eligible(h.homes.plots.get(c,0)):
			if is_instance_valid(systems[c].base): systems[c].base.queue_free()
			systems.erase(c)
	for c in life.families:
		var f=life.families[c]
		if not f.has("rain89"): f.rain89=R.fresh()
		if not systems.has(c) and R.eligible(h.homes.plots[c]): install(h,c)
		if not c in systems:
			f.rain89.stock=0.
			continue
		var sys=systems[c]
		R.collect_home(f.rain89,rain,dt)
		sys.level.visible=f.rain89.stock>.001
		sys.level.position.y=R.water_y(R.RESERVE*f.rain89.stock/R.CAP)
		sys.stone.set_shader_parameter("basin_level",sys.level.position.y)
		sys.stone.set_shader_parameter("wet",rain)
		var mirror=sys.level.material_override
		mirror.set_shader_parameter("depth_m",sys.level.position.y-R.FLOOR_Y)
		mirror.set_shader_parameter("dip_age",clock-sys.get("hit_time",-10.))
		mirror.set_shader_parameter("clock_s",clock+c.x*.21+c.y*.037)
		mirror.set_shader_parameter("rain",rain)
		sys.base.visible=not h.homes.cut
	for common in life.shared89.basins.values(): R.collect_public(common,rain,dt)

	if dt>0.: net.water.tick(h,dt)
	flash_time=maxf(0.,flash_time-dt)
	life.shared89.motion=life.shared89.get("motion",0.)+dt
	while life.shared89.motion>=.025:
		pose109=h.paint109 and life.shared89.motion<.05
		if budget and budget.due(): await budget.resume
		traffic(h,.025)
		life.shared89.motion-=.025
	if budget and budget.due(): await budget.resume
	net.water.book(h)
	for site in net.units:
		net.units[site].render_site(life.shared89.basins[site].stock,rain,clock)
	hud_due-=dt
	if hud_due>0. and dt>0.: return
	hud_due=.16
	var report="ЗНАКОМСТВО  133     ·     День %d     ·     %d FPS\nДождь %d%%     ·     Всего в зоне %d из %d домов" % [h.m.day+1,Engine.get_frames_per_second(),rain*100,net.reach.size(),life.families.size()]
	var street=net.food.street
	report+="\nПешеходы   %d     ·     Школа %d  Лавки %d  Вера %d  Работа %d  Вуз %d  Отдых %d"%([street.walking]+street.counts.slice(0,6))
	if net.current in net.maps:
		var amount=life.shared89.basins[net.current].stock
		report+="\nВодозапасник   %.1f / 120    ·    %s"%[amount,"Нет дороги" if net.maps[net.current].is_empty() else "Очередь %d"%waiting]
		if net.current in net.water.WELLS: report+="   ·   Колодец"
	else: report+="\nНет общественных водозапасников"
	if selected in life.families:
		var s=life.families[selected].rain89
		report+="\nДом %s    ·    %s"%[h.homes.ROMAN[h.homes.plots[selected]],"Запас %.1f / 24"%s.stock if selected in systems else "Без личного запаса"]
		report+="\n"+("Есть путь к воде" if selected in net.reach else "Вне зоны дорог")
		if s.has("trip"): report+="    ·    "+("Домой" if s.trip.drawn else ("Во двор" if s.trip.domestic else "За водой"))
	label.text=report

func render_site(stock,rain,now):
	clock=now
	public_level.visible=stock>.001
	public_level.position.y=R.water_y(stock)
	public_level.material_override.set_shader_parameter("depth_m",public_level.position.y-R.FLOOR_Y)
	basin_mat.set_shader_parameter("basin_level",public_level.position.y)
	basin_mat.set_shader_parameter("wet",rain)
	stream89.scale.y=.247-public_level.position.y
	public_level.material_override.set_shader_parameter("dip_z",dip_z)
	public_level.material_override.set_shader_parameter("dip_age",clock-dip_time)
	for i in spray.size():
		var bead=spray[i]
		bead.visible=rain>.07+i*.034
		if not bead.visible: continue
		var age=fposmod(clock*(2.61+.23*(i%4))+.618*i,1.)
		var angle=i*2.4+sin(i+clock*2.)
		var jump=.013+(.16+.018*(i%5))*age
		bead.position=Vector3(cos(angle)*jump,public_level.position.y+age*(1.-age)*(.24+.054*(i%5)),-.663+sin(angle)*jump*.77)
		bead.scale=Vector3.ONE*(.64+.41*sin(PI*age))
	for mat in [inlet_mat,cascade_mat,public_level.material_override]:
		mat.set_shader_parameter("clock_s",clock)
		mat.set_shader_parameter("rain",rain)
