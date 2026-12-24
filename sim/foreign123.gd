extends RefCounted
const Stock=preload("res://sim/stock107.gd")
const TYPES={"seaport":"Док-порт","caravan123":"Караван-сарай"}
const SEA="seaport"
const CAP=42
const BUY=["Кедр","Битум","Драгоценные камни","Золотой слиток","Серебряный слиток","Олово","Слоновая кость","Резная кость","Пурпур","Руно","Известняк","Глина","Дерево","Солома","Шкура","Соль","Песок","Уголь","Лён","Камень","Гипсовый камень"]
const SELL=["Драгоценности","Паруса","Доски","Посуда","Ткань","Кирпич","Корзина","Светильник","Кувшин","Мебель","Покрывало","Туника","Пурпурная одежда","Золотое украшение","Сандалии","Дрова","Пряжа","Тёсаный блок","Сухая штукатурка","Базальт","Охра","Стебли","Рукоять","Верёвка","Известь","Бурдюк","Орудия","Кожа","Железо","Циновка","Накидка","Сосуд","Фитиль","Руда","Мешок","Упряжь","Ложе","Холст","Нить"]
static func init(b):
	b.bin96={}
	b.rules={}
	b.visits=0
	b.ex123=0
	b.im123=0
	b.last123="Ожидаем первый рейс"
	b.enabled=true
	b.drain=false
	b.next123=0
	b.until123=0.
	b.cursor123=0
	b.rules={"Пурпур":2,"Посуда":4,"Базальт":2,"Руда":2} if b.type==SEA else {"Руно":4,"Корзина":4,"Охра":2,"Руда":2}

static func find(f,k):
	for id in f.buildings:
		if f.buildings[id].type==k: return id
	return -1

static func period(b): return 2 if b.type==SEA else 3
static func limit(b,f=null):
	var base=12+4*b.get("ships125",0) if b.type==SEA else 8
	return base+2 if f and f.Edu.known(f,22 if b.type==SEA else 19) else base
static func price(f,b,k):
	var base=f.craft.price(k)
	var sea=b.type==SEA
	if k in BUY: return base+(3 if sea else 5)-int(f.Edu.known(f,21 if sea else 18))
	return f.market.gross(base)+(8 if sea else 6)+2*int(f.Edu.known(f,23 if sea else 20))

static func link(f,id):
	var best=-1
	var length=100000
	for i in f.buildings:
		var w=f.buildings[i]
		if w.type!="warehouse" or not w.workers or w.get("royal125",false): continue
		var d=f.Roads.nearest(f.routes[id],f.trade.dock(i))
		if d>=0 and d<length:
			best=i
			length=d
	return best

static func reason(f,id):
	var b=f.buildings[id]
	if b.drain: return "Возврат грузов в город"
	if not b.enabled or not f.market.ledger.d.mode: return "Торговля закрыта"
	if link(f,id)<0: return "Нужна дорога к работающему складу"
	if b.type==SEA and f.host.get_ref().port.closed81: return "Шторм · док закрыт"
	return ""

static func incoming(f,id,k=""):
	var n=0
	for t in f.haul.fleet:
		if t.id!=id or t.kind!="transfer123": continue
		for item in t.load:
			if not k or item==k: n+=t.load[item]
	return n

static func free_space(f,id):
	return maxi(0,CAP-f.Warehouse.total(f.buildings[id])-incoming(f,id))

static func held(f,k):
	var n=0
	for b in f.buildings.values():
		if b.type=="warehouse" or b.type in TYPES: n+=b.bin96.get(k,0)
	for t in f.haul.fleet:
		if t.kind=="transfer123": n+=t.load.get(k,0)
	return n

static func dispatch(f,id):
	var b=f.buildings[id]
	var city=link(f,id)
	if city<0 or f.Warehouse.busy(f,id): return
	var w=f.buildings[city]
	if f.haul.fleet.any(func(t):return t.kind=="transfer123" and city in [t.id,t.target]): return
	var space=f.Warehouse.free_space(f,city)
	for k in f.Warehouse.contents(b):
		if k in SELL and not b.drain and b.rules.get(k,0)>0 and b.enabled and f.market.ledger.d.mode: continue
		if space<=0 or w.get("drain119",false): return
		if not f.Industry.allowed(f,city,k): continue
		move(f,id,city,k,mini(space,mini(6,b.bin96[k])),false)
		return
	if reason(f,id) or w.get("drain119",false): return
	var room=free_space(f,id)
	for i in SELL.size():
		var j=(i+b.cursor123)%SELL.size()
		var k=SELL[j]
		var target=b.rules.get(k,0)-b.bin96.get(k,0)
		if target<=0 or f.market.ledger.d.fail.get(k,0)>0: continue
		var spare=Stock.free_stock(f,city,k)-maxi(maxi(2,f.Industry.rule(w,k)[1]),f.yard.gap(k) if k in f.yard.MATERIALS+f.yard.SPECIAL else 0)
		var n=mini(mini(room,target),mini(6,spare))
		n=mini(n,int(maxi(0,f.market.data.treasury-300)/f.market.gross(f.craft.price(k))))
		if n<=0: continue
		if move(f,city,id,k,n,true):
			b.cursor123=j+1
			return

static func move(f,src,dst,k,n,outbound):
	n=mini(n,free_space(f,dst) if outbound else f.Industry.allowed(f,dst,k))
	n=f.haul.ask(dst,src,"transfer123",k,n)
	if n<=0: return false
	var t=f.haul.fleet.back()
	var source=f.buildings[src]
	if outbound:
		var wallet={cash=f.market.data.treasury-300}
		f.market.data.treasury-=wallet.cash
		n=f.Warehouse.sell(f,wallet,source,k,n,true)
		f.market.data.treasury+=wallet.cash
		if not n:
			f.haul.fleet.erase(t)
			return false
		source.sent102+=n
	else: source.bin96[k]-=n
	t.path.reverse()
	t.pos=f.host.get_ref().ground(f.index_of(t.path[0]))
	t.load[k]=n
	t.back=true
	return true

static func unload(f,t,a):
	for k in t.load:
		var n=t.load[k]
		f.craft.add(a,k,n)
		a.received+=n
		if a.type=="warehouse": f.Warehouse.owners(a,k).append([-123,0,n])

static func visit(f,id):
	var b=f.buildings[id]
	var d=f.market.ledger.d
	var month=f.market.data.cycle+1
	if month<b.next123 or reason(f,id): return
	b.next123=month+period(b)
	b.visits+=1
	f.state[b.type]=id
	b.until123=6.
	var left=limit(b,f)
	var sold=0
	var bought=0
	var partner=("Судно" if b.type==SEA else "Караван")+" · "+b.get("partner129","Тир" if b.type==SEA else "Дамаск")
	var goods=SELL+BUY
	var priority=b.get("special129",["Посуда","Пурпур"] if b.type==SEA else ["Корзина","Руно"])
	for item in priority:
		goods.erase(item)
	for k in priority+goods:
		var target=b.rules.get(k,0)
		if target<=0 or not left: continue
		var rate=price(f,b,k)
		var n=0
		if k in SELL:
			n=mini(left,mini(mini(target,b.bin96.get(k,0)),int(d.foreign/rate)))
			if n<=0: continue
			b.bin96[k]-=n
			d.foreign_goods[k]=d.foreign_goods.get(k,0)+n
			d.exports+=n*rate
			sold+=n*rate
			d.foreign-=n*rate
			f.market.data.treasury+=n*rate
			d.log.append([month,partner,TYPES[b.type],k,n,n*rate,0])
		else:
			if d.mode!=2: continue
			if k not in d.foreign_goods: d.foreign_goods[k]=60
			n=mini(left,mini(d.foreign_goods[k],target-held(f,k)))
			n=mini(n,mini(free_space(f,id),int(maxi(0,f.market.data.treasury-300)/rate)))
			if n<=0: continue
			d.foreign_goods[k]-=n
			b.bin96[k]=b.bin96.get(k,0)+n
			d.imports+=n*rate
			bought+=n*rate
			d.foreign+=n*rate
			f.market.data.treasury-=n*rate
			d.log.append([month,TYPES[b.type],partner,k,n,n*rate,0])
		left-=n
	while d.log.size()>120: d.log.pop_front()
	d.external128=d.get("external128",0)+sold+bought
	b.ex123+=sold
	b.im123+=bought
	b.last123="%s №%d · груз %d/%d · вывоз %d ₪ · ввоз %d ₪"%[partner,b.visits,limit(b,f)-left,limit(b,f),sold,bought]
	d.route=b.last123

static func month_end(f):
	var d=f.market.ledger.d
	d.route="Снабжение → Торговля · постройте док-порт или Караван-сарай"
	for id in f.buildings:
		var b=f.buildings[id]
		if b.type not in TYPES: continue
		d.route=TYPES[b.type]+" · "+(reason(f,id) if reason(f,id) else b.last123)
		visit(f,id)

static func tick(f,dt):
	if dt<=0: return
	for type in TYPES:
		var b=f.buildings.get(f.state.get(type,-1))
		if b and b.type==type: b.until123=maxf(0.,b.until123-dt)
	f.state.clock123=f.state.get("clock123",0.)-dt
	if f.state.clock123>0: return
	f.state.clock123=1.5
	for id in f.buildings:
		if f.buildings[id].type in TYPES: dispatch(f,id)
