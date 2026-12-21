extends RefCounted
# Колонки сметы совпадают с порядком MATERIALS. Плата за работу учитывается отдельно.
const MATERIALS=["Дерево","Кирпич","Камень","Известь","Солома"]
const SPECIAL=["Песок","Соль","Золотой слиток","Серебряный слиток","Сусальное золото","Серебряный лист","Золотое украшение","Серебряная накладка","Тёсаный блок","Базальтовая плита","Сухая штукатурка","Пигмент"]
var mineral_buttons=[]
const START=[16,24,32,8,12]
const HOMES=[[0,0,0,0,0],[2,4,2,0,2],[2,3,2,0,1],[3,5,3,1,1],[4,6,5,2,1],[5,8,6,3,1],[6,10,9,4,0],[8,12,12,6,0]]
const SITES={"wineyard":[5,5,3,1,2],"music":[6,3,4,1,3],"college":[6,8,6,2,2],"guard":[4,6,5,1,1],"school":[5,6,4,1,2],"prayer":[4,8,8,2,1],"claybank":[2,3,3,0,1],"sand":[2,2,3,0,1],"salt":[3,5,6,1,1],"gold":[4,4,6,2,1],"silver":[4,4,6,2,1],"ashlar":[4,4,6,1,1],"basalt":[4,4,6,1,1],"gypsum":[4,4,6,1,1],"ochre":[4,4,6,1,1],
 "grove":[2,2,2,0,2],"pit":[3,2,5,0,1],"kilns":[3,6,4,1,2],"joiner":[5,3,3,0,2],"flax":[4,4,2,1,3],"hides":[3,4,3,1,2],"forge":[4,6,6,2,2],
 "weaver":[6,5,4,1,3],
 "pottery":[4,9,5,2,2],
 "shop":[3,5,2,0,2],"granary":[5,8,5,2,2],"quern":[4,5,6,1,1],
 "bakery":[3,8,4,1,1],"basin":[2,4,12,5,0],
 "field":[2,0,1,0,1],"barley":[2,0,1,0,1],"garden":[2,0,1,0,1],
 "trees":[3,0,2,0,1],"olives":[3,0,2,0,1],"vine":[4,0,2,0,1],
 "herd":[5,2,2,0,3],"hives":[2,3,1,0,1],"fish":[5,2,2,0,1],
 "press":[4,4,7,1,1],"dry":[4,2,3,0,2],"cook":[2,6,3,1,1],"milkroom":[3,5,3,2,1]}
var ref
var f:
	get: return ref.get_ref()
var data:
	get: return f.state.build97
var panel
var summary
var controls=[]
var auto_button
var note
var page=0

func setup(food):
	ref=weakref(food)
	if not f.state.has("build97"):
		f.state.build97={stock=START.duplicate(),goal=START.duplicate(),auto_buy=true,paid=0,last=0,waiting="До первой закупки",used=[0,0,0,0,0]}

	if not data.has("minerals"):
		data.minerals={}
		data.targets={}
		for k in SPECIAL: data.targets[k]=2

func receive(k,n):
	if k in SPECIAL: data.minerals[k]=data.minerals.get(k,0)+n
	else: data.stock[MATERIALS.find(k)]+=n

func road(n):
	return [0,0,n,0,0]

func text_of(bill):
	var parts=[]
	for i in MATERIALS.size():
		if bill[i]>0: parts.append(MATERIALS[i]+" "+str(bill[i]))
	return " · ".join(parts)

func refusal(fee,bill):
	var missing=[]
	if fee>f.market.data.treasury: missing.append(str(fee-f.market.data.treasury)+" ₪")
	for i in MATERIALS.size():
		var n=bill[i]-data.stock[i]
		if n>0: missing.append(MATERIALS[i]+" "+str(n))
	return "Не хватает · "+" · ".join(missing) if missing else ""

func pay(fee,bill):
	if refusal(fee,bill)!="" or not f.market.charge(fee): return false
	for i in MATERIALS.size():
		data.stock[i]-=bill[i]
		data.used[i]+=bill[i]
	refresh()
	return true

func undo(fee,bill):
	f.market.refund(fee)
	for i in MATERIALS.size():
		data.stock[i]+=bill[i]
		data.used[i]-=bill[i]
	refresh()

func gap(k):
	if k in SPECIAL: return maxi(0,data.targets[k]-data.minerals.get(k,0)) if data.auto_buy else 0
	var i=MATERIALS.find(k)
	return maxi(0,data.goal[i]-data.stock[i]) if data.auto_buy else 0

func procure(c):
	# Общественные заказы исполняются у работающих лавок и зернохранилищ.
	# Поставщики получают оплату через обычный журнал сделок с НДС.
	data.last=0
	if not data.auto_buy:
		data.waiting="Закупки остановлены"
		return
	var depots=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type in ["shop","granary"] and b.workers: depots.append(id)
	if not depots:
		data.waiting="Нужна работающая лавка или зернохранилище"
		return
	var low=false
	var blocked=false
	var pending=[]
	for k in MATERIALS+SPECIAL:
		var need=gap(k)
		if need==0: continue
		var price=c.price(k)
		var unit=f.market.gross(price)
		for id in c.sources:
			var seller=c.sources_account(id)
			var n=mini(need,c.available(seller,k))
			if n<=0: continue
			var route=false
			var depot=-1
			for gate in depots:
				if c.can_reach(gate,id):
					route=true
					depot=gate
					break
			if not route:
				blocked=true
				continue
			n=mini(n,maxi(0,f.market.data.treasury-300)/unit)
			if n<=0:
				low=true
				break
			need-=f.haul.ask(depot,id,"city",k,n)
			if need==0: break
		if need>0: pending.append(k+" "+str(need))
	pass
	data.waiting="Склад пополнен" if not pending else "Ждём · "+" · ".join(pending)
	if low: data.waiting+="\nКазна сохраняет 300 ₪ на работы"
	elif blocked and pending: data.waiting+="\nЕсть поставщики за пределами дальности перевозки"

func toggle():
	f.market.expanded=false
	page=(page+1)%4
	if page:
		f.craft.page=0
		f.diet.tab=0
		f.diet.panel.hide()
		f.craft.refresh()
	refresh()

func adjust(i):
	var value=data.goal[i]+4
	data.goal[i]=0 if value>64 else value
	refresh()

func reset():
	data.goal=START.duplicate()
	for k in SPECIAL: data.targets[k]=2
	refresh()

func switch_auto():
	data.auto_buy=not data.auto_buy
	refresh()

func menu(h,row):
	h.button(row," Стройка ",toggle).tooltip_text="Склад, закупки и сметы"
	panel=PanelContainer.new()
	panel.position=Vector2(20,202)
	h.add_child(panel)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("132e30f5")
	style.set_corner_radius_all(9)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",style)
	var body=VBoxContainer.new()
	panel.add_child(body)
	summary=Label.new()
	summary.add_theme_color_override("font_color",Color("ffdfaa"))
	body.add_child(summary)
	var buttons=HBoxContainer.new()
	body.add_child(buttons)
	for i in MATERIALS.size():
		var b=h.button(buttons,MATERIALS[i],adjust.bind(i))
		b.tooltip_text="Целевой запас +4, после 64 — 0. ПКМ уменьшает на 4."
		b.gui_input.connect(lower.bind(i))
		controls.append(b)
	var grid=GridContainer.new()
	grid.columns=2
	body.add_child(grid)
	for k in SPECIAL:
		var btn=h.button(grid,k,adjust_mineral.bind(k))
		btn.tooltip_text="Увеличить цель на 2, после 32 — 0"
		mineral_buttons.append(btn)
	var line=HBoxContainer.new()
	body.add_child(line)
	auto_button=h.button(line,"Закупки",switch_auto)
	h.button(line,"Исходные цели",reset)
	h.button(line,"Далее",toggle)
	note=Label.new()
	note.add_theme_color_override("font_color",Color("bce5ce"))
	body.add_child(note)
	panel.hide()

func adjust_mineral(k):
	data.targets[k]=(data.targets[k]+2)%34
	refresh()

func lower(event,i):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		data.goal[i]=maxi(0,data.goal[i]-4)
		controls[i].accept_event()
		refresh()

func waiting_text():
	if not data.auto_buy: return "Закупки остановлены"
	var pending=[]
	for k in MATERIALS:
		if gap(k)>0: pending.append(k+" "+str(gap(k)))
	if not pending: return "Целевые запасы достигнуты"
	var message="К закупке · "+" · ".join(pending)
	if data.waiting.begins_with("Нужна"): message+="\n"+data.waiting
	elif f.market.data.treasury<=300: message+="\nНужны деньги сверх резерва"
	elif data.waiting.contains("за пределами"): message+="\nПроверьте дороги к поставщикам"
	return message

func refresh():
	if not panel: return
	if f.craft.page or f.diet.tab: page=0
	panel.visible=page>0
	if not page: return
	controls[0].get_parent().visible=page==1
	auto_button.get_parent().visible=page!=3
	mineral_buttons[0].get_parent().visible=page==2
	auto_button.text="Автозакупки · "+("вкл" if data.auto_buy else "выкл")
	var lines=[]
	if page==1:
		lines.append("СТРОЙКА     /     ОБЩЕСТВЕННЫЙ СКЛАД")
		lines.append("Материал    ·    В наличии / цель    ·    Цена с НДС    ·    В стройке")
		for i in MATERIALS.size():
			var k=MATERIALS[i]
			lines.append("%s    ·    %d / %d    ·    %d ₪    ·    %d"%[k,data.stock[i],data.goal[i],f.market.gross(f.craft.price(k)),data.used[i]])
			controls[i].text=k+" "+str(data.goal[i])
		lines.append("Целевой запас     ЛКМ +4     ПКМ −4")
		auto_button.text="Автозакупки · "+("вкл" if data.auto_buy else "выкл")
		note.text="Закуплено за месяц %d ₪   ·   Всего %d ₪\n%s\nПоставка в конце месяца. Резерв для работ — 300 ₪."%[data.last,data.paid,waiting_text()]
	elif page==2:
		lines.append("МАТЕРИАЛЫ И СОЛЬ   ·   Запас / цель   ·   Цена с НДС")
		for i in SPECIAL.size():
			var k=SPECIAL[i]
			mineral_buttons[i].text="%s   %d / %d   ·   %d ₪"%[k,data.minerals.get(k,0),data.targets[k],f.market.gross(f.craft.price(k))]
		note.text="Нажатие увеличивает цель на 2. После 32 — 0.\nКазна сохраняет 300 ₪. Тележки отправляются по итогам месяца."
	else:
		lines.append("СТРОЙКА     /     СМЕТЫ")
		for i in range(1,8): lines.append("Дом "+f.market.NUMERAL[i]+"   ·   "+text_of(HOMES[i]))
		for k in ["shop","granary","bakery","basin"]:
			lines.append(f.names.get(k,"Водозапасник")+"   ·   "+text_of(SITES[k]))
		lines.append("Дорога · 1 камень на единицу стоимости покрытия")
		note.text="Работы оплачиваются отдельно. Ctrl+Z вернёт материалы.\nНажмите «Стройка», чтобы закрыть."
	summary.text="\n".join(lines)
	panel.reset_size()
