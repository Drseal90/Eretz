extends RefCounted
# Диплом принадлежит конкретному жителю. Посещаемость семьи ведётся отдельно.
const LEVEL=["Без диплома","Среднее","Высшее"]
const POSTS={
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
	["Библиотека","Высшее за 3 занятия",3,0],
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
	["Конопатка корпуса","Влияние ветра на лов ÷2",3,15]]
const NOTES=["На черепках из Арада сохранились приказы о выдаче припасов. Иудея, конец VII — начало VI века до н. э.","Вторая книга Маккавейская приписывает Неемии собрание книг. Это поздняя традиция (2 Мак 2, 13).","Второзаконие запрещает брать жернова в залог. От них зависел ежедневный хлеб (Втор 24, 6).","Рассказ о заточке земледельческих орудий у филистимлян показывает зависимость от мастеров (1 Цар 13, 19–22).","Снабжение гарнизона известно по письмам из иудейской крепости Арад.","При восстановлении стен Иерусалима Неемия описывает ночную охрану (Неем 4).","В песне о винограднике упомянуто высеченное в камне точило для винограда (Ис 5, 2).","В Самарии записывали поставки вина и масла на глиняных черепках. Северное царство, VIII век до н. э.","Летописец приписывает царю Озии строительство башен в Иерусалиме (2 Пар 26, 9).","Звук трубы должен был собрать защитников в месте угрозы (Неем 4).","Щиты и копья перечислены среди вооружения воинов Озии (2 Пар 26, 14).","Жителям Иерусалима поручено по очереди нести стражу (Неем 7, 3).","Заброс сетей описан в рассказе о рыбаках Галилеи. Это более поздняя эпоха (Мк 1, 16–20).","Иезекииль описывает вёсла корабля Тира. В игре это заимствованный приём (Иез 27, 6).","В рассказе о галилейских рыбаках братья чинят в лодке свои сети (Мк 1, 19).","По библейскому рассказу моряки Хирама ходили с людьми Соломона (3 Цар 9, 26–28).","Укрепление сетей кручёным шнуром — игровая реконструкция рыбацкого ремесла.","Иезекииль упоминает мастеров из Гевала, заделывавших швы тирских судов (Иез 27, 9)."]
const BRANCHES=[[0,1,7,2,6,3],[4,5,9,8,10,11],[12,14,16,13,15,17]]
const UNI=Vector2i(22,19)
static func init(f):
	if not f.state.has("academy"):
		f.state.academy={active=-1,progress=[],graduates=[0,0],intake=true}
		for i in TREE.size(): f.state.academy.progress.append(0.)
static func register(p):
	if not p.has("degree"):
		p.degree=[0,0,0]
		p.lessons=[0,0,0]
static func founders(h,f):
	for c in h.homes.life.families:
		var p=f.pantry(h.homes.life.families[c])
		p.degree.fill(1)
		if c in [Vector2i(24,20),Vector2i(33,24),Vector2i(14,24),Vector2i(21,24)]: p.degree[0]=2
		if c in [Vector2i(15,17),Vector2i(38,19)]: p.degree[2]=0

static func known(f,i):
	return f.state.academy.progress[i]>=TREE[i][2]*15.

static func available(f,i):
	return i>=0 and i<TREE.size() and not known(f,i) and (TREE[i][3]<0 or known(f,TREE[i][3]))

static func select(f,i):
	if not available(f,i): return
	var a=f.state.academy
	a.active=-1 if a.active==i else i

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
	if b.kind!=2 or b.worker<0 or a.active<0: return
	var i=a.active
	if not available(f,i): return
	a.progress[i]=minf(TREE[i][2]*15.,a.progress[i]+dt*(1.25 if known(f,7) else 1.))
	if known(f,i):
		a.active=-1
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
