extends Control
const Stage=preload("res://view/station104.gd")
var data=JSON.parse_string(FileAccess.get_file_as_string("res://view/atlas99.json"))
var source
var food:
	get: return source.get_ref()
var host
var screen
var cam
var stage
var item=0
var step=0
var time=0.
var speed=1.
var play=true
var cycle=true
var angle=.42
var recipe
var info
var nameplate
var status
var selector
var groups
var timeline
var pause_btn
var mode_btn
var slider
var original_rate=0
var summary
var current=[]
var model_title
var context_button
var fonts
var scale_box
var timer=0.
var root99

func text_line(parent,sz,tint):
	var node=Label.new()
	parent.add_child(node)
	node.add_theme_font_size_override("font_size",sz)
	node.add_theme_color_override("font_color",Color(tint))
	node.clip_text=true
	node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return node
func button(parent,title,action):
	var node=Button.new()
	node.text=title
	parent.add_child(node)
	node.pressed.connect(action)
	node.focus_mode=Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size",16)
	return node
func row(parent):
	var n=HBoxContainer.new()
	parent.add_child(n)
	n.add_theme_constant_override("separation",8)
	return n
func setup(h,f,menu):
	source=weakref(f)
	for site in f.Works.SITES:
		data.biz[site]={"name":f.Works.SITES[site]}
		for product in f.Works.JOBS[site]:
			var r=f.Works.recipe(f.craft,product)
			var a=[]
			for x in r[0]: a.append(x+" × "+str(r[0][x]))
			var route=Array(f.Works.PATH[product].split(" "))
			for op in route:
				if not data.steps.has(op): data.steps[op]={name=f.Works.TITLE[op],site=site,caption=f.Works.SITES[site]+" · "+product+" · "+f.Works.TITLE[op]}
			route.append("load")
			route.append("transfer")
			var row={group="Производственные дворы",name=product,input=(" + ".join(a) if a else "Заготовка")+" → "+str(r[1]),site=site,path=route,note=f.Works.SITES[site]+" · После поступления заказа товар забирает тележка."}
			var found=false
			for old in data.rows:
				if old.name==product:
					if product not in ["Пряжа","Накидка"]: old.site=site
					found=true
			if not found: data.rows.append(row)
	data.steps.tread={name="Давка винограда",site="press",caption="Виноград давят в чане, сусло стекает в приёмную чашу."}
	for r in data.rows:
		if r.name=="Вино": r.path[r.path.find("press")]="tread"
		if r.name=="Оливковое масло": r.path.insert(r.path.find("press"),"mill")
	host=weakref(h)
	h.button(menu," Цепочки ",toggle).tooltip_text="Атлас производств · 3D-показ по этапам"
	h.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	mouse_filter=Control.MOUSE_FILTER_STOP
	var shade=ColorRect.new()
	add_child(shade)
	shade.color=Color("071915cf")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scale_box=PanelContainer.new()
	add_child(scale_box)
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("123430")
	skin.set_corner_radius_all(16)
	skin.set_content_margin_all(20)
	scale_box.add_theme_stylebox_override("panel",skin)
	var body=VBoxContainer.new()
	scale_box.add_child(body)
	body.add_theme_constant_override("separation",9)
	var head=row(body)
	text_line(head,20,"ffd298").text="ERETZ   /   107      •      ПРОИЗВОДСТВО И ОБМЕН"
	button(head," Закрыть   × ",close)
	var controls=row(body)
	groups=OptionButton.new()
	controls.add_child(groups)
	groups.add_item("Все маршруты")
	current=[]
	for a in data.rows:
		if a.group not in current:
			groups.add_item(a.group)
			current.append(a.group)
	groups.item_selected.connect(filter_items)
	selector=OptionButton.new()
	controls.add_child(selector)
	selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	selector.item_selected.connect(select_row)
	button(controls," ‹ ",move_item.bind(-1))
	button(controls," › ",move_item.bind(1))
	var content=row(body)
	content.add_theme_constant_override("separation",20)
	var vp=SubViewportContainer.new()
	content.add_child(vp)
	vp.custom_minimum_size=Vector2(656,420)
	vp.stretch=true
	screen=SubViewport.new()
	screen.own_world_3d=true
	screen.size=Vector2i(656,420)
	screen.msaa_3d=Viewport.MSAA_4X
	vp.add_child(screen)
	screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
	cam=Camera3D.new()
	screen.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.34
	cam.current=true
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("214b44")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe6ce")
	env.ambient_light_energy=.67
	world.environment=env
	screen.add_child(world)
	var sun=DirectionalLight3D.new()
	screen.add_child(sun)
	sun.rotation_degrees=Vector3(-52,-42,0)
	sun.light_energy=1.28
	sun.shadow_enabled=true
	sun.shadow_bias=.035
	var rim=DirectionalLight3D.new()
	screen.add_child(rim)
	rim.rotation_degrees=Vector3(-21,143,0)
	rim.light_color=Color("a8dffa")
	rim.light_energy=.64
	var side=VBoxContainer.new()
	content.add_child(side)
	side.custom_minimum_size=Vector2(365,0)
	side.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	model_title=text_line(side,16,"91ceb7")
	nameplate=text_line(side,24,"ffdcab")
	info=text_line(side,18,"fff3d8")
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.y=59
	timeline=ItemList.new()
	side.add_child(timeline)
	timeline.size_flags_vertical=Control.SIZE_EXPAND_FILL
	timeline.add_theme_font_size_override("font_size",16)
	timeline.item_selected.connect(show_step)
	recipe=text_line(body,17,"fee0b0")
	summary=text_line(body,15,"bbddd1")
	slider=ProgressBar.new()
	body.add_child(slider)
	slider.show_percentage=false
	slider.custom_minimum_size.y=7
	var keys=row(body)
	button(keys," ← Этап ",move_step.bind(-1))
	pause_btn=button(keys," Пауза ",pause_preview)
	button(keys," Этап → ",move_step.bind(1))
	mode_btn=button(keys," Вся цепочка ",switch_mode)
	button(keys," Скорость ",change_speed)
	button(keys," ↶ ",orbit.bind(-.42))
	button(keys," ↷ ",orbit.bind(.42))
	button(keys," + ",zoom.bind(-.32))
	button(keys," − ",zoom.bind(.32))
	status=text_line(keys,15,"ffd299")
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	filter_items(0,false)
	orbit(0.)
	resized.connect(fit)

func fit():
	if not scale_box: return
	var extent=Vector2(1100,690).max(scale_box.get_combined_minimum_size())
	scale_box.size=extent
	var ratio=minf(1.,minf((size.x-20.)/extent.x,(size.y-20.)/extent.y))
	scale_box.scale=Vector2.ONE*maxf(.1,ratio)
	scale_box.position=(size-extent*scale_box.scale)*.5

func toggle():
	if visible:
		close()
		return
	var h=host.get_ref()
	original_rate=h.rate
	h.rate=0
	h.choose(0)
	move_to_front()
	show()
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var match_key=""
	if food.selected in food.buildings: match_key=food.buildings[food.selected].type
	elif h.rain89.selected in h.homes.life.families:
		var j=h.homes.life.families[h.rain89.selected].job
		match_key=["textile","fuel","raw","potter","basket","home","home"][clampi(j,0,6)]
	if match_key=="weaver": match_key="textile"
	if match_key=="pottery": match_key="potter"
	var pick=item
	if match_key:
		for i in data.rows.size():
			if data.rows[i].site==match_key:
				pick=i
				break
	groups.select(0)
	filter_items(0,false)
	selector.select(pick)
	select_row(pick)
	if match_key:
		for i in data.rows[item].path.size():
			if data.steps[data.rows[item].path[i]].site==match_key:
				show_step(i)
				break
	play=true
	pause_btn.text=" Пауза "
	fit()
	call_deferred("fit")

func close():
	if not visible: return
	hide()
	screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.get_ref().rate=original_rate

func filter_items(i,update=true):
	selector.clear()
	current=[]
	for j in data.rows.size():
		var entry=data.rows[j]
		if i and entry.group!=groups.get_item_text(i): continue
		selector.add_item("%02d   %s"%[j+1,entry.name])
		current.append(j)
	if update:
		selector.select(0)
		select_row(0)

func select_row(i):
	item=current[i]
	var entry=data.rows[item]
	timeline.clear()
	for j in entry.path.size():
		var k=entry.path[j]
		timeline.add_item("%02d    %s"%[j+1,data.steps[k].name])
	recipe.text=entry.group+"    /    "+entry.input
	summary.text=entry.note if entry.note else "Показ операций условный. Параллельные заготовки показаны по очереди."
	show_step(0)
func show_step(i):
	var entry=data.rows[item]
	step=i
	time=0.
	var key=entry.path[i]
	var event=data.steps[key]
	timeline.select(i)
	timeline.ensure_current_is_visible()
	if stage:
		screen.remove_child(stage)
		stage.queue_free()
	stage=Stage.new()
	screen.add_child(stage)
	var title=entry.name
	if key=="cart":
		if i==4: title="Пшеница"
		elif i==6: title="Мука"
	stage.load_stage(key,title)
	stage.animate(0.)
	model_title.text="%02d / %02d    ·    %s"%[step+1,entry.path.size(),data.biz[event.site].name]
	nameplate.text=event.name
	info.text=event.caption
	slider.value=0
	status.text="Показ 3D   ·   ×"+str(speed)+"   ·   Город на паузе"

func move_step(delta):
	show_step(posmod(step+delta,data.rows[item].path.size()))
func move_item(delta):
	var i=posmod(selector.selected+delta,current.size())
	selector.select(i)
	select_row(i)
func orbit(delta):
	angle+=delta
	cam.position=Vector3(4.6*sin(angle),3.12,4.6*cos(angle))
	cam.look_at(Vector3(0,.437,0))
func zoom(delta): cam.size=clampf(cam.size+delta,1.74,5.1)
func change_speed():
	speed=2. if speed==1. else .5 if speed==2. else 1.
	status.text="Показ 3D   ·   ×"+str(speed)+"   ·   Город на паузе"
func pause_preview():
	play=not play
	pause_btn.text=" Пауза " if play else " Продолжить "
func switch_mode():
	cycle=not cycle
	mode_btn.text=" Вся цепочка " if cycle else " Повтор этапа "
func _process(delta):
	if not visible or not stage or not play: return
	time+=delta*speed
	if time>=3.6:
		if cycle: move_step(1)
		else: time=fmod(time,3.6)
	slider.value=time*100./3.6
	stage.animate(time/3.6)
func _input(e):
	if not visible or not e is InputEventKey or not e.pressed or e.echo: return
	if groups.get_popup().visible or selector.get_popup().visible: return
	match e.keycode:
		KEY_ESCAPE: close()
		KEY_LEFT: move_step(-1)
		KEY_RIGHT: move_step(1)
		KEY_SPACE: pause_preview()
		_: return
	get_viewport().set_input_as_handled()

