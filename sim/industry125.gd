extends RefCounted
const Geo=preload("res://sim/geology107.gd")
const MINERALS=["Глина","Соль","Песок","Камень","Руда","Известняк","Базальт","Гипсовый камень","Охра","Золотая руда","Серебряная руда"]
const DRINKS=["Вино","Оливковое масло"]
const SPEC=["Все товары","Продукты","Утварь","Одежда и ткани","Мебель и роскошь"]
const DISTRICTS=["Северо-запад","Северо-восток","Юго-запад","Юго-восток"]
const SHIP="Торговое судно"
const BUILD={"royal125":"Царское хранилище","plaza125":"Рыночная площадь"}
static func district(f,id):
	var c=f.cell_of(id)
	return int(c.x>=24)+2*int(c.y>=24)

static func priority(f,id):
	return f.state.get("district125",[1,1,1,1])[district(f,id)]

static func category(k):
	if k in ["Ткань","Холст","Туника","Накидка","Пурпурная одежда","Сандалии","Покрывало"]: return 3
	if k in ["Ложе","Мебель","Драгоценности","Резная кость","Циновка"]: return 4
	return 2

# The central bakery counter and the produce stall open together.
const FEES=[0,0,100,150,240]
const LEVELS=[0,0,3,4,5]
const COUNTS=[0,0,3,4,4]

static func progress126(f,i):
	var n=0
	for level in f.host.get_ref().homes.plots.values():
		if level>=LEVELS[i]: n+=1
	return n

static func expand126(f,id,i):
	var b=f.buildings.get(id)
	if not b or not b.get("plaza125",false) or i not in [2,3,4] or i in b.stalls126: return false
	if progress126(f,i)<COUNTS[i] or not f.market.charge(FEES[i]): return false
	b.stalls126.append(i)
	f.models[id].show_stalls(b.stalls126)
	f.trade.pending=true
	f.due=0.
	return true

static func accepts(b,group):
	if b.has("stalls126"): return group in b.stalls126
	return b.get("spec125",0) in [0,group]

static func quantity(dict):
	var n=0
	for v in dict.values(): n+=v
	return n

static func lots(b):
	var n=0
	for dates in b.lots.values(): n+=quantity(dates)
	return n

static func capacity(b):
	if b.type=="shop": return 16+8*b.stalls126.size() if b.has("stalls126") else 24
	if b.type in ["pottery","weaver","claybank","iron125","cut125","sand","salt"]: return 12
	if b.type=="ship125": return 1
	return 24

static func room(f,id,kind,k):
	var b=f.buildings[id]
	var space=0
	if kind=="food":
		if not accepts(b,1) and k!="Оливковое масло": return 0
		space=capacity(b)*2-lots(b)
	elif kind=="raw":
		space=48-lots(b)
		for q in b.get("queue104",[]): space-=q[1]
	else:
		if b.type=="shop" and k!="Упряжь" and not accepts(b,category(k)): return 0
		space=(capacity(b) if b.type=="shop" else 24)-quantity(b.get("stores",{}))
	for t in f.haul.fleet:
		if t.id==id and t.kind==kind: space-=quantity(t.load if t.back else t.want)
	return maxi(0,space)

static func stock(f,b,k):
	if k in DRINKS: return f.diet.count_of(b,k)
	return b.bin96.get(k,0)

# [accept, minimum, maximum]. The minimum remains available for local demand.
static func rule(b,k):
	return b.get("rules125",{}).get(k,[not b.get("royal125",false),0,32])

static func allowed(f,id,k):
	var b=f.buildings[id]
	var r=rule(b,k)
	if not r[0] or b.get("drain119",false): return 0
	var n=r[2]-stock(f,b,k)
	for t in f.haul.fleet:
		if t.id==id and t.kind in ["deposit","transfer123","relay125","drink125"]:
			n-=(t.load if t.back else t.want).get(k,0)
	return maxi(0,mini(f.Warehouse.free_space(f,id),n))

static func reserve(b,k):
	if not b.get("royal125",false) or b.get("release125",false): return 0
	return b.bin96.get(k,0)

static func vein(f,id,k):
	var type=f.buildings[id].type
	if type=="iron125": type="forge"
	var p=f.cell_of(id)
	var best=INF
	var origin=Vector2i(p.x/6,p.y/6)
	for a in Geo.VEINS.get(type,[]):
		var q=Vector2i(a[0],a[1])
		var d=(Vector2(p)+Vector2(.5,.5)).distance_to(Vector2(q))
		if d<best:
			best=d
			origin=q
	return k+str(origin)

static func remaining(f,id,k):
	return f.state.get("ores125",{}).get(vein(f,id,k),600)

static func extract(f,h,id,k,n):
	if k in MINERALS:
		var left=remaining(f,id,k)
		if left<n: return "Месторождение исчерпано"
		if not f.state.has("ores125"): f.state.ores125={}
		f.state.ores125[vein(f,id,k)]=left-n
	if k=="Бревно":
		var best=-1
		var distance=121.
		for i in h.trees:
			var d=f.cell_of(i).distance_squared_to(f.cell_of(id))
			if d>=distance or not h.clearing.eligible(i) or f.has_road(f.cell_of(i)): continue
			distance=d
			best=i
		if best<0: return "Нет деревьев поблизости"
		h.clearing.set_cleared(best,true)
		if not f.state.has("forest125"): f.state.forest125={}
		f.state.forest125[best]=f.market.data.cycle+24
	return ""

static func grow(f,h):
	var forest=f.state.get("forest125",{})
	for i in forest.keys():
		if forest[i]>f.market.data.cycle: continue
		forest.erase(i)
		if i not in h.clearing.cleared or i in f.occupied or i in f.street.cells or i in h.homes.taken or i in h.homes.life.reserved or i in h.rain89.net.occupied: continue
		if h.m.level(i)>=2 or i in h.m.bridges or not h.w.is_free(f.cell_of(i)): continue
		if h.m.jobs.any(func(job):return job[0]==i) or h.m.lines.any(func(line):return i in line.path): continue
		h.clearing.set_cleared(i,false)

static func demand(f,k):
	var n=f.craft.demand.get(k,0)
	for asks in f.state.get("needs120",{}).values(): n+=asks.get(k,0)
	for b in f.buildings.values():
		if b.type in f.Foreign.TYPES and b.enabled and f.market.ledger.d.mode: n+=b.rules.get(k,0)
		if b.type=="warehouse": n+=maxi(0,rule(b,k)[1]-stock(f,b,k))
	return n

static func priority_score(f,b,k):
	var held=b.bin96.get(k,0)
	return (20 if k==b.mode104 else 0)+mini(10,demand(f,k))-held

static func intake(f,id):
	var b=f.buildings[id]
	var first=f.Works.JOBS[b.type][0]
	var line="Выпуск %d/%d · Сырьё %d/24"%[quantity(b.bin96),capacity(b),quantity(b.stores)]
	if first in MINERALS: line+="\nВ месторождении · %d"%remaining(f,id,first)
	if first==SHIP: line+="\nВыкуп судна · %d ₪ и резерв казны 300 ₪"%f.market.gross(f.craft.price(SHIP))
	if first=="Бревно": line+="\nВосстановление леса · 24 мес."
	return line

static func ship(f,id):
	var b=f.buildings[id]
	var port=f.Foreign.find(f,"seaport")
	if port<0 or not b.bin96.get(SHIP,0): return
	var p=f.buildings[port]
	if p.get("ships125",0)>=3 or f.host.get_ref().port.closed81: return
	var cost=f.market.gross(f.craft.price(SHIP))
	if f.market.data.treasury<cost+300: return
	var wallet={cash=cost}
	f.market.data.treasury-=cost
	f.market.deal(wallet,b,"build97",1,true,SHIP,f.craft.price(SHIP))
	f.market.data.treasury+=wallet.cash
	b.bin96[SHIP]-=1
	b.sent102+=1
	p.ships125=p.get("ships125",0)+1

static func launch(f,t,k,n):
	t.path.reverse()
	t.pos=f.host.get_ref().ground(f.index_of(t.path[0]))
	t.load[k]=n
	t.back=true

static func relay(f,src,dst,k,n):
	var a=f.buildings[src]
	n=mini(6,mini(n,allowed(f,dst,k)))
	n=mini(n,preload("res://sim/stock107.gd").free_stock(f,src,k))
	if n<=0: return false
	var owners=f.Warehouse.owners(a,k)
	var sum=0
	for lot in owners: sum+=lot[2]
	if sum<n: return false
	n=f.haul.ask(dst,src,"relay125",k,n)
	if not n: return false
	var t=f.haul.fleet.back()
	t.owners125=[]
	var left=n
	while left>0:
		var lot=owners[0]
		var count=mini(left,lot[2])
		t.owners125.append([lot[0],lot[1],count])
		left-=count
		lot[2]-=count
		if not lot[2]: owners.pop_front()
	a.bin96[k]-=n
	a.sent102+=n
	launch(f,t,k,n)
	return true

static func balance(f,stores):
	for dst in stores:
		var b=f.buildings[dst]
		if f.Warehouse.busy(f,dst)>=b.workers or not f.Warehouse.free_space(f,dst): continue
		for src in stores:
			var a=f.buildings[src]
			if dst==src or f.Warehouse.busy(f,src)>=a.workers: continue
			for k in f.Warehouse.contents(a)+a.lots.keys():
				var r=rule(a,k)
				var to=rule(b,k)
				if not to[0]: continue
				var level=stock(f,b,k)
				var gap=to[1]-level
				var spare=stock(f,a,k)-r[1]
				if a.get("drain119",false) or not r[0]:
					gap=to[2]-level
					spare=stock(f,a,k)
				elif stock(f,a,k)>r[2]:
					gap=to[2]-level
					spare=stock(f,a,k)-r[2]
				if gap<=0 or spare<=0: continue
				if k in DRINKS:
					if a.get("royal125",false) and not a.get("release125",false): continue
					var n=mini(6,mini(allowed(f,dst,k),mini(spare,gap)))
					for trip in f.haul.fleet:
						if trip.target==src and not trip.back: n-=trip.want.get(k,0)
					n=f.haul.ask(dst,src,"drink125",k,n)
					if not n: continue
					var t=f.haul.fleet.back()
					t.lots={}
					f.diet.move(a,t,k,n)
					a.sent102+=n
					launch(f,t,k,n)
					return
				if relay(f,src,dst,k,mini(spare,gap)): return

static func store_drinks(f,stores):
	for dst in stores:
		var b=f.buildings[dst]
		if f.Warehouse.busy(f,dst)>=b.workers: continue
		for k in DRINKS:
			var space=allowed(f,dst,k)
			if space<=0: continue
			for id in f.buildings:
				var a=f.buildings[id]
				if a.type!="press" or not a.workers: continue
				var n=f.diet.count_of(a,k)-1
				for cart in f.haul.fleet:
					if cart.target==id and not cart.back: n-=cart.want.get(k,0)
				n=mini(space,mini(n,6))
				var cost=f.market.gross(f.market.PRICES.prepared95)
				n=mini(n,int(maxi(0,f.market.data.treasury-300)/cost))
				if n<=0: continue
				n=f.haul.ask(dst,id,"drink125",k,n)
				if not n: continue
				var t=f.haul.fleet.back()
				var buyer={cash=n*cost}
				f.market.data.treasury-=buyer.cash
				f.market.deal(buyer,a,"prepared95",n,true,k)
				t.lots={}
				f.diet.move(a,t,k,n)
				launch(f,t,k,n)
				return

static func tick(f,dt):
	if dt<=0: return
	f.state.domestic125=f.state.get("domestic125",0.)-dt
	if f.state.domestic125>0: return
	f.state.domestic125=1.6
	var stores=[]
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type=="warehouse" and b.workers:
			stores.append(id)
			if not b.get("royal125",false) or b.get("release125",false): f.haul.offer(id)
		if b.type=="ship125": ship(f,id)
	stores.sort_custom(func(a,b):return priority(f,a)>priority(f,b))
	balance(f,stores)
	store_drinks(f,stores)
static func migrate(f):
	for b in f.buildings.values():
		if b.get("plaza125",false) and not b.has("stalls126"):
			b.stalls126=[1,2,3,4]
	if f.state.get("format125",false): return
	f.state.format125=true
	for b in f.buildings.values():
		for old in ["Вяленая рыба","Улов"]:
			if old not in b.lots: continue
			if not b.lots.has("Рыба"): b.lots["Рыба"]={}
			for date in b.lots[old]:
				b.lots["Рыба"][date]=b.lots["Рыба"].get(date,0)+b.lots[old][date]
			b.lots.erase(old)
		if b.type=="dry":
			for q in b.get("queue104",[]).duplicate():
				if q[0]=="Вяленая рыба":
					b.queue104.erase(q)
					f.diet.add(b,"Рыба",q[1],1)
			if b.has("orders121"): b.orders121=b.orders121.filter(func(o):return o.item!="Вяленая рыба")
	for t in f.haul.fleet:
		for old in ["Улов","Вяленая рыба"]:
			if not t.want.has(old): continue
			for attrs in [t.want,t.load,t.get("lots",{})]:
				if old in attrs:
					attrs["Рыба"]=attrs[old]
					attrs.erase(old)
			if t.kind=="raw":
				t.kind="food"
				if not t.back: t.want["Рыба"]=0
