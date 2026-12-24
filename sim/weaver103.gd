extends RefCounted
const Pottery=preload("res://sim/pottery102.gd")
const Book=preload("res://sim/craft96.gd")
const GOODS=["Ткань","Накидка","Фитиль","Пряжа"]
const PHASE=["Сортировка руна","Промывка","Сушка","Расчёсывание","Прядение","Сматывание пряжи","Заправка основы","Ткачество","Снятие полотна","Складывание","Обвязка и перенос"]
const ENDS=[1.6,3.6,5.2,7.5,10.5,12.,14.,19.,20.5,22.,24.]
static func duration(k):
	return 14. if k=="Пряжа" else 17. if k=="Фитиль" else 27. if k=="Накидка" else 24.

static func phase(t,k):
	if t>=12.:
		if k=="Пряжа": return 10
		if k=="Фитиль": return 11 if t<15. else 10
		if k=="Накидка" and t>=20.5:
			if t<23.5: return 12
			t-=3.
	for i in ENDS.size():
		if t<ENDS[i]: return i
	return 10

static func init(b):
	Pottery.init(b)
	b.spools=0
	b.bolts=0
	b.yarn103=0

static func yield_count(k):
	return Book.BOOK["Ткань"][1] if k=="Накидка" else Book.BOOK[k][1]

static func plan(f):
	var c=f.craft
	var order=c.MODE[f.state.get("order96",0)]
	var kinds=GOODS.duplicate()
	if order in kinds:
		kinds.erase(order)
		kinds.push_front(order)
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type!="weaver": continue
		if b.batch: c.stock[b.batch]=c.stock.get(b.batch,0)+yield_count(b.batch)
		if f.Orders.manual(b) or f.Orders.paused(b): continue
		b.queue102=""
		if b.workers<2 or id not in c.doors: continue
		for k in kinds:
			var n=yield_count(k)
			var target=c.demand.get(k,0)+(n if order==k else 0)
			if c.stock.get(k,0)>=target: continue
			b.queue102=k
			c.stock[k]=c.stock.get(k,0)+n
			var q=c.order(id,b,Book.BOOK["Пряжа"][0])
			if q.error and not b.batch: b.waiting=q.error
			break

static func record(f,k,n):
	if not f.state.has("made96"): f.state.made96={}
	f.state.made96[k]=f.state.made96.get(k,0)+n

static func finish(f,id,b,k,n):
	f.craft.add(b,k,n)
	b.total102+=n
	b.made+=n
	if k=="Пряжа": return
	if k=="Ткань":
		preload("res://sim/stock107.gd").plan(f,k)
		return
	var buyers=f.buildings.keys()
	buyers.sort_custom(func(x,y):return f.Roads.nearest(f.routes[id],f.trade.dock(x))<f.Roads.nearest(f.routes[id],f.trade.dock(y)))
	for buyer in buyers:
		var a=f.buildings[buyer]
		if a.type!="shop" or not a.workers: continue
		var need=8-a.get("stores",{}).get(k,0)
		if f.haul.ask(buyer,id,"craft",k,mini(need,n)): break

static func tick(f,h,id,b,dt):
	if b.has("loading102"): return
	if b.workers<2:
		b.waiting="Нужны дорога и два работника"
		return
	if not b.batch:
		if b.queue102 and f.Industry.quantity(b.bin96)+yield_count(b.queue102)>f.Industry.capacity(b):
			b.waiting="Ждём вывоз партии"
			return
		if not b.queue102:
			b.waiting="Ждём заказ"
			return
		var rec=Book.BOOK["Пряжа"][0]
		if b.stores.get("Руно",0)<rec["Руно"]:
			b.waiting="Ждём руно"
			return
		var water=f.supply(h,id)
		if water==null:
			b.waiting="Нет воды"
			return
		water.stock-=rec["Вода"]
		b.stores["Руно"]-=rec["Руно"]
		b.batch=b.queue102
		f.Orders.started(b,b.batch)
		b.queue102=""
		b.processing=0.
	b.waiting=""
	var k=b.batch
	var before=b.processing
	b.processing+=dt
	if before<12. and b.processing>=12.:
		b.spools=yield_count("Пряжа")
		b.yarn103+=b.spools
		record(f,"Пряжа",b.spools)
	if k in ["Ткань","Накидка"] and before<20.5 and b.processing>=20.5:
		b.spools-=Book.BOOK["Ткань"][0]["Пряжа"]
		b.bolts=yield_count("Ткань")
		record(f,"Ткань",b.bolts)
	if b.processing<duration(k): return
	if k=="Накидка":
		var n=b.bolts/Book.BOOK[k][0]["Ткань"]
		record(f,k,n)
		finish(f,id,b,k,n)
	elif k=="Фитиль":
		b.spools-=Book.BOOK[k][0]["Пряжа"]
		record(f,k,yield_count(k))
		finish(f,id,b,k,yield_count(k))
	elif k=="Ткань": finish(f,id,b,k,b.bolts)
	if b.spools: finish(f,id,b,"Пряжа",b.spools)
	b.spools=0
	b.bolts=0
	b.processing=0.
	b.batch=""
	b.waiting="Партия готова"
	f.Orders.finish(f,id,b,b.get("job121",0))

static func status(b):
	if b.has("loading102"): return "Погрузка · "+b.loading102.k
	if b.waiting: return b.waiting
	if not b.batch: return "Ожидаем руно"
	var i=phase(b.processing,b.batch)
	var name=["Скручивание фитилей","Пошив накидок"][i-11] if i>=11 else PHASE[i]
	return "%s   ·   %s   %d%%"%[b.batch,name,int(100*b.processing/duration(b.batch))]

static func report(b):
	var shelf=[]
	for k in GOODS:
		if b.bin96.get(k,0): shelf.append(k+" × "+str(b.bin96[k]))
	return "ТКАЦКАЯ МАСТЕРСКАЯ   ·   %d/2\n%s\nРуно %d   ·   Мотков в работе %d   ·   Касса %d\nНа полке · %s\nВыпуск %d   ·   Отгружено %d"%[b.workers,status(b),b.stores.get("Руно",0),b.spools,b.cash,"   ".join(shelf) if shelf else "—",b.total102,b.sent102]

