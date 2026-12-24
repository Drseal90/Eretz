extends RefCounted
const BASIC=["Посуда","Ткань"]
static func due(p,k):
	if k=="Посуда": return p.wear96.get(k,0)
	var life=0
	for item in ["Ткань","Накидка","Холст","Туника","Пурпурная одежда"]:
		life=maxi(life,p.wear96.get(item,0))
	return life

static func incoming(f,shop,k):
	var n=0
	for t in f.haul.fleet:
		if t.id==shop and t.kind=="craft":
			n+=(t.load if t.back else t.want).get(k,0)
	return n

static func free_stock(f,id,k):
	var source=f.craft.sources_account(id)
	var n=source.get("bin96",{}).get(k,0)-f.Industry.reserve(source,k)
	if n<=0: return 0
	for t in f.haul.fleet:
		if t.target==id and not t.back: n-=t.want.get(k,0)
	return maxi(0,n)

static func plan(f,k):
	var orders=[]
	for shop in f.trade.clients:
		var clients=f.trade.clients[shop]
		var b=f.buildings[shop]
		if not b.workers or not clients: continue
		var held=b.get("stores",{}).get(k,0)+incoming(f,shop,k)
		if k=="Ткань": held+=b.get("stores",{}).get("Накидка",0)+incoming(f,shop,"Накидка")
		var soon=0
		var need=0
		for home in clients:
			var months=due(f.houses[home],k)
			if months<=1: soon+=1
			if months<=3: need+=1
		var goal=maxi(need,ceili(clients.size()/(3. if k=="Посуда" else 6.)))
		if goal>held: f.Warehouse.request(f,shop,k,goal-(held-b.get("stores",{}).get(k,0)-incoming(f,shop,k)))
		if goal>held: orders.append([shop,goal-held,float(soon-held)/clients.size()])
	orders.sort_custom(func(a,b):return a[2]>b[2])
	for row in orders:
		var shop=row[0]
		var c=f.craft
		var sources=c.sources.filter(func(id):return c.can_reach(shop,id) and free_stock(f,id,k)>0)
		sources.sort_custom(func(a,b):return f.Warehouse.rank(f,shop,a)<f.Warehouse.rank(f,shop,b))
		for id in sources:
			var n=mini(row[1],free_stock(f,id,k))
			if n<1: break
			row[1]-=f.haul.ask(shop,id,"craft",k,n+incoming(f,shop,k))
