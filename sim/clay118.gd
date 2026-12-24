extends RefCounted
const Stock=preload("res://sim/stock107.gd")
const ITEM="Глина"
const CAP=12
const CLIENTS=["pottery","kilns"]

static func batch(f,b):
	var key="Кирпич" if b.type=="kilns" else b.queue102 if b.queue102 else b.batch if b.batch else "Посуда"
	return f.craft.BOOK[key][0][ITEM]

static func limit(f,b):
	return maxi(6,2*batch(f,b))

# First supply one working batch to each buyer. Refill buffers only afterwards.
static func dispatch(f,dt):
	if dt<=0: return
	f.state.clay_timer=f.state.get("clay_timer",0.)-dt
	if f.state.clay_timer>0.: return
	f.state.clay_timer=.75
	var pits=[]
	var active=0
	var orders=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type=="claybank" and b.workers:
			active+=1
			if Stock.free_stock(f,id,ITEM)>0: pits.append(id)
		if b.type not in CLIENTS or f.Orders.paused(b): continue
		var held=b.stores.get(ITEM,0)
		var incoming=Stock.incoming(f,id,ITEM)
		var gap=limit(f,b)-held-incoming
		if gap<=0:
			b.clay_wait=""
			b.clay_age=0
			continue
		if b.workers<(2 if b.type=="pottery" else 1) or id not in f.routes:
			b.clay_wait="Нужны работники и дорога"
			continue
		if incoming>0:
			b.clay_wait=""
			continue
		if b.cash<f.market.gross(f.craft.price(ITEM)):
			b.clay_wait="Не хватает денег на глину"
			continue
		b.clay_age=b.get("clay_age",0)+1
		var urgent=held<batch(f,b)
		orders.append({id=id,qty=mini(6,gap),urgent=urgent,age=b.clay_age})
		b.clay_wait="Ожидаем добычу"
	for q in orders:
		if not active: f.buildings[q.id].clay_wait="Нет работающего карьера"
		var best=999999
		for pit in pits:
			var dist=f.Roads.nearest(f.routes[q.id],f.trade.dock(pit))
			if dist>=0 and dist<=f.craft.reach107(q.id,pit) and dist<best:
				best=dist
				q.pit=pit
		q.dist=best
		if not q.has("pit") and pits: f.buildings[q.id].clay_wait="Нет доступного пути к карьеру"
	orders.sort_custom(func(a,b):
		if a.urgent!=b.urgent: return a.urgent
		if a.age!=b.age: return a.age>b.age
		if a.dist!=b.dist: return a.dist<b.dist
		return a.id<b.id)
	for phase in 2:
		for q in orders:
			if not q.has("pit"): continue
			var b=f.buildings[q.id]
			var goal=q.qty
			if phase==0:
				if not q.urgent: continue
				goal=mini(goal,batch(f,b)-b.stores.get(ITEM,0))
			goal=mini(goal,int(b.cash/f.market.gross(f.craft.price(ITEM))))
			# ask deducts previous reservations, including those made in phase zero.
			if f.haul.ask(q.id,q.pit,"craft",ITEM,goal)>0:
				b.clay_wait=""
				b.clay_age=0

	f.Warehouse.dispatch(f,orders,pits)

static func report(f,id):
	var b=f.buildings[id]
	var lines=[]
	if b.type=="claybank":
		var stock=b.bin96.get(ITEM,0)
		lines.append("Глина · %d/%d   Свободно %d   Партия 6"%[stock,CAP,Stock.free_stock(f,id,ITEM)])
		for t in f.haul.fleet:
			if t.target!=id or t.id not in f.buildings or t.kind not in ["craft","deposit"]: continue
			var n=(t.load if t.back else t.want).get(ITEM,0)
			if not n: continue
			var to="Склад" if t.kind=="deposit" else "Гончарная" if f.buildings[t.id].type=="pottery" else "Кирпичный двор"
			var status="Нет пути" if t.blocked else "В пути" if t.back else "Бронь"
			lines.append("%s %s · %s × %d"%[to,f.cell_of(t.id),status,n])
		if lines.size()==1: lines.append("Накоплен запас · ждём вывоз" if stock+6>CAP else "Активных рейсов нет")
		if b.has("last_clay118"): lines.append("Доставлено → "+b.last_clay118)
	elif b.type in CLIENTS:
		var incoming=Stock.incoming(f,id,ITEM)
		lines.append("Глина · запас %d/%d   Заказано %d   Получено %d"%[b.stores.get(ITEM,0),limit(f,b),incoming,b.get("clay_received",0)])
		for t in f.haul.fleet:
			if t.id==id and t.want.has(ITEM) and t.target in f.buildings:
				lines.append(("Со склада " if f.buildings[t.target].type=="warehouse" else "Из карьера ")+str(f.cell_of(t.target)))
		if not incoming and b.get("clay_wait",""): lines.append(b.clay_wait)
	return "\n".join(lines)
