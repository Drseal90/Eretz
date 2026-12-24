extends RefCounted
const Roads=preload("res://sim/roads.gd")
const B=preload("res://data/balance.gd")
const SITES={"barley":"Ячмень","garden":"Бобовые и огород","trees":"Плодовый сад","vine":"Виноградник","olives":"Оливковая роща","herd":"Овцы и козы","hives":"Пасека","fish":"Рыбацкий двор","cook":"Очаг","milkroom":"Сыроварня","press":"Давильня","dry":"Сушильный двор"}
const COST={"barley":180,"garden":150,"trees":260,"vine":240,"olives":260,"herd":320,"hives":140,"fish":210,"cook":180,"milkroom":240,"press":350,"dry":130}
# Месяц сбора, количество, срок хранения в игровых месяцах. Ноль означает ежемесячный выпуск.
const HARVEST={
	"barley":{"Ячмень":[3,108,14]},
	"garden":{"Чечевица":[2,60,14],"Бобы":[3,42,14],"Нут":[4,42,14],"Горох":[3,32,14],"Лук":[5,28,7],"Чеснок":[6,24,8],"Огурцы":[7,14,1],"Дыни":[8,12,1],"Кунжут":[8,24,10]},
	"trees":{"Инжир":[6,56,1],"Гранат":[9,32,3],"Финики":[9,108,12],"Миндаль":[7,64,12],"Фисташки":[8,30,12]},
	"vine":{"Виноград":[7,112,2]},
	"olives":{"Оливки":[10,64,3]},
	"herd":{"Молоко":[0,16,1],"Баранина":[0,2,1]},
	"hives":{"Мёд":[5,36,15]},
	"fish":{}}
# Сырьё, готовая партия, срок хранения, предел выпуска за месяц.
const RECIPES={
	"cook":[["Ячмень","Каша",1,3],["Ячмень","Лепёшка",1,3],["Ячмень","Жареное зерно",5,3],["Чечевица","Чечевичная похлёбка",1,4],["Бобы","Варёные бобы",1,3],["Нут","Варёный нут",1,3],["Горох","Гороховая похлёбка",1,2],["Баранина","Жаркое",1,2]],
	"milkroom":[["Молоко","Сыр",4,4],["Молоко","Кислое молоко",1,3],["Молоко","Сливочное масло",2,2]],
	"press":[["Оливки","Оливковое масло",14,24],["Виноград","Вино",18,18],["Финики","Финиковый сироп",12,3]],
	"dry":[["Инжир","Сушёный инжир",12,36],["Виноград","Изюм",12,38]]}
const FRUIT=["Инжир","Виноград","Гранат","Финики","Миндаль","Изюм","Сушёный инжир","Дыни","Фисташки"]
const EXTRA=["Рыба","Молоко","Лук","Чеснок","Огурцы","Кунжут","Мёд"]
const SMALL=["Мёд","Вино","Финиковый сироп","Оливковое масло","Сливочное масло","Лук","Чеснок","Кунжут"]
const ABOUT={
	"barley":"Ячмень → очаг → каша, лепёшки и жареное зерно",
	"garden":"Бобовые → очаг → похлёбки. Овощи и кунжут → лавка",
	"trees":"Плоды → лавка, сушильный двор или давильня",
	"vine":"Виноград → лавка, давильня или сушильный двор",
	"olives":"Оливки → давильня → масло",
	"herd":"Молоко → лавка или сыроварня. Баранина → очаг",
	"hives":"Глиняные ульи → мёд → лавка",
	"fish":"Пристань → рыба → лавка",
	"cook":"Крупы, бобовые и мясо → готовые блюда",
	"milkroom":"Молоко → сыр, кислое молоко и масло",
	"press":"Оливки, виноград и финики → масло, вино и сироп",
	"dry":"Инжир и виноград → сухофрукты"}
var tab=0
var panel
var rows=[]
var source
var f:
	get: return source.get_ref()

func setup(h,food):
	source=weakref(food)
	panel=Label.new()
	h.add_child(panel)
	panel.position=Vector2(24,225)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("normal",h.rain89.label.get_theme_stylebox("normal"))
	panel.add_theme_color_override("font_color",Color("ffedcc"))
	panel.add_theme_font_size_override("font_size",16)
	panel.hide()

func menu(h,layout):
	source=weakref(h.rain89.net.food)
	for group in [HARVEST,RECIPES]:
		var row=HBoxContainer.new()
		layout.add_child(row)
		rows.append(row)
		row.alignment=BoxContainer.ALIGNMENT_CENTER
		for k in group:
			var btn=h.button(row," "+SITES[k]+" · "+str(COST[k])+" ",f.choose.bind(h,k))
			btn.tooltip_text=ABOUT[k]+"   ·   2×2\n"+f.yard.text_of(f.yard.SITES[k])
		row.hide()

func toggle():
	f.market.expanded=false
	tab=(tab+1)%4
	panel.visible=tab>0
	f.due=0.

func seed():
	for b in f.buildings.values():
		if not b.type in HARVEST: continue
		b.mature=true
		for name in HARVEST[b.type]:
			var a=HARVEST[b.type][name]
			if a[2]>=8: add(b,name,ceili(a[1]*.36),a[2])
	for b in f.buildings.values():
		if b.type=="dry": add(b,"Сушёный инжир",7,10)
		if b.type=="press": add(b,"Оливковое масло",12,10)
		if b.type=="milkroom": add(b,"Сыр",10,3)

func add(b,item,n,life):
	if n<=0: return
	if not b.lots.has(item): b.lots[item]={}
	var end=f.market.data.cycle+life
	b.lots[item][end]=b.lots[item].get(end,0)+n

func count_of(b,item):
	var n=0
	for q in b.lots.get(item,{}).values(): n+=q
	return n

func move(b,to,item,n):
	var dates=b.lots[item].keys()
	dates.sort()
	for date in dates:
		var q=mini(n,b.lots[item][date])
		b.lots[item][date]-=q
		if to!=null: add(to,item,q,date-f.market.data.cycle)
		n-=q
		if b.lots[item][date]==0: b.lots[item].erase(date)
		if n==0: break
	if not b.lots[item]: b.lots.erase(item)

func adjacent(id):
	var found=[]
	for other in f.buildings:
		if other==id: continue
		var b=f.buildings[other]
		if b.type not in SITES or not b.workers: continue
		var dist=Roads.nearest(f.routes[id],f.trade.dock(other))
		if dist>=0 and dist<=B.GOODS_REACH: found.append(Vector2i(dist,other))
	found.sort()
	return found

func expire(b):
	for item in b.lots.keys():
		for end in b.lots[item].keys():
			if end<=f.market.data.cycle:
				f.state.waste+=b.lots[item][end]
				b.lots[item].erase(end)
		if not b.lots[item]: b.lots.erase(item)

func harvest(h,b,id,m):
	b.age+=1
	var orchard=b.type in ["trees","vine","olives"]
	if not b.workers: return
	if orchard and not b.mature and b.age<{"trees":1,"vine":3,"olives":6}[b.type]: return
	b.mature=true
	var scale=1.
	if b.type in ["herd","garden"]:
		var water=f.supply(h,id)
		b.dry=water==null
		if water!=null: water.stock-=1.
		elif b.type=="herd": scale=.5
	if b.type not in ["herd","fish","hives"]:
		var rainfall=clampf(b.wet/maxf(.01,b.days*.6),.25,1.2)
		scale=.2+.8*rainfall
		if b.type=="garden" and not b.dry: scale=maxf(scale,.75)
	var advance={"barley":25,"garden":26,"trees":27,"vine":28,"olives":29}.get(b.type,-1)
	if advance>=0 and f.Edu.known(f,advance): scale*=1.15
	for item in HARVEST[b.type]:
		var a=HARVEST[b.type][item]
		if a[0]!=0 and a[0]!=m: continue
		var amount=mini(roundi(a[1]*scale),maxi(0,384-f.Industry.lots(b)))
		add(b,item,amount,a[2])
		if not b.has("harvest104"): b.harvest104=[]
		b.harvest104.append(item)
		b.made+=amount
		f.state.output[item]=f.state.output.get(item,0)+amount
	if m==12:
		b.wet=0.
		b.days=0.

func limit_for(r):
	if r[1] in ["Чечевичная похлёбка","Варёный нут","Гороховая похлёбка","Варёные бобы"]: return 2
	if r[1] in ["Каша","Лепёшка","Варёные бобы","Варёный нут","Жаркое","Чечевичная похлёбка","Гороховая похлёбка","Жареное зерно","Кислое молоко","Сливочное масло","Финиковый сироп"]: return 1
	return {"Оливковое масло":6,"Вино":5,"Изюм":10,"Сушёный инжир":14,"Сыр":3}.get(r[1],r[3])

func process_goods(id,b):
	if not b.workers or f.Orders.paused(b): return
	var need={}
	for r in RECIPES[b.type]:
		if f.Orders.manual(b):
			var amount=f.Orders.raw_need(f,b,r)
			if amount: need[r[0]]=amount
			continue
		need[r[0]]=need.get(r[0],0)+maxi(0,limit_for(r)-count_of(b,r[1])-f.Works.pending(b,r[1]))
	for pair in adjacent(id):
		var supplier=f.buildings[pair.y]
		if supplier.type not in HARVEST: continue
		for k in need:
			var n=mini(count_of(supplier,k),need[k])
			if n>0: f.haul.ask(id,pair.y,"raw",k,n)

func retail(h,id,shop):
	if not shop.workers: return
	var cycle=f.market.data.cycle
	var clients=f.trade.clients.get(id,[])
	var options={1:[],4:[],5:[]}
	for item in shop.lots:
		var cooked=item not in EXTRA and (item not in FRUIT or item in ["Сушёный инжир","Изюм"])
		options[1 if item in FRUIT else (5 if item in SMALL else 4)].append([shop,item,cooked])
	var queue=clients.duplicate()
	for j in cycle%maxi(1,queue.size()): queue.push_back(queue.pop_front())
	queue.sort_custom(func(a,b): return mini(f.houses[a].goods[1],f.houses[a].goods[4])*4-f.Industry.priority(f,a)<mini(f.houses[b].goods[1],f.houses[b].goods[4])*4-f.Industry.priority(f,b))
	for j in queue.size():
		var p=f.houses[queue[j]]
		for slot in [1,4,5]:
			if slot==5:
				if p.get("extra","")!="" or (p.uid+cycle)%3!=0: continue
			elif p.goods[slot]>=(4 if slot==1 and p.wear96.has("Корзина") else 2): continue
			if slot==1 and p.goods[1]>=2 and p.cash<f.market.gross(240): continue
			var choices=options[slot]
			for i in choices.size()*3:
				var a=choices[(cycle*5+j+i)%choices.size()]
				if i<choices.size() and a[1] not in ["Огурцы","Дыни","Инжир","Виноград"]: continue
				var item=a[1]
				if count_of(a[0],item)==0: continue
				if slot!=5 and item in p.plates[slot] and i<choices.size()*2: continue
				var buy="prepared95" if a[2] else "crop95"
				var sale="meal95" if a[2] else "fresh95"
				if p.cash<f.market.gross(f.market.PRICES[sale])+f.market.gross(40)*maxi(0,3-p.bread): continue
				if f.market.deal(p,shop,sale,1,true,item)!=1: continue
				move(shop,null,item,1)
				shop.counter[item]=shop.counter.get(item,0)+1
				if slot==5: p.extra=item
				else:
					p.goods[slot]+=1
					p.plates[slot].append(item)
					p.empty.erase(slot)
					if p.has("short101"): p.short101.erase(slot)
				p.joy=mini(100,p.joy+1)
				f.state.eaten[item]=f.state.eaten.get(item,0)+1
				break

func run_month(h,m,budget=null):
	f.state.waste=0
	for p in f.houses.values(): p.extra=""
	for b in f.buildings.values(): b.counter={}
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type!="shop": expire(b)
		if b.type in HARVEST: harvest(h,b,id,m)
	for id in f.buildings:
		var b=f.buildings[id]
		if budget and budget.due(): await budget.resume
		if b.type in RECIPES: process_goods(id,b)
	for id in f.trade.clients:
		if budget and budget.due(): await budget.resume
		var shop=f.buildings[id]
		retail(h,id,shop)
		expire(shop)
	for priority in [true,false]:
		for id in f.buildings:
			var b=f.buildings[id]
			if budget and budget.due(): await budget.resume
			var fresh=b.lots.has("Огурцы") or b.lots.has("Дыни")
			if fresh==priority and b.workers and b.type in SITES: f.haul.offer(id)

func at_table(p):
	var items=[]
	if p.bread>0: items.append("Хлеб")
	for k in [1,4]:
		if p.plates[k]: items.append(p.plates[k][0])
	return items

func stock_text(b):
	var lines=[]
	for name in b.lots:
		lines.append(name+" "+str(count_of(b,name)))
	return "  ·  ".join(lines) if lines else "Пусто"


func detail(b):
	var k=b.type
	var lines=[SITES[k]+"   ·   Работают %d/%d   ·   %d ₪"%[b.workers,2 if k=="fish" else 1,b.cash],ABOUT[k]]
	if not b.workers: lines.append("Нет работников или дороги")
	elif k in ["vine","trees","olives"] and not b.mature: lines.append("До зрелости %d мес."%maxi(0,{"trees":1,"vine":3,"olives":6}[k]-b.age))
	else: lines.append("Выпуск за месяц  %d"%b.made+("   ·   Нет воды" if b.dry else ""))
	var line=""
	for item in b.lots:
		if line.length()+item.length()>29:
			lines.append(line)
			line=""
		line+=item+" "+str(count_of(b,item))+"   "
	if line!="": lines.append(line)
	if not b.lots: lines.append("Пока нет запасов")
	return "\n".join(lines)

func refresh(h):
	if not tab: return
	var lines=["РАЦИОН    /    %d из 3    ·    8  к фермам"%tab]
	if tab==1:
		var full=0
		for p in f.houses.values():
			if at_table(p).size()==3: full+=1
		lines.append("Три вида еды   %d из %d семей"%[full,f.houses.size()])
		lines.append("Испорчено за месяц   %d"%f.state.waste)
		lines.append(" ")
		lines.append("ЗАКУПКИ СЕМЕЙ ЗА МЕСЯЦ")
		var totals={}
		for shop in f.buildings.values():
			if shop.type!="shop": continue
			for name in shop.counter:
				totals[name]=totals.get(name,0)+shop.counter[name]
		var entries=[]
		for name in totals: entries.append(name+" × "+str(totals[name]))
		var columns=3 if entries.size()>22 else 2
		for i in range(0,entries.size(),columns):
			lines.append("     •     ".join(entries.slice(i,i+columns)))
		if lines.size()==5: lines.append("Первая поставка в конце месяца")
		lines.append("Разных покупок помимо хлеба   %d видов"%f.state.eaten.size())
	elif tab==2:
		lines.append("ПУТЬ ПРОДУКТОВ")
		lines.append("Пшеница → мельница → мука → пекарня → хлеб")
		lines.append("Ячмень → каша, лепёшка, жареное зерно")
		lines.append("Огород → бобовые → похлёбки")
		lines.append("Лук, чеснок, огурцы, дыни, кунжут → лавка")
		lines.append("Овцы и козы → молоко → сыр и масло")
		lines.append("Отара → мясо → жаркое")
		lines.append("Роща → оливки → масло")
		lines.append("Виноград → изюм и вино")
		lines.append("Инжир → сушка   ·   Финики → сироп")
		lines.append("Свежая рыба → лавка")
		lines.append("Ульи → мёд   ·   Сад → плоды и орехи")
		lines.append("Лавка → семейный стол")
	else:
		lines.append("ИЗРАИЛЬ И ИУДЕЯ   ·   ЖЕЛЕЗНЫЙ ВЕК")
		lines.append("Зерно, вино и масло — основа рациона.")
		lines.append("Сушёные плоды брали с собой в дорогу.")
		lines.append("В Тель-Рехове нашли глиняные ульи.")
		lines.append("Рыбу привозили даже в Иерусалим.")
		lines.append(" ")
		lines.append("Втор 8:8   ·   1 Цар 25:18   ·   2 Цар 17:28–29")
		lines.append("О. Боровски   ·   Н. Макдональд   ·   Т. Франк")
		lines.append("Цены, сроки и порции условны.")
		lines.append("Библиография — в файле «Рацион.md».")
	lines.append(" ")
	lines.append("Кнопка «Рацион»   ·   "+("дальше" if tab<3 else "закрыть"))
	panel.text="\n".join(lines)
	panel.reset_size()
