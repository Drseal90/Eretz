extends RefCounted
const Civic=preload("res://sim/community110.gd")
# Все суммы в целых игровых шекелях. Передаются между кошельками без эмиссии.
const START=200000+2*2700 # Вклады двух новых семей II уровня
const OPENING=3000
const MINIMUM=[0,0,1000,2500,5000,10000,20000,30000]
const INITIAL=[0,960,2700,3800,8200,15500,30600,33000]
const LEVEL_COST=[0,120,90,150,240,360,540,800]
const PRICES94={"clinic":260,"baths":280,"assembly":300,"library":360,"iron125":260,"smelt125":280,"smith125":280,"linen125":160,"fiber125":190,"spin125":210,"loom125":240,"sew125":250,"cut125":150,"timber125":190,"carp125":190,"furn125":240,"jewel125":340,"ship125":440,"royal125":440,"plaza125":300,"seaport":420,"caravan123":320,"warehouse":240,"wineyard":260,"music":220,"college":480,"guard":270,"school":240,"prayer":320,"claybank":170,"sand":150,"salt":240,"gold":520,"silver":470,"ashlar":280,"basalt":320,"gypsum":310,"ochre":220,"grove":140,"pit":180,"kilns":230,"joiner":210,"flax":260,"hides":200,"forge":340,"weaver":290,"pottery":320,"barley":180,"garden":150,"trees":260,"vine":240,"olives":260,"herd":320,"hives":140,"fish":210,"cook":180,"milkroom":240,"press":350,"dry":130,"field":220,"quern":350,"granary":260,"bakery":300,"shop":180,"basin":400}
const ROAD_UNIT=5
const NUMERAL=["","I","II","III","IV","V","VI","VII"]

static func fmt(n):
	var s=str(int(n))
	var i=s.length()-3
	while i>0:
		s=s.insert(i," ")
		i-=3
	return s

func refusal(amount):
	return "" if data.treasury>=amount else "В казне не хватает %s ₪"%fmt(amount-data.treasury)

func charge(amount):
	if amount<0 or data.treasury<amount: return false
	data.treasury-=amount
	data.spent+=amount
	data.contractors+=amount
	return true

func refund(amount):
	assert(amount>=0 and amount<=data.contractors)
	data.contractors-=amount
	data.spent-=amount
	data.treasury+=amount

func need(p,level):
	if level>=7: return "Высший уровень"
	if p.drink<p.water_target: return "Не хватает воды · ещё %.2f меры"%(p.water_target-p.drink)
	if p.cash<MINIMUM[level+1]: return "Семье не хватает %s ₪"%fmt(MINIMUM[level+1]-p.cash)
	if p.bread<p.people: return "Нужен запас хлеба на месяц"
	if p.goods.values().has(0): return "Пополните товары в доме"
	return Civic.need(p,level+1)

func progress(p,level):
	if level>=7: return "VII   ·   Высший уровень"
	return "Порог %s   ·   %s / %s ₪"%[NUMERAL[level+1],fmt(p.cash),fmt(MINIMUM[level+1])]

func house_error(h,q):
	if q.error!="" or q.rank==0: return q.error
	if q.old==null:
		if q.rank!=1: return "Сначала постройте дом I уровня"
	else:
		var current=h.homes.plots.get(q.old,0)
		if current==0 or q.rank!=current+1: return "Выберите следующую ступень"
		var p=h.rain89.net.food.pantry(h.homes.life.families[q.old])
		var error=need(p,current)
		if error!="": return error
	var yard=h.rain89.net.food.yard
	return yard.refusal(LEVEL_COST[q.rank],yard.quote(yard.HOMES[q.rank]))

const CAPITAL={"iron125":1600,"smelt125":1600,"smith125":1600,"linen125":1600,"fiber125":1600,"spin125":1600,"loom125":1600,"sew125":1600,"cut125":1600,"timber125":1600,"carp125":1600,"furn125":1600,"jewel125":4200,"ship125":4200,"seaport":0,"caravan123":0,"warehouse":0,"gold":540,"silver":540,"ashlar":180,"basalt":180,"gypsum":310,"ochre":180,"grove":240,"pit":240,"kilns":840,"joiner":960,"flax":2200,"hides":780,"forge":1200,"weaver":900,"pottery":1000,"field":300,"granary":200,"quern":2200,"bakery":3500,"shop":5200}
const INPUT={"quern":"field","bakery":"quern","shop":"bakery"}
const PRICES={"crop95":10,"prepared95":20,"fresh95":20,"meal95":30,"field":10,"quern":20,"bakery":30,"shop":40}
const NAMES={"field":"Пшеница","quern":"Мука","bakery":"Хлеб оптом","shop":"Хлеб в лавке","wares":"Товары"}
var ledger=preload("res://sim/finance98.gd").new()
var data
var expanded=false
var rate_button
var view_button

func fresh():
	return {rate=10,reserve=START-OPENING,treasury=OPENING,spent=0,contractors=0,received=0,payroll=0,levy=0,paid=0,history=[],volume=0,cycle=0,credit_used=0,cursor=0,turnover=0}

func fund(account,n):
	var amount=mini(data.reserve,n)
	data.reserve-=amount
	account.cash+=amount

func close(account):
	data.reserve+=account.cash
	account.cash=0

func setup(f):
	data=f.state.market
	ledger.setup(f)

func gross(net):
	return net+net*data.rate/100

func affordable(account,net):
	return account.cash/gross(net)

# Входящий НДС остаётся у покупателя-предприятия до его следующей продажи.
func deal(buyer,seller,kind,n,retail=false,item="",custom=0):
	if n<=0: return 0
	var net=custom if custom else (20 if retail else 10) if kind=="wares" else PRICES[kind]
	var price=gross(net)
	n=mini(n,buyer.cash/price)
	if n<=0: return 0
	var tax=(price-net)*n
	var offset=mini(tax,seller.get("credit",0))
	var due=tax-offset
	buyer.cash-=price*n
	if not retail:
		buyer.credit+=tax
		buyer.cost+=net*n
	seller.credit=seller.get("credit",0)-offset
	seller.tax=seller.get("tax",0)+due
	seller.cash+=price*n-due
	data.treasury+=due
	data.levy+=due
	data.received+=due
	data.credit_used+=offset
	data.turnover+=price*n
	if seller.has("type"):
		seller.sales+=net*n
	ledger.record(buyer,seller,kind,item,n,price*n,price*n-due,retail)
	if kind=="shop": data.volume+=n
	var rows=data.history
	if rows and rows.back().get("item","")==item and rows.back().kind==kind and rows.back().price==price and rows.back().cycle==data.cycle:
		rows.back().qty+=n
		rows.back().tax+=tax
		rows.back().offset+=offset
	else:
		rows.append({kind=kind,item=item,qty=n,price=price,tax=tax,offset=offset,cycle=data.cycle})
		if rows.size()>12: rows.pop_front()
	return n

func settle(_f):
	ledger.settle()

func total(f):
	var money=data.treasury+data.reserve+data.contractors
	for b in f.buildings.values(): money+=b.cash
	for p in f.houses.values(): money+=p.cash
	return money

func toggle():
	expanded=not expanded
func change():
	data.rate=(data.rate+10)%30

func menu(h,row):
	view_button=h.button(row," Экономика ",toggle)
	rate_button=h.button(row," НДС 10% ",change)
	rate_button.tooltip_text="Сменить налог для новых сделок · 0 / 10 / 20 %"
	rate_button.hide()

func report(f):
	rate_button.visible=expanded
	rate_button.text=" НДС %d%% "%data.rate
	view_button.modulate=Color("8ce2bf") if expanded else Color.WHITE
	var joy=0
	var families=0
	var cash=0
	for p in f.houses.values():
		joy+=Civic.joy(p)
		families+=p.cash
	for b in f.buildings.values(): cash+=b.cash
	ledger.refresh()
	var summary="Казна игрока   %s ₪     ·     НДС %d%%"%[fmt(data.treasury),data.rate]
	if not expanded: return summary+"\nДовольство %d%%    ·    Стройка %s ₪"%[joy/maxi(1,f.houses.size()),fmt(data.spent)]
	var lines=["ЭКОНОМИКА    /    Цикл %d"%(data.cycle+1),summary,
		"Старт %s   +   НДС %s   −   Работы %s"%[fmt(OPENING),fmt(data.received),fmt(data.spent)],
		"Материалы −%s ₪   ·   Помощь −%s ₪"%[fmt(f.yard.data.paid),fmt(ledger.d.aid_paid)],
		"Ремонт −%s ₪ · Оклады общины −%s ₪"%[fmt(ledger.d.upkeep),fmt(f.state.community.spent)],
		"НДС за прошлый месяц  +%s ₪"%fmt(data.paid),
		"","ЧАСТНЫЕ СРЕДСТВА   /   ₪",
		"Семьи %s    ·    Предприятия %s"%[fmt(families),fmt(cash)],
		"Строители %s    ·    Резерв %s"%[fmt(data.contractors),fmt(data.reserve)],
		"Всего в городе %s ₪"%fmt(total(f)),
		"","ЦЕНЫ С НАЛОГОМ",
		"Пшеница  %d    →    Мука  %d"%[gross(10),gross(20)],
		"Опт  %d    →    Лавка  %d"%[gross(30),gross(40)],"","ПОСЛЕДНИЕ СДЕЛКИ    /    НДС К УПЛАТЕ"]
	for j in mini(3,data.history.size()):
		var r=data.history[-1-j]
		lines.append("%s   %d × %d    ·    %d − %d = %d"%[NAMES.get(r.kind,r.get("item","Еда")),r.qty,r.price,r.tax,r.offset,r.tax-r.offset])
	return "\n".join(lines)
