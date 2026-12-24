extends PanelContainer

var ref
var f:
	get: return ref.get_ref()
var site=-1
var title
var select
var quantity
var details
var supply
var progress
var note
var pause_button
var submit
var rows=[]
var items=[]

func label(parent,sz=16,color="ffefcf"):
	var l=Label.new()
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(color))
	parent.add_child(l)
	return l

func line(parent):
	var r=HBoxContainer.new()
	r.add_theme_constant_override("separation",8)
	parent.add_child(r)
	return r

func setup(h,food):
	ref=weakref(food)
	h.add_child(self)
	z_index=60
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal=Control.GROW_DIRECTION_BOTH
	grow_vertical=Control.GROW_DIRECTION_BOTH
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("102a28fc")
	skin.set_corner_radius_all(12)
	skin.set_content_margin_all(21)
	skin.border_color=Color("91734b")
	skin.set_border_width_all(1)
	add_theme_stylebox_override("panel",skin)
	var box=VBoxContainer.new()
	add_child(box)
	box.custom_minimum_size.x=560
	box.add_theme_constant_override("separation",9)
	var top=line(box)
	title=label(top,21,"ffda95")
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	h.button(top," Закрыть ",hide)
	progress=label(box,16,"8fe4c5")
	box.add_child(HSeparator.new())
	label(box,14,"c4d7c9").text="ИЗДЕЛИЕ                                        ПАРТИЙ"
	var option=line(box)
	select=OptionButton.new()
	select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	select.custom_minimum_size.x=208
	option.add_child(select)
	select.item_selected.connect(func(_i): refresh())
	quantity=SpinBox.new()
	quantity.min_value=1
	quantity.max_value=99
	quantity.value=1
	quantity.custom_minimum_size.x=100
	option.add_child(quantity)
	quantity.value_changed.connect(func(_n): refresh())
	submit=h.button(option,"  Добавить в очередь  ",enqueue)
	details=label(box,17,"ffda95")
	supply=label(box,15)
	supply.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	supply.custom_minimum_size=Vector2(540,43)
	box.add_child(HSeparator.new())
	var head=line(box)
	var caption=label(head,15,"c4d7c9")
	caption.text="ОЧЕРЕДЬ    ·    выполнено партий"
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pause_button=h.button(head," Пауза цеха ",toggle)
	for i in food.Orders.LIMIT:
		var r=line(box)
		var item=label(r)
		item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var up=h.button(r," ↑ ",change.bind(i,-1))
		var down=h.button(r," ↓ ",change.bind(i,1))
		var cancel=h.button(r," Отменить ",change.bind(i,0))
		cancel.tooltip_text="Начатая партия будет закончена. Остальные снимаются с заказа."
		rows.append([r,item,up,down])
	note=label(box,15,"b9d6cb")
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size=Vector2(540,43)
	hide()

func open_site():
	if visible:
		hide()
		return
	site=f.selected
	if site not in f.buildings: return
	var b=f.buildings[site]
	items=f.Orders.products(f,b)
	if not items: return
	select.clear()
	for k in items: select.add_item(k)
	select.select(maxi(0,items.find(b.get("mode104",""))))
	quantity.value=1
	title.text=f.names[b.type]+"   ·   "+str(f.cell_of(site))
	show()
	refresh()

func enqueue():
	if not valid(): return
	if quantity.get_line_edit().has_focus(): quantity.apply()
	f.Orders.add(f,site,items[select.selected],int(quantity.value))
	refresh()

func change(i,step):
	if not valid(): return
	f.Orders.change(f,site,i,step)
	refresh()

func toggle():
	if not valid(): return
	f.Orders.toggle(f,site)
	refresh()

func valid():
	return visible and f.selected==site and site in f.buildings and f.Orders.products(f,f.buildings[site])==items

func refresh():
	if not visible: return
	if not valid():
		hide()
		return
	var b=f.buildings[site]
	var k=items[select.selected]
	var r=f.Orders.recipe(f,b,k)
	var count=int(quantity.value)
	var parts=[]
	for x in r[0]: parts.append("%s × %d"%[x,r[0][x]*count])
	details.text="На выходе   ·   %s × %d"%[k,r[1]*count]
	supply.text="На весь заказ   ·   "+(" + ".join(parts) if parts else "добыча без сырья")
	if b.type=="weaver" and k=="Фитиль": supply.text+="   ·   Остаток пряжи × "+str(3*count)
	if b.type=="bakery": supply.text+="   ·   Вода ускоряет выпечку"
	var queue=b.get("orders121",[])
	progress.text=f.Orders.status(f,site,b)
	pause_button.text=" Возобновить " if f.Orders.paused(b) else " Пауза цеха "
	submit.disabled=queue.size()>=rows.size()
	for i in rows.size():
		var row=rows[i]
		row[0].visible=i<queue.size()
		if i>=queue.size(): continue
		var o=queue[i]
		row[1].text="%d.   %s    ·    %d / %d"%[i+1,o.item,o.done,o.goal]
		row[1].add_theme_color_override("font_color",Color("95edca" if i==0 else "ffefcf"))
		row[2].disabled=i==0
		row[3].disabled=i==queue.size()-1
	note.text="Автоматический выпуск по спросу." if not queue else "Сначала завершится начатая партия. После очереди предприятие вернётся к автоматической работе."
	if b.get("last121","") and not queue: note.text+="  Выполнено · "+b.last121
	reset_size()
