extends RefCounted
const Props=preload("res://view/dock_props.gd")
var JOBS=["Ткачи","Виноградари","Земледельцы","Гончары","Торговцы","Приёмный двор","Царский двор"]
const PRODUCTS=["ткань","виноград","зерно","керамика","провизия"]
const STAGES=["Доставка камня","Установка опор","Возведение лестницы","Отделка","Открытие ворот","Приём делегации"]
const SHIFTS=[Vector2i.UP,Vector2i(-1,-1),Vector2i.ZERO,Vector2i.LEFT]
const DIRS=["↗","↖","↘","↙"]
var owner_ref
var host_ref
var t:
	get: return owner_ref.get_ref()
var h:
	get: return host_ref.get_ref()
var families={}
var union58=preload("res://view/household.gd").new()
var reserves={}
var reserved={}
var pending=true
var selected=null
var tools=VBoxContainer.new()
var report=Label.new()
var trade=OptionButton.new()
var expand=HBoxContainer.new()
var pause
var meeting
var festival
var confirm=ConfirmationDialog.new()
var proposed=null
var scene=Node3D.new()
var movers=[]
var links=[]
var handoffs=[]
var hot=false
var lamps87=[]
var cached={}
var used={}
var bazaar=preload("res://view/bazaar.gd").new()
func setup(owner,host):
	owner_ref=weakref(owner)
	host_ref=weakref(host)
	if h.quarter and "--rain-lab" not in OS.get_cmdline_user_args():
		JOBS=["Ткачи","Дровосеки","Заготовители","Гончары","Плетельщики","Приёмный двор","Царский двор"]
	t.root.add_child(scene)
	h.get_viewport().msaa_3d=Viewport.MSAA_DISABLED if h.land.fast_view else Viewport.MSAA_8X
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		h.get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
		if h.land.fast_view: h.get_viewport().scaling_3d_scale=.85
	var line=HBoxContainer.new()
	h.box.add_child(line)
	h.button(line,"Семьи · Ctrl+H",t.select.bind(10))
	h.button(line,"Квартал",focus_district)
	h.button(line,"Фасад · Ctrl+K",close_up)
	h.button(line,"Облик · Ctrl+F8",toggle_style)
	h.box.add_child(tools)
	tools.hide()
	tools.add_child(report)
	var row=HBoxContainer.new()
	tools.add_child(row)
	for k in range(5): trade.add_item(JOBS[k])
	trade.item_selected.connect(change_trade)
	row.add_child(trade)
	pause=h.button(row,"Поставки",toggle_supply)
	meeting=h.button(row,"Площадка",toggle_meeting)
	festival=h.button(row,"Строить заново",restart_palace)
	tools.add_child(expand)
	for j in 4: h.button(expand,"Рост "+DIRS[j],reserve.bind(j))
	h.button(expand,"Освободить",release_selected)
	h.add_child(confirm)
	confirm.title="Судьба дома V"
	confirm.ok_button_text="Открыть усадьбу VI"
	confirm.cancel_button_text="Оставить мастерскую"
	confirm.confirmed.connect(accept_offer)
	confirm.canceled.connect(func(): proposed=null)
func toggle_style():
	var e=InputEventKey.new()
	e.ctrl_pressed=true
	e.pressed=true
	e.keycode=KEY_F8
	t.keys(e)
func focus_district():
	if families.is_empty():
		h.hint.text="Сначала постройте дом"
		return
	var c=selected if selected in families else families.keys()[0]
	h.land.focus(c+Vector2i.ONE,true)
	h.land.orbit.goal_dist=12.
func close_up():
	if families.is_empty(): return
	var c=selected if selected in families else families.keys()[0]
	var l=t.plots[c]
	var o=h.land.orbit
	var a=deg_to_rad(12.)+t.nodes[c].rotation.y
	var tilt=deg_to_rad(25.)
	var high=[0.,.39,.437,.598,1.13,1.35,1.36,1.02][l]
	var z=[0.,.255,.18,.04,.496,-.27,.2,.3][l]
	var look=t.nodes[c].position+t.nodes[c].basis*Vector3(0.,0.,z)
	o.goal_yaw=a-PI*.25
	o.goal_tilt=tilt
	o.goal_dist=([0.,3.,3.,3.7,3.45,3.66,4.35,5.53][l] if o.iso else 7.)
	o.goal_target=look-Vector3(sin(a),0.,cos(a))*high/tan(tilt)
	h.choose(0)
	h.box.hide()

func show_tools(on):
	tools.visible=on
	if on:
		h.hint.text="Выберите дом на карте"
		refresh()
func inspect(c):
	if h.w.in_bounds(c):
		var old=t.taken.get(h.w.index_of(c))
		if old!=null: return {old=old,rank=t.plots[old],ids=t.area(old,t.plots[old]),error=""}
	return {ids=[],error="Выберите жилой дом"}
func choose_home(c):
	selected=c
	refresh()
func describe(c):
	var f=families[c]
	if union58.members(c).size()>1:
		var u=union58.summary(self,c)
		return "Общий дом "+" + ".join(u.levels)+" · %d клеток · Запас %d/%d" % [u.area,u.stock,u.capacity]
	return t.ROMAN[t.plots[c]]+" · "+JOBS[f.job]+" · Запас "+str(f.stock)+"/5 · "+("Пауза" if f.closed else "День семьи "+str(f.age+1))
func refresh():
	var ok=selected in families
	trade.get_parent().visible=ok
	expand.visible=ok and t.plots[selected] in [2,5,6]
	if not ok:
		if t.level==10: t.choice_row.hide()
		report.text="Щёлкните по дому для управления семьёй"
		return
	var f=families[selected]
	if h.mode==7 and t.level==10:
		t.fill_choices(t.plots[selected],f.get("plan",0),true)
	festival.visible=f.job==6
	trade.disabled=f.job>=5
	trade.visible=f.job<5
	if f.job<5: trade.select(f.job)
	pause.text="Возобновить" if f.closed else "Без поставок"
	meeting.text="Убрать площадку" if f.gather else "Общая площадка"
	var note=f.note
	if f.job==6 and f.age<=5: note=STAGES[f.age]
	report.text=describe(selected)+"\n"+note
	if f.gather: report.text+=" · "+("Встречи" if selected in links else "Нужны соседи и зазор")
	if f.pots.size(): report.text+=" · Кувшин из "+str(f.pots.back().source)
	if f.job<5: report.text+="\nНа продажу "+str(f.goods)+" · Передано "+str(f.sales)
	if union58.members(selected).size()>1:
		var u=union58.summary(self,selected)
		report.text=describe(selected)+"\n"+" · ".join(u.jobs)+" · Дни "+" / ".join(u.ages)
		report.text+="\nТовары %d/%d · Передано %d · Кувшины %d" % [u.goods,u.storage,u.sales,u.pots.size()]
		report.text+="\n"+("Пауза" if u.closed else "Обмен")+" · "+("Общий двор" if u.gather else "Без встреч")+" · "+note
		trade.tooltip_text="Ремесло выбранного крыла. Поставки и встречи общие."
	var weathered=f.get("wear",minf(.69,f.age*(.023+.027*posmod(selected.x+selected.y,3))))
	report.text+="\nИзнос отделки %d%%" % roundi(weathered*100.)
	if f.has("last_repair"): report.text+=" · Ремонт на %d-й день" % f.last_repair
	if expand.visible:
		for j in 4:
			var q=t.check(selected+SHIFTS[j],t.plots[selected]+1,selected)
			expand.get_child(j).disabled=q.error!=""
			expand.get_child(j).tooltip_text=q.error if q.error!="" else "Зарезервировать свободные клетки и поставить навес"
			expand.get_child(j).modulate=Color("ffd277") if reserves.get(selected)==q.origin else Color.WHITE
		expand.get_child(4).disabled=not reserves.has(selected)
func restart_palace():
	if selected not in families or t.plots[selected]!=7: return
	remember()
	families[selected].age=0
	families[selected].wear=0.
	families[selected].erase("last_repair")
	pending=true
	refresh()

func offer(q):
	proposed=q
	confirm.dialog_text=JOBS[families[q.old].job]+" прекратят выпуск товаров.\nДвор 4×4 займёт ещё 7 клеток. Усадьба примет гостей,\nно будет зависеть от поставок соседей. Продолжить?"
	confirm.popup_centered()
func accept_offer():
	if proposed and t.plots.get(proposed.old)==5:
		var q=t.check(proposed.origin,6,proposed.old)
		if q.error=="": t.apply(q)
	proposed=null
func remember():
	h.builder.history.append({homes=t.plots.duplicate(),district=snapshot()})
	if h.builder.history.size()>32: h.builder.history.pop_front()
var shared89=preload("res://sim/rain89.gd").fresh(60.)
func snapshot():
	return {families=families.duplicate(true),reserves=reserves.duplicate(),shared89=shared89.duplicate(true)}
func load_state(data):
	shared89=data.get("shared89",shared89).duplicate()
	selected=null
	handoffs.clear()
	proposed=null
	for c in data.get("families",{}):
		if c in t.plots: families[c]=data.families[c].duplicate(true)
	for c in data.get("reserves",{}):
		if c in t.plots: lock_plot(c,data.reserves[c])
	pending=true
	refresh()
func add_home(c,l):
	families[c]={age=0,stock=2,job=l-1,closed=false,gather=false,goods=0,pots=[],note="Заселение",scar=false,sales=0}
	pending=true
func inherit(c,old):
	if old.is_empty(): return
	var f=families[c]
	if old.has("pantry"): f.pantry=old.pantry
	for k in ["stock","pots","gather","closed","scar"]: f[k]=old[k]
	if t.plots[c]<6:
		f.job=old.job
		f.goods=old.goods
	if t.plots[c]!=7: f.age=old.age
func populate():
	for c in families:
		var f=families[c]
		f.age=8
		f.stock=4
		f.goods=3
		f.gather=t.plots[c]==3
		f.note="Дом заселён"
	selected=t.SITES[5]
	pending=true
func drop(c):
	handoffs=handoffs.filter(func(route): return c!=route[0] and c!=route[1])
	unlock(c)
	families.erase(c)
	if selected==c: selected=null
	pending=true
func options(c,l):
	var valid=[]
	for shift in SHIFTS:
		var q=t.check(c+shift,l+1,c)
		if q.error=="": valid.append(q)
	return valid
func lock_plot(c,origin):
	var q=t.check(origin,t.plots[c]+1,c)
	if q.error!="": return
	unlock(c)
	reserves[c]=origin
	for i in q.ids:
		if i in t.taken: continue
		reserved[i]=c
		h.clearing.show_cell(i,false)
		if h.m.net.has_point(i): h.m.net.remove_point(i)
	pending=true
func unlock(c):
	for i in reserved.keys():
		if reserved[i]!=c: continue
		reserved.erase(i)
		if i not in h.clearing.cleared: h.clearing.show_cell(i,true)
		h.m.open_cell(i)
	reserves.erase(c)
	pending=true
func reserve(j):
	if selected not in families or t.plots[selected] not in [2,5,6]: return
	var origin=selected+SHIFTS[j]
	if t.check(origin,t.plots[selected]+1,selected).error!="": return
	remember()
	lock_plot(selected,origin)
	refresh()
func release_selected():
	if selected in reserves:
		remember()
		unlock(selected)
		refresh()
func change_trade(j):
	if selected not in families or t.plots[selected]>5: return
	remember()
	var f=families[selected]
	f.job=j
	f.goods=0
	f.note="Смена ремесла"
	pending=true
	refresh()
func toggle_supply():
	if selected not in families: return
	remember()
	var f=families[selected]
	var value=not f.closed
	for c in union58.members(selected): families[c].closed=value
	pending=true
	f.note="Обмен приостановлен" if f.closed else "Ждём следующего дня"
	refresh()
func toggle_meeting():
	if selected not in families: return
	remember()
	var f=families[selected]
	var value=not f.gather
	for c in union58.members(selected): families[c].gather=value
	pending=true
	refresh()
func entrance(c):
	var n=t.size(t.plots[c])
	return t.doorstep(c,n,families[c].get("turn",0))
func roads():
	# Label the connected street components once per simulated day.
	var map={}
	var w=h.w
	for i in h.m.cells:
		if i in map or h.m.level(i)<2 or not h.m.net.has_point(i): continue
		var queue=[i]
		map[i]=i
		while queue:
			var k=queue.pop_back()
			for j in h.m.net.get_point_connections(k):
				if j in map or h.m.level(j)<2: continue
				map[j]=i
				queue.append(j)
	if h.quarter: h.port.connect_ports(h,map)
	var access={}
	for c in families:
		var p=entrance(c)
		for step in 3:
			if not w.in_bounds(p): break
			var i=w.index_of(p)
			if not h.m.net.has_point(i): break
			if i in map:
				access[c]=map[i]
				break
			p+=t.DIRECTIONS[families[c].get("turn",0)]
	return union58.connect_access(access)
var wear_image
var wear_texture
func update_condition():
	if not Props.silk: return
	if not wear_image:
		wear_image=Image.create(h.w.width,h.w.height,false,Image.FORMAT_R8)
	wear_image.fill(Color.BLACK)
	for c in families:
		var f=families[c]
		var wear=f.get("wear",minf(.69,f.age*(.023+.027*posmod(c.x+c.y,3))))
		wear_image.fill_rect(Rect2i(c,Vector2i.ONE*t.size(t.plots[c])),Color(wear,0,0))
	if not wear_texture: wear_texture=ImageTexture.create_from_image(wear_image)
	else: wear_texture.update(wear_image)
	Props.silk.set_shader_parameter("condition_map",wear_texture)

func advance():
	if families.is_empty(): return
	union58.share(self)
	var access=roads()
	handoffs.clear()
	var sellers=[]
	for c in families:
		var f=families[c]
		var wear=f.get("wear",minf(.69,f.age*(.023+.027*posmod(c.x+c.y,3))))
		# A well supplied household periodically renews its plaster.
		var repair=f.stock>=3 and not f.closed and (f.age+c.x+2*c.y)%9==0
		if repair: f.last_repair=f.age+1
		f.wear=clampf(wear+(-.41 if repair else (.084 if f.stock==0 or f.closed else .029)),0.,1.)
		f.age+=1
		f.stock=maxi(0,f.stock-1)
		if not h.rain89 and f.job<5 and not f.closed and f.age>=2:
			union58.produce(self,c,3 if t.plots[c]==5 else 2)
			if c in access and not h.shelter.active: sellers.append(c)
	if h.rain89:
		# Готовые товары поступают в розничную сеть, прямого обмена нет.
		pending=true
		if tools.visible: refresh()
		return
	for c in families:
		var f=families[c]
		var best=null
		var score=INF
		if not f.closed and c in access:
			for a in sellers:
				var g=families[a]
				if a==c or (c in union58.units and a in union58.units[c]) or access[a]!=access[c] or g.goods==0: continue
				if h.quarter and h.port.is_island(c)!=h.port.is_island(a): continue
				var d=c.distance_to(a)
				# Rotate demand so a district can trade all five product types.
				if (h.m.day+c.x)%5==g.job: d-=48.
				if d<score:
					best=a
					score=d
		if best!=null:
			var g=families[best]
			g.goods-=1
			g.sales+=1
			var a=entrance(best)
			var b=entrance(c)
			if a.y==b.y and abs(a.x-b.x)<=10 and handoffs.size()<8:
				var open=true
				for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
					if h.m.level(h.w.index_of(Vector2i(x,a.y)))<2: open=false
				if open: handoffs.append([best,c,g.job])
			union58.supply(self,c,2)
			f.note=PRODUCTS[g.job].capitalize()+" из "+str(best)
			if g.job==3 and (f.pots.is_empty() or f.pots.back().source!=best):
				f.pots.append({source=best,pattern=posmod(best.x+2*best.y,3)})
				if f.pots.size()>2: f.pots.pop_front()
		else:
			f.note="Нет обмена" if c in access else "Нет дороги у входа"
		if not f.closed and f.age>=2 and f.stock==0:
			union58.eat_local(self,c)
		if f.stock==0: f.scar=true
	union58.share(self)
	pending=true
	if tools.visible: refresh()



func prop(key,method,args,pos):
	used[key]=true
	var result=cached.get(key)
	if not is_instance_valid(result):
		result=Props.new()
		scene.add_child(result)
		result.position=pos
		result.begin()
		result.callv(method,args)
		result.finish_prop()
		result.set_meta("role82",method)
		if method=="well_square":
			for ch in result.get_children(): ch.visibility_range_end=0.
		cached[key]=result
	for ch in result.get_children():
		ch.material_override=Props.warm if t.previous else Props.silk
	result.position=pos
	return result
func walk(key,from,to,color,cargo=false):
	var n=prop(key,"visitor",[color,cargo],from)
	movers.append([n,from,to])
# Keep the previous furnishings visible while daily stock changes are built.
# A new rebuild invalidates the queue, including any demolished lots.
var decor87=[]
var prior87={}
func refresh87():
	if decor87.is_empty(): return
	# The next ocean upload and a new house mesh should not occupy the same frame.
	if h.quarter and h.rate>0 and h.fleet.hydro.ocean.elapsed+h.get_process_delta_time()>=.05: return
	var item=decor87.pop_back()
	var old=item[0]
	var key=item[1]
	if not cached.has(old) or not t.nodes.has(key[0]): return
	var n=t.nodes[key[0]]
	var fresh=prop(key,"family",item[2],n.position)
	fresh.rotation.y=n.rotation.y
	cached[old].queue_free()
	cached.erase(old)
	used.erase(old)

var daily88=false
var stage88=-1
func tick():
	var night=h.elapsed>=10.5
	if hot!=night:
		hot=night
		for light in lamps87:
			if is_instance_valid(light): light.visible=hot
	if Props.silk:
		h.land.wind.apply(Props.silk)
		Props.silk.set_shader_parameter("clock_s",h.land.rain_clock)
		Props.silk.set_shader_parameter("wet",h.land.saturation)
		Props.silk.set_shader_parameter("evening",smoothstep(9.,12.,h.elapsed)*(1.-smoothstep(14.,15.,h.elapsed)))
	if Props.warm: Props.warm.set_shader_parameter("evening",smoothstep(9.,12.,h.elapsed)*(1.-smoothstep(14.,15.,h.elapsed)))
	if pending and daily88:
		pending=false
		daily88=false
		stage88=0
	elif pending:
		stage88=-1
		var before87=Time.get_ticks_usec()
		rebuild()
		if "--profile87" in OS.get_cmdline_user_args(): print("district ",(Time.get_ticks_usec()-before87)*.001)
		pending=false
	elif stage88>=0:
		match stage88:
			0: prepare88()
			1,2,3: homes88(stage88-1)
			4: routes88()
			5: neighborhood()
			6: preload("res://view/quayside.gd").shared_space(self)
			7: bazaar.layout(self)
			8:
				if not t.previous: street_life()
			9: h.port.layout(self)
			10: finish88()
		stage88+=1
		if stage88>10: stage88=-1
	else: refresh87()
	if h.quarter:
		bazaar.animate(self)
		h.port.animate(h)
	for j in movers.size():
		var a=movers[j]
		var u=h.elapsed/15.
		var v=(1.-cos(u*TAU))*.5 if not a[0].has_meta("parade") else clampf(u*1.31-a[0].get_meta("parade")*.05,0.,1.)
		var direction=a[2]-a[1]
		a[0].rotation.y=atan2(direction.x,direction.z)+(PI if u>.5 and not a[0].has_meta("parade") else 0.)
		a[0].position=a[1].lerp(a[2],v)+Vector3.UP*(.021*absf(sin(u*62.8)))
func rebuild():
	stage88=-1
	prepare88()
	if not scene.visible: return
	homes88(-1)
	routes88()
	neighborhood()
	if h.quarter:
		preload("res://view/quayside.gd").shared_space(self)
		bazaar.layout(self)
		if not t.previous: street_life()
		h.port.layout(self)
	finish88()

func prepare88():
	decor87.clear()
	prior87.clear()
	for key in cached:
		if key is Array and cached[key].get_meta("role82","")=="family":
			prior87[key[0]]=key
	lamps87.clear()
	movers.clear()
	used.clear()
	links.clear()
	scene.visible=t.modern
	if not scene.visible: return
	update_condition()

func homes88(chunk):
	var index=-1
	for c in families:
		index+=1
		if chunk>=0 and index%3!=chunk: continue
		var f=families[c]
		var l=t.plots[c]
		var n=t.nodes[c]
		var pos=n.position
		var stage=l==7 and f.age<4
		n.visible=not stage or f.age==3
		for ch in n.get_children():
			match str(ch.name):
				"Furnishings": ch.visible=f.age>=1 and f.stock>0 and not stage
				"Interior": ch.visible=f.age>=2 and not stage
				"Roof_details": ch.visible=f.age>=3 and f.stock>1 and not t.cut and not stage
				"Roofs": ch.visible=not t.cut
		if stage:
			prop([c,"stage",f.age],"stage",[f.age],pos).rotation.y=n.rotation.y
			if f.age==3: prop([c,"gate"],"gate",[],pos).rotation.y=n.rotation.y
		else:
			var work=n.workshop if n.get("workshop")!=null else Vector2.ZERO
			var key87=[c,l,n.style,n.get_meta("variant",0),work,f.job,mini(f.age,3),f.stock/2,f.stock>0,f.scar,str(f.pots)]
			var old87=prior87.get(c)
			if h.quarter and old87!=null and old87!=key87 and old87.slice(0,6)==key87.slice(0,6):
				used[old87]=true
				decor87.append([old87,key87,[l,n.style,f.duplicate(true),false,work,n.get_meta("variant",0)]])
			else:
				prop(key87,"family",[l,n.style,f,false,work,n.get_meta("variant",0)],pos).rotation.y=n.rotation.y
			if f.age>=3 and f.stock:
				var light=prop([c,"lamps87",l,n.style],"lamps87",[l,n.style],pos)
				light.rotation.y=n.rotation.y
				light.visible=hot
				lamps87.append(light)
		if l!=7 and f.age<2:
			var door=pos+n.basis*Vector3(0,0,t.size(l)*.5)
			walk([c,"arrival"],door+n.basis*Vector3(0,0,.8),door+n.basis*Vector3(0,0,-.11),Props.REED,true)
			movers.back()[0].set_meta("parade",0)
		if l==7 and f.age in [0,4,5]:
			var total=3 if f.age==5 else 2
			for k in total:
				var start=pos+n.basis*Vector3((k-1)*.247,0,2.87+float(k)*.28)
				walk([c,"envoy",k,f.age],start,pos+n.basis*Vector3((k-1)*.247,.046,1.067+.282*k),Props.RED if k%2 else Props.WOOL,f.age==0)
				movers.back()[0].set_meta("parade",k)
		if c in reserves:
			for i in t.area(reserves[c],l+1):
				if reserved.get(i)==c:
					prop([c,"shade",i],"shelter",[],h.ground(i))
					break

func routes88():
	for route in handoffs:
		if not families.has(route[0]) or not families.has(route[1]): continue
		var a=entrance(route[0])
		var b=entrance(route[1])
		if families[route[0]].closed or families[route[1]].closed: continue
		var offset=Vector3(0,0,.168 if a.x>b.x else .025)
		walk(["porter",route],h.ground(h.w.index_of(a))+offset,h.ground(h.w.index_of(b))+offset,[Props.RED,Props.WOOL,Props.REED,Props.BRICK,Props.FLAX][route[2]],true)
		movers.back()[0].set_meta("parade",0)
	union58.draw(self)

func finish88():
	for k in cached.keys():
		if k not in used:
			cached[k].queue_free()
			cached.erase(k)
	if not t.previous: t.update_range(true)
	if tools.visible: refresh()
func neighborhood():
	# Consecutive entrances sharing a street. Keep its centre open for traffic.
	var rows={}
	for c in families:
		if families[c].get('turn',0)!=0: continue
		var z=entrance(c).y
		if z not in rows: rows[z]=[]
		rows[z].append(c)
	var access=roads()
	for z in rows:
		var row=rows[z]
		row.sort()
		for j in range(1,row.size()):
			var a=row[j-1]
			var b=row[j]
			var gap=b.x-a.x-t.size(t.plots[a])
			if gap>1 or not a in access or access[a]!=access.get(b): continue
			var start=entrance(a).x
			var end=entrance(b).x
			for x in range(start,end):
				var p=Vector2i(x,z)
				if not h.w.in_bounds(p): continue
				var i=h.w.index_of(p)
				if h.m.level(i)>=2:
					prop(["lane",i],"paving",[],h.ground(i)+Vector3(0,.006,-.349))
			if gap!=1 or row.size()<3: continue
			var host=a if families[a].gather else b
			if not families[host].gather or host in links: continue
			var third=row[j-2] if j>1 else row[j+1]
			if access.get(third)!=access[a] or abs(entrance(third).x-entrance(host).x)>10: continue
			var site=Vector2i(b.x-1,z-1)
			var idx=h.w.index_of(site)
			if not h.m.net.has_point(idx) or h.m.level(idx)>0 or idx in h.trees: continue
			var busy=false
			for line in h.m.lines:
				if idx in line.path: busy=true
			if busy: continue
			links.append(host)
			var place=h.ground(idx)
			prop(["gather",idx],"bench_site",[],place)
			for k in 3:
				var c=[a,b,third][k]
				var first=h.ground(h.w.index_of(entrance(c)))+Vector3(0,0,-.15+k*.12)
				var last=Vector3(place.x+(k-1)*.241,place.y,place.z+.458+k*.165)
				walk(["guest",idx,k],first,last,[Props.REED,Props.RED,Props.FLAX][k])


func street_life():
	for c in families:
		var n=t.nodes[c]
		var l=t.plots[c]
		var f=families[c]
		if not n.visible or f.age<2 or f.closed: continue
		var e=entrance(c)
		if not h.w.in_bounds(e): continue
		var i=h.w.index_of(e)
		if h.m.level(i)<2: continue
		var forward=t.DIRECTIONS[f.turn]
		var right=Vector2i(forward.y,-forward.x)
		var seed61=posmod(c.x*13+c.y*7,31)
		if l in [3,4,5] and not t.cut:
			var neighbor=c+right*3
			if t.plots.get(neighbor) in [3,4,5] and families[neighbor].turn==f.turn and not families[neighbor].closed and families[neighbor].age>=2:
				var other=t.nodes[neighbor]
				var mid=(n.position+other.position)*.5+n.basis.z*.776
				if absf(n.position.y-other.position.y)<.15:
					prop(["vine",c,neighbor],"vine_bridge",[],mid).rotation.y=n.rotation.y
		if l>=6: continue
		var site=e+right
		if h.w.in_bounds(site) and bazaar.free_cells(self,[site]) and site not in links and site not in preload("res://view/city58.gd").TREES and site not in preload("res://view/bazaar.gd").sites() and not h.port.inside(site):
			prop(["trade",site,n.zone],"local_trade",[n.zone],h.ground(h.w.index_of(site))).rotation.y=n.rotation.y
		if seed61%4!=0 or f.stock==0: continue
		var path=[]
		for j in range(4):
			var cell=e+right*j
			if not h.w.in_bounds(cell): break
			var idx=h.w.index_of(cell)
			if h.m.level(idx)<3: break
			var center=h.street_center(idx)
			path.append(Vector3(center.x,h.ground(idx).y+.011,center.y)-n.basis.z*.129)
		if path.size()<2: continue
		var actor=prop(["errand",c,n.zone],"carrier61",[n.zone],path[0])
		bazaar.walkers.append([actor,path,seed61+17,[],1.])
