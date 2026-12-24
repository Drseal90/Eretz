extends RefCounted
const Stock=preload("res://sim/stock107.gd")
const BASIC=["Посуда","Ткань"]
const HOUSE=["Кувшин","Корзина","Светильник","Фитиль"]
const TEXTILES=["Ткань","Накидка","Туника","Пурпурная одежда","Холст"]

static func reserve(f,p,k):
	var bread=f.market.gross(40)*maxi(0,3-p.bread)
	return bread+(1000 if k in f.Works.WEAR else 0)

static func life(f,k):
	if k in f.Works.WEAR: return f.Works.WEAR[k]
	return f.craft.BOOK[k][3]

static func return_goods(f,t):
	var s=f.buildings.get(t.target)
	if not s or s.get("unit100",-1)!=t.vendor: return
	for k in t.load: s.stores[k]=s.stores.get(k,0)+t.load[k]

static func receive(f,t,p):
	var shop=f.buildings.get(t.target)
	if not shop or shop.get("unit100",-1)!=t.vendor: return
	var k=t.load.keys()[0]
	var price=t.price122
	if p.cash<reserve(f,p,k)+f.market.gross(price) or not f.market.deal(p,shop,"craft96",1,true,k,price):
		return_goods(f,t)
		p.wait96="Недостаточно денег · "+k
		return
	var old=p.wear96.get(k,0)
	p.wear96[k]=old+life(f,k)
	if k in TEXTILES: p.goods[0]=1
	if k=="Посуда": p.goods[3]=1
	for i in [0,3]:
		if p.goods[i]:
			p.missing96[i]=0
			p.empty.erase(i)
	var family=f.host.get_ref().homes.life.families[f.cell_of(t.id)]
	family.stock=mini(5,family.stock+1)
	if k=="Посуда" and family.pots.size()<2: family.pots.append({source=f.cell_of(t.target),pattern=posmod(t.target,3)})
	if k in f.Works.WEAR: p.joy=mini(100,p.joy+2)
	shop.counter[k]=shop.counter.get(k,0)+1
	f.state.sales96[k]=f.state.sales96.get(k,0)+1
	f.market.ledger.d.served+=1
	p.last122=k
	p.wait96=""
	f.state.receipts122=f.state.get("receipts122",0)+1

static func send(f,home,shop,k):
	var p=f.houses[home]
	var s=f.buildings[shop]
	if s.get("stores",{}).get(k,0)<1: return false
	var price=f.craft.price(k)+10
	if p.cash<reserve(f,p,k)+f.market.gross(price):
		p.wait96="Не хватает денег · "+k
		return false
	if not f.haul.ask(home,shop,"home122",k,1): return false
	# A loaded retail cart starts at the shop and travels to the front door.
	var t=f.haul.fleet.back()
	t.path.reverse()
	t.pos=f.host.get_ref().ground(f.index_of(t.path[0]))
	t.load[k]=1
	t.back=true
	t.price122=price
	s.stores[k]-=1
	f.market.ledger.d.orders+=1
	p.wait96="Везут · "+k
	return true

static func plan(f):
	var on_way={}
	var trips={}
	for t in f.haul.fleet:
		if t.kind=="home122":
			on_way[t.id]=true
			trips[t.target]=trips.get(t.target,0)+1
	var ids=f.houses.keys()
	if ids.is_empty(): return
	for i in f.state.get("receipts122",0)%ids.size(): ids.push_back(ids.pop_front())
	ids.sort_custom(func(a,b):return f.craft.urgency(a)*4+f.Industry.priority(f,a)>f.craft.urgency(b)*4+f.Industry.priority(f,b))
	for home in ids:
		if home in on_way: continue
		var p=f.houses[home]
		var shops=[]
		for id in f.trade.clients:
			if id in f.buildings and home in f.trade.clients[id] and f.buildings[id].workers: shops.append(id)
		if shops.is_empty():
			p.wait96="Нет доступной лавки"
			continue
		var door=f.haul.door(home)
		if not door: continue
		shops.sort_custom(func(a,b):return f.routes[a][door[0]]<f.routes[b][door[0]])
		var needs=[]
		for threshold in [0,1,2]:
			for k in BASIC:
				if Stock.due(p,k)==threshold: needs.append(k)
		if p.goods[0] and p.goods[3] and p.bread:
			for k in HOUSE+f.Works.WEAR.keys():
				if k in p.wear96 or (k=="Фитиль" and not p.wear96.has("Светильник")): continue
				needs.append(k)
		p.wait96=""
		for item in needs:
			var sent=false
			var options=["Ткань","Накидка"] if item=="Ткань" else [item]
			for shop in shops:
				if trips.get(shop,0)>=(10 if f.buildings[shop].get("plaza125",false) else 6): continue
				for k in options:
					if send(f,home,shop,k):
						sent=true
						trips[shop]=trips.get(shop,0)+1
						break
				if sent: break
			if sent: break
			if item in BASIC and Stock.due(p,item)==0 and not p.wait96: p.wait96="Ждём в лавке · "+item

static func tick(f,dt):
	if dt<=0 or not f.state.has("sales96"): return
	f.state.timer122=f.state.get("timer122",0.)-dt
	if f.state.timer122>0.: return
	f.state.timer122=1.5
	plan(f)
	if f.yard.data.auto_buy and f.craft.sources: f.yard.procure(f.craft,false)
