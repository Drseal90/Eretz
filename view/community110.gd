extends PanelContainer
const C=preload("res://sim/community110.gd")
var host
var summary=Label.new()
var rows=[]
var list=VBoxContainer.new()
var scroll=ScrollContainer.new()
var note=Label.new()
var heading=Label.new()

func setup(h):
	host=weakref(h)
	h.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal=Control.GROW_DIRECTION_BEGIN
	offset_right=-22
	offset_top=22
	add_theme_stylebox_override("panel",h.rain89.label.get_theme_stylebox("normal"))
	var layout=VBoxContainer.new()
	layout.add_theme_constant_override("separation",9)
	add_child(layout)
	var top=HBoxContainer.new()
	layout.add_child(top)
	top.add_child(heading)
	heading.text="ОБЩЕСТВЕННЫЕ ЗДАНИЯ"
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size",19)
	heading.modulate=Color("ffe1a7")
	h.button(top," Закрыть ",close)
	layout.add_child(summary)
	var buttons=HBoxContainer.new()
	layout.add_child(buttons)
	for k in ["school","prayer"]:
		var f=h.rain89.net.food
		var button=h.button(buttons," "+C.TYPES[k]+" · %d ₪ "%f.market.PRICES94[k],place.bind(k))
		button.tooltip_text="Построить 2×2 · "+f.yard.text_of(f.yard.SITES[k])+" · R повернуть вход"
	h.button(buttons," Университет ",func(): host.get_ref().rain89.net.food.university.open()).tooltip_text="Shift+8 · Древо технологий и строительство"
	var fun=HBoxContainer.new()
	layout.add_child(fun)
	for k in ["wineyard","music"]:
		var f=h.rain89.net.food
		var btn=h.button(fun," "+C.TYPES[k]+" · %d ₪ "%f.market.PRICES94[k],place.bind(k))
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.tooltip_text="Среднее образование · 36 ₪/мес. · "+f.yard.text_of(f.yard.SITES[k])
	var services=HBoxContainer.new()
	layout.add_child(services)
	for k in C.KEYS.slice(6):
		var f=h.rain89.net.food
		var btn=h.button(services," "+C.TYPES[k]+" ",place.bind(k))
		var channel=C.CHANNEL[C.KEYS.find(k)]
		btn.tooltip_text="%s · с уровня %s · %d ₪\n%s"%[C.SERVICE[channel],f.market.NUMERAL[C.FROM[channel]],f.market.PRICES94[k],f.yard.text_of(f.yard.SITES[k])]
	layout.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	layout.add_child(note)
	note.modulate=Color("ffda98")
	hide()

func place(k):
	var h=host.get_ref()
	close()
	h.rain89.net.food.choose(h,k)

func inspect_site(i):
	var h=host.get_ref()
	close()
	h.rain89.net.food.street.focus(h,i)

func close():
	hide()
	host.get_ref().rain89.net.food.label.show()

func open():
	var h=host.get_ref()
	h.rain89.net.food.university.close()
	h.choose(0)
	var f=h.rain89.net.food
	f.selected=null
	f.market.expanded=false
	f.districts105=false
	h.rain89.selected=null
	h.rain89.net.show=false
	f.label.hide()
	show()
	refresh(f)

func expand(site):
	var h=host.get_ref()
	var f=h.rain89.net.food
	var city=f.state.community
	if city.extra[site]>=18 or not f.yard.pay(C.COST,C.BILL): return
	city.extra[site]+=6
	h.hint.text=city.sites[site].title+" · добавлено 6 мест в месяц"
	refresh(f)

func refresh(f):
	if not visible: return
	var h=host.get_ref()
	if h.mode!=0 or f.selected!=null or h.rain89.selected!=null or f.market.expanded or f.districts105 or h.rain89.net.show:
		close()
		return
	var city=f.state.community
	var missed=[0,0,0,0,0,0,0,0]
	var leisure=0
	var satisfied=0
	var waiting=city.used.duplicate()
	waiting.fill(0)
	while rows.size()<city.sites.size():
		var line=HBoxContainer.new()
		list.add_child(line)
		var info=Label.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(info)
		var more=h.button(line," +6 мест ",expand.bind(rows.size()))
		h.button(line," Вид ",inspect_site.bind(rows.size()))
		rows.append([info,more,line])
	for j in rows.size(): rows[j][2].visible=j<city.sites.size()
	scroll.custom_minimum_size=Vector2(512,mini(226,city.sites.size()*80))
	var bonus=0
	var ready=0
	var total=0
	for id in f.houses:
		var p=f.houses[id]
		bonus+=C.bonus(p)
		var level=h.homes.plots[f.cell_of(id)]
		if level>=2 and level<7:
			total+=1
			if C.need(p,level+1)=="": ready+=1
		leisure+=p.civic[3].score
		satisfied+=C.joy(p)
		for k in C.SERVICE.size():
			var v=p.civic[k]
			if not v.route: missed[k]+=1
			elif v.wait>=0.: waiting[v.site]+=1
	summary.text="За месяц   ·   визиты / места     ·     в очереди\nБез доступа к школе %d   ·   к молитве %d\nК росту по этим условиям готовы %d из %d\nВклад в довольство в среднем +%.1f п. п."%[missed[0],missed[1],ready,total,float(bonus)/maxi(1,f.houses.size())]
	var n=maxi(1,f.houses.size())
	summary.text+="\nДовольство %d%%   ·   досуг +%.1f из 8   ·   без доступа %d"%[satisfied/n,float(leisure)/n,missed[3]]
	var reason=f.yard.refusal(C.COST,C.BILL)
	for i in city.sites.size():
		var row=rows[i]
		var cap=C.capacity(city,i)
		row[0].text="%s   ·   %d / %d   ·   ждут %d\nВ прошлом месяце %d"%[city.sites[i].title,city.used[i],cap,waiting[i],city.previous[i]]
		var b=city.sites[i]
		var role=C.ROLE[b.kind]+" %d ₪"%C.SALARY[b.kind]
		var staff="нет дороги" if not f.street.doors(f,b.center,b.turn) else ("нужно среднее" if b.kind>=4 else "нужно высшее")
		if b.worker in f.houses:
			staff="семья %d, №%d"%[b.uid,b.member]
			if b.phase>0.: staff+=" · "+["урок","служба","лекция","","встреча","музыка","приём","омовение","собрание","чтение"][b.kind]
		if b.kind==3: row[0].text=b.title+"\nГотовность %d%%"%roundi(b.readiness*100.)
		if b.kind==4:
			var brew=" · брожение %.0f%%"%(100.-b.brew*100./15.) if b.brew>0. else ""
			row[0].text+="\nВино %d · пиво %d%s"%[b.wine,b.beer,brew]
			row[0].tooltip_text="Подано чаш %d · закупки %d ₪\nЯчмень и вино · до 45 клеток по дороге"%[b.served,b.purchases]
		else: row[0].tooltip_text=""
		row[0].text+="\n"+role+" · "+staff
		row[0].modulate=Color("ffb583" if waiting[i] or b.worker<0 else "aee6cd")
		row[1].visible=b.kind!=3
		row[1].disabled=city.extra[i]>=18 or reason!=""
		row[1].text=" Предел " if city.extra[i]>=18 else " +6 мест "
		row[1].tooltip_text=reason if reason else "Дополнительная смена за %d ₪"%C.COST
	note.text="R поворачивает вход   ·   Смена на 6 мест   ·   %d ₪\n%s\n%s\nУрок +2 п. п.   ·   Молитва +4 п. п.\nБеседа +1 · угощение или музыка +2 пункта."%[C.COST,f.yard.text_of(C.BILL),reason if reason else "До трёх дополнительных смен на здание"]
	var free=0
	for p in f.houses.values(): free+=p.people-p.degree.count(0)-p.jobs98
	var monthly=0
	for b in city.sites:
		if b.worker in f.houses: monthly+=C.SALARY[b.kind]
	note.text+="\nСвободно работников %d   ·   Оклады %d ₪/мес."%[free,monthly]
	note.text+="\nПрошлый месяц · выплачено %d ₪ · долг %d ₪"%[city.pay,city.debt]
	reset_size()
	position.x=maxf(8.,h.get_viewport().get_visible_rect().size.x-size.x-22.)
