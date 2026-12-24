extends RefCounted
const MINES=["gold","silver","ashlar","basalt","gypsum","ochre","forge","pit","claybank","sand","salt"]
const NEW=["iron125","smelt125","smith125","linen125","fiber125","spin125","loom125","sew125","cut125","timber125","carp125","furn125","jewel125","ship125"]
const SITES={"iron125":"Железный рудник","smelt125":"Плавильня","smith125":"Кузница","linen125":"Льняное поле","fiber125":"Обработка льна","spin125":"Прядильня","loom125":"Ткацкий двор","sew125":"Швейная мастерская","cut125":"Лесоруб","timber125":"Лесной склад","carp125":"Плотницкая","furn125":"Мебельная мастерская","jewel125":"Ювелирная мастерская","ship125":"Верфь","claybank":"Глиняный карьер","sand":"Песчаный карьер","salt":"Соляные бассейны","gold":"Золотой рудник","silver":"Серебряный рудник","ashlar":"Двор известняка","basalt":"Базальтовый карьер","gypsum":"Гипсоварня","ochre":"Двор охры","grove":"Лесной двор","pit":"Каменоломня","kilns":"Кирпич и известь","joiner":"Плотницкая","flax":"Льняной двор","hides":"Кожевенная","forge":"Рудник и кузница"}
const START=[[31,8,"gold"],[25,8,"silver"],[8,5,"ashlar"],[44,15,"basalt"],[34,8,"gypsum"],[40,12,"ochre"],[7,21,"grove"],[5,7,"pit"],[7,25,"kilns"],[7,27,"joiner"],[25,25,"flax"],[25,30,"hides"],[35,13,"forge"],[13,15,"claybank"],[10,15,"sand"],[32,46,"salt"]]
const JOBS={"iron125":["Руда"],"smelt125":["Железо"],"smith125":["Орудия"],"linen125":["Лён"],"fiber125":["Волокно","Верёвка"],"spin125":["Нить","Пряжа"],"loom125":["Холст","Ткань"],"sew125":["Паруса","Туника","Мешок","Накидка","Покрывало","Пурпурная одежда"],"cut125":["Бревно"],"timber125":["Дерево","Дрова","Уголь"],"carp125":["Доски","Рукоять"],"furn125":["Мебель","Ложе"],"jewel125":["Драгоценности"],"ship125":["Торговое судно"],"gold":["Золотая руда","Золотой концентрат","Золотой слиток","Сусальное золото","Золотое украшение"],"silver":["Серебряная руда","Серебряный концентрат","Серебряный слиток","Серебряный лист","Серебряная накладка"],"ashlar":["Известняк","Тёсаный блок"],"basalt":["Базальт","Базальтовая плита"],"gypsum":["Гипсовый камень","Жжёный гипс","Сухая штукатурка"],"ochre":["Охра","Пигмент"],
 "grove":["Бревно","Дерево","Стебли","Корзина","Циновка","Дрова","Уголь"],
 "pit":["Камень","Зернотёрка"],"claybank":["Глина"],"sand":["Песок"],"salt":["Соль"],
 "kilns":["Кирпич","Известь"],
 "joiner":["Доски","Рукоять","Мебель","Ложе","Уголь"],
 "flax":["Лён","Волокно","Верёвка","Нить","Холст","Туника","Мешок","Краситель","Крашеная пряжа","Покрывало","Пурпурная одежда","Пряжа","Накидка"],
 "hides":["Кожа","Сандалии","Бурдюк","Упряжь"],
 "forge":["Руда","Железо","Орудия"]}
# Рецепты из проектной таблицы. Для основных изделий используется единая книга Craft.
const EXTRA={"Бревно":[{},4,10],"Доски":[{"Дерево":2},4,20],"Паруса":[{"Лён":2,"Ткань":1},1,180],"Торговое судно":[{"Кедр":4,"Паруса":1,"Битум":2,"Верёвка":2},1,780],"Драгоценности":[{"Золотой слиток":1,"Серебряный слиток":1,"Драгоценные камни":1},1,460],"Кедр":[{},1,40],"Битум":[{},1,30],"Драгоценные камни":[{},1,90],"Олово":[{},1,60],"Слоновая кость":[{},1,120],"Резная кость":[{},1,220],"Песок":[{},6,10],"Соль":[{},4,20],
 "Дерево":[{"Бревно":2},4,10],"Стебли":[{},6,10],"Камень":[{},6,10],"Глина":[{},6,10],"Известняк":[{},5,10],
 "Лён":[{},8,10],"Краситель":[{},2,10],"Руда":[{},4,10],"Железо":[{"Руда":2,"Уголь":1},2,40],
 "Циновка":[{"Стебли":3},2,30],"Верёвка":[{"Волокно":2},3,20],
 "Волокно":[{"Лён":4,"Вода":2},4,20],"Нить":[{"Волокно":4},4,30],
 "Холст":[{"Нить":4},2,80],"Туника":[{"Холст":1},1,110],"Мешок":[{"Ткань":1},3,50],
 "Кожа":[{"Шкура":2,"Вода":2},2,30],"Сандалии":[{"Кожа":2},3,40],
 "Бурдюк":[{"Шкура":1,"Вода":1},1,40],"Упряжь":[{"Кожа":1},2,30],
 "Рукоять":[{"Дерево":1},4,10],"Мебель":[{"Доски":3},1,70],"Ложе":[{"Доски":2,"Верёвка":1},1,80],
 "Уголь":[{"Дрова":4},2,30],"Орудия":[{"Железо":1,"Уголь":1,"Рукоять":2},2,70],
 "Зернотёрка":[{"Камень":2},1,50],"Крашеная пряжа":[{"Пряжа":4,"Краситель":1,"Вода":2,"Дрова":1},4,40],
 "Покрывало":[{"Крашеная пряжа":4},1,210],"Пурпурная одежда":[{"Накидка":1,"Пурпур":1},1,240],"Золотая руда":[{},4,20],"Золотой концентрат":[{"Золотая руда":4,"Вода":1},2,50],"Золотой слиток":[{"Золотой концентрат":2,"Уголь":1},2,100],"Сусальное золото":[{"Золотой слиток":1},2,70],"Золотое украшение":[{"Золотой слиток":1},1,140],"Серебряная руда":[{},4,10],"Серебряный концентрат":[{"Серебряная руда":4,"Вода":1},2,30],"Серебряный слиток":[{"Серебряный концентрат":2,"Уголь":1},2,70],"Серебряный лист":[{"Серебряный слиток":1},2,50],"Серебряная накладка":[{"Серебряный слиток":1},1,100],"Тёсаный блок":[{"Известняк":2},2,30],"Базальт":[{},4,10],"Базальтовая плита":[{"Базальт":2},2,40],"Гипсовый камень":[{},4,10],"Жжёный гипс":[{"Гипсовый камень":2,"Дрова":1},3,30],"Сухая штукатурка":[{"Жжёный гипс":3},3,40],"Охра":[{},4,10],"Пигмент":[{"Охра":2},2,30]}
const WEAR= {"Драгоценности":72,"Резная кость":60,"Циновка":12,"Мебель":48,"Ложе":48,"Сандалии":9,"Холст":12,"Туника":18,"Покрывало":24,"Пурпурная одежда":36}
const EQUIP={"Зернотёрка":"quern","Мешок":"granary","Верёвка":"fish","Бурдюк":"press","Упряжь":"shop","Орудия":"field"}
const PATH={"Ткань":"loom hem","Бревно":"wood split","Доски":"saw split","Паруса":"sew hem","Торговое судно":"saw lathe rope hem","Драгоценности":"engrave bind106","Песок":"dig106 sieve bag106","Соль":"brine107 sun107 rake107 bag106","Золотая руда":"vein sortore","Золотой концентрат":"stamp sluice","Золотой слиток":"refine ingot","Сусальное золото":"leaf bind106","Золотое украшение":"engrave bind106","Серебряная руда":"vein sortore","Серебряный концентрат":"stamp sluice","Серебряный слиток":"refine ingot","Серебряный лист":"leaf bind106","Серебряная накладка":"engrave bind106","Тёсаный блок":"chisel hone bind106","Базальт":"wedge sortore","Базальтовая плита":"slab hone bind106","Гипсовый камень":"wedge sortore","Жжёный гипс":"stamp calcine","Сухая штукатурка":"grind106 sieve bag106","Охра":"dig106 sortore","Пигмент":"grind106 sieve jar106",
 "Дерево":"wood split","Стебли":"reed dry","Корзина":"reed weave","Циновка":"reed mat","Дрова":"split pack",
 "Камень":"rock cutstone","Глина":"clay mix","Известняк":"wedge sortore","Зернотёрка":"cutstone mill",
 "Кирпич":"mix brick sun","Известь":"limepit lime","Рукоять":"split lathe","Мебель":"saw furniture","Ложе":"saw bed","Уголь":"split char",
 "Лён":"grow reap","Волокно":"soak dry comb","Верёвка":"comb rope","Нить":"comb spin","Холст":"spin loom","Туника":"sew hem","Мешок":"sew pack","Краситель":"garden crush","Крашеная пряжа":"dye yarnrack","Покрывало":"loom hem","Пурпурная одежда":"sew hem","Пряжа":"comb spin","Накидка":"sew hem",
 "Кожа":"soak scrape dryhide","Сандалии":"scrape sandal","Бурдюк":"scrape skin","Упряжь":"scrape belt",
 "Руда":"mine crush","Железо":"smelt cast","Орудия":"smelt smith sharpen"}
const FOOD={"Каша":"boil","Лепёшка":"flat bake","Жареное зерно":"roast","Чечевичная похлёбка":"boil","Варёные бобы":"boil","Варёный нут":"boil","Гороховая похлёбка":"boil","Жаркое":"roast","Сыр":"sour cheese","Кислое молоко":"sour","Сливочное масло":"butter","Оливковое масло":"mill press pour","Вино":"tread wine pour","Финиковый сироп":"press syrup pour","Сушёный инжир":"dry","Изюм":"dry"}
const FARM={"field":"sow grow reap straw","barley":"barley","garden":"garden","trees":"fruit","vine":"vine","olives":"olives","herd":"milk","hives":"honey","quern":"mill","bakery":"knead bake","granary":"barn","shop":"sell"}
const TITLE={"brine107":"Наполнение бассейна","sun107":"Выпаривание","rake107":"Сбор соли","vein":"Разработка жилы","sortore":"Сортировка породы","stamp":"Дробление","sluice":"Промывка","refine":"Плавка","ingot":"Литьё слитков","leaf":"Расковка листов","engrave":"Чеканка","wedge":"Раскалывание клиньями","chisel":"Тёска блока","slab":"Распил плит","hone":"Шлифовка","calcine":"Обжиг гипса","grind106":"Растирание","sieve":"Просеивание","bag106":"Наполнение мешков","jar106":"Наполнение сосудов","bind106":"Обвязка партии","dig106":"Выемка породы","wood":"Валка","split":"Колка","reed":"Срез стеблей","dry":"Сушка","weave":"Плетение","mat":"Плетение циновки","pack":"Упаковка","rock":"Добыча камня","cutstone":"Обтёска","clay":"Добыча глины","mix":"Замес","limepit":"Добыча известняка","mill":"Помол","brick":"Формовка","sun":"Сушка на солнце","lime":"Обжиг","lathe":"Подгонка","saw":"Распил","furniture":"Сборка","bed":"Натяжка основания","char":"Углежжение","grow":"Рост","reap":"Жатва","soak":"Вымачивание","comb":"Трепание","rope":"Свивание","spin":"Прядение","loom":"Ткачество","sew":"Раскрой","hem":"Шитьё","garden":"Сбор","crush":"Дробление","dye":"Окраска","yarnrack":"Сушка пряжи","scrape":"Выделка","dryhide":"Сушка кожи","sandal":"Крой подошвы","skin":"Заделка швов","belt":"Крепление пряжки","mine":"Добыча руды","smelt":"Плавка","cast":"Отливка","smith":"Ковка","sharpen":"Заточка","boil":"Варка","flat":"Раскатка","bake":"Выпечка","roast":"Обжарка","sour":"Сквашивание","cheese":"Прессование","butter":"Сбивание","press":"Отжим","pour":"Розлив","tread":"Давка винограда","wine":"Брожение","syrup":"Уваривание","fishdry":"Вяление","sow":"Посев","barley":"Жатва","fruit":"Сбор плодов","vine":"Сбор винограда","olives":"Сбор оливок","milk":"Дойка","wool":"Стрижка","meat":"Разделка","honey":"Сбор сот","knead":"Замес","barn":"Приём зерна","sell":"Выдача","straw":"Сбор соломы"}
const STEP=3.
static func recipe(c,k):
	return EXTRA[k] if k in EXTRA else c.BOOK[k]
static func init(b):
	b.bin96={}
	b.stores={}
	b.batch=""
	b.waiting="Начало смены"
	b.mode104=""
	b.cursor104=0
	b.total102=0
	b.sent102=0
	b.retry104=0.
	b.last104=JOBS[b.type][0]
static func start(f,h,id,b):
	var c=f.craft
	var items=JOBS[b.type].duplicate()
	for j in b.cursor104: items.push_back(items.pop_front())
	if not b.mode104 and not f.Orders.manual(b):
		var scores={}
		for item in items: scores[item]=f.Industry.priority_score(f,b,item)
		items.sort_custom(func(a,b2):return scores[a]>scores[b2])
	if b.mode104:
		items.erase(b.mode104)
		items.push_front(b.mode104)
	if f.Orders.manual(b): items=[f.Orders.stage(f,id,b,b.orders121[0].item)]
	var reason=""
	for k in items:
		var r=recipe(c,k)
		var cap=maxi(2,r[1]*2)
		if f.Industry.quantity(b.bin96)+r[1]>f.Industry.capacity(b):
			reason="Нет места для партии"
			continue
		if not f.Orders.manual(b) and not b.mode104 and b.bin96.get(k,0)>=r[1] and f.Industry.demand(f,k)<=0:
			continue
		if b.type=="claybank" and b.bin96.get(k,0)+r[1]>cap:
			reason="Недостаточно места для партии · ждём вывоз"
			continue
		if b.bin96.get(k,0)+b.stores.get(k,0)>=cap: continue
		var water=null
		if r[0].has("Вода"):
			water=f.supply(h,id,r[0]["Вода"])
			if water==null or water.stock<r[0]["Вода"]:
				if not reason: reason=k+" · нет воды"
				continue
		var local=true
		for x in r[0]:
			if x!="Вода" and b.bin96.get(x,0)+b.stores.get(x,0)<r[0][x]: local=false
		if not local:
			if b.type in MINES and not reason:
				for x in r[0]:
					if b.bin96.get(x,0)+b.stores.get(x,0)<r[0][x]: reason="Нужно · "+x
			continue
		var q=c.order(id,b,r[0])
		if q.error: continue
		var problem=f.Industry.extract(f,h,id,k,r[1])
		if problem:
			reason=problem
			continue
		c.collect(b,q)
		if water!=null: water.stock-=r[0]["Вода"]
		b.batch=k
		f.Orders.started(b,k)
		b.last104=k
		b.processing=0.
		b.cursor104=(JOBS[b.type].find(k)+1)%JOBS[b.type].size()
		b.waiting=""
		return
	b.waiting=reason if reason else "Ждём сырьё или сбыт"

static func plan(f,budget=null):
	var c=f.craft
	for id in f.buildings:
		if budget and budget.due(): await budget.resume
		var b=f.buildings[id]
		if not b.workers or b.type not in SITES or id not in c.doors: continue
		if f.Orders.manual(b) or f.Orders.paused(b): continue
		var needs={}
		for k in JOBS[b.type]:
			var r=recipe(c,k)
			if b.bin96.get(k,0)>=maxi(2,r[1]*2): continue
			for x in r[0]:
				if x=="Глина" and b.type=="kilns": continue
				if x=="Вода" or (x in JOBS[b.type] and x not in ["Пряжа","Накидка"]): continue
				needs[x]=maxi(needs.get(x,0),r[0][x])
		if needs: c.order(id,b,needs)
	for k in EQUIP:
		if budget and budget.due(): await budget.resume
		for id in f.buildings:
			var b=f.buildings[id]
			if b.type!=EQUIP[k] or not b.workers: continue
			if not b.has("kit104"): b.kit104={}
			b.kit104[k]=maxi(0,b.kit104.get(k,0)-1)
			if b.kit104[k]: continue
			var q=c.order(id,b,{k:1},1400 if b.type=="shop" else 0)
			if not q.error:
				c.collect(b,q)
				b.kit104[k]=12
				f.state.sales96[k]=f.state.sales96.get(k,0)+1
	for shop in f.trade.clients:
		var s=f.buildings[shop]
		if not s.workers: continue
		for k in WEAR:
			if budget and budget.due(): await budget.resume
			if not f.Industry.accepts(s,f.Industry.category(k)): continue
			if not s.get("stores",{}).get(k,0): c.order(shop,s,{k:1},1800)

static func tick(f,h,id,b,dt):
	if b.has("loading102"): return
	if not b.workers:
		b.waiting="Нет работника или дороги"
		return
	if not b.batch:
		b.retry104-=dt
		if b.retry104>0.: return
		b.retry104=1.
		start(f,h,id,b)
		if not b.batch: return
	b.waiting=""
	b.processing+=dt
	var k=b.batch
	if b.processing<STEP*PATH[k].split(" ").size(): return
	var n=recipe(f.craft,k)[1]
	if b.type=="flax" and k in ["Пряжа","Накидка"]:
		b.stores[k]=b.stores.get(k,0)+n
	else: f.craft.add(b,k,n)
	if not f.state.has("made96"): f.state.made96={}
	f.state.made96[k]=f.state.made96.get(k,0)+n
	b.total102+=n
	b.made+=n
	b.processing=0.
	b.batch=""
	b.waiting="Готово · "+k
	b.retry104=.55
	f.Orders.finish(f,id,b,b.get("job121",0))

static func pending(b,k):
	var n=0
	for q in b.get("queue104",[]):
		if q[0]==k: n+=q[1]
	return n

static func cook(f,id,b,dt):
	if not b.workers or not b.get("queue104",[]): return
	var q=b.queue104[0]
	b.processing+=dt
	var duration=.92*FOOD[q[0]].split(" ").size()
	if b.processing<duration: return
	b.processing-=duration
	b.queue104.pop_front()
	f.diet.add(b,q[0],q[1],q[2]+int(b.get("kit104",{}).get("Бурдюк",0)>0))
	b.made+=q[1]
	b.last104=q[0]
	f.state.output[q[0]]=f.state.output.get(q[0],0)+q[1]
	if q.size()>3: f.Orders.finish(f,id,b,q[3],q[1])
	f.haul.offer(id)

static func kitchen_status(b):
	if b.has("loading102"): return "Погрузка · "+b.loading102.k
	if not b.get("queue104",[]): return "Ожидание поставки"
	var q=b.queue104[0]
	var steps=FOOD[q[0]].split(" ")
	return "%s × %d · %s"%[q[0],q[1],TITLE[steps[mini(int(b.processing/.92),steps.size()-1)]]]

static func status(b):
	if b.has("loading102"): return "Погрузка · "+b.loading102.k
	if b.waiting: return b.waiting
	var steps=PATH[b.batch].split(" ")
	var idx=mini(steps.size()-1,int(b.processing/STEP))
	return "%s   ·   %s   %d/%d"%[b.batch,TITLE[steps[idx]],idx+1,steps.size()]

static func report(b):
	var lines=[SITES[b.type].to_upper()+"   ·   %d/1   ·   %d ₪"%[b.workers,b.cash],status(b),"Приоритет · "+(b.mode104 if b.mode104 else "По спросу")]
	for key in ["stores","bin96"]:
		var parts=[]
		for k in b[key]:
			if b[key][k]: parts.append(k+" "+str(b[key][k]))
		if parts: lines.append("Сырьё" if key=="stores" else "Готово")
		for i in range(0,parts.size(),2): lines.append("  ·  ".join(parts.slice(i,i+2)))
	lines.append("Выпуск %d   ·   Отгружено %d"%[b.total102,b.sent102])
	return "\n".join(lines)

