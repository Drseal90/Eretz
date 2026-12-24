extends PanelContainer
const Stock=preload("res://sim/stock107.gd")
var ref
var f:
	get: return ref.get_ref()
var title
var stats
var grid
var note
var tabs=[]
var cells=[]
var page=0
var offset=0
var prev
var next
var pages
const ROWS=9

func label(parent,sz,ink):
	var l=Label.new()
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(ink))
	parent.add_child(l)
	return l

func setup(h,food,row):
	ref=weakref(food)
	h.add_child(self)
	z_index=65
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal=Control.GROW_DIRECTION_BOTH
	grow_vertical=Control.GROW_DIRECTION_BOTH
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("102a28fc")
	skin.set_corner_radius_all(12)
	skin.set_content_margin_all(18)
	skin.border_color=Color("91734b")
	skin.set_border_width_all(1)
	add_theme_stylebox_override("panel",skin)
	var box=VBoxContainer.new()
	add_child(box)
	box.add_theme_constant_override("separation",10)
	var top=HBoxContainer.new()
	box.add_child(top)
	title=label(top,21,"ffda95")
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for name in ["Дома","Стройка","Рейсы"]:
		tabs.append(h.button(top," "+name+" ",switch.bind(tabs.size())))
	h.button(top," Закрыть ",hide)
	stats=label(box,16,"92ebca")
	box.add_child(HSeparator.new())
	grid=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",6)
	box.add_child(grid)
	for i in ROWS+1:
		var line=[]
		for width in [188,112,120,185]:
			var l=label(grid,16,"ffda95" if not i else "fff1da")
			l.custom_minimum_size.x=width
			line.append(l)
		cells.append(line)
	box.add_child(HSeparator.new())
	note=label(box,15,"bdd6c7")
	var foot=HBoxContainer.new()
	box.add_child(foot)
	prev=h.button(foot," ‹ ",turn.bind(-1))
	pages=label(foot,16,"fff1da")
	next=h.button(foot," › ",turn.bind(1))
	var space=Control.new()
	space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	foot.add_child(space)
	h.button(foot," Карта мира ",func(): get_tree().call_group("atlas129","open_map"))
	h.button(foot," Хозяйство ",func(): f.local125.open())
	h.button(foot," Торговля ",func(): f.customs.open("seaport"))
	h.button(foot," Цели закупок ",open_yard)
	h.button(row," Снабжение ",toggle).tooltip_text="Запасы семей, потребности стройки и доставка"
	hide()

func toggle():
	if visible:
		hide()
		return
	f.customs.hide()
	f.local125.hide()
	f.roster.orders_panel.hide()
	f.yard.page=0
	f.yard.refresh()
	show()
	switch(0)

func switch(i):
	page=i
	offset=0
	refresh()

func turn(n):
	offset=maxi(0,offset+n)
	refresh()

func open_yard():
	hide()
	f.yard.page=0
	f.yard.toggle()

func refresh():
	if not visible: return
	for i in tabs.size(): tabs[i].disabled=i==page
	var rows=[]
	var heads=[]
	title.text="Снабжение"
	if page==0:
		heads=["Семья и участок","Посуда","Текстиль","Поставка"]
		var full=0
		var ids=f.houses.keys()
		ids.sort_custom(func(a,b):return priority(a)>priority(b))
		for id in ids:
			var p=f.houses[id]
			var pots=Stock.due(p,"Посуда")
			var cloth=Stock.due(p,"Ткань")
			if pots and cloth: full+=1
			var msg="Получено · "+p.last122 if p.has("last122") else "—"
			if p.wait96: msg=p.wait96
			for t in f.haul.fleet:
				if t.id==id and t.kind=="home122":
					msg=("Нет пути · " if t.blocked else "В пути · ")+t.load.keys()[0]
			rows.append(["№%d    %s"%[p.uid,f.cell_of(id)],str(pots)+" мес." if pots else "Нет",str(cloth)+" мес." if cloth else "Нет",msg])
		stats.text="Посуда и текстиль   %d/%d домов     ·     Получено вещей   %d"%[full,ids.size(),f.state.get("receipts122",0)]
		note.text="Сначала снабжаем семьи без базовых вещей. Срок указан в игровых месяцах."
	elif page==1:
		heads=["Материал","Есть / цель","В пути","Ещё нужно"]
		var y=f.yard
		for k in y.MATERIALS+y.SPECIAL:
			var i=y.MATERIALS.find(k)
			var held=y.data.stock[i] if i>=0 else y.data.minerals.get(k,0)
			var goal=y.data.goal[i] if i>=0 else y.data.targets[k]
			var n=y.reserved(k)
			rows.append([k,"%d / %d"%[held,goal],str(n),str(maxi(0,goal-held-n))])
		stats.text="Автозакупки %s     ·     Казна %d ₪     ·     Закуплено на %d ₪"%["включены" if y.data.auto_buy else "выключены",f.market.data.treasury,y.data.paid]
		note.text="При нехватке камня пригодятся блоки и плиты, вместо извести — штукатурка."
	else:
		heads=["Груз","Откуда","Куда","Состояние"]
		for t in f.haul.fleet:
			if t.kind not in ["city","home122"]: continue
			var items=t.load if t.back else t.want
			for k in items:
				var target="Дом" if t.kind=="home122" else "Стройка"
				var source="Лавка" if t.kind=="home122" else "Склад" if f.Warehouse.is_store(f,t.target) else "Двор"
				rows.append([k+" × "+str(items[k]),source,target,"Нет дороги" if t.blocked else "В пути" if t.back else "За грузом"])
		stats.text="Активных поставок   "+str(rows.size())
		note.text="Семья платит при получении. Материалы доступны после разгрузки."
	var total=maxi(1,ceili(rows.size()/float(ROWS)))
	offset=mini(offset,total-1)
	for i in cells.size():
		var idx=offset*ROWS+i-1
		for j in 4:
			var l=cells[i][j]
			l.visible=not i or idx<rows.size()
			if l.visible: l.text=heads[j] if not i else rows[idx][j]
	pages.text="  %d / %d  "%[offset+1,total]
	prev.disabled=offset==0
	next.disabled=offset+1>=total
	reset_size()

func priority(id):
	var p=f.houses[id]
	var left=mini(Stock.due(p,"Посуда"),Stock.due(p,"Ткань"))
	return f.craft.urgency(id) if left==0 else -left
