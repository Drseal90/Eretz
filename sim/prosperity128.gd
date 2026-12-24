extends RefCounted

const TITLES=["Благосостояние","Уровень домов","Финансы","Внутренняя торговля","Внешняя торговля","Товары","Общественные здания","Памятники миссии"]
const WEIGHTS=[20,15,15,10,10,15,15]

# A mission registers its own requirements and reports completion by stable ID.
static func monuments(f,required):
	var old=f.state.get("monuments128",{})
	var next={}
	for key in required: next[key]=old.get(key,false)
	f.state.monuments128=next

static func completed(f,key,done=true):
	if key not in f.state.get("monuments128",{}): return false
	f.state.monuments128[key]=done
	return true

static func score(f):
	var homes=f.houses.size()
	var n=maxi(1,homes)
	var city=f.state.community
	var m=f.market.data
	var d=f.market.ledger.d
	var family=0.
	var levels=0
	var goods=0
	var services=0
	var needs=0
	var staff=0
	var payroll=0
	var buyers=0
	for b in city.sites:
		if b.worker>=0:
			staff+=1
			payroll+=f.Civic.SALARY[b.kind]
	for id in f.houses:
		var p=f.houses[id]
		var level=f.host.get_ref().homes.plots[f.cell_of(id)]
		levels+=level
		family+=.5*minf(1.,float(p.cash)/maxi(1,f.market.INITIAL[level]))+.005*f.Civic.joy(p)
		goods+=int(p.bread>=p.people)+int(p.drink>=p.water_target)
		for k in [0,1,3,4]: goods+=int(p.goods.get(k,0)>0)
		buyers+=int(p.shop and p.flow98.buy+p.prior98.buy>0)
		for k in f.Civic.SERVICE.size():
			var goal=f.Civic.goal(k,mini(7,level+1))
			if goal:
				needs+=1
				services+=int(f.Civic.value(p,k)>=goal)
	var foreign=0
	for row in d.months.slice(maxi(0,d.months.size()-3)): foreign+=row.get("external128",0)
	var cash_target=maxi(300,3*payroll)
	var finance=clampf(float(m.treasury-city.debt)/cash_target,0.,1.)
	var civic=.5*float(staff)/maxi(1,city.sites.size())+.5*(float(services)/needs if needs else 1.)
	var sites=f.state.get("monuments128",{})
	var count=sites.values().count(true)
	var values=[family/n,levels/(7.*n),finance,float(buyers)/n,minf(1.,float(foreign)/(30*n)),goods/(6.*n),civic,float(count)/maxi(1,sites.size())]
	var info=["Сбережения и довольство %d семей"%homes,"Средний уровень %.2f из 7"%(float(levels)/n),"Казна %d ₪   ·   долг %d ₪   ·   цель %d ₪"%[m.treasury,city.debt,cash_target],"Семей с доступом и покупками %d из %d"%[buyers,homes],"Оборот за 3 мес. %d из %d ₪"%[foreign,n*30],"Обеспечено %d из %d потребностей"%[goods,6*homes],"С персоналом %d/%d   ·   услуги %d/%d"%[staff,city.sites.size(),services,needs],"Завершено %d из %d"%[count,sites.size()] if sites else "В этой миссии памятники не заданы"]
	var weights=[]
	var total=0.
	for j in 8:
		var w=(10. if sites else 0.) if j==7 else WEIGHTS[j]*(.9 if sites else 1.)
		weights.append(w)
		total+=w*values[j]
	return {total=roundi(total) if homes else 0,values=values,info=info,weights=weights}
