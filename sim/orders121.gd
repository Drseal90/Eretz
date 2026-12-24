extends RefCounted
const Stock=preload("res://sim/stock107.gd")
const LIMIT=6

static func products(f,b):
	if b.type in f.Works.SITES: return f.Works.JOBS[b.type]
	if b.type=="pottery": return f.Pottery.GOODS
	if b.type=="weaver": return f.Weaver.GOODS
	if b.type=="quern": return ["Мука"]
	if b.type=="bakery": return ["Хлеб"]
	if b.type in f.Diet.RECIPES: return f.Diet.RECIPES[b.type].map(func(r):return r[1])
	return []

static func recipe(f,b,k):
	if b.type=="quern": return [{"Пшеница":1},1]
	if b.type=="bakery": return [{"Мука":1},1]
	if b.type=="weaver": return [f.craft.BOOK["Пряжа"][0],f.Weaver.yield_count(k)]
	if b.type in f.Diet.RECIPES:
		for r in f.Diet.RECIPES[b.type]:
			if r[1]==k: return [{r[0]:1},1]
	return f.Works.recipe(f.craft,k)

static func manual(b):
	return not b.get("orders121",[]).is_empty()

static func paused(b):
	return b.get("pause121",false)

static func reset_plan(f,id,b):
	b.retry121=0.
	if b.has("retry104"): b.retry104=0.
	if b.has("queue102"): b.queue102=""
	if f.state.has("needs120"): f.state.needs120.erase(id)
	f.due=0.

static func add(f,id,k,count):
	var b=f.buildings[id]
	if k not in products(f,b) or count<1 or count>99: return false
	if not b.has("orders121"): b.orders121=[]
	if b.orders121.size()>=LIMIT: return false
	b.seq121=b.get("seq121",0)+1
	b.orders121.append({serial=b.seq121,item=k,goal=count,done=0})
	if b.orders121.size()==1: reset_plan(f,id,b)
	return true

static func change(f,id,index,step):
	var b=f.buildings[id]
	var orders=b.get("orders121",[])
	if index<0 or index>=orders.size(): return
	var dst=index+step
	if step and (dst<0 or dst>=orders.size()): return
	var row=orders.pop_at(index)
	if step: orders.insert(dst,row)
	if index==0 or dst==0: reset_plan(f,id,b)
	f.due=0.

static func toggle(f,id):
	var b=f.buildings[id]
	b.pause121=not paused(b)
	b.retry121=0.
	if paused(b) and f.state.has("needs120"): f.state.needs120.erase(id)
	f.due=0.

# Credit only the order which started the batch, even if the player moved or removed it.
static func started(b,k):
	b.job121=0
	if manual(b) and b.orders121[0].item==k: b.job121=b.orders121[0].serial

static func finish(f,id,b,serial,n=1):
	if not serial: return
	for i in b.get("orders121",[]).size():
		var o=b.orders121[i]
		if o.serial!=serial: continue
		o.done+=n
		if o.done>=o.goal:
			b.last121="%s × %d"%[o.item,o.goal*recipe(f,b,o.item)[1]]
			b.orders121.remove_at(i)
			if i==0: reset_plan(f,id,b)
		f.due=0.
		return

static func available(f,id,b,k):
	return b.get("stores",{}).get(k,0)+Stock.free_stock(f,id,k)

# A multi-stage yard prepares its own intermediates before the requested product.
static func stage(f,id,b,k):
	for x in recipe(f,b,k)[0]:
		if x in f.Works.JOBS[b.type] and available(f,id,b,x)<recipe(f,b,k)[0][x]:
			return stage(f,id,b,x)
	return k

static func prepare(f,id,b,dt):
	if not manual(b) or paused(b) or not b.workers: return
	b.retry121=b.get("retry121",0.)-dt
	if b.retry121>0.: return
	b.retry121=1.
	var o=b.orders121[0]
	var k=o.item
	if b.type in f.Diet.RECIPES:
		f.diet.process_goods(id,b)
		return
	if b.type in ["quern","bakery"]: return
	if b.get("batch",""): return
	if b.type in f.Works.SITES: k=stage(f,id,b,k)
	else: b.queue102=k
	var inputs=recipe(f,b,k)[0]
	for x in inputs:
		if x in ["Вода","Глина"]: continue
		if b.type in f.Works.SITES and x in f.Works.JOBS[b.type]: continue
		var need=inputs[x]
		f.Warehouse.request(f,id,x,need)
		var gap=need-available(f,id,b,x)
		if gap<=0 or Stock.incoming(f,id,x)>0: continue
		if b.cash<f.market.gross(f.craft.price(x)): continue
		var best=-1
		var score=INF
		for other in f.buildings.keys()+f.houses.keys():
			if id==other: continue
			var source=f.haul.account(other)
			if source.has("workers") and not source.workers: continue
			if not source.get("bin96",{}).get(x,0) or Stock.free_stock(f,other,x)<=0: continue
			var d=f.Roads.nearest(f.routes[id],f.haul.door(other))
			if d<0 or d>f.craft.reach107(id,other): continue
			if f.Warehouse.is_store(f,other): d+=100000
			if d<score:
				best=other
				score=d
		if best>=0: f.haul.ask(id,best,"craft",x,gap)

static func raw_need(f,b,r):
	if not manual(b): return 0
	var o=b.orders121[0]
	if o.item!=r[1]: return 0
	# Never commit an entire food order in advance. Only started portions survive a cancellation.
	if b.get("queue104",[]): return 0
	return 1 if o.done<o.goal else 0

static func status(f,id,b):
	if paused(b): return "Производство приостановлено"
	if not b.workers or (b.type in ["pottery","weaver"] and b.workers<2): return "Нужны работники и дорога"
	if b.has("loading102"): return "Погрузка · "+b.loading102.k
	if b.type in f.Diet.RECIPES: return f.Works.kitchen_status(b)
	if b.type in ["quern","bakery"]:
		if b.stock>=80: return "Нет места для выпуска"
		return "В работе · сырья %d"%b.raw if b.raw else "Ожидание сырья"
	if b.batch:
		if b.type=="pottery": return f.Pottery.status(b)
		if b.type=="weaver": return f.Weaver.status(b)
		return f.Works.status(b)
	if manual(b):
		var k=b.orders121[0].item
		if b.type in f.Works.SITES:
			k=stage(f,id,b,k)
			if f.roster.batch_info(f,id,k).full: return "Нужен вывоз · "+k
		var r=recipe(f,b,k)
		for x in r[0]:
			if x=="Вода":
				if f.supply(f.host.get_ref(),id,r[0][x])==null: return "Нужна вода"
				continue
			var gap=r[0][x]-available(f,id,b,x)
			if gap>0:
				var transit=Stock.incoming(f,id,x)
				if transit: return "Заказано · %s × %d"%[x,transit]
				if b.cash<f.market.gross(f.craft.price(x)): return "Недостаточно денег · "+x
				return "Не хватает · %s × %d"%[x,gap]
		return "Подготовка · "+k
	return b.get("waiting","Автоматический режим")
