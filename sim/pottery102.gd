extends RefCounted
const GOODS=["Кувшин","Посуда","Светильник","Сосуд"]
const PHASE=["Замес глины","Перенос к кругу","Формовка","Снятие с круга","Сушка","Загрузка печи","Обжиг","Остывание","Выгрузка и проверка"]
const ENDS=[2.5,4.,8.,10.,12.,14.,17.5,19.,21.]
const LOAD=2.4
static func init(b):
	b.bin96={}
	b.stores={}
	b.batch=""
	b.waiting="Ждём заказ"
	b.total102=0
	b.sent102=0
	b.clock102=0.
	b.queue102=""
	b.retry102=0.

static func phase(t):
	for i in ENDS.size():
		if t<ENDS[i]: return i
	return ENDS.size()-1

static func plan(f):
	var c=f.craft
	var order=c.MODE[f.state.get("order96",0)]
	var kinds=["Посуда","Кувшин","Светильник","Сосуд"]
	if order in kinds:
		kinds.erase(order)
		kinds.push_front(order)
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type!="pottery": continue
		if b.batch: c.stock[b.batch]=c.stock.get(b.batch,0)+c.BOOK[b.batch][1]
		if f.Orders.manual(b) or f.Orders.paused(b): continue
		b.queue102=""
		if b.workers<2 or id not in c.doors: continue
		for k in kinds:
			var n=c.BOOK[k][1]
			if c.stock.get(k,0)>=c.demand.get(k,0)+(n if order==k else 0): continue
			b.queue102=k
			c.stock[k]=c.stock.get(k,0)+n
			var inputs=c.BOOK[k][0].duplicate()
			inputs.erase("Глина")
			inputs["Дрова"]+=1
			c.order(id,b,inputs)
			break
		b.retry102=0.

static func tick(f,h,id,b,dt):
	b.clock102+=dt
	if b.has("loading102"): return
	if b.workers<2:
		b.waiting="Нужны дорога и два работника"
		return
	if not b.batch:
		if b.queue102 and f.Industry.quantity(b.bin96)+f.craft.BOOK[b.queue102][1]>f.Industry.capacity(b):
			b.waiting="Ждём вывоз партии"
			return
		if not b.queue102:
			b.waiting="Ждём заказ"
			return
		b.retry102-=dt
		if b.retry102>0.: return
		b.retry102=.8
		var water=f.supply(h,id)
		if water==null:
			b.waiting="Нет воды"
			return
		var rec=f.craft.BOOK[b.queue102][0]
		for k in ["Глина","Дрова"]:
			if b.stores.get(k,0)<rec[k]:
				b.waiting="Ждём · "+k
				return
		for k in ["Глина","Дрова"]: b.stores[k]-=rec[k]
		water.stock-=rec["Вода"]
		b.batch=b.queue102
		f.Orders.started(b,b.batch)
		b.queue102=""
		b.processing=0.
	b.waiting=""
	b.processing+=dt
	if b.processing<ENDS[-1]: return
	var k=b.batch
	var n=f.craft.BOOK[k][1]
	f.craft.add(b,k,n)
	if not f.state.has("made96"): f.state.made96={}
	f.state.made96[k]=f.state.made96.get(k,0)+n
	b.total102+=n
	b.made+=n
	b.processing=0.
	b.batch=""
	b.waiting="Партия готова"
	f.Orders.finish(f,id,b,b.get("job121",0))
	if k=="Посуда":
		preload("res://sim/stock107.gd").plan(f,k)
		return
	var buyers=f.buildings.keys()
	buyers.sort_custom(func(x,y):return f.Roads.nearest(f.routes[id],f.trade.dock(x))<f.Roads.nearest(f.routes[id],f.trade.dock(y)))
	for buyer in buyers:
		var a=f.buildings[buyer]
		if not a.workers or a.type!=("granary" if k=="Сосуд" else "shop"): continue
		if a.type=="granary" and a.get("jar96",0)>0: continue
		var need=(1 if k=="Сосуд" else 8)-a.get("stores",{}).get(k,0)
		if f.haul.ask(buyer,id,"craft",k,mini(n,need)): break

static func status(b):
	if b.has("loading102"): return "Погрузка · "+b.loading102.k
	if b.waiting: return b.waiting
	return "%s   ·   %s   %d%%"%[b.batch,PHASE[phase(b.processing)],int(100*b.processing/ENDS[-1])]

static func report(b):
	var shelf=[]
	for k in GOODS:
		if b.bin96.get(k,0): shelf.append(k+" × "+str(b.bin96[k]))
	return "ГОНЧАРНАЯ МАСТЕРСКАЯ   ·   %d/2\n%s\nГлина %d   ·   Дрова %d   ·   Касса %d\nНа полке · %s\nВыпуск %d   ·   Отгружено %d"%[b.workers,status(b),b.stores.get("Глина",0),b.stores.get("Дрова",0),b.cash,"   ".join(shelf) if shelf else "—",b.total102,b.sent102]

