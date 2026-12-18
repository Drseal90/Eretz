extends RefCounted
const Cutter=preload("res://view/cutter82.gd")
var ships=[]
var visuals=[]
var label
var trails={}
var mesh=ImmediateMesh.new()
var foam=StandardMaterial3D.new()
var age=0.
var sample=0.
var message=""
var following=-1
var last_target=Vector3.ZERO
var button
const PRODUCTS={"lentils":"Чечевица","figs":"Инжир","pottery":"Керамика","oil":"Масло","wine":"Вино","cloth":"Ткань","stone":"Камень","brick":"Кирпич","wood":"Дерево","iron":"Железо","tools":"Орудия","lime":"Известь"}

func setup(h,body):
	var row=HBoxContainer.new()
	body.add_child(row)
	button=h.button(row,"К судну",focus.bind(h))
	button.tooltip_text="Ctrl+J  ·  Следовать за судном или вернуться к свободной камере"
	label=Label.new()
	row.add_child(label)
	label.add_theme_color_override("font_color",Color("ffe0a6"))
	var water=MeshInstance3D.new()
	h.land.add_child(water)
	water.mesh=mesh
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.vertex_color_use_as_albedo=true
	foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.cull_mode=BaseMaterial3D.CULL_DISABLED
	foam.render_priority=4
	spawn(h,"Тир",{"money":75,"stone":6})
	if "--ship82" in OS.get_cmdline_user_args(): focus(h)

func spawn(h,owner_id,cargo,angle=0.):
	var s={origin=owner_id,cargo=cargo.duplicate(),hp=100.,angle=angle,phase="sail",timer=0.,pos=Vector3.ZERO,yaw=0.}
	navigate(s)
	add_ship(h,s)
	return s

func add_ship(h,s):
	ships.append(s)
	var root=Node3D.new()
	h.land.add_child(root)
	visuals.append(root)
	for side in [-1,1]:
		var half=Cutter.new()
		root.add_child(half)
		half.hull82(side)
	var goods=Cutter.new()
	root.add_child(goods)
	goods.debris(not s.cargo.is_empty())
	pose(h,s,root)

func restore(h,data):
	for root in visuals: root.queue_free()
	visuals.clear()
	ships.clear()
	following=-1
	trails.clear()
	mesh.clear_surfaces()
	message=""
	for s in data: add_ship(h,s.duplicate(true))

func focus(h):
	if following>=0:
		following=-1
		return
	for i in ships.size():
		if ships[i].phase=="taken": continue
		following=i
		h.land.track_ship82=true
		h.land.follow_bird=false
		h.land.orbit.goal_dist=13.
		last_target=ships[i].pos+Vector3.UP*.63
		h.land.orbit.goal_target=last_target
		return

func navigate(s):
	s.pos=Vector3(49.+7.*sin(s.angle),0,68.+3.*cos(s.angle))
	s.yaw=atan2(7.*cos(s.angle),-3.*sin(s.angle))

func pose(h,s,root):
	root.visible=s.phase!="taken"
	if not root.visible: return
	var dir=Vector3(sin(s.yaw),0,cos(s.yaw))
	s.pos.y=h.land._sea_level+h.land.wave_height80(s.pos)+.046
	root.position=s.pos
	root.rotation=Vector3(atan((h.land.wave_height80(s.pos-dir)-h.land.wave_height80(s.pos+dir))*.5),s.yaw,.093*h.land.sea.amp*sin(h.land.sea.cycles81*TAU))
	var split=smoothstep(0.,1.45,s.timer)
	var sink=smoothstep(.53,4.3,s.timer)
	for j in 2:
		var piece=root.get_child(j)
		var sign_x=2*j-1
		piece.visible=sink<1.
		piece.position=Vector3(0,-3.75*sink,sign_x*.54*split)
		piece.rotation=Vector3(-sign_x*.66*split,sign_x*.31*split,sign_x*1.29*sink)
	var goods=root.get_child(2)
	goods.visible=s.timer>.74
	goods.position.y=-.68*(1.-smoothstep(.74,2.23,s.timer))+.041*sin(s.timer*3.)
	goods.rotation.y=.11*sin(.92*s.timer)

func collect(h,point):
	var camera=h.land.camera
	var selected=-1
	var nearest=INF
	for i in ships.size():
		var s=ships[i]
		if s.phase!="wreck" or camera.is_position_behind(s.pos): continue
		var center=camera.unproject_position(s.pos+Vector3.UP*.12)
		var radius=center.distance_to(camera.unproject_position(s.pos+camera.global_basis.x*1.22))
		var distance=center.distance_to(point)
		if distance<=maxf(16.,radius) and distance<nearest:
			selected=i
			nearest=distance
	if selected<0: return false
	var wreck=ships[selected]
	wreck.phase="taken"
	visuals[selected].visible=false
	if following==selected: following=-1
	var money=int(wreck.cargo.get("money",0))
	h.w.treasury+=money
	var loot=["Казна +%d"%money] if money>0 else []
	for good in h.w.Balance.STORED:
		var quantity=int(wreck.cargo.get(good,0))+(10 if good=="wood" else 0)
		if quantity<=0: continue
		h.w.harvested[good]=h.w.harvested.get(good,0)+quantity
		loot.append("%s +%d"%[PRODUCTS.get(good,good),quantity])
	message="   ·   ".join(loot)
	h.update_resources()
	h.port.status(h)
	label.text=message
	return true

func step(h,dt):
	var sea=h.land.sea
	age+=dt
	sample-=dt
	var record=sample<=0. and dt>0.
	if record: sample=.11
	var report=message
	for i in ships.size():
		var s=ships[i]
		if s.phase=="taken": continue
		if s.phase=="sail":
			s.angle+=dt*.18*(1.-.46*sea.gust81)
			navigate(s)
			if sea.amp>=1.38 and (h.game.weather.sea_event or h.game.weather.force=="storm" or h.game.weather.rain()>.25):
				s.hp=maxf(0.,s.hp-dt*(4.+5.*sea.gust81))
				if s.hp<=0.: s.phase="split"
			if record: track(i,s.pos,.46)
		else:
			s.timer+=dt
			if s.timer>=4.3: s.phase="wreck"
		pose(h,s,visuals[i])
		report=s.origin+"  ·  "+("Прочность %d / 100"%ceili(s.hp) if s.phase=="sail" else ("ЛКМ по обломкам" if s.phase=="wreck" else "Крушение"))
	if following>=0:
		var orbit=h.land.orbit
		if h.land.follow_bird or Vector2(orbit.goal_target.x-last_target.x,orbit.goal_target.z-last_target.z).length()>.001:
			following=-1
		else:
			last_target=ships[following].pos+Vector3.UP*(.63 if ships[following].phase=="sail" else .22)
			orbit.goal_target=last_target
	h.land.track_ship82=following>=0
	button.text="Отпустить" if following>=0 else "К судну"
	button.disabled=ships.all(func(item):return item.phase=="taken")
	if record:
		for j in h.port.hulls.size():
			track(-1-j,h.port.hulls[j][0].position,.32)
	if dt>0.: wakes(h)
	label.text=report+("   ·   Укрытие" if h.shelter.active else "")

# World-space samples keep the two arms of the wake on the actual turn.
func track(key,p,width):
	if not trails.has(key): trails[key]=[]
	var path=trails[key]
	var pos=Vector3(p.x,0,p.z)
	if path.size()>0 and path.back()[0].distance_to(pos)<.012: return
	path.append([pos,age,width])

func wakes(h):
	mesh.clear_surfaces()
	var started=false
	for path in trails.values():
		while path.size()>0 and age-path[0][1]>3.1: path.pop_front()
		for side in [-1.,1.]:
			var prev=[]
			for j in range(1,path.size()):
				var a=path[j-1]
				var b=path[j]
				var dir=b[0]-a[0]
				var speed=dir.length()/maxf(.001,b[1]-a[1])
				if speed>9. or b[1]-a[1]>.36:
					prev=[]
					continue
				var t=age-b[1]
				var across=Vector3(dir.z,0,-dir.x).normalized()*side
				var center=b[0]+across*(b[2]+.32*t+.041*sin(9.*t+b[1]*4.))
				center.y=h.land._sea_level+h.land.wave_height80(center)+.042
				var alpha=clampf(speed,.0,1.)*(1.-t/3.1)*(.54+.19*sin(12.*b[1]))
				var strip=[]
				for k in [-1.,0.,1.]:
					strip.append([center+across*k*(.09+.042*t),Color(.85,.99,1.,alpha if k==0. else 0.)])
				if not prev.is_empty():
					if not started:
						mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,foam)
						started=true
					for k in 2:
						for v in [prev[k],strip[k],strip[k+1],prev[k],strip[k+1],prev[k+1]]:
							mesh.surface_set_color(v[1])
							mesh.surface_add_vertex(v[0])
				prev=strip
	if started: mesh.surface_end()
