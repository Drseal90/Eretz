extends RefCounted
# Стоимость партии списывается с казны через обычную сделку с поставщиком.
static func suppliers(f,b,dist):
	b.sources=[]
	for id in f.buildings:
		if f.buildings[id].type not in ["press","barley","shop"]: continue
		var d=f.Roads.nearest(dist,f.trade.dock(id))
		if d>=0 and d<=f.B.GOODS_REACH+15: b.sources.append(Vector2i(d,id))
	b.sources.sort()

static func buy(f,b,item):
	var kind="crop95" if item=="Ячмень" else "prepared95"
	var price=f.market.gross(f.market.PRICES[kind])
	if f.market.data.treasury<500+price: return false
	for pair in b.get("sources",[]):
		if pair.y not in f.buildings: continue
		var seller=f.buildings[pair.y]
		if not seller.workers or f.diet.count_of(seller,item)<(4 if item=="Ячмень" else 1): continue
		var buyer={cash=price,court114=b.title}
		if f.market.deal(buyer,seller,kind,1,true,item)==0: continue
		f.market.data.treasury-=price
		f.diet.move(seller,null,item,1)
		b.purchases+=price
		return true
	return false

static func brew(f,b,dt):
	if b.worker<0 or dt<=0.: return
	if b.brew>0.:
		b.brew=maxf(0.,b.brew-dt)
		if b.brew==0.:
			b.beer+=8
			b.batches+=1
	b.check_in-=dt
	if b.check_in>0.: return
	b.check_in=2.
	if b.wine==0 and buy(f,b,"Вино"):
		b.wine=8 if f.Edu.known(f,6) else 6
		b.jars=b.get("jars",0)+1
	if b.beer==0 and b.brew==0. and buy(f,b,"Ячмень"): b.brew=15.

static func enjoy(b,v):
	var points=2
	v.last=b.kind
	v.activity="Музыка" if b.kind==5 else "Беседа"
	if b.kind==4:
		points=1
		if b.wine>0 or b.beer>0:
			if b.wine and (not b.beer or b.served%2==0):
				b.wine-=1
				v.activity="Вино"
			else:
				b.beer-=1
				v.activity="Ячменное пиво"
			points=2
			b.served+=1
	v.score=mini(8,v.score+points)
	v.miss=0
