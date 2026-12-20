extends CanvasLayer
const Trails=preload("res://sim/trails.gd")
const SCALE=16
var homes=preload("res://view/housing_lab.gd").new()
var port=preload("res://view/harbor.gd").new()
var quarter="--quarter" in OS.get_cmdline_user_args()
var fleet=preload("res://view/fleet82.gd").new()
var shelter=preload("res://view/shelter82.gd").new()
var weather_label=Label.new()
func weather81(mode):
	var air=game.wind
	var sky=game.weather
	match mode:
		"sea","sand":
			air.fixed_power=NAN
			game.wind_mode_index=0
			if mode=="sea": sky.toggle_sea81()
			else: sky.toggle_sandstorm()
		"reset":
			sky.end_demo()
			sky.force=""
			air.fixed_power=NAN
			air.fixed_angle=NAN
			game.wind_mode_index=0
		"power":
			game.wind_mode_index=(game.wind_mode_index+1)%4
			air.fixed_power=[NAN,0.,.36,.88][game.wind_mode_index]
		"left","right":
			var a=air.angle if is_nan(air.fixed_angle) else air.fixed_angle
			air.fixed_angle=wrapf(a+(-PI/4 if mode=="left" else PI/4),-PI,PI)
	game._view_refresh()
func conditions81():
	var air=game.wind
	var sky=game.weather
	var phase=sky.sea_phase
	if phase=="" and sky.storm.phase!="Ясно": phase=sky.storm.phase
	if phase=="": phase="Дождь" if sky.rain()>.12 else "Ясно"
	var dir=["В","ЮВ","Ю","ЮЗ","З","СЗ","С","СВ"][posmod(roundi(air.angle*4./PI),8)]
	var state="Штиль" if land.sea.amp<.105 else ("Зыбь" if air.power<.1 else ("Шторм" if land.sea.amp>=1.38 else ("Волнение" if land.sea.amp>.67 else "Рябь")))
	var target="авто" if is_nan(air.fixed_power) else str(roundi(air.fixed_power*100.))+"%"
	weather_label.text="%s   ·   Ветер → %s  %d%% (%s)   ·   %s"%[phase,dir,roundi(air.power*100.),target,state]
	if port.closed81: weather_label.text+="   ·   Рейсы отложены"
	if not w.change89.is_empty() and w.in_bounds(game._hover):
		var i=w.index_of(game._hover)
		if w.unusable89(i): weather_label.text+="   ·   "+("Размыв" if w.change89[i]>1. else "Затопление")
		elif w.shore89[i]>0.:
			weather_label.text+="   ·   Глубина %.2f м"%fleet.pilot.field.depth[i]
var shot_index=0
var slot="user://quarter90.dat" if quarter else "user://homes89.dat"
var m=Trails.new()
var game
var land
var w
var img:Image
var tex:ImageTexture
var info=Label.new()
var hint=Label.new()
var stats=Label.new()
var resources=Label.new()

func update_resources():
	resources.text="Дерево   %d      ·      Камень   %d" % [w.goods_total("wood"),w.goods_total("stone")]
	if quarter: resources.text+="      ·      Казна   %d"%w.treasury

var box=VBoxContainer.new()
var start=-1
var mode=0
var rate=1:
	set(value):
		rate=value
		if quarter and land: land.coast_paused89=value==0
var elapsed=0.
var redraw=0.
var worker=0.
var actors=[]
var spans={}
var previous={}
var rain89
var ready_map=false
var pin
var trees={}
var clearing=preload("res://view/clear_land.gd").new()

func _exit_tree():
	if road_job87.is_started(): road_job87.wait_to_finish()
	if is_instance_valid(tour_caption) and not tour_caption.is_inside_tree(): tour_caption.free()
	clearing.set_cursor(false)

func setup(host):
	game=host
	w=game.world
	land=game.world3d
	layer=8
	var panel=PanelContainer.new()
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("10292aed")
	skin.set_corner_radius_all(9)
	skin.set_content_margin_all(13)
	panel.add_theme_stylebox_override("panel",skin)
	panel.position=Vector2(16,16)
	add_child(panel)
	var body=VBoxContainer.new()
	panel.add_child(body)
	var top=HBoxContainer.new()
	body.add_child(top)
	stats.add_theme_color_override("font_color",Color("f5cf8f"))
	top.add_child(stats)
	button(top,"±",func(): choose(0);box.visible=not box.visible;panel.reset_size.call_deferred())
	resources.add_theme_color_override("font_color",Color("b8efc5"))
	resources.add_theme_font_size_override("font_size",18)
	resources.tooltip_text="Дерево +4 за ствол, +2 за куст · Камень +1 за каждый камень"
	body.add_child(resources)
	update_resources()
	body.add_child(box)
	construction_ui()
	homes.setup(self)
	var row=HBoxContainer.new()
	box.add_child(row)
	button(row,"Маршрут",choose.bind(1))
	button(row,"Улучшить",choose.bind(2))
	button(row,"Мост",choose.bind(3))
	button(row,"Убрать рейс",choose.bind(4))
	var controls=HBoxContainer.new()
	box.add_child(controls)
	button(controls,"Пример",demo)
	for speed in [0,1,5,20]: button(controls,"Ⅱ" if speed==0 else "×"+str(speed),set_rate.bind(speed))
	button(controls,"Запись",save)
	button(controls,"Загрузить",restore)
	box.add_child(hint)
	box.add_child(info)
	info.add_theme_color_override("font_color",Color("acd9cd"))
	hint.text="Два щелчка по суше задают маршрут"
	img=Image.create(w.width*SCALE,w.height*SCALE,false,Image.FORMAT_RGB8)
	tex=ImageTexture.create_from_image(img)
	await get_tree().process_frame
	await get_tree().process_frame
	for frame in 10:
		if land._plants.get_child_count()>0: break
		await get_tree().process_frame
	clearing.setup(self)
	clearing.restore([])
	m.setup(w,trees)
	visibility_changed.connect(clearing.update_grid)
	pin=piece(land,Vector3(.09,.74,.09),"ffe184",Vector3.ZERO)
	pin.hide()
	ready_map=true
	choose(0)

	if quarter:
		print("EMPTY89 houses=",homes.plots.size()," families=",homes.life.families.size()," roads=",m.cells.size()," buildings=",w.buildings.size()," terrain=",hash(w.terrain)," levels=",hash(w.levels))
		assert(homes.plots.is_empty() and homes.life.families.is_empty() and w.buildings.is_empty() and w.houses.is_empty() and m.cells.is_empty())
		if not "--empty89" in OS.get_cmdline_user_args(): preload("res://view/town89.gd").build(self)
		panel.hide()
		if not homes.plots.is_empty() and not "--town-only" in OS.get_cmdline_user_args():
			rain89=preload("res://view/rain89.gd").new()
			rain89.setup(self)
		port.start(self,body)
		fleet.setup(self,body)
		body.add_child(weather_label)
		weather_label.add_theme_color_override("font_color",Color("b8e4ec"))
		var controls81=HBoxContainer.new()
		body.add_child(controls81)
		for entry in [["Ветер · T","power"],["↶","left"],["↷","right"],["Песок · G","sand"],["Шторм · Shift+T","sea"],["Авто","reset"]]:
			button(controls81,entry[0],weather81.bind(entry[1]))
		if "--squall81" in OS.get_cmdline_user_args(): weather81("sea")
		if "--beach83" in OS.get_cmdline_user_args(): game.wind.fixed_angle=-PI*.5
		if "--surf86" in OS.get_cmdline_user_args(): game.wind.fixed_angle=PI
		if "--sand81" in OS.get_cmdline_user_args(): weather81("sand")
		conditions81()
		box.visible=rain89!=null
		panel.reset_size.call_deferred()
		game._view_hint.hide()
	elif "--exhibit" in OS.get_cmdline_user_args():
		homes.exhibit()
		box.hide()
		panel.reset_size.call_deferred()
		game._view_hint.hide()

func button(row,title,action):
	var btn=Button.new()
	btn.text=title
	btn.focus_mode=Control.FOCUS_NONE
	btn.pressed.connect(action)
	row.add_child(btn)
	return btn

func set_rate(value):
	rate=value

func choose(value):
	clear_preview()
	mode=value
	clearing.reset()
	clearing.set_cursor(false)
	clearing.update_grid()
	for l in tools_row:
		tools_row[l].modulate=Color("ffcf78") if mode==5 and l==target else Color.WHITE
	start=-1
	if pin: pin.hide()
	hint.text=["Обзор","Укажите начало пути на суше","Выберите рейс для укладки покрытия","Щёлкните по воде восточной реки","Выберите рейс, чтобы остановить его","Протяните ЛКМ или укажите две точки","Снос · Зажмите ЛКМ и выделите участок","","Водозапасник 3×3"][mode]
	homes.update_mode(mode==7)
	homes.life.show_tools(mode==7 and homes.level==10)

var tour_at=-1
var tour_caption=Label.new()
func visit_plan(step):
	var targets={}
	for c in homes.plots:
		var key=homes.plots[c]*100+homes.life.families[c].plan
		if not targets.has(key): targets[key]=c
	var keys=targets.keys()
	keys.sort()
	if keys.is_empty(): return
	if tour_at<0 and step<0: tour_at=0
	tour_at=posmod(tour_at+step,keys.size())
	var c=targets[keys[tour_at]]
	var l=homes.plots[c]
	var n=homes.nodes[c]
	choose(0)
	land.follow_bird=false
	homes.life.selected=c
	land.orbit.goal_target=n.position+Vector3.UP*[0.,.32,.39,.56,.86,.94,1.02,1.12][l]
	land.orbit.goal_yaw=n.rotation.y-PI*.25+.28
	land.orbit.goal_tilt=deg_to_rad(39.)
	land.orbit.goal_dist=[0.,8.,8.,10.,10.,10.,12.,15.][l]
	game._view_hint.hide()
	if not tour_caption.is_inside_tree():
		add_child(tour_caption)
		tour_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tour_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		tour_caption.grow_horizontal=Control.GROW_DIRECTION_BOTH
		tour_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tour_caption.offset_top=-65
		tour_caption.offset_bottom=-20
		tour_caption.offset_left=-400
		tour_caption.offset_right=400
		tour_caption.add_theme_font_size_override("font_size",22)
		tour_caption.add_theme_constant_override("outline_size",7)
		tour_caption.add_theme_color_override("font_outline_color",Color("332111"))
	tour_caption.text="%d / %d     ·     %s     ·     %s" % [tour_at+1,keys.size(),homes.label(l),homes.Plans.label(l,homes.life.families[c].plan)]
	return c

func handle(e):
	if not ready_map or not visible: return false
	if rain89 and rain89.net.input(self,e): return true
	if rain89 and rain89.handle(self,e): return true
	if quarter and fleet.input83(self,e): return true
	if quarter and e is InputEventKey and e.pressed and e.ctrl_pressed and e.keycode==KEY_J:
		fleet.focus(self)
		return true
	if quarter and e is InputEventKey and e.pressed and not e.echo:
		if not e.ctrl_pressed and not e.alt_pressed:
			var actions={KEY_T:"sea" if e.shift_pressed else "power",KEY_BRACKETLEFT:"left",KEY_BRACKETRIGHT:"right",KEY_BACKSLASH:"reset"}
			if not e.shift_pressed: actions[KEY_G]="sand"
			if actions.has(e.keycode):
				weather81(actions[e.keycode])
				return true
		if e.keycode in [KEY_PAGEDOWN,KEY_PAGEUP]:
			visit_plan(1 if e.keycode==KEY_PAGEDOWN else -1)
			tour_caption.visible=not e.shift_pressed
			return true
		tour_caption.hide()
	if e is InputEventMouseButton and e.pressed: tour_caption.hide()
	if e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.keycode==KEY_G:
		clearing.toggle_grid()
		return true
	if quarter and e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed:
		var hud=stats.get_parent().get_parent().get_parent()
		if e.keycode==KEY_B:
			port.order(self)
			return true
		if e.keycode==KEY_U:
			choose(0)
			hud.visible=not hud.visible
			game._view_hint.hide()
			return true
		if e.keycode==KEY_P:
			choose(0)
			var presets=[[42,29,96,-60,36],[46,29,34,-65,46],[42,24,14,-26,42],[68,17,32,-66,47],[64,12,12,-30,33],[29,49,15,-62,36],[44,56,24,-56,45],[54,47,15,-20,36],[43,51,46,-45,60],[15,21,35,-30,35],[13,36,17,115,37],[6,23,9,-72,25],[42,30,116,-45,78]]
			shot_index=(shot_index+1)%presets.size()
			var target_view=presets[shot_index]
			land.follow_bird=false
			land.focus(Vector2i(target_view[0],target_view[1]))
			land.orbit.goal_dist=target_view[2]
			land.orbit.goal_yaw=deg_to_rad(target_view[3])
			land.orbit.goal_tilt=deg_to_rad(target_view[4])
			game._view_hint.hide()
			return true
		if e.keycode==KEY_H: hud.show()
	if homes.keys(e): return true
	if e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.keycode==KEY_K:
		homes.life.close_up()
		return true
	if e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.keycode==KEY_H:
		box.show()
		homes.select(10)
		return true
	if not box.visible or (quarter and not rain89 and not stats.is_visible_in_tree()): return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.ctrl_pressed and e.keycode==KEY_Z:
			undo_build()
			return true
		if e.keycode==KEY_ESCAPE and mode:
			choose(mode if start>=0 or clearing.anchor>=0 else 0)
			return true
	if mode==8: return false
	if mode==7:
		var result=homes.handle(e)
		if result and rain89: rain89.net.refresh(self)
		return result
	if mode==6: return clearing.handle(e)
	if mode==5: return build_input(e)
	if not mode: return false
	if not e is InputEventMouseButton or not e.pressed: return false
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if start>=0: choose(1)
		return false
	if e.button_index!=MOUSE_BUTTON_LEFT: return false
	var c=land.pick(e.position)
	if not w.in_bounds(c): return true
	select(c)
	return true

func select(c):
	var i=w.index_of(c)
	if mode==3:
		hint.text="Мост построен" if m.bridge(c) else "Нужны два свободных берега и материалы"
	elif mode in [2,4]:
		for k in m.lines.size():
			var path=m.lines[k].path
			if i not in path: continue
			if mode==2:
				hint.text="Начата укладка" if queue_upgrade(path) else "Проверьте склад, очередь и уровень"
			else:
				m.lines.remove_at(k)
				hint.text="Рейс остановлен"
			return
		hint.text="На этой клетке нет рейса"
	elif not m.net.has_point(i) or i in m.bridges:
		hint.text="Выберите свободную сушу"
	elif start==-1:
		start=i
		pin.position=ground(i)+Vector3.UP*.37
		pin.show()
		hint.text="Укажите конец пути · ПКМ отменяет"
	elif m.connect_trip(start,i):
		choose(1)
		hint.text="Рейс запущен · Можно добавить ещё"
	else: hint.text="Нет пути · Выберите другую точку"

func demo():
	if not ready_map: return
	choose(1)
	game._nature_camera(21)
	land.focus(Vector2i(12,8),true)
	land.orbit.goal_dist=21.
	land.orbit.goal_tilt=deg_to_rad(47.)
	land.orbit.snap()
	for x in range(6,2,-1):
		for y in range(9,16):
			var a=w.index_of(Vector2i(x,y))
			var b=w.index_of(Vector2i(18,y))
			if m.connect_trip(a,b):
				rate=5
				hint.text="Обход озера · 10 путников за проход"
				return
	hint.text="Не найден свободный путь"

func save():
	if not ready_map: return
	var marine={}
	if quarter:
		marine=fleet.hydro.ocean.snapshot89(self)
		if marine.is_empty():
			hint.text="Не удалось записать состояние моря"
			return
	var file=FileAccess.open(slot+".tmp",FileAccess.WRITE)
	if not file: return
	file.store_var([m.cells,m.lines,m.jobs,m.day,m.stock,m.bridges,m.delivered,elapsed,clearing.cleared.keys(),clearing.grid,w.harvested,clearing.objects.town_state(),homes.plots,homes.life.snapshot(),port.snapshot(),w.treasury,fleet.ships,marine])
	file.flush()
	var status=file.get_error()
	file.close()
	if status!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(slot+".tmp"),ProjectSettings.globalize_path(slot))!=OK:
		hint.text="Ошибка записи карты"
		return
	hint.text="Карта и ресурсы сохранены"

func restore():
	var source=slot
	if not ready_map or not FileAccess.file_exists(source):
		hint.text="Сначала сохраните сеть"
		return
	var file=FileAccess.open(source,FileAccess.READ)
	if not file: return
	var data=file.get_var()
	file.close()
	if not data is Array or data.size() not in [17,18]: return
	var state89=null
	if quarter and data.size()==18:
		state89=fleet.hydro.ocean.decode89(data[17])
		if state89==null:
			hint.text="Повреждена запись моря"
			return
	for c in data[12]:
		for i in homes.area(c,data[12][c]):
			if data.size()==17 and w.beach_cell(w.cell_of(i),true):
				hint.text=w.BEACH_REFUSAL
				return
	if not w.load_harvest(data[10]): return
	w.treasury=data[15]
	if quarter:
		fleet.restore(self,data[16])
		if state89!=null and not fleet.hydro.ocean.restore89(self,data[17],state89):
			hint.text="Рельеф сохранения несовместим с картой"
			return
		advance88=false
		homes.life.daily88=false
		homes.life.stage88=-1
	builder.history.clear()
	homes.restore({})
	for i in m.cells:
		if i not in m.bridges: w.roads[i]=0
	if data.size()>=12: clearing.objects.restore_town(data[11])
	update_resources()
	for node in spans.values(): node.queue_free()
	spans.clear()
	clearing.restore(data[8])
	land.rtx.refresh()
	clearing.grid=data[9]
	choose(0)
	m=Trails.new()
	m.setup(w,trees)
	if quarter and data.size()>14:
		port.restore(data[14])
		if not quarter: port.reserve(self)
		port.status(self)
	m.stock=100000
	for i in data[5]:
		if not m.net.has_point(i): m.bridge(w.cell_of(i),true)
	m.cells=data[0]
	m.lines=data[1]
	m.jobs=data[2]
	m.day=data[3]
	m.stock=data[4]
	m.delivered=data[6]
	elapsed=data[7]
	if data.size()>=13: homes.restore(data[12],data[13] if data.size()>13 else {})
	if rain89:
		for walker in rain89.walkers: walker.actor.queue_free()
		rain89.walkers.clear()
		rain89.flash_time=0.
		rain89.net.sync(self)
	for i in m.cells:
		if m.net.has_point(i): m.refresh(i)
	draw_map()
	hint.text="Карта, ресурсы и берег загружены"

func ground(i):
	var p=Vector2(w.cell_of(i))+Vector2(.5,.5)
	var h=land.relief.height_at(p)*land.RISE
	if i in m.bridges: h=land._sea_level+.14
	return Vector3(p.x,h,p.y)

func piece(parent,size,tone,pos):
	var node=MeshInstance3D.new()
	node.mesh=BoxMesh.new()
	node.mesh.size=size
	node.material_override=StandardMaterial3D.new()
	node.material_override.albedo_color=Color(tone)
	parent.add_child(node)
	node.position=pos
	return node

func walkers():
	while actors.size()>m.lines.size(): actors.pop_back().queue_free()
	while actors.size()<m.lines.size():
		var actor=Node3D.new()
		land.add_child(actor)
		actors.append(actor)
		for x in [-.045,.045]: piece(actor,Vector3(.064,.15,.07),"543a2a",Vector3(x,.075,0))
		piece(actor,Vector3(.18,.21,.13),"b85429",Vector3(0,.238,0))
		piece(actor,Vector3(.115,.12,.11),"92572f",Vector3(0,.387,0))
		piece(actor,Vector3(.15,.073,.145),"ffe1ab",Vector3(0,.45,0))
		piece(actor,Vector3(.16,.17,.095),"795439",Vector3(0,.256,.103))
	for k in actors.size():
		var line=m.lines[k]
		var a=ground(line.path[line.k])
		var b=ground(line.path[line.k+1])
		var actor=actors[k]
		var k0=line.k
		var mid=(a+b)*.5
		if line.f<.5:
			var prev=ground(line.path[maxi(0,k0-1)])
			var begin=(prev+a)*.5
			actor.position=begin.bezier_interpolate(begin.lerp(a,.57),mid.lerp(a,.57),mid,line.f*2.)
		else:
			var after=ground(line.path[mini(line.path.size()-1,k0+2)])
			var end=(b+after)*.5
			actor.position=mid.bezier_interpolate(mid.lerp(b,.57),end.lerp(b,.57),end,line.f*2.-1.)
		actor.rotation.y=atan2(a.x-b.x,a.z-b.z)
		actor.get_child(0).rotation.x=.58*sin(line.f*TAU*2)
		actor.get_child(1).rotation.x=-actor.get_child(0).rotation.x

func street_center(i):
	var p=Vector2(w.cell_of(i))+Vector2(.5,.5)
	if quarter and m.level(i)==3:
		if i in m.bridges: return p
		var dx=.215*sin(p.y*.85+p.x*.28)+.067*sin(p.y*1.61)
		var dy=.221*sin(p.x*.76-p.y*.52)+.065*cos(p.x*1.42)
		for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var cell=w.cell_of(i)+v
			if not w.in_bounds(cell): continue
			var j=w.index_of(cell)
			if j in m.bridges: return p
			if j in homes.taken:
				if dx*v.x>.115: dx=.115*v.x
				if dy*v.y>.115: dy=.115*v.y
		p+=Vector2(dx,dy)
	return p

var wet_tex88:ImageTexture
var advance88=false
func update_mud88():
	var wet=Image.create(w.width,w.height,false,Image.FORMAT_R8)
	for i in m.cells: wet.set_pixel(i%w.width,i/w.width,Color(m.cells[i].mud,0,0))
	if not wet_tex88: wet_tex88=ImageTexture.create_from_image(wet)
	else: wet_tex88.update(wet)
	land._land_mat.set_shader_parameter("wet88",wet_tex88)
	land._land_mat.set_shader_parameter("mud88",true)
	m.dynamic_mud88=true

var roads_bound87=false
var road_job87=Thread.new()

static func paint87(target:Image,strokes:Array)->Image:
	target.fill(Color.BLACK)
	for entry in strokes:
		var curves=entry[0]
		var center:Vector2=entry[1]
		var radius:float=entry[2]
		var tone:Color=entry[3]
		for curve in curves:
			var steps=maxi(1,ceili(curve[0].distance_to(curve[1])*SCALE*1.4))
			for n in steps+1:
				var t=float(n)/steps
				var at=curve[0].bezier_interpolate(curve[0].lerp(center,.57),curve[1].lerp(center,.57),curve[1],t)*SCALE
				var r=radius*SCALE
				for y in range(floori(at.y-r-1),ceili(at.y+r+1)):
					for x in range(floori(at.x-r-1),ceili(at.x+r+1)):
						if x<0 or x>=target.get_width() or y<0 or y>=target.get_height(): continue
						var alpha=clampf(r+.65-Vector2(x+.5,y+.5).distance_to(at),0.,1.)*tone.r
						if alpha>target.get_pixel(x,y).r: target.set_pixel(x,y,Color(alpha,tone.g,tone.b))
	return target

func draw_map(background=false):
	if background and road_job87.is_started(): return
	if road_job87.is_started(): road_job87.wait_to_finish()
	if quarter: update_mud88()
	var strokes=[]
	var before87=Time.get_ticks_usec()
	for i in spans.keys():
		if i not in m.bridges:
			spans[i].queue_free()
			spans.erase(i)
	m.dirty=false
	for i in m.bridges:
		if not quarter and not spans.has(i):
			var deck=piece(land,Vector3(1.04,.09,.65),"956236",ground(i)-Vector3.UP*.045)
			spans[i]=deck
			for z in [-.29,.29]:
				piece(deck,Vector3(.08,.65,.08),"704223",Vector3(0,-.115,z))
				piece(deck,Vector3(1.01,.05,.05),"bb8950",Vector3(0,.19,z))
	for i in m.cells:
		var l=m.level(i)
		if l==0 or i in m.bridges: continue
		var s=m.cells[i]
		var center=street_center(i)
		var radius=m.WIDTH[l]*.5*(1.+.09*sin(i*17.4))
		if quarter and l==3: radius*=.961+.081*sin(center.x*.69+center.y*.81)
		var tone=Color(.48 if l==1 else (.76 if l==2 else 1.),clampf((l-3.)*.5,0.,1.),s.mud)
		var ends=[]
		var links=s.links.duplicate()
		if l>=3:
			for j in m.net.get_point_connections(i):
				if (m.level(j)>=3 or j in m.bridges) and j not in links: links.append(j)
		for j in links:
			if m.level(j)>0 or j in m.bridges: ends.append(center.lerp(street_center(j),.52))
		var curves=[]
		if ends.size()==2:
			curves.append(ends)
		else:
			if ends.is_empty(): ends.append(center)
			for end in ends: curves.append([center,end])
		strokes.append([curves,center,radius,tone])
	if background and roads_bound87:
		# Worker owns the Image. Texture and scene tree stay on the main thread.
		if road_job87.start(paint87.bind(img,strokes))==OK: return
	paint87(img,strokes)
	tex.update(img)
	if "--profile87" in OS.get_cmdline_user_args(): print("road ",(Time.get_ticks_usec()-before87)*.001)
	roads_bound87=true
	var mats=[land._land_mat,land._grass_mat,land._stone_mat]
	for species in land._flora_mats:
		if preload("res://view/flora.gd").is_bush(species): mats.append(land._flora_mats[species])
	for mat in mats:
		if mat:
			mat.set_shader_parameter("road_map",tex)
			mat.set_shader_parameter("road_extent",float(w.width))

func animals():
	var k=0
	for a in land._herds.animals:
		k+=1
		if a.show<.5: continue
		var c=Vector2i(a.pos)
		if not w.in_bounds(c): continue
		var i=w.index_of(c)
		var old=previous.get(k,-1)
		if i!=old and old>=0 and m.net.has_point(old) and m.net.has_point(i) and m.net.are_points_connected(i,old): m.visit(i,.5,old)
		previous[k]=i

var first90=1.
func _process(delta):
	if not ready_map: return
	if road_job87.is_started() and not road_job87.is_alive():
		img=road_job87.wait_to_finish()
		tex.update(img)
	if quarter: conditions81()
	visible=land.visible and land.nature_mode and not game.engine_panel.visible
	for node in actors: node.visible=land.nature_mode
	for node in spans.values(): node.visible=land.nature_mode
	pin.visible=start>=0 and visible and box.visible
	var dt=0. if land.nature_paused or not land.nature_mode else delta*rate
	var real_dt=delta if dt>0. else 0.
	if rain89:
		rain89.net.tick(self,delta)
		if dt==0. and rain89.net.timer>.14: rain89.update(self,0.)
		if first90>0.:
			first90-=delta
			if first90<=0. and not FileAccess.file_exists(slot):
				save()
				print("START90 ",hint.text)
				choose(0)
	if quarter and dt>0.: shelter.warning(self,real_dt)
	if dt>0.:
		if quarter: port.step(self,dt)
		if not shelter.active and not shelter.returning:
			for line in m.lines: m.move(line,dt)
		if advance88:
			advance88=false
			homes.life.advance()
			homes.life.daily88=true
		if rain89: rain89.update(self,dt)
		elapsed+=dt
		worker+=dt
		while worker>=.45:
			worker-=.45
			m.work()
		while elapsed>=15.:
			elapsed-=15.

			m.next_day(game.weather.rain())
			if quarter:
				update_mud88()
				advance88=true
			else: homes.life.advance()
	walkers()
	clearing.tick(delta)
	undo_btn.disabled=builder.history.is_empty() or not m.jobs.is_empty()
	if mode==5 and visible and box.visible:
		if held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control()!=null: choose(5)
		preview(game._hover)
	homes.tick()
	if quarter:
		shelter.update(self,real_dt)
		fleet.step(self,real_dt)
	redraw-=delta
	if redraw>0.: return
	redraw=.15
	if dt>0.: animals()
	if m.dirty and not road_job87.is_started():
		homes.life.pending=true
		draw_map(quarter and ClassDB.class_exists("EretzBasin85"))
	stats.text="ЗЕМЛЯ    День %d   ×%d    Рейсы %d    Запас %d" % [m.day+1,rate,m.lines.size(),m.stock]
	if mode in [6,7] or (mode==5 and not estimate.is_empty()): return
	var c=game._hover
	info.text="Проходов %d   ·   Осталось уложить %d" % [m.delivered,m.jobs.size()]
	if w.in_bounds(c):
		var i=w.index_of(c)
		if i in m.bridges:
			info.text="Деревянный мост"
		elif i in m.cells:
			var s=m.cells[i]
			info.text="%s   ·   След %.0f   ·   Прочность %d%%" % [m.NAMES[m.level(i)],s.hits,s.hp] if s.built else "%s   ·   След %.0f   ·   За день %d" % [m.NAMES[m.level(i)],s.hits,s.flow]



func queue_upgrade(path):
	if not m.plan(path): return false
	builder.history.clear()
	return true

var builder=preload("res://sim/road_builder.gd").new()
var target=3
var auto_path=false
var tools_row={}
var overlay=Control.new()
var estimate={}
var drag=false
var held=false
var last_cell=-1
var option
var undo_btn
var bend=false

func construction_ui():
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	move_child(overlay,0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(draw_preview)
	var terrain=HBoxContainer.new()
	box.add_child(terrain)
	clearing.btn=button(terrain,"Снос",func(): choose(0 if mode==6 else 6))
	clearing.btn.tooltip_text="Зажмите ЛКМ и протяните рамку. Отпустите для сноса. ПКМ или Esc отменяет выделение."
	clearing.grid_btn=button(terrain,"Сетка · Ctrl+G",clearing.toggle_grid)
	clearing.grid_btn.tooltip_text="Закрепить сетку после выхода из сноса"
	undo_btn=button(terrain,"Отменить",undo_build)
	var row=HBoxContainer.new()
	box.add_child(row)
	for l in [3,4,5,6]:
		var btn=button(row,["Грунт","Гравий","Камень","Тракт"][l-3]+" · "+str(builder.PRICE[l]),material.bind(l))
		tools_row[l]=btn
	var aux=HBoxContainer.new()
	box.add_child(aux)
	option=button(aux,"Путь углом",toggle_path)
	tools_row[0]=button(aux,"Снять покрытие",material.bind(0))
	undo_btn.tooltip_text="Вернуть последнюю постройку или снос (Ctrl+Z)"
	option.tooltip_text="Переключить между прямоугольной прокладкой и обходом препятствий"
	var sep=HSeparator.new()
	box.add_child(sep)

func material(l):
	target=l
	choose(5)

func toggle_path():
	auto_path=not auto_path
	option.text="Автообход" if auto_path else "Путь углом"
	if mode!=5 or not target: material(3)
	last_cell=-1

func undo_build():
	if rain89 and builder.history and builder.history.back() is Dictionary and builder.history.back().has("basin"):
		rain89.net.undo(self,builder.history.pop_back())
		return
	if builder.history and builder.history.back() is Dictionary and builder.history.back().has("homes"):
		var old=builder.history.pop_back()
		homes.restore(old.homes,old.get("district",{}))
		if rain89: rain89.net.sync(self)
		hint.text="Изменение дома отменено"
		return
	choose(6 if mode==6 else 5)
	if not m.jobs.is_empty():
		hint.text="Дождитесь окончания укладки"
		return
	if builder.history and builder.history.back() is Dictionary:
		choose(6)
		hint.text=clearing.undo()
		return
	hint.text="Изменение отменено" if builder.undo(m) else "Нет доступных изменений"

	if rain89: rain89.net.refresh(self)

func clear_preview():
	drag=false
	held=false
	last_cell=-1
	estimate={}
	overlay.queue_redraw()

func preview(c,force=false):
	if not w.in_bounds(c) or get_viewport().gui_get_hovered_control()!=null:
		last_cell=-1
		estimate={}
		overlay.queue_redraw()
		return
	var i=w.index_of(c)
	var shift=Input.is_key_pressed(KEY_SHIFT)
	if force or last_cell!=i or bend!=shift or m.dirty:
		bend=shift
		last_cell=i
		estimate=builder.quote(m,start if start>=0 else i,i,target,bend,auto_path)
	overlay.queue_redraw()
	if estimate.error!="":
		info.text=estimate.error
	else:
		info.text=("Снос" if not target else m.NAMES[target])+"   ·   Клеток %d   ·   Цена %d" % [estimate.changes.size(),estimate.cost]

func draw_preview():
	if mode==7:
		homes.draw()
		return
	if mode==6:
		clearing.draw()
		return
	if mode!=5 or estimate.is_empty() or not box.visible: return
	var ok=estimate.error==""
	var tint=Color("7fffc0") if ok and target else Color("ff7455")
	var points=PackedVector2Array()
	for i in estimate.path:
		var pos=ground(i)
		if land.camera.is_position_behind(pos): continue
		var poly=PackedVector2Array()
		for d in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var p=pos+Vector3(d.x,0,d.y)*.47
			if land.camera.is_position_behind(p): break
			poly.append(land.camera.unproject_position(p))
		if poly.size()!=4: continue
		var color=Color("efce82") if ok and i not in estimate.changes else tint
		overlay.draw_colored_polygon(poly,Color(color,.23))
		poly.append(poly[0])
		overlay.draw_polyline(poly,Color(color,.88),1.5,true)
		points.append(land.camera.unproject_position(pos))
	if points.size()>1: overlay.draw_polyline(points,tint,3.,true)
	if points.size()>0:
		overlay.draw_circle(points[0],5.,tint)
		overlay.draw_circle(points[-1],6.,tint)
		if ok:
			var at=points[-1]+Vector2(18,-22)
			var label="−%d" % estimate.cost if target else "Снос"
			overlay.draw_rect(Rect2(at-Vector2(7,18),Vector2(63,26)),Color("10292ae8"))
			overlay.draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)

func finish_build(c):
	preview(c,true)
	if estimate.is_empty():
		choose(5)
		return
	if not builder.apply(m,estimate):
		hint.text=estimate.error+" · ПКМ отменяет"
		held=false
		drag=false
		return
	if rain89: rain89.net.refresh(self)
	var count=estimate.changes.size()
	var price=estimate.cost
	choose(5)
	hint.text="Уложено %d кл.   ·   Потрачено %d" % [count,price] if target else "Снято покрытия с %d кл." % count

func build_input(e):
	if e is InputEventMouseMotion and held:
		var at=land.pick(e.position)
		if w.in_bounds(at) and w.index_of(at)!=start: drag=true
		return true
	if not e is InputEventMouseButton: return false
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		choose(5 if start>=0 else 0)
		return false
	if e.button_index!=MOUSE_BUTTON_LEFT: return false
	var c=land.pick(e.position)
	if not w.in_bounds(c):
		choose(5)
		return true
	var i=w.index_of(c)
	if e.pressed:
		if start>=0: finish_build(c)
		elif not m.net.has_point(i): hint.text="Выберите свободную клетку суши"
		else:
			start=i
			held=true
			last_cell=-1
			hint.text="Выберите конец · Shift меняет поворот"
	elif held:
		held=false
		if drag or i!=start: finish_build(c)
	return true
