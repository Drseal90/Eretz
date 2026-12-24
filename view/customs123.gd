extends PanelContainer
const F=preload("res://sim/foreign123.gd")
var ref
var f:
	get: return ref.get_ref()
var route=F.SEA
var pages=0
var selling=false
var lines=[]
var caption
var status
var info
var note
var locate
var enable
var empty
var forward
var back
var policy
var sea
var land
var buy
var sell
var body
var head
var nav
var step
const COUNT=6
func label(parent,size,color):
	return f.supply_panel.label(parent,size,color)
func row():
	var box=HBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	body.add_child(box)
	return box
func setup(h,food):
	ref=weakref(food)
	h.add_child(self)
	add_to_group("customs129")
	z_index=68
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal=Control.GROW_DIRECTION_BOTH
	grow_vertical=Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel",f.supply_panel.get_theme_stylebox("panel"))
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",9)
	add_child(body)
	var top=row()
	caption=label(top,22,"ffda95")
	caption.text="Внешняя торговля"
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sea=h.button(top," Док-порт ",open.bind(F.SEA))
	land=h.button(top," Караван-сарай ",open.bind("caravan123"))
	h.button(top," Закрыть ",hide)
	status=label(body,17,"92ebca")
	status.custom_minimum_size.x=748
	info=label(body,16,"fff1da")
	var controls=row()
	locate=h.button(controls,"",focus_site)
	enable=h.button(controls,"",change.bind("enabled"))
	empty=h.button(controls,"",change.bind("drain"))
	policy=h.button(controls,"",mode)
	policy.tooltip_text="Общий режим торговли для обоих маршрутов"
	body.add_child(HSeparator.new())
	nav=row()
	buy=h.button(nav," Импорт ",section.bind(false))
	sell=h.button(nav," Экспорт ",section.bind(true))
	step=label(nav,16,"ffda95")
	step.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	back=h.button(nav," ‹ ",turn.bind(-1))
	forward=h.button(nav," › ",turn.bind(1))
	head=GridContainer.new()
	head.columns=8
	head.add_theme_constant_override("h_separation",12)
	head.add_theme_constant_override("v_separation",5)
	body.add_child(head)
	for i in COUNT+1:
		var cells=[]
		for j in 8:
			if i and j in [5,7]:
				cells.append(h.button(head," − " if j==5 else " + ",adjust.bind(i-1,-1 if j==5 else 1)))
			else:
				var l=label(head,16,"fff1da" if i else "ffda95")
				l.custom_minimum_size.x=[192,85,77,80,86,26,55,26][j]
				if not i: l.text=["Товар","Цена","Город","Здесь","В пути","","Цель",""][j]
				cells.append(l)
		if i: lines.append(cells)
	note=label(body,15,"bdd6c7")
	hide()

func open(k):
	f.supply_panel.hide()
	route=k
	show()
	section(false)

func section(value):
	selling=value
	pages=0
	refresh()

func mode():
	var d=f.market.ledger.d
	d.mode=(d.mode+1)%3
	refresh()

func change(key):
	var b=f.buildings[F.find(f,route)]
	b[key]=not b[key]
	refresh()

func turn(n):
	pages+=n
	refresh()

func item(i): return (F.SELL if selling else F.BUY)[pages*COUNT+i]
func adjust(i,n):
	var b=f.buildings[F.find(f,route)]
	var k=item(i)
	b.rules[k]=clampi(b.rules.get(k,0)+n,0,F.limit(b,f))
	refresh()

func focus_site():
	var h=f.host.get_ref()
	var id=F.find(f,route)
	var c=f.cell_of(id)+Vector2i.ONE if id>=0 else Vector2i(28,46) if route==F.SEA else Vector2i(5,12)
	hide()
	if id<0: f.choose(h,route)
	else:
		h.choose(0)
		f.selected=id
	f.locations107=[c]
	f.next107=-1
	f.kind=route
	f.next_deposit(h)
	h.hint.text=F.TYPES[route]+" · "+str(c)+(" · Выберите клетку у дороги" if id<0 else "")

func refresh():
	if not visible: return
	sea.disabled=route==F.SEA
	land.disabled=not sea.disabled
	buy.disabled=not selling
	sell.disabled=selling
	var id=F.find(f,route)
	var b=f.buildings.get(id,{type=route})
	var d=f.market.ledger.d
	policy.text=" Оба пути · "+f.market.ledger.POLICY[d.mode]+" "
	for obj in [nav,head,enable,empty]: obj.visible=id>=0
	if id<0:
		status.text="Морской склад · пристройка у дока (28, 46)" if route==F.SEA else "Сухопутный склад · двор для торговых караванов"
		info.text="Склад консолидации · %d места   /   Рейс раз в %d мес. до %d ед.\n"%[F.CAP,F.period(b),F.limit(b,f)]+f.yard.text_of(f.yard.quote(f.yard.SITES[route]))
		locate.text=" Строить · %d ₪ "%f.market.PRICES94[route]
		note.text="Нужна дорога до городского склада. После постройки выберите товары и объёмы."
		reset_size()
		return
	locate.text=" На карте "
	enable.text=" Остановить " if b.enabled else " Открыть "
	empty.text=" Завершить возврат " if b.drain else " Вернуть в город "
	var city=F.link(f,id)
	var why=F.reason(f,id)
	if b.type==F.SEA and b.get("ships125",0): why+="  Судов · %d   Вместимость · %d"%[b.ships125,F.limit(b,f)]
	var wait=maxi(1,b.next123-f.market.data.cycle)
	status.text="Склад консолидации   %d/%d    ·    "%[f.Warehouse.total(b),F.CAP]+(why if why else "Рейс через %d мес.    ·    До %d ед."%[wait,F.limit(b,f)])
	info.text=b.last123+"\nГородской склад %s     ·     Вывоз %d ₪     ·     Ввоз %d ₪     ·     Казна %d ₪"%[str(f.cell_of(city)) if city>=0 else "—",b.ex123,b.im123,f.market.data.treasury]
	var count=(F.SELL if selling else F.BUY).size()
	var total=ceili(count/float(COUNT))
	step.text="   %d / %d     ·     "%[pages+1,total]+("Партия за рейс" if selling else "Запас для пополнения")
	back.disabled=pages==0
	forward.disabled=pages+1>=total
	for i in COUNT:
		var cells=lines[i]
		var show_row=pages*COUNT+i<count
		for cell in cells: cell.visible=show_row
		if not show_row: continue
		var k=item(i)
		var n=b.rules.get(k,0)
		var moving=0
		for t in f.haul.fleet:
			if t.kind=="transfer123" and id in [t.id,t.target]: moving+=t.load.get(k,0)
		var values=[k,str(F.price(f,b,k))+" ₪",str(f.buildings[city].bin96.get(k,0)) if city>=0 else "—",str(b.bin96.get(k,0)),str(moving),"",str(n),""]
		for j in [0,1,2,3,4,6]: cells[j].text=values[j]
		cells[5].disabled=n==0
		cells[7].disabled=n>=F.limit(b,f)
	note.text="Город оставляет минимум 2 ед. Экспорт оплачивается при отправке за границу." if selling else "Цель учитывает склады и грузы в пути. В казне останется минимум 300 ₪."
	reset_size()
