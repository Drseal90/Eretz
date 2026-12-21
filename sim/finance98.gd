extends RefCounted
# Обособленный счёт контрагента. В городскую денежную массу не входит.
const FOREIGN=30000
const GOODS=["Посуда","Ткань","Накидка","Дерево","Кирпич","Камень","Известь","Руно","Глина","Дрова","Солома","Стебли","Пряжа","Известняк","Корзина","Фитиль","Кувшин","Светильник","Сосуд"]
const EXPORTS={"Посуда":4,"Ткань":2,"Корзина":2,"Светильник":3,"Кувшин":2}
const IMPORTS={"Руно":4,"Глина":3,"Дерево":2,"Солома":2,"Известняк":3}
const POLICY=["Закрыто","Только вывоз","Ввоз и вывоз"]
const FOCUS=["Равный доступ","Еда","Стройка"]
var ref
var f:
	get: return ref.get_ref()
var m:
	get: return f.market
var d:
	get: return m.data.book98
var panel
var label
var buttons=[]
var page=0

func setup(food):
	ref=weakref(food)
	if not m.data.has("book98"):
		m.data.book98={maintenance=true,upkeep=0,upkeep_last=0,repaired=0,foreign=FOREIGN,foreign_goods={"Пурпур":16,"Руно":80,"Глина":80,"Дерево":80,"Солома":80,"Известняк":80},imports=0,exports=0,mode=2,focus=0,aid=false,aid_paid=0,prices={},needs={},fail={},last={},months=[],log=[],bought={},sold={},passage=0,retail=0,wholesale=0,served=0,orders=0,opening=m.data.treasury,route="Первый караван в конце третьего месяца",fixed=false}
	for b in f.buildings.values(): init_site(b)

func init_site(b):
	if not b.has("capital98"):
		b.capital98=b.cash
		b.in98=0
		b.out98=0
		b.paid98=0

func family(p):
	if not p.has("flow98"):
		p.flow98={salary=0,share=0,sales=0,buy=0,aid=0}
		p.prior98=p.flow98.duplicate()
		p.jobs98=0
		p.shifts98=0

func quote(k,base):
	return base if d.fixed else base+d.prices.get(k,0)

func record(buyer,seller,kind,item,n,total,received,retail):
	if buyer.has("uid"):
		family(buyer)
		buyer.flow98.buy+=total
	if seller.has("uid"):
		family(seller)
		seller.flow98.sales+=received
	if seller.has("type"): seller.in98+=received
	if buyer.has("type"): buyer.out98+=total
	if retail: d.retail+=total
	else: d.wholesale+=total
	var k=item if item else m.NAMES.get(kind,kind)
	d.sold[k]=d.sold.get(k,0)+n
	var row=[m.data.cycle+1,account(buyer,kind),account(seller,kind),k,n,total,total-received]
	if d.log and d.log.back().slice(0,4)==row.slice(0,4):
		for i in range(4,7): d.log.back()[i]+=row[i]
	else: d.log.append(row)
	if d.log.size()>120: d.log.pop_front()

func account(a,kind):
	if a.has("court114"): return a.court114
	if a.has("uid"): return "Дом "+str(a.uid)
	if a.has("type"): return f.names.get(a.type,a.type)+" "+str(a.get("address98",""))
	return "Казна" if kind=="build97" else "Караван"

func miss(k,n=1):
	d.fail[k]=d.fail.get(k,0)+n

func labor(kind):
	if d.focus==1 and kind in ["field","quern","bakery","shop","garden","trees","cook","herd"]: return -400000
	if d.focus==2 and kind in ["granary","field","shop"]: return -400000
	return 0

func maintain(h):
	d.repaired=0
	d.upkeep_last=0
	if not d.maintenance or f.houses.is_empty(): return
	var sites=[]
	for id in h.m.cells:
		var s=h.m.cells[id]
		if s.built>=3 and s.hp<=75. and h.m.net.has_point(id): sites.append(id)
	sites.sort_custom(func(a,b):return h.m.cells[a].hp<h.m.cells[b].hp)
	var crews=[]
	for p in f.houses.values():
		if p.shop and p.jobs98<p.people-p.degree.count(0): crews.append(p)
	crews.sort_custom(func(a,b):return a.cash<b.cash)
	var batches=mini(ceili(sites.size()/8.),mini(crews.size(),f.yard.data.stock[2]))
	for j in batches:
		var n=mini(8,sites.size()-j*8)
		var cost=n*10
		if m.data.treasury<500+cost: break
		m.data.treasury-=cost
		var p=crews[j]
		p.cash+=cost
		p.flow98.salary+=cost
		d.upkeep+=cost
		d.upkeep_last+=cost
		d.repaired+=n
		f.yard.data.stock[2]-=1
		f.yard.data.used[2]+=1
		for i in n:
			var id=sites[8*j+i]
			h.m.cells[id].hp=100.
			h.m.refresh(id)
	if d.repaired: h.m.dirty=true

func relay():
	# Только сверх местного месячного запаса. Одна покупка на принимающую лавку.
	var ids=f.trade.clients.keys()
	var free={}
	for id in ids:
		var shop=f.buildings[id]
		var required=0
		for home in f.trade.clients[id]: required+=maxi(0,3-f.houses[home].bread)
		free[id]=shop.stock-required
	for id in ids:
		var shop=f.buildings[id]
		if not shop.workers or free[id]>=0: continue
		for from_id in ids:
			if free[from_id]<=0: continue
			var seller=f.buildings[from_id]
			if not seller.workers: continue
			var dist=f.Roads.nearest(f.routes[id],f.trade.dock(from_id))
			if dist<0 or dist>30: continue
			var n=mini(12,mini(-free[id],free[from_id]))
			n=f.haul.ask(id,from_id,"bread","Хлеб",n)
			free[from_id]-=n
			free[id]+=n
			break

func support():
	if not d.aid: return
	var homes=f.houses.values()
	homes.sort_custom(func(a,b): return a.cash<b.cash)
	var left=mini(200,maxi(0,m.data.treasury-1000))
	for p in homes:
		if not p.shop: continue
		var gap=m.gross(40)*maxi(0,3-p.bread)+m.gross(30)*int(p.goods[4]==0)+m.gross(20)*int(p.goods[1]==0)-p.cash
		var pay=mini(left,maxi(0,gap))
		if pay<=0: continue
		p.cash+=pay
		p.flow98.aid+=pay
		m.data.treasury-=pay
		left-=pay
		d.aid_paid+=pay

func listing(k):
	var n=0
	for p in f.houses.values(): n+=p.bin96.get(k,0)
	for b in f.buildings.values(): n+=b.get("bin96",{}).get(k,0)
	return n

func caravan(c):
	if d.mode==0:
		d.route="Внешняя торговля закрыта"
		return
	if (m.data.cycle+1)%3!=0: return
	var gates=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type in ["granary","shop"] and b.workers: gates.append(id)
	if not gates:
		d.route="Нет работающей лавки или зернохранилища"
		return
	var space=8
	var out=0
	var inc=0
	var merchants=[]
	for id in c.sources:
		if not id in f.houses: continue
		for gate in gates:
			if c.can_reach(gate,id):
				merchants.append(id)
				break
	# Дефицитное сырьё ввозится за деньги двора. Приоритет местной продукции.
	if d.mode==2:
		for id in c.sources:
			if id not in f.buildings or f.buildings[id].type!="flax" or not space: continue
			var b=f.buildings[id]
			if b.stores.get("Пурпур",0)>0 or b.cash<60 or d.foreign_goods["Пурпур"]<=0: continue
			if not gates.any(func(g): return c.can_reach(g,id)): continue
			b.cash-=60
			b.out98+=60
			d.foreign+=60
			d.imports+=60
			inc+=60
			d.foreign_goods["Пурпур"]-=1
			b.stores["Пурпур"]=1
			space-=1
			d.log.append([m.data.cycle+1,account(b,""),"Караван","Пурпур",1,60,0])
		for k in IMPORTS:
			var shortfall=IMPORTS[k]-listing(k)
			if shortfall<=0 or space<=0: continue
			var job=0 if k=="Руно" else 1 if k=="Дерево" else 3
			for id in merchants:
				var fam=f.host.get_ref().homes.life.families[f.cell_of(id)]
				if fam.job!=job or fam.closed: continue
				var p=f.houses[id]
				var rate=c.price(k)+5
				var n=mini(mini(shortfall,space),mini(d.foreign_goods[k],maxi(0,p.cash-m.gross(200))/rate))
				if n<=0: continue
				var cost=n*rate
				p.cash-=cost
				p.flow98.buy+=cost
				d.foreign+=cost
				d.foreign_goods[k]-=n
				d.imports+=cost
				inc+=cost
				c.add(p,k,n)
				c.stock[k]=c.stock.get(k,0)+n
				space-=n
				shortfall-=n
				d.log.append([m.data.cycle+1,account(p,""),"Караван",k,n,cost,0])
				if shortfall<=0: break
	for k in EXPORTS:
		var spare=listing(k)-maxi(EXPORTS[k],c.demand.get(k,0))
		if spare<=0 or space<=0 or d.fail.get(k,0)>0: continue
		for id in merchants:
			var p=f.houses[id]
			var unit=c.price(k)+5
			var n=mini(mini(spare,space),mini(preload("res://sim/stock107.gd").free_stock(f,id,k),d.foreign/unit))
			if n<=0: continue
			var amount=n*unit
			d.foreign-=amount
			d.foreign_goods[k]=d.foreign_goods.get(k,0)+n
			d.exports+=amount
			out+=amount
			p.cash+=amount
			p.flow98.sales+=amount
			c.add(p,k,-n)
			c.stock[k]-=n
			p.sold96+=n
			space-=n
			spare-=n
			d.log.append([m.data.cycle+1,"Караван",account(p,""),k,n,amount,0])
			if spare<=0: break
	while d.log.size()>120: d.log.pop_front()
	d.route="Месяц %d · груз %d/8 · вывоз %d ₪ · ввоз %d ₪"%[m.data.cycle+1,8-space,out,inc]

func closing_prices():
	var snap={}
	for k in GOODS:
		var base=f.craft.BOOK[k][2] if k in f.craft.BOOK else 10
		var goal=f.craft.demand.get(k,{"Руно":4,"Дерево":4,"Камень":6,"Глина":6,"Солома":3,"Стебли":4,"Известняк":3}.get(k,2))
		goal=maxi(1,maxi(goal,f.yard.gap(k) if k in f.yard.MATERIALS else 0))
		var available=listing(k)
		var step=maxi(1,roundi(base*.05))
		var bound=maxi(1,roundi(base*.2))
		var v=d.prices.get(k,0)
		if available<goal and (d.fail.get(k,0)>0 or d.sold.get(k,0)>0 or (k in f.yard.MATERIALS and f.yard.gap(k)>0)): v+=step
		elif available>goal*2: v-=step
		else: v=move_toward(v,0,step)
		d.prices[k]=0 if d.fixed else clampi(int(v),-bound,bound)
		snap[k]=[available,goal,d.sold.get(k,0),d.fail.get(k,0),f.craft.price(k)]
	d.last=snap
	d.fail={}
	d.sold={}

func settle():
	var homes=f.houses.values()
	if homes.is_empty(): return
	var workers=[]
	var payroll=0
	var dividend=0
	var posts=0
	for p in homes:
		family(p)
		p.jobs98=0
	for b in f.buildings.values():
		posts+=1 if b.type in f.Works.SITES or (b.type in f.Diet.SITES and b.type!="fish") else 2
		for id in b.team:
			if id in f.houses:
				workers.append(f.houses[id])
				f.houses[id].jobs98+=1
		# Свободные деньги сверх внесённого капитала после всех платежей.
		var surplus=maxi(0,b.cash-b.capital98)
		var salary=surplus*4/5
		if not b.workers: salary=0
		payroll+=salary
		dividend+=surplus-salary
		b.cash-=surplus
		b.paid98=surplus
		b.report98=[b.in98,b.out98,surplus]
		b.in98=0
		b.out98=0
	if not workers:
		dividend+=payroll
		payroll=0
	divide(workers,payroll,"salary")
	divide(homes,dividend,"share")
	var civil=0
	for site in f.state.community.sites:
		posts+=1
		if site.worker in f.houses:
			f.houses[site.worker].jobs98+=1
			civil+=1
	payroll+=f.Civic.payroll(f)
	maintain(f.host.get_ref())
	payroll+=d.upkeep_last
	var poor=0
	var nofood=0
	var full=0
	var worst=99999999
	var buys=0
	for p in homes:
		p.shifts98+=p.jobs98
		poor+=int(p.cash<m.gross(170))
		worst=mini(worst,p.cash)
		nofood+=int(p.bread==0)
		full+=int(p.bread>0 and p.goods[1]>0 and p.goods[4]>0 and p.goods[0]>0 and p.goods[3]>0)
		buys+=p.flow98.buy
		p.prior98=p.flow98.duplicate()
		for k in p.flow98: p.flow98[k]=0
	m.data.payroll=payroll
	m.data.paid=m.data.levy
	m.data.levy=0
	m.data.cycle+=1
	closing_prices()
	var balance=m.total(f)+d.foreign-m.START-FOREIGN
	var month={num=m.data.cycle,wages=payroll,shares=dividend,jobs=workers.size()+civil,posts=posts,civil=civil,public_pay=f.state.community.pay,debt=f.state.community.debt,poor=poor,hungry=nofood,full=full,homes=homes.size(),minimum=worst,spent=buys,retail=d.retail,wholesale=d.wholesale,vat=m.data.paid,treasury=m.data.treasury,delta=m.data.treasury-d.opening,discrepancy=balance,orders=d.orders,served=d.served,waste=f.state.waste}
	d.months.append(month)
	if d.months.size()>60: d.months.pop_front()
	d.opening=m.data.treasury
	d.retail=0
	d.wholesale=0
	d.served=0
	d.orders=0
	if balance!=0: push_error("Расхождение касс "+str(balance))

func divide(recipients,amount,key):
	if not recipients: return
	for i in recipients.size():
		var p=recipients[(i+m.data.cursor)%recipients.size()]
		var n=amount/recipients.size()+int(i<amount%recipients.size())
		p.cash+=n
		p.flow98[key]+=n
	m.data.cursor+=1
func menu(h,layout):
	panel=PanelContainer.new()
	h.add_child(panel)
	panel.position=Vector2(16,180)
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("102e30f8")
	skin.set_corner_radius_all(9)
	skin.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel",skin)
	var body=VBoxContainer.new()
	panel.add_child(body)
	var tabs=HBoxContainer.new()
	body.add_child(tabs)
	for i in 5: buttons.append(h.button(tabs,["Сводка","Цены","Семьи","Сделки","За год"][i],select.bind(i)))
	label=Label.new()
	label.add_theme_color_override("font_color",Color("ffebc6"))
	label.add_theme_font_size_override("font_size",16)
	body.add_child(label)
	var actions=HBoxContainer.new()
	body.add_child(actions)
	for i in 5: buttons.append(h.button(actions,"",action.bind(i)))
	buttons[5].tooltip_text="Караван приходит раз в три месяца. Сначала местные заказы."
	buttons[6].tooltip_text="Меняет приоритет найма и закупок сырья со следующего месяца."
	buttons[7].tooltip_text="До 200 ₪ в месяц из казны на недостающий рацион. Резерв 1 000 ₪."
	buttons[9].tooltip_text="До 8 повреждённых клеток за 1 камень. Семья получает 10 ₪ за клетку."
	buttons[8].tooltip_text="Меняет цены ремёсел и сырья. Еда продаётся по постоянным ценам."
	panel.hide()

func select(i):
	page=i
	refresh()

func action(i):
	match i:
		4: d.maintenance=not d.maintenance
		0: d.mode=(d.mode+1)%3
		1: d.focus=(d.focus+1)%3
		2: d.aid=not d.aid
		3:
			d.fixed=not d.fixed
			d.prices={}
	refresh()

func refresh():
	panel.visible=m.expanded
	if not m.expanded: return
	f.craft.page=0
	f.yard.page=0
	f.diet.tab=0
	f.craft.panel.hide()
	f.craft.priority.hide()
	f.yard.panel.hide()
	f.diet.panel.hide()
	for i in 5: buttons[i].modulate=Color("94e1b4") if i==page else Color.WHITE
	buttons[5].text=POLICY[d.mode]
	buttons[6].text="Приоритет · "+FOCUS[d.focus]
	buttons[7].text="Помощь "+("вкл" if d.aid else "выкл")
	buttons[8].text="Цены "+("фикс." if d.fixed else "рынок")
	buttons[9].text="Ремонт "+("вкл" if d.maintenance else "выкл")
	var lines=["ГОРОД     /     Итоги месяца %d     ·     Все суммы в ₪"%m.data.cycle]
	if page==0:
		if d.months:
			var a=d.months.back()
			lines.append("Занято %d из %d мест   ·   За труд %d   ·   Доли %d"%[a.jobs,a.posts,a.wages,a.shares])
			lines.append("Община · сотрудников %d   ·   Оклады %d   ·   Долг %d"%[a.civil,a.public_pay,a.debt])
			lines.append("Базовый набор %d/%d   ·   Без хлеба %d   ·   Мало денег %d"%[a.full,a.homes,a.hungry,a.poor])
			lines.append("Минимум у семьи %d   ·   Покупки семей %d"%[a.minimum,a.spent])
			lines.append("Опт %d   ·   Розница и город %d   ·   Порча %d ед."%[a.wholesale,a.retail,a.waste])
			lines.append("Заказы на вещи %d из %d   ·   Казна за месяц %+d"%[a.served,a.orders,a.delta])
		else: lines.append("Для первого отчёта запустите календарь на месяц.")
		lines.append("За всё время   ·   Помощь %d   ·   Закупки города %d"%[d.aid_paid,f.yard.data.paid])
		lines.append("Вывоз %d   ·   Ввоз %d   ·   Сальдо %+d"%[d.exports,d.imports,d.exports-d.imports])
		lines.append(d.route)
		lines.append("Ремонт %d кл. · с начала %d ₪   ·   Между лавками %d хлеба"%[d.repaired,d.upkeep,d.passage])
		lines.append("Касса каравана %d   ·   Расхождение касс %+d"%[d.foreign,m.total(f)+d.foreign-m.START-FOREIGN])
		lines.append("Мало денег · меньше цены 3 хлебов, плодов и блюда")
	elif page==1:
		lines.append("Товар   ·   Запас / цель   ·   Продано   ·   Отказы   ·   Опт без НДС")
		for k in GOODS:
			var a=d.last.get(k,[listing(k),0,0,0,0])
			lines.append("%s    ·    %d / %d    ·    %d    ·    %d    ·    %d"%[k,a[0],a[1],a[2],a[3],f.craft.price(k)])
	elif page==2:
		lines.append("Дом   ·   Работа   ·   Доля   ·   Продажи   ·   Покупки   ·   Помощь   ·   Касса")
		var list=f.houses.values()
		list.sort_custom(func(a,b):return a.cash<b.cash)
		for i in mini(16,list.size()):
			var p=list[i]
			var a=p.prior98
			lines.append("№%d    ·    %d    ·    %d    ·    %d    ·    %d    ·    %d    ·    %d"%[p.uid,a.salary,a.share,a.sales,a.buy,a.aid,p.cash])
		lines.append("Показаны до 16 семей с наименьшими накоплениями")
	elif page==3:
		lines.append("Покупатель ← продавец   ·   Товар   ·   Количество   ·   Сумма   ·   НДС к уплате")
		for i in mini(d.log.size(),14):
			var a=d.log[-1-i]
			lines.append("%s ← %s   ·   %s × %d   ·   %d   ·   %d"%[a[1],a[2],a[3],a[4],a[5],a[6]])
	else:
		lines.append("Месяц   ·   Труд   ·   Доли   ·   НДС   ·   Изменение казны   ·   Набор   ·   Без хлеба")
		for a in d.months.slice(maxi(0,d.months.size()-12)):
			lines.append("%d    ·    %d    ·    %d    ·    %d    ·    %+d    ·    %d/%d    ·    %d"%[a.num,a.wages,a.shares,a.vat,a.delta,a.full,a.homes,a.hungry])
	label.text="\n".join(lines)
	panel.reset_size()
