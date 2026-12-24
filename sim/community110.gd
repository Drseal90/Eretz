extends RefCounted
# Уровни III–VII. Знания накапливаются дольше, участие в общине меняется быстрее.
const STUDY=[0,0,0,0,1,2,4,6]
const FAITH=[0,0,0,1,1,2,2,3]
const HAPPY=[0,0,0,45,50,55,60,65]
const Edu=preload("res://sim/academy113.gd")
const Rest=preload("res://sim/leisure114.gd")
const TYPES={"wineyard":"Винный двор","music":"Двор музыки","school":"Школа","prayer":"Дом молитвы","college":"Университет","guard":"Пост стражи","clinic":"Лечебница","baths":"Купальня","assembly":"Дом собраний","library":"Библиотека"}
const KEYS=["school","prayer","college","guard","wineyard","music","clinic","baths","assembly","library"]
const SALARY=[60,72,90,84,36,36,54,36,42,48]
const ROLE=["Учитель","Священник","Профессор","Офицер","Хозяин двора","Музыкант","Врач","Банщик","Старейшина","Библиотекарь"]
const MONTH=15.
const BILL=[3,4,2,0,1]
const COST=180
const NAMES=["Дом молитвы","Восточная школа","Западная школа"]
const SERVICE=["Учёба","Молитва","Университет","Досуг","Здоровье","Гигиена","Община","Культура"]
const FROM=[4,3,7,5,4,5,6,6]
const DURATION=[0,0,0,0,3,2,3,4]
const CHANNEL=[0,1,2,-1,3,3,4,5,6,7]

static func goal(k,target):
	if target<FROM[k]: return 0
	if k==0: return STUDY[target]
	if k==1: return FAITH[target]
	return 1

static func value(p,k):
	if k==2: return int(2 in p.degree)
	return p.civic[k].score

static func missing_services(p,target):
	var missing=[]
	for k in SERVICE.size():
		var required=goal(k,target)
		var n=value(p,k)
		if n<required: missing.append("%s %d/%d"%[SERVICE[k],n,required])
	return missing
const STAY=[3.6,3.2,3.6,3.0,2.5,2.2,2.8,3.0]

static func init_home(p):
	Edu.register(p)
	if not p.has("earn112"):
		p.earn112=0.
		p.paid112=0
		p.civil112=[]
	if not p.has("civic"):
		p.civic=[]
	for k in range(p.civic.size(),SERVICE.size()):
		p.civic.append({score=0,miss=0,visits=0,month=-1,site=-1,route=[],time=-fposmod(p.uid*.73+k,3.),wait=-1.,seat=-1})

static func bonus(p):
	if not p.has("civic"): return 0
	return p.civic[0].score*2+p.civic[1].score*4+p.civic[3].score

static func joy(p):
	return clampi(roundi(.68*p.joy)+bonus(p),0,100)

static func need(p,target):
	if target<3: return ""
	init_home(p)
	var missing=missing_services(p,target)
	if joy(p)<HAPPY[target]: missing.append("Довольство %d/%d%%"%[joy(p),HAPPY[target]])
	return " · ".join(missing)

static func init_city(f):
	Edu.init(f)
	if not f.state.has("community"):
		f.state.community={sites=[],pay=0,debt=0,spent=0,extra=[0,0,0],used=[0,0,0],previous=[0,0,0],month=0}

		for i in 3:
			f.state.community.sites.append(record(f.street.DEFAULTS[i],i==0,0,NAMES[i]))

		var city=f.state.community
		city.sites.append(record(Edu.UNI,false,1,"Университет",2))
		city.sites.append(record(Vector2i(15,15),false,0,"Винный двор",4))
		city.sites.append(record(Vector2i(36,19),false,1,"Двор музыки",5))
		for spec in [[7,23,1,6],[18,34,0,7],[22,29,1,8],[27,12,1,9]]:
			city.sites.append(record(Vector2i(spec[0],spec[1]),false,spec[2],TYPES[KEYS[spec[3]]],spec[3]))
		for a in [city.extra,city.used,city.previous]:
			while a.size()<city.sites.size(): a.append(0)

static func record(c,prayer,turn,title,kind=-1):
	return {wine=0,beer=0,brew=0.,batches=0,served=0,purchases=0,check_in=0.,kind=int(prayer) if kind<0 else kind,readiness=0.,center=c,prayer=prayer,turn=turn,title=title,worker=-1,uid=-1,member=-1,phase=0.}

static func capacity(city,site):
	return [12,24,6,0,12,12,16,16,16,16][city.sites[site].kind]+city.extra[site]

static func finish_month(f):
	var city=f.state.community
	for p in f.houses.values():
		for k in range(4,SERVICE.size()):
			var service=p.civic[k]
			if service.month!=city.month:
				service.miss+=1
				service.score=maxi(0,service.score-1)
		var leisure=p.civic[3]
		if leisure.month!=city.month:
			leisure.miss+=1
			if leisure.miss>=2: leisure.score=maxi(0,leisure.score-1)
		for k in 2:
			var v=p.civic[k]
			if v.month==city.month: continue
			v.miss+=1
			if v.miss>=[4,3][k]: v.score=maxi(0,v.score-1)
	city.previous=city.used
	city.used=city.previous.duplicate()
	city.used.fill(0)
	city.month+=1

# Сохраняем хотя бы одну кафедру и одну школу даже при дефиците рабочих рук.
static func hire(f,available,pool,access):
	var city=f.state.community
	var free={}
	for id in f.houses:
		var p=f.houses[id]
		p.civil112=[]
		free[id]=range(1,p.people+1).filter(func(n):return p.degree[n-1]>=1)
	var order=[]
	for k in [2,0,1,3,6,7,8,9,4,5]:
		for b in city.sites:
			if b.kind==k: order.append(b)
	var staffed={}
	for b in order:
		var dist=f.Roads.distances(f,f.street.doors(f,b.center,b.turn))
		var candidates=f.Month._houses_by_distance(dist,f.houses.keys(),access,f.B.WORK_REACH)
		for home in candidates:
			if f.houses[home].uid==b.uid:
				candidates.erase(home)
				candidates.push_front(home)
				break
		b.worker=-1
		var essential=b.kind in [0,2] and not staffed.has(b.kind)
		var attempts=candidates.size()
		for j in attempts*(2 if essential else 1):
			var home=candidates[j%attempts]
			var qualified=free[home].filter(func(n):return f.houses[home].degree[n-1]>=(1 if b.kind>=4 else 2))
			if not qualified: continue
			if available[home]==0 and j>=attempts:
				var ids=pool.keys()
				ids.reverse()
				for id in ids:
					var plant=f.buildings[id]
					if home in plant.team:
						plant.team.erase(home)
						plant.workers-=1
						available[home]+=1
						break
			if available[home]==0:
				for id in pool:
					var team=f.buildings[id].team
					if home in team and f.match_worker(id,pool,available,{}):
						team.erase(home)
						available[home]+=1
						break
			if available[home]==0: continue
			var p=f.houses[home]
			b.worker=home
			staffed[b.kind]=true
			if b.uid!=p.uid or b.member not in qualified: b.member=qualified[0]
			b.uid=p.uid
			free[home].erase(b.member)
			p.civil112.append(ROLE[b.kind])
			available[home]-=1
			break
		if b.worker<0:
			b.uid=-1
			b.member=-1
			b.phase=0.
	# Номер закреплён за жителем даже при смене адреса семьи.
	for b in f.buildings.values():
		b.members112=[]
		for home in b.team: b.members112.append(free[home].pop_front())
	for id in f.houses:
		var p=f.houses[id]
		p.jobs98=p.people-p.degree.count(0)-free[id].size()

# Оклад за фактическое время. Дробная часть и задолженность остаются у семьи.
static func payroll(f):
	var city=f.state.community
	city.pay=0
	city.debt=0
	var accounts=f.houses.values()
	accounts.sort_custom(func(a,b):return a.earn112>b.earn112)
	for p in accounts:
		var due=floori(p.earn112+.000001)
		p.paid112=mini(f.market.data.treasury,due)
		f.market.data.treasury-=p.paid112
		p.cash+=p.paid112
		p.flow98.salary+=p.paid112
		p.earn112=maxf(0.,p.earn112-p.paid112)
		city.pay+=p.paid112
		city.debt+=due-p.paid112
	city.spent+=city.pay
	return city.pay

# Каждый маршрут принадлежит семье. При разрыве дороги прерванный визит не засчитывается.
static func plan(h,f,street,budget=null):
	var city=f.state.community
	var entries=[]
	var distances=[]
	var options=[[],[],[],[],[],[],[],[]]
	for i in city.sites.size():
		var b=city.sites[i]
		var ids=street.doors(f,b.center,b.turn)
		var dist=f.Roads.distances(f,ids)
		entries.append(ids)
		distances.append(dist)
		if b.worker in f.houses and b.kind!=3:
			options[CHANNEL[b.kind]].append(i)
			if b.kind==4: Rest.suppliers(f,b,dist)
	# Продолжающие курс сохраняют место. Затем принимаем семьи без выпускников.
	var slots={}
	for i in options[2]: slots[i]=capacity(city,i)
	var order=f.houses.keys()
	var priority={}
	for id in order:
		var p=f.houses[id]
		var v=p.civic[2]
		var n=Edu.student(p,1)
		priority[id]=-10 if v.route else -5 if n>=0 and p.lessons[n]>0 else p.degree.count(2)
	order.sort_custom(func(a,b):return priority[a]<priority[b] if priority[a]!=priority[b] else f.houses[a].uid<f.houses[b].uid)
	for id in order:
		if budget and budget.due(): await budget.resume
		var start=h.homes.life.entrance(f.cell_of(id))
		var p=f.houses[id]
		var origin=f.index_of(start)
		var reachable=f.has_road(start)
		for k in SERVICE.size():
			var v=p.civic[k]
			if v.route and v.site in options[k] and v.route[0]==start and f.index_of(v.route[-1]) in entries[v.site] and v.route.all(func(c):return f.neighbors.has(c.y*f.width+c.x) if f.routing_depth else f.has_road(c)):
				if k==2: slots[v.site]-=1
				continue
			if v.route:
				v.time=0.
				v.wait=-1.
				v.seat=-1
			v.route=[]
			v.site=-1
			if k>=4 and (v.score>1 or h.homes.plots[f.cell_of(id)]+1<FROM[k]): continue
			if k==2 and (not f.state.academy.intake or 1 not in p.degree): continue
			if not reachable: continue
			var best=INF
			for site in options[k]:
				if k==2 and slots[site]<=0: continue
				var d=distances[site][origin]
				if d<0: continue
				var cost=d+(1000 if city.used[site]>=capacity(city,site) else 0)
				if k==3 and city.sites[site].kind==v.get("last",4+p.uid%2): cost+=22
				if cost<best:
					best=cost
					v.site=site
			if k==2 and v.site>=0:
				slots[v.site]-=1
				v.trainee=Edu.student(p,1)
			if v.site>=0: v.route=f.Roads.path(f,PackedInt32Array([origin]),entries[v.site])

static func travel(v,k):
	return (v.route.size()+1)/(2.35 if k==0 else 2.65)

# Места в зале заняты до конца общей смены. Плата проходит один раз при её завершении.
static func tick(h,f,dt):
	var city=f.state.community
	var queues=[]
	var groups=[]
	for i in city.sites.size():
		queues.append([])
		groups.append([])
	var replan=false
	var residents={}
	for p in f.houses.values():
		for k in SERVICE.size():
			var v=p.civic[k]
			if not v.route: continue
			residents[p.uid]=p
			v.student=p.uid
			var one=travel(v,k)
			if v.month==city.month and v.time<one: continue
			if v.seat>=0:
				groups[v.site].append(v)
			elif v.wait>=0.:
				queues[v.site].append(v)
			elif v.time<one:
				v.time+=dt
				if v.time>=one:
					v.time=one
					v.wait=city.month*15.+h.elapsed
					queues[v.site].append(v)
			else:
				v.time+=dt
				if v.time>=2.*one+STAY[k]+1. and v.month!=city.month:
					v.time=0.
					v.route=[]
					v.site=-1
					replan=true
	for i in city.sites.size():
		var b=city.sites[i]
		var k=CHANNEL[b.kind]
		if b.kind==4: Rest.brew(f,b,dt)
		Edu.work(f,b,dt)
		if b.worker in f.houses: f.houses[b.worker].earn112+=dt*SALARY[b.kind]/MONTH
		var group=groups[i]
		if group.is_empty():
			b.phase=0.
			if queues[i].is_empty() or b.worker<0: continue
			queues[i].sort_custom(func(a,z):return a.wait<z.wait)
			var seats=mini(6 if b.prayer else 4,capacity(city,i)-city.used[i])
			for v in queues[i].slice(0,seats):
				v.seat=group.size()
				v.wait=-1.
				group.append(v)
		if group.is_empty(): continue
		b.phase=minf(STAY[k],b.phase+dt)
		var done=b.phase>=STAY[k] and b.worker in f.houses
		for v in group:
			v.time=travel(v,k)+b.phase
			if not done: continue
			v.seat=-1
			city.used[i]+=1
			v.month=city.month
			v.visits+=1
			Edu.pass_lesson(f,residents[v.student],k)
			if k>=4: v.score=DURATION[k]
			elif k==3: Rest.enjoy(b,v)
			else: v.score=mini([6,3,4][k],v.score+1)
			v.miss=0
		if done: b.phase=0.
	if replan:
		plan(h,f,f.street)
		f.street.dirty=true

static func status(v,k,city):
	if not v.route: return "нет доступа" if v.site<0 else "дома"
	if v.wait>=0.: return "очередь"
	if (v.time<=0. and v.month==city.month) or v.time<0. or v.time>=2.*travel(v,k)+STAY[k]: return "дома"
	if v.time<travel(v,k): return "в пути"
	if v.time<travel(v,k)+STAY[k]: return ["на уроке","на молитве","на лекции","отдыхает","на приёме","в купальне","на собрании","читает"][k]
	return "визит засчитан" if v.month==city.month else "возвращается"

static func detail(p,city,level):
	var lines=["ОБЩЕСТВЕННЫЕ УСЛУГИ"]
	for k in range(4,SERVICE.size()):
		var v=p.civic[k]
		var state=status(v,k,city)
		if level>=FROM[k] and v.score==0 and v.miss>=DURATION[k]: state+=" · до снижения %d мес."%maxi(0,DURATION[k]+6-v.miss)
		if level+1<FROM[k] and not v.route: state="с уровня "+["","I","II","III","IV","V","VI","VII"][FROM[k]]
		elif v.score>1 and v.site<0: state="визит засчитан"
		lines.append("%s  %d/%d мес.  ·  %s"%[SERVICE[k],v.score,DURATION[k],state])
	for k in 2:
		var v=p.civic[k]
		lines.append("%s  %d/%d  ·  %s  ·  визитов %d"%[SERVICE[k],v.score,[6,3][k],status(v,k,city),v.visits])
	var rest=p.civic[3]
	lines.append("Досуг +%d/8 · %s · %s"%[rest.score,status(rest,3,city),rest.get("activity","нет визитов")])
	lines.append("Довольство %d%%  ·  от посещений +%d п. п."%[joy(p),bonus(p)])
	if level<7 and level>=2:
		var reason=need(p,level+1)
		lines.append("Для роста · "+(reason.replace(" · ","\n") if reason else "общественные условия выполнены"))
	return "\n".join(lines)
