extends RefCounted
const Cart=preload("res://view/cart92.gd")
const Roads=preload("res://sim/roads.gd")
var source
var f:
	get: return source.get_ref()
var actors={}
var fleet:
	get: return f.state.get("fleet",[])
func warm_carts():
	for item in ["Золотой слиток","Серебряный слиток","Базальтовая плита","Сухая штукатурка","Глина","Пигмент","Ткань","Накидка","Сыр","Руно","Молоко","Посуда","Дрова","Яблоки",""]:
		var kind="retail" if item=="Яблоки" else "artisan"
		if Cart.loads.has(Cart.load_key(kind,item)): continue
		var cart=Cart.new()
		cart.assemble(kind,item)
		cart.free()

func account(id):
	return f.houses.get(id,f.buildings.get(id))
func door(id):
	if id in f.buildings: return f.trade.dock(id)
	if not id in f.houses: return PackedInt32Array()
	var p=f.host.get_ref().homes.life.entrance(f.cell_of(id))
	return PackedInt32Array([f.index_of(p)]) if f.has_road(p) else PackedInt32Array()
func token(a):
	if not a.has("unit100"):
		f.state.unit_seq=f.state.get("unit_seq",0)+1
		a.unit100=f.state.unit_seq
	return a.unit100
func ask(id,target,kind,k,n):
	if n<=0 or id==target: return 0
	var a=account(id)
	var b=account(target)
	if not a or not b: return 0
	var store=b.get("type","")=="warehouse"
	if store or kind=="deposit":
		if not f.Warehouse.eligible(f,k) and not (kind in ["food","drink125"] and k in f.Industry.DRINKS): return 0
		if store and b.get("royal125",false) and not b.get("release125",false): return 0
		if store and kind!="transfer123" and (kind not in ["craft","city","relay125","food","drink125"] or f.Warehouse.busy(f,target)>=b.workers): return 0
		if kind=="deposit" and (store or a.get("type","")!="warehouse" or a.get("drain119",false) or f.Warehouse.busy(f,id)>=a.workers): return 0
	if not f.state.has("fleet"): f.state.fleet=[]
	var delay=0.
	var group=null
	for t in fleet:
		if t.kind=="city" and kind=="city" and t.owner!=token(a): n-=t.load.get(k,0) if t.back else t.want.get(k,0)
		if t.owner!=token(a): continue
		if t.kind==kind:
			n-=t.load.get(k,0) if t.back else t.want.get(k,0)
			if n<=0: return 0
			if not store and kind!="deposit" and t.vendor==token(b) and not t.back and (kind=="food" or not is_yard(b) or k in t.want): group=t
		if not t.back and t.kind==kind: delay=maxf(delay,t.wait+(.21 if kind=="food" else .46))
	if store or kind=="deposit": n=mini(n,f.Warehouse.LOAD)
	if kind=="deposit": n=mini(n,f.Industry.allowed(f,id,k))
	if kind in ["craft","food","raw"] and id in f.buildings: n=mini(n,f.Industry.room(f,id,kind,k))
	if kind in ["craft","city","deposit"]:
		n=mini(n,preload("res://sim/stock107.gd").free_stock(f,target,k))
	if n<=0: return 0
	if group!=null:
		group.want[k]=group.want.get(k,0)+n
		return n
	var path=Roads.path(f,door(id),door(target))
	if not path or kind!="transfer123" and path.size()>1+f.craft.reach107(id,target): return 0
	f.state.trip_seq=f.state.get("trip_seq",0)+1
	var h=f.host.get_ref()
	var pos=h.ground(f.index_of(path[0]))
	var base=f.models[id].position if id in f.models else h.ground(id)
	pos=pos.move_toward(base,.31)
	var t={serial=f.state.trip_seq,id=id,target=target,owner=token(a),vendor=token(b),kind=kind,want={},load={},path=path,index=0,pos=pos,angle=0.,phase=0.,back=false,wait=delay,blocked=false,stop=0.}
	t.want[k]=n
	fleet.append(t)
	return n

func pickup(t,a):
	var b=account(t.target)
	if not b or token(b)!=t.vendor or f.index_of(t.path[-1]) not in door(t.target): return
	if b.has("workers") and not b.workers: return
	if t.kind=="deposit":
		f.Warehouse.take(f,t,a,b)
		return
	var store=b.get("type","")=="warehouse"
	if store: t.warehouse119=true
	var c=f.craft
	for k in t.want:
		var n=t.want[k]
		if t.kind in ["food","raw"]:
			var kind="prepared95" if store or b.type in f.Diet.RECIPES else "crop95"
			n=mini(n,f.diet.count_of(b,k))
			if a.type=="shop": n=mini(n,maxi(0,a.cash-1400)/f.market.gross(f.market.PRICES[kind]))
			var prior=b.cash
			n=f.market.deal(a,b,kind,n,false,k)
			if store:
				f.market.data.treasury+=b.cash-prior
				b.cash=prior
				b.sent102+=n
			if n:
				if not t.has("lots"): t.lots={}
				f.diet.move(b,t,k,n)
		elif t.kind=="bread":
			n=f.market.deal(a,b,"relay98",mini(n,b.stock),false,"Хлеб между лавками",30)
			b.stock-=n
		else:
			var price=c.price(k)
			var unit=f.market.gross(price)
			n=mini(n,c.available(b,k))
			if t.kind=="city":
				n=mini(n,mini(f.yard.gap(k),maxi(0,f.market.data.treasury-300)/unit))
				var wallet={cash=n*unit}
				f.market.data.treasury-=wallet.cash
				n=f.Warehouse.sell(f,wallet,b,k,n,true) if store else f.market.deal(wallet,b,"build97",n,true,k,price)
				f.market.data.treasury+=wallet.cash
				f.yard.data.paid+=n*unit
				f.yard.data.last+=n*unit
			else:
				var reserve=1400 if a.get("type","")=="shop" else (f.market.gross(40)*maxi(0,3-a.bread) if a.has("uid") else 0)
				n=mini(n,maxi(0,a.cash-reserve)/unit)
				n=f.Warehouse.sell(f,a,b,k,n,false) if store else f.market.deal(a,b,"craft96",n,false,k,price)
			if n and not store:
				c.add(b,k,-n)
				if b.has("uid"): b.sold96=b.get("sold96",0)+n
		if n>0: t.load[k]=n

func deliver(t,a):
	if t.kind=="transfer123":
		f.Foreign.unload(f,t,a)
		return
	if t.kind=="home122":
		f.Supply.receive(f,t,a)
		return
	for k in t.load:
		var n=t.load[k]
		match t.kind:
			"deposit": f.Warehouse.receive(f,t,a)
			"relay125":
				f.craft.add(a,k,n)
				a.received+=n
				f.Warehouse.owners(a,k).append_array(t.owners125)
			"raw":
				var left=n
				if f.Orders.manual(a):
					for r in f.Diet.RECIPES[a.type]:
						if r[0]!=k: continue
						var count=mini(left,f.Orders.raw_need(f,a,r))
						if not count: continue
						if not a.has("queue104"): a.queue104=[]
						for j in count: a.queue104.append([r[1],1,r[2],a.orders121[0].serial])
						left-=count
				for r in f.Diet.RECIPES[a.type]:
					if r[0]!=k: continue
					var q=mini(left,maxi(0,f.diet.limit_for(r)-f.diet.count_of(a,r[1])-f.Works.pending(a,r[1])))
					if not q: continue
					if not a.has("queue104"): a.queue104=[]
					a.queue104.append([r[1],q,r[2]])
					left-=q
				f.state.waste+=left
			"food","drink125":
				if t.kind=="drink125": a.received+=n
				for end in t.lots[k]:
					if end<f.market.data.cycle: f.state.waste+=t.lots[k][end]
					else: f.diet.add(a,k,t.lots[k][end],end-f.market.data.cycle)
			"bread":
				a.stock+=n
				f.market.ledger.d.passage+=n
			"city":
				f.yard.receive(k,n)
				f.state.sales96[k]=f.state.sales96.get(k,0)+n
			_:
				if not a.has("stores"): a.stores={}
				a.stores[k]=a.stores.get(k,0)+n
				if k=="Глина" and a.get("type","") in ["pottery","kilns"]:
					if t.get("warehouse119",false): a.from_depot119=a.get("from_depot119",0)+n
					a.clay_received=a.get("clay_received",0)+n
					var pit=f.buildings.get(t.target)
					if pit and pit.type=="claybank" and token(pit)==t.vendor:
						pit.last_clay118=("%s %s × %d"%["Гончарная" if a.type=="pottery" else "Кирпичный двор",f.cell_of(t.id),n])
	if t.load:
		f.state.delivered=f.state.get("delivered",0)+1
		if t.kind=="raw": offer(t.id)
		if t.kind=="food" and t.id in f.trade.clients: f.diet.retail(f.host.get_ref(),t.id,a)

func inventory(id):
	var s=f.buildings[id]
	var stock=[0,0]
	var pending=[0,0]
	for item in s.lots:
		if item in f.Diet.SMALL: continue
		stock[0 if item in f.Diet.FRUIT else 1]+=f.diet.count_of(s,item)
	for t in fleet:
		if t.id!=id or t.kind!="food" or t.blocked: continue
		var list=t.load if t.back else t.want
		for item in list:
			if item not in f.Diet.SMALL: pending[0 if item in f.Diet.FRUIT else 1]+=list[item]
	return [stock,pending]

func review(dt):
	f.state.audit101=f.state.get("audit101",1.)-dt
	if f.state.audit101>0: return
	f.state.audit101=3.
	for shop in f.trade.clients:
		var s=f.buildings[shop]
		var count=f.trade.clients[shop].size()
		if not count or not s.workers: continue
		f.diet.retail(f.host.get_ref(),shop,s)
		var balances=inventory(shop)
		var gap=[0,0]
		for j in 2:
			gap[j]=maxi(0,count+ceili(count*.5)-balances[0][j]-balances[1][j])
		if gap[0]+gap[1]<=0: continue
		for pair in f.diet.adjacent(shop):
			var b=f.buildings[pair.y]
			for k in b.lots:
				if k in f.Diet.SMALL: continue
				if b.type!="warehouse" and b.type not in f.Diet.RECIPES and k not in f.Diet.FRUIT and k not in f.Diet.EXTRA: continue
				var j=0 if k in f.Diet.FRUIT else 1
				if gap[j]<=0: continue
				var lead=1.+2.*pair.x/3.6
				var target=maxi(2,ceili(count*(lead+3.)/15.))
				var need=mini(gap[j],target-f.diet.count_of(s,k))
				if k=="Молоко": need=mini(maxi(3,count-5),gap[j]-f.diet.count_of(s,k))
				var ordered=ask(shop,pair.y,"food",k,mini(need,f.diet.count_of(b,k)))
				if ordered:
					gap[j]-=ordered
					f.state.early101=f.state.get("early101",0)+ordered
					s.preorder101=k+" × "+str(ordered)

func offer(id):
	var b=f.buildings[id]
	for shop in f.trade.clients:
		var s=f.buildings[shop]
		if not s.workers or not f.trade.clients[shop]: continue
		for k in b.lots:
			if b.type!="warehouse" and b.type not in f.Diet.RECIPES and k not in f.Diet.FRUIT and k not in f.Diet.EXTRA: continue
			var cap=7 if k in f.Diet.FRUIT else 2
			if k=="Оливковое масло": cap=6
			if k in ["Рыба","Сыр"]: cap=3
			if k=="Молоко":
				if f.Roads.nearest(f.routes[shop],f.trade.dock(id))>16: continue
				cap=maxi(3,f.trade.clients[shop].size()-5)
			ask(shop,id,"food",k,mini(f.diet.count_of(b,k),cap-f.diet.count_of(s,k)))

func home(t):
	var p=Vector2i(floori(t.pos.x),floori(t.pos.z))
	var starts=PackedInt32Array()
	if f.has_road(p): starts.append(f.index_of(p))
	else:
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if f.has_road(p+d): starts.append(f.index_of(p+d))
	t.path=Roads.path(f,starts,door(t.id))
	t.index=0
	t.back=true
	t.blocked=t.path.is_empty()
	t.stop=.35

# Последние секунды рейса отведены на передачу груза. Деньги списываются в pickup.
func is_yard(b):
	var k=b.get("type","")
	return k in ["pottery","weaver"] or k in f.Works.SITES or k in f.Diet.RECIPES

func at_workshop(t,a,dt):
	var b=f.buildings.get(t.target)
	if not b or not is_yard(b) or token(b)!=t.vendor: return false
	if b.has("loading102") and b.loading102.trip!=t.serial: return true
	if not b.has("loading102"):
		for k in t.want:
			var count=f.diet.count_of(b,k) if b.type in f.Diet.RECIPES else b.bin96.get(k,0)
			var price=f.market.PRICES["prepared95"] if t.kind=="food" else f.craft.price(k)
			if count<=0 or not b.workers: continue
			if t.kind not in ["city","deposit"] and a.cash<f.market.gross(price)+(1400 if a.get("type","")=="shop" else 0): continue
			b.loading102={trip=t.serial,k=k,qty=t.want[k],time=0.}
			break
	if not b.has("loading102"): return false
	b.loading102.time+=dt*(2.4 if t.kind=="food" else 1.)
	if b.loading102.time<f.Pottery.LOAD: return true
	b.erase("loading102")
	return false

func tick(h,dt,budget=null):
	for b in f.buildings.values():
		if b.has("loading102") and not fleet.any(func(t):return t.serial==b.loading102.trip and not t.back):
			b.erase("loading102")
	var live={}
	for t in fleet.duplicate():
		if budget and budget.due(): await budget.resume
		var a=account(t.id)
		if not a or token(a)!=t.owner:
			var found=false
			for id in f.houses:
				if f.houses[id].get("unit100",-1)==t.owner:
					t.id=id
					a=account(id)
					found=true
					break
			if not found:
				if t.kind=="home122": f.Supply.return_goods(f,t)
				fleet.erase(t)
				continue
		if t.wait>0:
			t.wait-=dt
			continue
		var walk=false
		if dt>0:
			if t.stop>0: t.stop-=dt
			elif t.blocked: home(t)
			elif t.index<t.path.size():
				var cell=t.path[t.index]
				if not f.has_road(cell): home(t)
				else:
					var goal=h.ground(f.index_of(cell))
					var d=goal-t.pos
					if d.length_squared()>.00001: t.angle=lerp_angle(t.angle,atan2(d.x,d.z),minf(1.,dt*18.))
					var distance=3.6*dt+t.get("stride",0.)
					var next=t.pos.move_toward(goal,distance)
					t.stride=maxf(0.,distance-d.length())
					t.phase+=next.distance_to(t.pos)*13.
					t.pos=next
					walk=true
					if next.distance_to(goal)<.001:
						t.index+=1
						if t.index==t.path.size():
							t.stride=0.
							t.stop=.42
			elif not t.back and not at_workshop(t,a,dt):
				pickup(t,a)
				var vendor=f.buildings.get(t.target)
				if vendor and (is_yard(vendor) or vendor.type=="warehouse"):
					for n in t.load.values(): vendor.sent102=vendor.get("sent102",0)+n
				t.back=true
				t.path.reverse()
				t.index=0
				t.stop=.38
			elif not t.back: pass
			elif f.index_of(t.path[-1]) not in door(t.id): home(t)
			else:
				deliver(t,a)
				fleet.erase(t)
				continue
		if not h.paint109: continue
		live[t.serial]=true
		if not actors.has(t.serial):
			var cart=preload("res://view/pack125.gd").new() if t.kind in ["transfer123","relay125","drink125"] else Cart.new()
			h.land.add_child(cart)
			cart.assemble("retail" if a.get("type","")=="shop" or t.kind=="home122" else "artisan",t.want.keys()[0])
			actors[t.serial]=cart
		var actor=actors[t.serial]
		var lane=Vector3(cos(t.angle),0,-sin(t.angle))*.232
		actor.position=t.pos+lane
		actor.rotation.y=t.angle
		var vendor=f.buildings.get(t.target)
		if vendor and vendor.has("loading102") and vendor.loading102.trip==t.serial:
			var model=f.models[t.target]
			var approach=smoothstep(0.,.44,vendor.loading102.time)
			var dock=model.gate if vendor.type in f.Works.SITES or vendor.type in f.Diet.RECIPES else Vector3(0,-.05,2.02)
			actor.position=actor.position.lerp(model.to_global(dock),approach)
			actor.rotation.y=lerp_angle(t.angle,model.rotation.y+PI,approach)
		actor.roll(t.phase,walk,t.load.size())
	if not h.paint109: return
	for key in actors.keys():
		if key not in live:
			actors[key].queue_free()
			actors.erase(key)
func info(id):
	var lines=[]
	for t in fleet:
		if t.id!=id: continue
		var items=t.load if t.back else t.want
		var msg="Нет дороги" if t.blocked else ("Везёт" if t.back else ("Ждёт" if t.wait>0 else "Едет за товаром"))
		if items: lines.append(msg+" · "+items.keys()[0]+" × "+str(items.values()[0])+(" и др." if items.size()>1 else ""))
	return "\n".join(lines.slice(0,4))
