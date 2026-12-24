extends RefCounted
const Stock=preload("res://sim/stock107.gd")
const ITEM="Глина"
const CAP=32
const LOAD=6

static func busy(f,id):
	var count=0
	for t in f.haul.fleet:
		if t.kind=="transfer123" and is_store(f,id): continue
		if t.id==id or t.target==id: count+=1
	return count

static func inbound(f,id):
	var n=0
	for t in f.haul.fleet:
		if t.id==id and t.kind in ["deposit","transfer123","relay125","drink125"]:
			for qty in (t.load if t.back else t.want).values(): n+=qty
	return n

static func free_space(f,id):
	return maxi(0,CAP-total(f.buildings[id])-inbound(f,id))

static func distance(f,a,b):
	if a not in f.routes: return -1
	var d=f.Roads.nearest(f.routes[a],f.trade.dock(b))
	return d if d<=f.craft.reach107(a,b) else -1

static func dispatch(f,orders,pits):
	var depots=[]
	var clients=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type=="warehouse" and b.workers: depots.append(id)
		if b.type in f.Clay.CLIENTS and not f.Orders.paused(b) and b.workers>=(2 if b.type=="pottery" else 1): clients.append(id)
	if not depots: return
	# Direct cargo and its reservations are already visible here.
	for q in orders:
		var buyer=f.buildings[q.id]
		if Stock.incoming(f,q.id,ITEM)>0: continue
		var best=-1
		var length=9999
		for id in depots:
			var depot=f.buildings[id]
			if busy(f,id)>=depot.workers or Stock.free_stock(f,id,ITEM)<=0: continue
			var d=distance(f,q.id,id)
			if d>=0 and d<length:
				length=d
				best=id
		if best<0: continue
		var qty=mini(q.qty,int(buyer.cash/f.market.gross(f.craft.price(ITEM))))
		if f.haul.ask(q.id,best,"craft",ITEM,qty):
			buyer.clay_age=0
			buyer.clay_wait=""
	# A pit may store only surplus after all its reachable customers are covered.
	for pit in pits:
		var free=Stock.free_stock(f,pit,ITEM)
		if free<=0: continue
		var needed=false
		for id in clients:
			var b=f.buildings[id]
			if b.stores.get(ITEM,0)+Stock.incoming(f,id,ITEM)>=f.Clay.limit(f,b): continue
			if distance(f,id,pit)>=0:
				needed=true
				break
		if needed: continue
		var best=-1
		var length=9999
		for id in depots:
			var b=f.buildings[id]
			if b.get("drain119",false) or busy(f,id)>=b.workers: continue
			if f.Industry.allowed(f,id,ITEM)==0: continue
			var d=distance(f,id,pit)
			if d>=0 and d<length:
				best=id
				length=d
		if best>=0:
			var space=free_space(f,best)
			f.haul.ask(best,pit,"deposit",ITEM,mini(space,mini(LOAD,free)))

	gather(f,depots)

# Only the non-food recipe books and explicitly named by-products may enter.
static func eligible(f,k):
	if k=="Торговое судно": return false
	return k in f.craft.BOOK or k in f.Works.EXTRA or k in ["Солома","Шкура","Руно","Пурпур"]

static func total(b):
	var n=0
	for qty in b.bin96.values(): n+=qty
	if b.type=="warehouse":
		for dates in b.lots.values():
			for qty in dates.values(): n+=qty
	return n

static func contents(b):
	var keys=[]
	for k in b.bin96:
		if b.bin96[k]>0: keys.append(k)
	keys.sort()
	return keys

static func owners(b,k):
	if k==ITEM: return b.owners119
	if not b.has("lots120"): b.lots120={}
	if not b.lots120.has(k): b.lots120[k]=[]
	return b.lots120[k]

static func is_store(f,id):
	return id in f.buildings and f.buildings[id].type=="warehouse"

static func rank(f,id,other):
	return f.craft.routes[id][f.craft.doors[other]]+(100000 if is_store(f,other) else 0)

# Retain the next input batch in vertically integrated workshops.
static func keep(f,b,k):
	var n=0
	if b.get("type","") in f.Works.JOBS:
		for product in f.Works.JOBS[b.type]:
			var r=f.Works.recipe(f.craft,product)
			n=maxi(n,r[0].get(k,0))
	if b.has("uid"):
		var fam=f.host.get_ref().homes.life.families.get(f.cell_of(b.home120)) if b.has("home120") else null
		if fam:
			for product in f.craft.JOBS.get(fam.job,[]):
				n=maxi(n,f.craft.BOOK[product][0].get(k,0))
	return maxi(0,n-b.get("stores",{}).get(k,0))

static func request(f,id,k,level):
	if not eligible(f,k) or k==ITEM: return
	var buyer=f.haul.account(id)
	if not buyer: return
	if buyer.has("stalls126") and k!="Упряжь" and not f.Industry.accepts(buyer,f.Industry.category(k)): return
	if not f.state.has("needs120"): f.state.needs120={}
	if not f.state.needs120.has(id): f.state.needs120[id]={}
	var needs=f.state.needs120[id]
	needs[k]=maxi(needs.get(k,0),level)

static func shortfall(f,id,k,level):
	var b=f.haul.account(id)
	if not b: return 0
	var held=b.get("stores",{}).get(k,0)+Stock.incoming(f,id,k)
	if b.has("bin96"): held+=Stock.free_stock(f,id,k)
	return maxi(0,level-held)

static func route_orders(f):
	var pending={}
	# Резервы меняются после заказа, физический запас до отправки остаётся на месте.
	var suppliers={}
	for other in f.craft.sources:
		var source=f.haul.account(other)
		if not source or (source.has("workers") and not source.workers): continue
		for k in source.get("bin96",{}):
			if source.bin96[k]<=0: continue
			if not suppliers.has(k): suppliers[k]=[]
			suppliers[k].append(other)
	for id in f.state.get("needs120",{}):
		var a=f.haul.account(id)
		if not a or (a.has("workers") and not a.workers): continue
		var needs=f.state.needs120[id]
		for k in needs:
			var need=shortfall(f,id,k,needs[k])
			if need<=0: continue
			if not pending.has(k): pending[k]=[]
			pending[k].append(id)
			if Stock.incoming(f,id,k)>0: continue
			var reserve=1400 if a.get("type","")=="shop" else f.market.gross(40)*maxi(0,3-a.bread) if a.has("uid") else 0
			need=mini(need,int(maxi(0,a.cash-reserve)/f.market.gross(f.craft.price(k))))
			if need<=0: continue
			var best=-1
			var length=INF
			for other in suppliers.get(k,[]):
				if other==id or not f.craft.can_reach(id,other): continue
				var source=f.haul.account(other)
				if Stock.free_stock(f,other,k)<=0: continue
				if is_store(f,other) and busy(f,other)>=source.workers: continue
				var dist=rank(f,id,other)
				if dist<length:
					length=dist
					best=other
			if best>=0: f.haul.ask(id,best,"craft",k,mini(need,LOAD))
	return pending

static func gather(f,depots):
	if not f.craft.sources: return
	var pending=route_orders(f)
	var sources=f.craft.sources
	for id in depots:
		var depot=f.buildings[id]
		if depot.get("drain119",false) or busy(f,id)>=depot.workers: continue
		var space=free_space(f,id)
		if space<=0: continue
		var start=depot.get("cursor120",0)
		for i in sources.size():
			var index=(start+i)%sources.size()
			var other=sources[index]
			var b=f.haul.account(other)
			if not b or is_store(f,other) or not b.has("bin96") or (b.has("workers") and not b.workers): continue
			if not f.craft.can_reach(id,other): continue
			if f.haul.fleet.any(func(t):return t.kind=="deposit" and t.target==other and not t.back): continue
			var keys=contents(b)
			var chosen=""
			var qty=0
			for k in keys:
				if k==ITEM or not eligible(f,k) or not f.Industry.allowed(f,id,k): continue
				if k in pending and pending[k].any(func(client):return client!=other and f.craft.can_reach(client,other)): continue
				if (k in f.yard.MATERIALS or k in f.yard.SPECIAL) and f.yard.gap(k)>0: continue
				var free=Stock.free_stock(f,other,k)-keep(f,b,k)
				if free<=0: continue
				if chosen=="" or depot.bin96.get(k,0)<depot.bin96.get(chosen,0):
					chosen=k
					qty=mini(space,mini(LOAD,free))
			if qty and f.haul.ask(id,other,"deposit",chosen,qty):
				depot.cursor120=index+1
				break

static func take(f,t,depot,source):
	if depot.type!="warehouse" or not depot.workers or source.get("type","")=="warehouse": return
	var k=t.want.keys()[0]
	if not eligible(f,k): return
	var available=source.bin96.get(k,0)-keep(f,source,k)
	var n=mini(t.want[k],mini(available,CAP-total(depot)))
	if n<=0: return
	f.craft.add(source,k,-n)
	t.load[k]=n

static func receive(f,t,depot):
	var k=t.load.keys()[0]
	var n=t.load[k]
	f.craft.add(depot,k,n)
	depot.received+=n
	owners(depot,k).append([t.target,t.vendor,n])
	var pit=f.buildings.get(t.target)
	if k==ITEM and pit and pit.get("unit100",-1)==t.vendor:
		pit.last_clay118="Склад %s × %d"%[f.cell_of(t.id),n]

# Settlement is deferred until collection. Each lot keeps its original seller.
static func sell(f,buyer,depot,k,qty,city):
	var loaded=0
	var lots=owners(depot,k)
	var price=f.craft.price(k)
	while loaded<qty and lots:
		var lot=lots[0]
		var seller=f.haul.account(lot[0])
		if not seller or seller.get("unit100",-1)!=lot[1]: seller=depot
		var n=mini(qty-loaded,lot[2])
		var before=seller.cash
		if not is_same(buyer,seller):
			n=f.market.deal(buyer,seller,"build97" if city else "craft96",n,city,k,price)
			if seller.has("uid"): seller.sold96=seller.get("sold96",0)+n
		if n<=0: break
		if lot[0]==-123:
			f.market.data.treasury+=seller.cash-before
			seller.cash=before
		loaded+=n
		lot[2]-=n
		if lot[2]==0: lots.pop_front()
	f.craft.add(depot,k,-loaded)
	return loaded

static func protected_site(f,id):
	if (is_store(f,id) or f.buildings[id].type in f.Foreign.TYPES) and total(f.buildings[id])>0: return true
	for t in f.haul.fleet:
		if t.kind in ["transfer123","relay125","drink125"] and id in [t.id,t.target]: return true
		if t.kind=="home122" and t.target==id: return true
		if t.id==id and (t.kind in ["city","deposit"] or t.get("warehouse119",false) or t.load.has(ITEM)): return true
		if t.target==id and is_store(f,id): return true
	return false

static func report(f,id):
	var b=f.buildings[id]
	var held=total(b)
	var pending=inbound(f,id)
	var status="Приём и выдача"
	if b.get("drain119",false): status="Только выдача"
	elif held+pending>=CAP: status="Нет свободных мест"
	if not b.workers: status="Нужны дорога и кладовщик"
	if held>CAP: status="Сверх лимита · %d ед. · приём остановлен"%(held-CAP)
	var keys=contents(b)
	var lines=["ГОРОДСКОЙ СКЛАД   ·   %d/2"%b.workers,status,
		"Занято %d / %d   ·   Свободно мест %d"%[held,CAP,free_space(f,id)],
		"Ожидаем %d   ·   Видов товаров %d"%[pending,keys.size()],
		"Принято %d   ·   Отгружено %d"%[b.received,b.sent102]]
	var page=mini(f.roster.page120,maxi(0,(keys.size()-1)/6))
	if keys.size()>6: lines.append("Запасы   ·   %d из %d"%[page+1,ceili(keys.size()/6.)])
	for drink in b.lots: lines.append(drink+" × "+str(f.diet.count_of(b,drink)))
	for k in keys.slice(page*6,page*6+6):
		var reserved=b.bin96[k]-Stock.free_stock(f,id,k)
		lines.append("%s   × %d"%[k,b.bin96[k]]+("   ·   бронь %d"%reserved if reserved else ""))
	for t in f.haul.fleet:
		if t.target!=id and t.id!=id: continue
		var items=t.load if t.back else t.want
		for k in items:
			var other=t.target if t.id==id else t.id
			var site=f.haul.account(other)
			var label=f.names.get(site.get("type",""),"Дом") if site else "Участок"
			lines.append(("← " if t.id==id else "→ ")+label+" "+str(f.cell_of(other)))
			lines.append("%s × %d · %s"%[k,items[k],"Нет пути" if t.blocked else "В пути" if t.back else "Заказ"])
	return "\n".join(lines)
