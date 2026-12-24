extends RefCounted
# Диплом принадлежит конкретному жителю. Посещаемость семьи ведётся отдельно.
const LEVEL=["Без диплома","Среднее","Высшее"]
const POSTS={"iron125":"Железный рудник","smelt125":"Плавильня","smith125":"Кузница","linen125":"Льняное поле","fiber125":"Обработка льна","spin125":"Прядильня","loom125":"Ткацкий двор","sew125":"Швейная мастерская","cut125":"Лесоруб","timber125":"Лесной склад","carp125":"Плотницкая","furn125":"Мебельная мастерская","jewel125":"Ювелирная мастерская","ship125":"Верфь","warehouse":"Кладовщик",
	"field":"Земледелец","barley":"Хлебороб","garden":"Огородник","trees":"Садовник",
	"vine":"Виноградарь","olives":"Оливковод","herd":"Пастух","hives":"Пчеловод","fish":"Рыбак",
	"milkroom":"Сыровар","press":"Маслодел","dry":"Сушильщик","cook":"Повар",
	"shop":"Торговец","granary":"Кладовщик","quern":"Мельник","bakery":"Пекарь",
	"pottery":"Гончар","weaver":"Ткач","gold":"Золотых дел мастер","silver":"Серебряных дел мастер",
	"ashlar":"Каменотёс","basalt":"Каменотёс","gypsum":"Гипсовар","ochre":"Красильщик",
	"claybank":"Добытчик глины","sand":"Добытчик песка","salt":"Солевар","grove":"Лесоруб",
	"pit":"Каменолом","kilns":"Обжигальщик","joiner":"Плотник","flax":"Льняник",
	"hides":"Кожевник","forge":"Кузнец"}
const TREE=[
	["Письменность","Среднее за 2 урока",2,-1],
	["Учебные свитки","Высшее за 3 занятия",3,0],
	["Жернова","Помол и выпечка +15%",2,-1],
	["Инструменты","Ремесло и добыча +15%",3,6],
	["Военное дело","Открывает пост стражи",2,-1],
	["Дозор","Подготовка стражи ×2",3,4],
	["Каменное точило","Вино · +2 чаши из кувшина",2,2],
	["Архив остраконов","Исследования +25%",3,1],
	["Сторожевые башни","Патруль · +5 п. п. за пост",2,4],
	["Сигнальные трубы","Возврат в строй +50%",2,5],
	["Щиты и копья","Потеря готовности ÷2",2,8],
	["Стража у ворот","Предел охраны дорог 55%",3,10],
	["Плетение сетей","Радиус сети +15%",2,-1],
	["Вёсельный ход","Рейс быстрее на 10%",2,-1],
	["Починка снастей","Ремонт сетей вдвое быстрее",2,12],
	["Прибрежное плавание","Обзор рыбаков +2 клетки",2,13],
	["Кручёные шнуры","Износ сети −25%",3,14],
	["Конопатка корпуса","Влияние ветра на лов ÷2",3,15],
	["Меры и весы","Ввоз караваном −1 ₪",2,-1],
	["Вьючные тюки","Караван +2 груза",2,18],
	["Караванные договоры","Вывоз караваном +2 ₪",3,19],
	["Портовый учёт","Ввоз морем −1 ₪",2,-1],
	["Укладка грузов","Морской рейс +2 груза",2,21],
	["Заморские договоры","Вывоз морем +2 ₪",3,22],
	["Отбор семян","Пшеница +10%",2,-1],
	["Посев ячменя","Ячмень +15%",2,24],
	["Полив грядок","Огород +15%",3,25],
	["Прививка деревьев","Плодовые деревья +15%",2,-1],
	["Обрезка лозы","Виноград +15%",2,27],
	["Уход за оливами","Оливки +15%",3,28],
	["Основы гончарства","Гончарная +10%",2,-1],
	["Основы ткачества","Ткацкая +10%",2,-1],
	["Точная плавка","Металлургия +20%",3,3],
	["Огранка","Ювелирная +20%",3,32],
	["Стапели","Верфь +20%",3,17],
	["Ткацкие станки","Лён и шитьё +20%",3,31]]
const NOTES=["На черепках из Арада сохранились приказы о выдаче припасов. Иудея, конец VII — начало VI века до н. э.","Вторая книга Маккавейская приписывает Неемии собрание книг. Это поздняя традиция (2 Мак 2, 13).","Второзаконие запрещает брать жернова в залог. От них зависел ежедневный хлеб (Втор 24, 6).","Рассказ о заточке земледельческих орудий у филистимлян показывает зависимость от мастеров (1 Цар 13, 19–22).","Снабжение гарнизона известно по письмам из иудейской крепости Арад.","При восстановлении стен Иерусалима Неемия описывает ночную охрану (Неем 4).","В песне о винограднике упомянуто высеченное в камне точило для винограда (Ис 5, 2).","В Самарии записывали поставки вина и масла на глиняных черепках. Северное царство, VIII век до н. э.","Летописец приписывает царю Озии строительство башен в Иерусалиме (2 Пар 26, 9).","Звук трубы должен был собрать защитников в месте угрозы (Неем 4).","Щиты и копья перечислены среди вооружения воинов Озии (2 Пар 26, 14).","Жителям Иерусалима поручено по очереди нести стражу (Неем 7, 3).","Заброс сетей описан в рассказе о рыбаках Галилеи. Это более поздняя эпоха (Мк 1, 16–20).","Иезекииль описывает вёсла корабля Тира. В игре это заимствованный приём (Иез 27, 6).","В рассказе о галилейских рыбаках братья чинят в лодке свои сети (Мк 1, 19).","По библейскому рассказу моряки Хирама ходили с людьми Соломона (3 Цар 9, 26–28).","Укрепление сетей кручёным шнуром — игровая реконструкция рыбацкого ремесла.","Иезекииль упоминает мастеров из Гевала, заделывавших швы тирских судов (Иез 27, 9)."]
const BASIC=[[0,2,30,31,24,27],[18,21,4,12,13,8]]
const ADVANCED=[[1,7,6,3,32,33],[19,20,22,23,35,15],[25,26,28,29,14,16],[5,9,10,11,17,34]]

static func school_topic(i):
	return i in BASIC[0] or i in BASIC[1]

static func production(f,b):
	if b.type=="pottery" and known(f,30) or b.type=="weaver" and known(f,31): return 1.1
	var tech=-1
	match b.type:
		"smelt125","smith125","forge","gold","silver": tech=32
		"jewel125": tech=33
		"ship125": tech=34
		"fiber125","spin125","loom125","sew125","flax": tech=35
	return 1.2 if tech>=0 and known(f,tech) else 1.

const UNI=Vector2i(22,19)
static func init(f):
	if not f.state.has("academy"):
		f.state.academy={active=-1,progress=[],graduates=[0,0],intake=true}
	var a=f.state.academy
	while a.progress.size()<TREE.size(): a.progress.append(0.)
	if a.get("active",-1)>=0 and f.state.has("community"):
		for b in f.state.community.sites:
			if b.kind==2: b.topic127=a.active
		a.active=-1
	if f.state.has("community"):
		var sites=f.state.community.sites
		for b in sites:
			var topic=b.get("topic127",-1)
			if b.kind!=2 or not school_topic(topic): continue
			b.topic127=-1
			for school in sites:
				if school.kind==0 and school.get("topic127",-1)<0:
					school.topic127=topic
					break

static func register(p):
	if not p.has("degree"):
		p.degree=[0,0,0]
		p.lessons=[0,0,0]
static func founders(h,f):
	for c in h.homes.life.families:
		var p=f.pantry(h.homes.life.families[c])
		p.degree.fill(1)
		if c in [Vector2i(24,20),Vector2i(33,24),Vector2i(14,24),Vector2i(21,24),Vector2i(38,17)]: p.degree[0]=2
		if c in [Vector2i(15,17),Vector2i(38,19)]: p.degree[2]=0

static func known(f,i):
	return f.state.academy.progress[i]>=TREE[i][2]*15.

static func available(f,i):
	return i>=0 and i<TREE.size() and not known(f,i) and (TREE[i][3]<0 or known(f,TREE[i][3]))

static func select(f,i,site=-1):
	if not available(f,i): return
	var city=f.state.community
	for j in city.sites.size():
		var b=city.sites[j]
		if b.kind==(0 if school_topic(i) else 2) and (site<0 or site==j):
			b.topic127=-1 if b.get("topic127",-1)==i else i
			return

static func work(f,b,dt):
	var a=f.state.academy
	if b.kind==3:
		var rate=2. if known(f,5) else 1.
		if b.worker<0:
			b.recover=true
			rate=-.5 if known(f,10) else -1.
		elif b.get("recover",false) and known(f,9): rate*=1.5
		b.readiness=clampf(b.readiness+dt*rate/30.,0.,1.)
		if b.readiness>=1.: b.recover=false
	if b.kind not in [0,2] or b.worker<0: return
	var i=b.get("topic127",-1)
	if not available(f,i) or (b.kind==0)!=school_topic(i): return
	a.progress[i]=minf(TREE[i][2]*15.,a.progress[i]+dt*(1.25 if known(f,7) else 1.))
	if known(f,i):
		for school in f.state.community.sites:
			if school.get("topic127",-1)==i: school.topic127=-1
		f.due=0.
		f.preview={}

static func defense(f):
	var points=0
	for b in f.state.community.sites:
		if b.kind==3 and b.worker>=0: points+=roundi(b.readiness*100.)
	return points

static func patrol(f):
	return minf(.55 if known(f,11) else .4,defense(f)*(.0025 if known(f,8) else .002))

static func course(f,tier):
	return (2 if known(f,0) else 3) if tier==0 else (3 if known(f,1) else 4)

static func student(p,level):
	if level==1:
		var n=p.civic[2].get("trainee",-1)
		if n>=0 and p.degree[n]==1: return n
	return p.degree.find(level)

static func pass_lesson(f,p,k):
	if k not in [0,2]: return
	var level=0 if k==0 else 1
	var n=student(p,level)
	if n<0: return
	p.lessons[n]+=1
	if p.lessons[n]<course(f,level): return
	p.degree[n]+=1
	p.lessons[n]=0
	f.state.academy.graduates[level]+=1
	f.trade.pending=true
	f.due=0.

static func summary(f,p):
	var lines=[]
	for j in p.people:
		var v=p.degree[j]
		var label=LEVEL[v]
		if v<2 and student(p,v)==j: label+=" %d/%d"%[p.lessons[j],course(f,v)]
		lines.append("%d · %s"%[j+1,label])
	return "   ".join(lines)
