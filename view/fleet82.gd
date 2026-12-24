extends RefCounted
const Cutter=preload("res://view/cutter82.gd")
var ships=[]
var visuals=[]
var label
var storm86=preload("res://view/storm86.gd").new()
var hydro=preload("res://view/hydro85.gd").new()
var wake84=preload("res://view/wake84.gd").new()
var age=0.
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
	wake84.setup(h)
	hydro.setup(h)
	storm86.setup(h)
	spawn(h,"Тир",{"money":75,"stone":6})
	start83(h,body,row)

func spawn(h,owner_id,cargo,angle=0.):
	var s={origin=owner_id,cargo=cargo.duplicate(),hp=100.,angle=angle,phase="sail",timer=0.,pos=Vector3.ZERO,yaw=0.}
	navigate(s)
	add_ship(h,s)
	return s

func add_ship(h,s):
	s.merge({own=s.origin=="Город",auto=true,course=[],waited=0.,start=Vector2.ZERO,end=Vector2.ZERO,heading=0.,along=0.,requested=false,serviced=false,landed=false})
	ships.append(s)
	var root=Node3D.new()
	h.land.add_child(root)
	visuals.append(root)
	for side in [-1,1]:
		var half=Cutter.new()
		root.add_child(half)
		half.hull82(side,s.own)
	var goods=Cutter.new()
	root.add_child(goods)
	goods.debris(not s.cargo.is_empty())
	var post=Cutter.new()
	root.add_child(post)
	post.signal_post()
	pose(h,s,root)

func restore(h,data):
	for root in visuals: root.queue_free()
	visuals.clear()
	ships.clear()
	chosen=-1
	notice=""
	following=-1
	wake84.clear(h)
	hydro.reset(h)
	storm86.reset(h)
	message=""
	for s in data: add_ship(h,s.duplicate(true))

func focus(h):
	if following>=0:
		following=-1
		return
	for k in ships.size():
		var i=(maxi(chosen,0)+k)%ships.size()
		if ships[i].phase=="taken": continue
		chosen=i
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

func pose(h,s,root,id=-1):
	root.visible=s.phase!="taken"
	if not root.visible: return
	var dir=Vector3(sin(s.yaw),0,cos(s.yaw))
	s.pos.y=h.land._sea_level+h.land.wave_height80(s.pos)+.046
	root.position=s.pos
	root.rotation=Vector3(atan((h.land.wave_height80(s.pos-dir)-h.land.wave_height80(s.pos+dir))*.5),s.yaw,.093*h.land.sea.amp*sin(h.land.sea.cycles81*TAU))
	if id>=0:
		var delta85=hydro.tilt(id)
		s.pos.y+=delta85.x
		root.position=s.pos
		root.rotation+=Vector3(delta85.y,0.,delta85.z)
	var land=1. if s.phase in ["beach","post"] or s.landed else 0.
	if s.phase=="surf": land=smoothstep(0.,2.65,s.waited)
	if s.phase=="launch": land=1.-smoothstep(0.,3.,s.waited)
	if land>0.:
		var ground=h.land.relief.height_at(pilot.xy(s))*h.land.RISE
		s.pos.y=lerpf(s.pos.y,maxf(h.land._sea_level,ground)+(.055 if s.landed else .195),land)
		root.position=s.pos
		root.rotation=Vector3(root.rotation.x*(1.-land),s.yaw,lerpf(root.rotation.z,.0 if s.phase=="post" or s.landed else .34,land))
	if s.phase=="shoal": root.rotation.z=.17
	var cloth=root.get_child(1).get_node("Furnishings")
	cloth.visible=s.phase!="post"
	cloth.scale.y=1.-.9*land
	cloth.position.y=2.48*(1.-cloth.scale.y)
	root.get_child(3).visible=s.phase=="post"
	root.get_child(1).get_node("Roofs").visible=s.phase!="post"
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
	return redeem(h,selected)

func redeem(h,selected):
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
	hydro.complete()
	var sea=h.land.sea
	age+=dt
	var report=""
	for i in ships.size():
		var s=ships[i]
		if s.phase=="taken": continue
		var danger=sea.amp>=1.38 and (h.game.weather.sea_event or h.game.weather.force=="storm" or h.game.weather.rain()>.25)
		pilot.move_ship(h,s,dt,danger)
		if i==chosen or chosen<0 and (report=="" or s.phase in ["shoal","beach","wreck"]):
			report=s.origin+"  ·  "+STATES[s.phase]+"  ·  %d / 100"%ceili(s.hp)
	storm86.step(h,ships,dt)
	hydro.step(h,ships,dt)
	for i in ships.size(): pose(h,ships[i],visuals[i],i)
	if hydro.live: h.port.animate(h)
	if following>=0 and ships[following].phase=="taken": following=-1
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
	wake84.step(h,ships,dt)
	panel(h)
	label.text=report+("   ·   Укрытие" if h.shelter.active else "")

var pilot=preload("res://view/pilot83.gd").new()
var chosen=-1
var contours=false
var currents
var contour_button
func toggle85(h):
	contours=not contours
	for mat in h.land._sea_mats.values(): mat.set_shader_parameter("contours85",contours)
	contour_button.text="Обычный вид" if contours else "Высота волн"

var actions
var note
var buttons={}
var notice=""
var expires=0.
var marker
var line
var ink

const STATES={"sail":"На воде","shoal":"На мели","surf":"Прибой","beach":"На берегу","launch":"Спуск","post":"Сигнальный пост","split":"Крушение","wreck":"Обломки","taken":"Рейс завершён"}

func start83(h,body,row):
	pilot.build(h)
	h.button(row,"Далее",cycle.bind(h))
	contour_button=h.button(row,"Высота волн",toggle85.bind(h))
	contour_button.tooltip_text="Светлые гребни и тёмные впадины волн от судов"
	currents=h.button(row,"Течения",func():hydro.ocean.cycle(h,currents))
	if "--flow87" in OS.get_cmdline_user_args(): currents.pressed.emit()
	currents.tooltip_text="Течения, глубина, температура, солёность, взвесь, затопление. Седьмой щелчок возвращает обычный вид."
	note=Label.new()
	body.add_child(note)
	note.add_theme_color_override("font_color",Color("bfe4da"))
	actions=HBoxContainer.new()
	body.add_child(actions)
	var titles={"stop":"Стоп","float":"Спуск +40","loot":"Разграбить","leave":"Оставить","give":"Ремонт и возврат +95","repair":"Ремонт −35","wood":"Разобрать +20","post":"Сигнальный пост","close":"×"}
	for k in titles:
		buttons[k]=h.button(actions,titles[k],act.bind(h,k))
		buttons[k].hide()
	marker=MeshInstance3D.new()
	h.land.add_child(marker)
	line=ImmediateMesh.new()
	marker.mesh=line
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=Color("ffdb86")
	ink.no_depth_test=true
	var args=OS.get_cmdline_user_args()
	var trader=ships[0]
	if "--wake84" in args:
		pilot.place(trader,Vector2(39.5,69.5))
		pilot.route(trader,Vector2(69.5,69.5))
		h.game.wind.fixed_power=.29
	if "--raft84" in args:
		h.port.step(h,16.3)
		h.game.wind.fixed_power=.25
	if "--beach83" in args:
		trader.auto=false
		pilot.place(trader,Vector2(44.5,68.5))
	elif "--wreck83" in args:
		trader.auto=false
		pilot.place(trader,Vector2(67.5,79.5))
	var town=spawn(h,"Город",{},PI)
	town.auto=false
	pilot.place(town,Vector2(34.5,64.5))
	if "--hydro85" in args:
		h.game.wind.fixed_power=0.
		trader.auto=false
		pilot.place(trader,Vector2(38.5,70.5))
		trader.yaw=PI*.5
		pilot.place(town,Vector2(45.5,68.45))
		town.yaw=PI*.5
		pilot.route(trader,Vector2(53.5,70.5))
		toggle85(h)
		if "--cross85" in args:
			pilot.place(town,Vector2(53.5,68.5))
			town.yaw=-PI*.5
			pilot.route(town,Vector2(38.5,68.5))
	if "--cliff85" in args:
		h.game.wind.fixed_power=0.
		trader.auto=false
		pilot.place(trader,Vector2(92.5,27.5))
		trader.yaw=PI
		pilot.place(town,Vector2(89.5,33.5))
		town.yaw=PI
		pilot.route(trader,Vector2(92.5,18.5))
		toggle85(h)
	if "--surf86" in args:
		trader.auto=false
		pilot.place(trader,Vector2(93.25,20.5))
		trader.yaw=PI
		pilot.place(town,Vector2(57.5,79.5))
	if "--own83" in args:
		pilot.place(trader,Vector2(64.5,74.5))
		pilot.place(town,Vector2(44.5,68.5))
		chosen=1
	elif "--ship82" in args: chosen=0
	if chosen>=0: focus(h)
	if "--wake84" in args: h.land.orbit.goal_dist=18.

func tell(txt):
	notice=txt
	expires=age+5.

func cycle(h):
	for k in ships.size():
		var j=(chosen+1+k)%ships.size()
		if ships[j].phase=="taken": continue
		chosen=j
		following=-1
		notice=""
		focus(h)
		return

func input83(h,e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE and chosen>=0:
		act(h,"close")
		return true
	if not e is InputEventMouseButton or not e.pressed or e.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return false
	var cam=h.land.camera
	if e.button_index==MOUSE_BUTTON_LEFT:
		if collect(h,e.position):
			chosen=-1
			tell(message)
			return true
		var nearest=INF
		var pick=-1
		for i in ships.size():
			var s=ships[i]
			if s.phase in ["taken","wreck"] or cam.is_position_behind(s.pos): continue
			var root=visuals[i]
			var p=cam.unproject_position(root.global_position)
			var r=maxf(13.,p.distance_to(cam.unproject_position(root.global_position+cam.global_basis.x*.68)))
			for local in [Vector3.ZERO,Vector3(0,.32,1.09),Vector3(0,.32,-1.09),Vector3.UP,Vector3.UP*1.85,Vector3.UP*2.39]:
				var d=e.position.distance_to(cam.unproject_position(root.to_global(local)))
				if d<r and d<nearest:
					nearest=d
					pick=i
		if pick>=0:
			if following!=pick: following=-1
			chosen=pick
			notice=""
			return true
	if chosen<0: return false
	var boat=ships[chosen]
	if boat.phase!="sail" or boat.serviced and not boat.own:
		if e.button_index==MOUSE_BUTTON_RIGHT: act(h,"close")
		return e.button_index==MOUSE_BUTTON_RIGHT
	var ray=cam.project_ray_normal(e.position)
	var src=cam.project_ray_origin(e.position)
	var hit=Plane(Vector3.UP,h.land._sea_level).intersects_ray(src,ray)
	if hit==null or not pilot.route(boat,Vector2(hit.x,hit.z)):
		tell("Нужна глубокая вода. Прежний курс сохранён.")
	else:
		following=-1
		notice=""
	return true

func available(s):
	if s.phase=="sail": return [] if s.serviced and not s.own else ["stop"]
	if s.phase not in ["shoal","beach"]: return []
	if s.own: return ["repair","wood","post"] if s.phase=="beach" else ["repair","wood"]
	if s.serviced: return ["leave"]
	return ["float","loot","leave","give"] if s.requested else ["float","loot","leave"]

func act(h,k):
	if chosen<0: return
	var s=ships[chosen]
	if k in ["close","leave"]:
		chosen=-1
		following=-1
		notice=""
		return
	if k not in available(s): return
	if k=="stop":
		s.auto=false
		s.course=[]
		tell("Ход остановлен. Волны продолжают сносить судно.")
		return
	if k in ["repair","float","give"]:
		if h.port.closed81 or h.game.weather.sea_event:
			tell("Спуск откроется после шторма.")
			return
		var fee={"repair":-35,"float":40,"give":95}[k]
		if h.w.treasury+fee<0:
			tell("Для ремонта нужно 35 монет.")
			return
		if not pilot.launch(s):
			tell("Нет безопасного выхода на воду.")
			return
		h.w.treasury+=fee
		if k!="float": s.hp=100.
		tell({"repair":"Судно отремонтировано и спущено на воду.","float":"Владелец заплатил за спуск 40 монет.","give":"Судно восстановлено и передано. Получено 95 монет."}[k])
	elif k=="post":
		s.phase="post"
		tell("На берегу зажжён сигнальный огонь.")
	elif k in ["loot","wood"]:
		if k=="wood": h.w.harvested.wood+=10
		redeem(h,chosen)
		tell(message if k=="loot" else "Разборка завершена. Дерево +20")
		chosen=-1
	h.update_resources()
	h.port.status(h)

func panel(h):
	if chosen>=0 and ships[chosen].phase=="taken": chosen=-1
	actions.visible=chosen>=0

	marker.visible=chosen>=0 and h.stats.is_visible_in_tree()
	var info="Выберите парусник на карте или нажмите «Далее»"
	if chosen>=0:
		var s=ships[chosen]
		var options=available(s)
		for k in buttons:
			buttons[k].visible=k=="close" or k in options
			buttons[k].disabled=h.port.closed81 and k in ["repair","float","give"]
		info="ЛКМ или ПКМ по воде — курс   ·   Esc — снять выбор"
		if s.phase in ["beach","shoal"]:
			info="Городское судно" if s.own else ("Владелец просит ремонт и возврат" if s.requested else "Иностранное судно")
			if h.port.closed81: info+=" · Спуск после шторма"
		elif s.phase=="wreck": info="ЛКМ по обломкам · "+("На берегу" if s.landed else "Дрейф к берегу")
		elif s.phase!="sail": info=STATES[s.phase]
		elif s.serviced and not s.own: info="Владелец ведёт судно домой"
		draw_course(h,s)
	note.text=notice if age<expires and notice!="" else info

func draw_course(h,s):
	line.clear_surfaces()
	var y=s.pos.y+.12
	line.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	for i in 32:
		var r=1.73 if s.phase!="wreck" else 1.25
		for k in [0.,.65]:
			var a=(i+k)*TAU/32.
			line.surface_add_vertex(Vector3(s.pos.x+r*sin(a),y,s.pos.z+r*cos(a)))
	var prev=pilot.xy(s)
	for p in s.course:
		for v in [prev,p]: line.surface_add_vertex(Vector3(v.x,h.land._sea_level+.18,v.y))
		prev=p
	if not s.course.is_empty():
		for d in [Vector2.RIGHT,Vector2.DOWN]:
			for k in [-.32,.32]: line.surface_add_vertex(Vector3(prev.x+d.x*k,h.land._sea_level+.2,prev.y+d.y*k))
	line.surface_end()
