extends PanelContainer
const I=preload("res://sim/industry125.gd")
var ref
var f:
	get: return ref.get_ref()
var h:
	get: return get_parent()
var page=0
var index=0
var id=-1
var body
var note
var tabs=[]
var box
var status
var entries=[]
var sites=[]
var list
var footer
var prev
var next
var chosen
var release
var pages
var data=[]
const SIZE=7
const Prosper=preload("res://sim/prosperity128.gd")

func label(parent,text,size=16,color="fff1da"):
	var l=f.supply_panel.label(parent,size,color)
	l.text=text
	return l

func row(parent):
	var r=HBoxContainer.new()
	r.add_theme_constant_override("separation",8)
	parent.add_child(r)
	return r

func setup(parent,food):
	ref=weakref(food)
	parent.add_child(self)
	resized.connect(center125)
	hide()
	z_index=70
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal=Control.GROW_DIRECTION_BOTH
	grow_vertical=Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel",f.supply_panel.get_theme_stylebox("panel"))
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	body.custom_minimum_size.x=790
	add_child(body)
	var bar=row(body)
	label(bar,"Хозяйство",22,"ffda95").size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for title in ["Строить","Склады","Рынок","Районы","Процветание"]:
		tabs.append(h.button(bar," "+title+" ",switch.bind(tabs.size())))
	h.button(bar," Закрыть ",hide)
	body.add_child(HSeparator.new())
	box=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	body.add_child(box)
	status=label(body,"",16,"92ebca")
	note=label(body,"",15,"e2cda6")
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x=780

func center125():
	position=(get_viewport_rect().size-size)*.5

func open(p=0):
	f.supply_panel.hide()
	f.customs.hide()
	f.roster.orders_panel.hide()
	f.tools.hide()
	for r in f.diet.rows: r.hide()
	h.choose(0)
	id=f.selected if f.selected in f.buildings else -1
	show()
	switch(p)

func switch(p):
	page=p
	index=0
	for j in tabs.size(): tabs[j].disabled=j==p
	draw_page()

func build(k):
	hide()
	f.choose(h,k)

func group(title,keys):
	label(box,title,16,"ffda95")
	var r=row(box)
	for k in keys:
		var btn=h.button(r," "+f.names[k]+" ",build.bind(k))
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.tooltip_text="%d ₪ · "%f.market.PRICES94[k]+f.yard.text_of(f.yard.SITES[k])
		if k in f.Works.JOBS: btn.tooltip_text+="\n"+", ".join(f.Works.JOBS[k])

func draw_page():
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	entries=[]
	status.text=""
	if page==0:
		group("Город и резерв",["plaza125","warehouse","royal125"])
		group("Общественные здания",["school","prayer","college","guard","music"])
		group("Здоровье и культура",["clinic","baths","assembly","library"])
		group("Руда → железо → орудия",["iron125","smelt125","smith125"])
		group("Лён → волокно → нить → холст → изделия",["linen125","fiber125","spin125","loom125","sew125"])
		group("Бревно → дерево → доски → мебель",["cut125","timber125","carp125","furn125"])
		group("Торговые суда и ценности",["ship125","jewel125"])
		note.text="Наведите курсор на здание, чтобы увидеть цену и продукцию. Для верфи нужен берег, для ювелирной мастерской можно заказать слитки и камни через торговлю."
	elif page==4:
		label(box,"Процветание города",21,"ffda95")
		for name128 in Prosper.TITLES:
			var r=row(box)
			label(r,name128).custom_minimum_size.x=201
			var bar=ProgressBar.new()
			bar.custom_minimum_size=Vector2(112,22)
			bar.show_percentage=false
			r.add_child(bar)
			var score=label(r,"",16,"92ebca")
			score.custom_minimum_size.x=106
			entries.append([bar,score,label(r,"",15)])
		note.text="Баллы учитывают уровень домов, запасы, покупки и услуги. Внешняя торговля учитывается за три завершённых месяца. Если в миссии есть памятники, они дают до 10 из 100 баллов."
	elif page==3:
		label(box,"Очередность снабжения",18,"ffda95")
		for i in 4:
			var r=row(box)
			label(r,I.DISTRICTS[i]).custom_minimum_size.x=200
			for j in 3:
				var b=h.button(r,[" Низкая "," Обычная "," Высокая "][j],set_priority.bind(i,j))
				b.disabled=f.state.get("district125",[1,1,1,1])[i]==j
		note.text="Границы кварталов проходят по X = 24 и Y = 24. При одинаковой нужде сначала обслуживаются семьи и склады районов с более высоким приоритетом."
	else:
		var r=row(box)
		sites=f.buildings.keys().filter(func(i):return f.buildings[i].type==("warehouse" if page==1 else "shop"))
		if sites.is_empty():
			note.text="Постройте здание на вкладке «Строить»."
			reset_size()
			return
		if id not in sites: id=sites[0]
		list=OptionButton.new()
		list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		r.add_child(list)
		for i in sites:
			var b=f.buildings[i]
			list.add_item(("Царское хранилище" if b.get("royal125",false) else "Рыночная площадь" if b.get("plaza125",false) else f.names[b.type])+"   "+str(f.cell_of(i)))
		list.select(sites.find(id))
		list.item_selected.connect(select)
		h.button(r," На карте ",locate)
		if page==1: rules(r)
		else: shops()
	refresh()
	reset_size()

func locate():
	hide()
	f.roster.go_to(id)

func set_priority(i,j):
	if not f.state.has("district125"): f.state.district125=[1,1,1,1]
	f.state.district125[i]=j
	f.trade.pending=true
	draw_page()

func select(i):
	id=sites[i]
	index=0
	draw_page()

func shops():
	var b=f.buildings[id]
	if b.has("stalls126"):
		label(box,"Торговые ряды    ·    Открыто %d из 4"%b.stalls126.size(),19,"ffda95")
		for i in range(1,5):
			var r=row(box)
			label(r,I.SPEC[i],17).custom_minimum_size.x=205
			var info=label(r,"Открыто",16,"92ebca")
			info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if i not in b.stalls126:
				var btn=h.button(r," Открыть за %d ₪ "%I.FEES[i],add_stall.bind(i))
				entries.append([i,info,btn])
		note.text="Хлеб продаётся с первого дня. У каждого магазина свой ассортимент. Касса, работники и запасы общие. Каждый новый магазин добавляет 8 мест для вещей и 16 для продуктов."
		return
	label(box,"Что продаёт лавка",18,"ffda95")
	for i in I.SPEC.size():
		var button=h.button(box,I.SPEC[i],special.bind(i))
		button.disabled=b.get("spec125",0)==i
	note.text="Профиль определяет новые закупки. Остатки доступны до распродажи. Хлеб и пищу продают универсальные и продовольственные лавки."

func add_stall(i):
	I.expand126(f,id,i)
	draw_page()

func special(i):
	if f.buildings[id].has("stalls126"): return
	f.buildings[id].spec125=i
	f.trade.pending=true
	draw_page()

func rules(r):
	var b=f.buildings[id]
	if b.get("royal125",false): h.button(r," Закрыть резерв " if b.get("release125",false) else " Открыть резерв ",unlock)
	h.button(r," Запретить всё ",bulk.bind(false))
	h.button(r," Сброс ",bulk.bind(true))
	data=[]
	for k in f.craft.BOOK.keys()+f.Works.EXTRA.keys()+["Солома","Руно","Пурпур","Шкура"]+I.DRINKS:
		if k!=I.SHIP and k not in data: data.append(k)
	data.sort()
	var grid=GridContainer.new()
	grid.columns=10
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",6)
	box.add_child(grid)
	for title in ["Товар","Запас","Приём","","Мин.","","", "Макс.","","В пути"]:
		label(grid,title,16,"ffda95")
	for i in range(index*SIZE,mini(data.size(),(index+1)*SIZE)):
		var k=data[i]
		var cells=[]
		var l=label(grid,k)
		l.custom_minimum_size.x=195
		cells.append(label(grid,""))
		cells.append(h.button(grid,"",adjust.bind(k,0,0)))
		for j in [1,2]:
			h.button(grid," − ",adjust.bind(k,j,-1))
			cells.append(label(grid,""))
			h.button(grid," + ",adjust.bind(k,j,1))
		cells.append(label(grid,""))
		entries.append([k,cells])
	var nav=row(box)
	h.button(nav," ‹ ",turn.bind(-1)).disabled=index==0
	label(nav,"   %d / %d   "%[index+1,ceili(data.size()/float(SIZE))])
	h.button(nav," › ",turn.bind(1)).disabled=(index+1)*SIZE>=data.size()
	note.text="Минимум запрашивается у других складов. Максимум ограничивает приём. Местные покупатели могут использовать минимум. Закрытый царский резерв защищён от выдачи. Уже отправленные грузы доедут."

func unlock():
	var b=f.buildings[id]
	b.release125=not b.get("release125",false)
	draw_page()

func bulk(reset):
	var b=f.buildings[id]
	b.rules125={}
	if not reset:
		for k in data: b.rules125[k]=[false,0,0]
	refresh()

func turn(n):
	index+=n
	draw_page()

func adjust(k,j,step):
	var b=f.buildings[id]
	if not b.has("rules125"): b.rules125={}
	var a=I.rule(b,k).duplicate()
	if j==0:
		a[0]=not a[0]
		if a[0] and not a[2]: a[2]=32
	elif j==1:
		a[1]=clampi(a[1]+step,0,32)
		a[2]=maxi(a[1],a[2])
		a[0]=true
	else:
		a[2]=clampi(a[2]+step,0,32)
		a[1]=mini(a[1],a[2])
		a[0]=a[2]>0
	b.rules125[k]=a
	refresh()

func refresh():
	if not visible: return
	center125()
	if page==0:
		status.text="Казна %d ₪     ·     Заказы задаются в самом предприятии"%f.market.data.treasury
		return
	if page==4:
		var report=Prosper.score(f)
		status.text="Процветание   %d / 100    ·    Семей %d    ·    Месяц %d"%[report.total,f.houses.size(),f.market.data.cycle+1]
		for i in entries.size():
			var w=report.weights[i]
			entries[i][0].value=100.*report.values[i]
			entries[i][1].text="%.1f / %.1f"%[w*report.values[i],w] if w else "—"
			entries[i][2].text=report.info[i]
		return
	if page not in [1,2] or not sites: return
	if id not in f.buildings:
		hide()
		return
	var b=f.buildings[id]
	if page==2:
		status.text="Хлеб %d/80    ·    Продукты %d/%d    ·    Вещи %d/%d    ·    Семей %d"%[b.stock,I.lots(b),I.capacity(b)*2,I.quantity(b.get("stores",{})),I.capacity(b),f.trade.clients.get(id,[]).size()]
		if b.has("stalls126"):
			status.text+="    ·    Казна %d ₪"%f.market.data.treasury
			for entry in entries:
				var i=entry[0]
				var count=I.progress126(f,i)
				var poor=f.market.refusal(I.FEES[i])
				entry[1].text="Домов уровня %s и выше    %d / %d"%[f.market.NUMERAL[I.LEVELS[i]],count,I.COUNTS[i]] if count<I.COUNTS[i] else (poor if poor else "Можно открыть")
				entry[2].disabled=count<I.COUNTS[i] or poor!=""
		return
	for entry in entries:
		var k=entry[0]
		var a=I.rule(b,k)
		var n=0
		for t in f.haul.fleet:
			if t.id==id: n+=(t.load if t.back else t.want).get(k,0)
		var values=[str(I.stock(f,b,k))," Да " if a[0] else " Нет ",str(a[1]),str(a[2]),str(n)]
		for j in values.size(): entry[1][j].text=values[j]
	status.text="Занято %d/32     ·     В пути %d     ·     Свободно %d    ·    %s"%[f.Warehouse.total(b),f.Warehouse.inbound(f,id),f.Warehouse.free_space(f,id),I.DISTRICTS[I.district(f,id)]]
