extends RefCounted
const Roads=preload("res://sim/roads.gd")
# Вход, выход, оптовая цена, ресурс в месяцах
const BOOK={
 "Посуда":[{"Глина":3,"Дрова":1,"Вода":1},4,50,6],
 "Кувшин":[{"Глина":2,"Дрова":1,"Вода":1},3,20,12],
 "Сосуд":[{"Глина":4,"Дрова":2,"Вода":1},2,40,36],
 "Светильник":[{"Глина":1,"Дрова":1,"Вода":1},6,10,24],
 "Пряжа":[{"Руно":4,"Вода":1},4,20,0],
 "Ткань":[{"Пряжа":4},2,110,12],
 "Накидка":[{"Ткань":1},1,120,18],
 "Фитиль":[{"Пряжа":1},8,10,4],
 "Дрова":[{"Дерево":1},4,10,0],
 "Корзина":[{"Стебли":2},2,20,12],
 "Кирпич":[{"Глина":3,"Солома":1,"Вода":1},6,10,0],
 "Известь":[{"Известняк":3,"Дрова":3},2,40,0]}
const JOBS={0:["Ткань","Фитиль","Пряжа","Накидка"],1:["Дрова"],3:["Посуда","Кувшин","Светильник","Сосуд","Кирпич","Известь"],4:["Корзина"]}
const MODE=["По спросу","Посуда","Сосуд","Светильник","Кувшин","Ткань","Накидка","Фитиль","Корзина","Дрова","Пряжа","Кирпич","Известь"]
var ref
var f:
	get: return ref.get_ref()
var page=0
var panel
var priority
var doors={}
var routes={}
var sources=[]
var stock={}
var demand={}
func setup(h,food):
	ref=weakref(food)
	panel=Label.new()
	h.add_child(panel)
	panel.position=Vector2(20,205)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("normal",h.rain89.label.get_theme_stylebox("normal"))
	panel.add_theme_color_override("font_color",Color("ffedcc"))
	panel.add_theme_font_size_override("font_size",16)
	panel.hide()

func toggle():
	f.market.expanded=false
	page=(page+1)%(4+ceili(f.Works.EXTRA.size()/14.))
	if page: f.diet.tab=0; f.diet.panel.hide()
	refresh()

func switch_mode():
	f.state.order96=(f.state.get("order96",0)+1)%MODE.size()
	refresh()

func init_home(p):
	if p.has("wear96"): return
	p.wear96={"Ткань":4+p.uid%9,"Посуда":3+p.uid%4}
	p.goods[0]=1
	p.goods[3]=1
	p.bin96={}
	p.cost=0
	p.missing96={0:0,3:0}
	p.lit=false
	p.work96="Ожидает начала месяца"
	p.wait96=""

func age_home(p):
	var w=p.wear96
	p.lit=false
	for k in w.keys():
		if k=="Фитиль": continue
		w[k]-=1
		if w[k]<=0: w.erase(k)
	p.goods[0]=int(w.has("Ткань") or w.has("Накидка") or w.has("Холст") or w.has("Туника") or w.has("Пурпурная одежда"))
	p.goods[3]=int(w.has("Посуда"))
	for slot in [0,3]:
		p.missing96[slot]=0 if p.goods[slot] else p.missing96[slot]+1

func available(a,k):
	return a.bin96.get(k,0)

func add(a,k,n):
	a.bin96[k]=available(a,k)+n

func price(k):
	if k in f.Works.EXTRA: return f.Works.EXTRA[k][2]
	if k=="Пурпур": return 60
	return f.market.ledger.quote(k,BOOK[k][2] if k in BOOK else 10)

func reach107(id,other):
	for site in [id,other]:
		if site in f.buildings and f.buildings[site].type in f.Works.MINES: return 48
	return 30

func can_reach(id,other):
	var d=routes[id][doors[other]]
	return d>=0 and d<=reach107(id,other)

func order(id,b,inputs,reserve=0):
	if not b.has("stores"): b.stores={}
	var items=[]
	var ranked=sources.duplicate()
	ranked.sort_custom(func(a,b): return routes[id][doors[a]]<routes[id][doors[b]])
	var error=""
	for k in inputs:
		if k=="Вода": continue
		var n=inputs[k]
		var own=mini(n,preload("res://sim/stock107.gd").free_stock(f,id,k)) if id in sources else mini(n,b.get("bin96",{}).get(k,0))
		if own: items.append([k,own,true])
		n-=own
		var local=mini(n,b.stores.get(k,0))
		if local: items.append([k,local,false])
		n-=local
		if n<=0: continue
		error="Ждём · "+k
		if b.cash<reserve+f.market.gross(price(k)):
			error="Мало денег"
			continue
		for other in ranked:
			if other==id or not can_reach(id,other): continue
			var qty=preload("res://sim/stock107.gd").free_stock(f,other,k)
			if qty<=0: continue
			f.haul.ask(id,other,"craft",k,mini(qty,n))
			break
		f.market.ledger.miss(k,n)
	return {"error":error,"items":items}

func sources_account(id):
	return f.houses[id] if id in f.houses else f.buildings[id]

func collect(b,q):
	for a in q.items:
		if a[2]:
			add(b,a[0],-a[1])
			stock[a[0]]=stock.get(a[0],0)-a[1]
		else: b.stores[a[0]]-=a[1]

func make(h,id,k):
	var p=f.houses[id]
	var recipe=BOOK[k]
	var water=null
	if "Вода" in recipe[0]:
		var site=h.rain89.net.water.choose(h,[f.cell_of(doors[id])],recipe[0]["Вода"])
		water=h.homes.life.shared89.basins.get(site)
		if water==null: return "Нет воды"
	var q=order(id,p,recipe[0],f.market.gross(40)*maxi(0,3-p.bread))
	if q.error: return q.error
	collect(p,q)
	if water!=null: water.stock-=recipe[0]["Вода"]
	p.next96={k:recipe[1]}
	stock[k]=stock.get(k,0)+recipe[1]
	p.work96=k+" × "+str(recipe[1])
	return ""

func gather(p):
	var choices={"Дерево":4,"Стебли":4}
	var pick=""
	var score=0.
	for k in choices:
		var target={"Глина":12,"Дерево":8,"Стебли":8,"Камень":6,"Известняк":6}[k]
		var v=1.-float(stock.get(k,0))/target
		if v>0 and f.yard.gap(k)>0: v+=0.25
		if v>score: pick=k; score=v
	if pick:
		p.next96={pick:choices[pick]}
		stock[pick]=stock.get(pick,0)+choices[pick]
		p.work96=pick+" × "+str(choices[pick])

func produce(h,id,fam):
	var p=f.houses[id]
	if p.civil112.size()>=p.people-p.degree.count(0):
		p.work96="Нет мастера со средним образованием"
		return
	p.work96="Запас достаточен"
	if fam.closed or fam.age<2 or id not in doors:
		p.work96="Двор закрыт или нет дороги"
		return
	if fam.job==2:
		gather(p)
		return
	var options=JOBS.get(fam.job,[]).duplicate()
	var first=MODE[f.state.get("order96",0)]
	if first in options:
		options.erase(first)
		options.push_front(first)
	var error=""
	for k in options:
		if stock.get(k,0)>=demand.get(k,0)+(BOOK[k][1] if k==first else 0): continue
		var why=make(h,id,k)
		if why=="": return
		if not error: error=why
	if error: p.work96=error

func retail(id,p,k):
	var shop=f.buildings[id]
	var cost=price(k)+10
	var reserve=f.market.gross(40)*maxi(0,3-p.bread)
	if p.cash<reserve+f.market.gross(cost): return "Мало денег"
	var q=order(id,shop,{k:1},1400)
	if q.error: return q.error
	collect(shop,q)
	f.market.deal(p,shop,"craft96",1,true,k,cost)
	p.wear96[k]=BOOK[k][3]
	if k in ["Ткань","Накидка"]: p.goods[0]=1
	if k=="Посуда": p.goods[3]=1
	for slot in [0,3]:
		if p.goods[slot]:
			p.missing96[slot]=0
			p.empty.erase(slot)
	shop.counter[k]=shop.counter.get(k,0)+1
	f.state.sales96[k]=f.state.sales96.get(k,0)+1
	return ""

func light(id,p):
	if p.lit or not p.wear96.has("Светильник") or not p.wear96.has("Фитиль"): return
	var shop=f.buildings[id]
	var oil="Оливковое масло"
	if p.cash<f.market.gross(30)+f.market.gross(40)*maxi(0,3-p.bread) or shop.cash<1400+f.market.gross(20): return
	if f.diet.count_of(shop,oil)>0:
		f.diet.move(shop,null,oil,1)
		f.market.deal(p,shop,"meal95",1,true,"Масло для света")
		p.wear96["Фитиль"]-=1
		if not p.wear96["Фитиль"]: p.wear96.erase("Фитиль")
		p.lit=true
		p.joy=mini(100,p.joy+1)
		f.state.lights96+=1
		return

func distribute(h,ids):
	# Разные лавки видят один и тот же остаток. Оплата и передача проходят вместе.
	for k in ["Посуда","Ткань","Кувшин","Корзина","Светильник","Фитиль"]:
		for home in ids:
			var p=f.houses[home]
			if k in p.wear96 or (k=="Ткань" and p.goods[0]): continue
			if k=="Фитиль" and not "Светильник" in p.wear96: continue
			if k not in ["Ткань","Посуда"] and (not p.goods[0] or not p.goods[3]): continue
			f.market.ledger.d.orders+=1
			var error="Нет лавки"
			for id in f.trade.clients:
				if home not in f.trade.clients[id] or not f.buildings[id].workers: continue
				var item=k
				if k=="Ткань" and (stock.get("Накидка",0)>0 or f.buildings[id].get("stores",{}).get("Накидка",0)>0): item="Накидка"
				error=retail(id,p,item)
				if error and item!=k: error=retail(id,p,k)
				if error=="": 
					f.market.ledger.d.served+=1
					var fam=h.homes.life.families[f.cell_of(home)]
					fam.stock=mini(5,fam.stock+1)
					if k=="Посуда" and fam.pots.size()<2: fam.pots.append({source=f.cell_of(id),pattern=posmod(id,3)})
					break
			if error and not p.wait96: p.wait96=k+" · "+error
	for id in f.trade.clients:
		if not f.buildings[id].workers: continue
		for home in f.trade.clients[id]: light(id,f.houses[home])
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type!="granary" or not b.workers: continue
		b.jar96=maxi(0,b.get("jar96",0)-1)
		if b.jar96: continue
		var q=order(id,b,{"Сосуд":1})
		if not q.error:
			collect(b,q)
			b.jar96=36
			f.state.sales96["Сосуд"]=f.state.sales96.get("Сосуд",0)+1

func run_month(h,m):
	doors.clear()
	routes.clear()
	sources.clear()
	stock={}
	if not f.state.has("sales96"):
		f.state.sales96={}
		if not f.state.has("made96"): f.state.made96={}
		f.state.lights96=0
	var ids=f.houses.keys()
	for j in f.market.data.cycle%maxi(1,ids.size()): ids.push_back(ids.pop_front())
	for id in ids:
		var p=f.houses[id]
		init_home(p)
		age_home(p)
		p.wait96=""
		p.sold96=0
		var door=h.homes.life.entrance(f.cell_of(id))
		if not f.has_road(door): continue
		doors[id]=f.index_of(door)
		routes[id]=Roads.distances(f,PackedInt32Array([doors[id]]))
		sources.append(id)
	for id in f.buildings:
		var b=f.buildings[id]
		routes[id]=f.routes[id]
		if b.type not in f.Works.SITES and b.type not in ["herd","field","pottery","weaver"] or not b.workers: continue
		var dock=f.trade.dock(id)
		if dock.is_empty(): continue
		if not b.has("bin96"): b.bin96={}
		if b.type=="herd" and b.made>0: add(b,"Шкура",1 if b.dry else 2)
		if b.type=="herd" and m==4:
			add(b,"Руно",32 if not b.dry else 16)
			if not b.has("harvest104"): b.harvest104=[]
			b.harvest104.append("Руно")
		doors[id]=dock[0]
		sources.append(id)
	for id in sources:
		var b=sources_account(id)
		for k in b.bin96: stock[k]=stock.get(k,0)+b.bin96[k]
	ids.sort_custom(func(a,b): return urgency(a)>urgency(b))
	distribute(h,ids)
	for item in ["Ткань","Посуда"]: preload("res://sim/stock107.gd").plan(f,item)
	if f.market.ledger.d.focus==2: f.yard.procure(self)
	demand={"Пряжа":8,"Дрова":12,"Посуда":maxi(4,ceili(ids.size()/3.)),"Ткань":maxi(2,ceili(ids.size()/6.)),"Накидка":1,"Фитиль":4,"Кувшин":2,"Светильник":2,"Корзина":2,"Сосуд":0,"Кирпич":maxi(6,f.yard.gap("Кирпич")),"Известь":maxi(2,f.yard.gap("Известь"))}
	for b in f.buildings.values():
		if b.type=="granary" and not b.get("jar96",0): demand["Сосуд"]+=1
	for p in f.houses.values():
		for k in ["Посуда","Ткань","Кувшин","Светильник","Корзина"]:
			if k=="Ткань" and p.wear96.has("Накидка"): continue
			if p.wear96.get(k,0)<=3: demand[k]+=1
		if p.wear96.get("Фитиль",0)==0: demand["Фитиль"]+=1
	f.Pottery.plan(f)
	f.Weaver.plan(f)
	f.Works.plan(f)
	for id in ids: produce(h,id,h.homes.life.families[f.cell_of(id)])
	if f.market.ledger.d.focus!=2: f.yard.procure(self)
	for id in ids:
		var p=f.houses[id]
		for k in p.get("next96",{}):
			var n=p.next96[k]
			add(p,k,n)
			f.state.made96[k]=f.state.made96.get(k,0)+n
		p.erase("next96")
	for shop in f.trade.clients:
		var a=f.buildings[shop]
		if not a.workers: continue
		var nearby=sources.duplicate()
		nearby.sort_custom(func(x,y): return routes[shop][doors[x]]<routes[shop][doors[y]])
		for k in ["Накидка","Кувшин","Корзина","Светильник","Фитиль"]:
			var need=mini(8,demand.get(k,0)+1)-a.get("stores",{}).get(k,0)
			for other in nearby:
				if need<=0: break
				var qty=available(sources_account(other),k)
				if qty>0 and can_reach(shop,other):
					f.haul.ask(shop,other,"craft",k,mini(qty,need))
					break
	for item in ["Ткань","Посуда"]: preload("res://sim/stock107.gd").plan(f,item)
	caravan_step()
	for id in ids:
		var p=f.houses[id]
		var fam=h.homes.life.families[f.cell_of(id)]
		fam.goods=0
		for n in p.bin96.values(): fam.goods+=n
		fam.sales+=p.sold96
		fam.note=p.work96
		if p.goods[0] and p.goods[3]: fam.stock=maxi(3,fam.stock)
	f.allocate_storage()
	refresh()

func caravan_step():
	f.market.ledger.caravan(self)

func urgency(id):
	var p=f.houses[id]
	return maxi(p.missing96[0],p.missing96[3])

func detail(p):
	init_home(p)
	var w=p.wear96
	var a="Накидка" if "Накидка" in w else "Ткань"
	var lines=["%s %d  ·  Посуда %d  ·  Кувшин %d мес."%[a,w.get(a,0),w.get("Посуда",0),w.get("Кувшин",0)],
	"Корзина %d  ·  Лампа %d  ·  Фитиль %d  ·  %s"%[w.get("Корзина",0),w.get("Светильник",0),w.get("Фитиль",0),"Свет" if p.lit else "Темно"],
	"Двор · "+p.work96]
	var bins=[]
	for k in p.bin96:
		if p.bin96[k]: bins.append(k+" "+str(p.bin96[k]))
	if bins: lines.append("На продажу · "+" · ".join(bins))
	var extra=[]
	for k in f.Works.WEAR:
		if k in w: extra.append(k+" "+str(w[k]))
	for i in range(0,extra.size(),2): lines.append(" · ".join(extra.slice(i,i+2)))
	if p.wait96: lines.append(p.wait96)
	return "\n".join(lines)

func refresh():
	if not panel: return
	if f.diet.tab: page=0
	panel.visible=page!=0
	priority.visible=page!=0
	if not page: return
	priority.text=" Сначала · "+MODE[f.state.get("order96",0)]+" "
	var lines=["ТОВАРЫ    /    %d из %d    ·    месяц %d"%[page,3+ceili(f.Works.EXTRA.size()/14.),f.market.data.cycle+1]]
	if page==1:
		lines.append("Изделие          Выпуск  /  Передано  /  У мастеров")
		for k in BOOK:
			var n=0
			for p in f.houses.values(): n+=p.get("bin96",{}).get(k,0)
			for b in f.buildings.values(): n+=b.get("bin96",{}).get(k,0)
			lines.append("%s    ·    %d   /   %d   /   %d"%[k,f.state.get("made96",{}).get(k,0),f.state.get("sales96",{}).get(k,0),n])
		lines.append("Выпуск и передачи конечным покупателям с начала игры")
		var raw=[]
		for k in ["Глина","Дерево","Стебли","Руно","Солома","Известняк"]:
			var n=0
			for p in f.houses.values(): n+=p.get("bin96",{}).get(k,0)
			for b in f.buildings.values(): n+=b.get("bin96",{}).get(k,0)
			raw.append(k+" "+str(n))
		lines.append("  ·  ".join(raw))
		lines.append("Заправок маслом · "+str(f.state.get("lights96",0)))
	elif page>=4:
		lines.append("Дворы · выпуск / передано покупателям / на складе")
		for k in f.Works.EXTRA.keys().slice((page-4)*14,(page-3)*14):
			lines.append("%s    ·    %d   /   %d   /   %d"%[k,f.state.get("made96",{}).get(k,0),f.state.get("sales96",{}).get(k,0),f.market.ledger.listing(k)])
		lines.append("F6 · переход к двору и выбор приоритета")
	elif page==2:
		lines.append("Дом    ·    Работа двора за месяц    ·    Свет")
		for id in f.houses:
			var p=f.houses[id]
			lines.append("%s    %s    %s"%[f.cell_of(id),p.get("work96","—"),"Свет" if p.get("lit",false) else ""])
		lines.append("Выберите дом для проверки срока службы вещей")
	else:
		for k in BOOK:
			var a=[]
			for x in BOOK[k][0]: a.append(x+" × "+str(BOOK[k][0][x]))
			lines.append(" + ".join(a)+" → "+k+" × "+str(BOOK[k][1]))
		lines.append("Стрижка в апреле. Заказы идут через лавку.")
		lines.append("«Сначала» меняет приоритет до следующего выбора.")
	lines.append("Товары  ·  "+("дальше" if page<3+ceili(f.Works.EXTRA.size()/14.) else "закрыть"))
	panel.text="\n".join(lines)
	panel.reset_size()
