extends RefCounted
# Stable, zero-based identifiers. Each row starts with its original reference building.
const NAMES=[[],
 ["Две стойки","Высокий конёк","Три опоры","Открытый полог","Двойной шатёр","Ветрозащита"],
 ["Гончарный навес","Узкая клеть","Сырцовая пристройка","Глубокое крыльцо","Две клети","Угловой навес","Задняя терраса","На уступе","Хлебный навес","Ступенчатая кровля","Длинная стена","Мастерская под тканью"],
 ["Ткацкий двор","Боковая кладовая","Два крыла","Двор под лозой","Открытая колоннада","Проход у стены","Двор на террасе","Двойная кладовая","Угловая галерея","Малая давильня","Двор с портиком","Укрытый двор"],
 ["Лестница у фасада","Верхняя терраса","Боковой подъём","Смещённая горница","Лестница с поворотом","Угловой балкон","Две горницы","Крыша с сушильней","Террасный дом","Затенённый балкон"],
 ["Галерея ткачей","Галерея на трёх опорах","Ступенчатое крыло","Открытый двор","Галерея под лозой","Угловая лоджия","Высокий портик","Двор с двумя крыльями","На каменном уступе","Галерея с тканями"],
 ["Усадьба с виноградником","Садовая усадьба","Два павильона","Парадная лестница","Угловая усадьба","Террасная усадьба"],
 ["Тронный зал","Дворец с боковыми залами","Большой портик"]]
const CORNERS=[[],[3],[5,10],[8,5],[5,2],[5,7],[4,2],[1]]
const LEDGES=[[],[5],[7,9],[6,9],[8,4],[8,2],[5,3],[2]]
static func label(l,k): return "%02d · %s" % [k+1,NAMES[l][k]]
static func choose(h,t,c,l,d):
	var n=t.size(l)
	var hash_id=posmod(hash([c,l,h.w.seed_value,591]),10007)
	var high=-INF
	var low=INF
	for i in t.area(c,l):
		var y=h.ground(i).y
		high=maxf(high,y)
		low=minf(low,y)
	var corners=false
	for delta in [1,3]:
		var p=t.doorstep(c,n,(d+delta)%4)
		if h.w.in_bounds(p) and h.m.level(h.w.index_of(p))>=2: corners=true
	var preferred=LEDGES[l] if high-low>.107 else (CORNERS[l] if corners else [])
	var costs=[]
	for k in NAMES[l].size():
		var cost=posmod(hash_id+47*k,101)*.001
		if k in preferred: cost-=1.2
		for b in t.life.families:
			if t.plots[b]!=l or t.life.families[b].get("plan",-1)!=k: continue
			cost+=1.45+9./maxf(1.,c.distance_squared_to(b)*.08)
		costs.append(cost)
	return costs.find(costs.min())
