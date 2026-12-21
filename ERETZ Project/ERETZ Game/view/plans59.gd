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
# Keep one of each design at its exhibition lot, independent of neighbouring terrain.
const SHOWCASE={
	Vector2i(14,55):101,
	Vector2i(47,54):102,
	Vector2i(16,40):103,
	Vector2i(8,29):104,
	Vector2i(18,29):105,
	Vector2i(18,40):106,
	Vector2i(71,10):201,
	Vector2i(3,14):202,
	Vector2i(11,40):203,
	Vector2i(78,7):204,
	Vector2i(74,10):205,
	Vector2i(27,32):206,
	Vector2i(65,19):207,
	Vector2i(31,20):208,
	Vector2i(5,29):209,
	Vector2i(73,31):210,
	Vector2i(11,26):211,
	Vector2i(11,29):212,
	Vector2i(39,19):301,
	Vector2i(48,26):302,
	Vector2i(45,23):303,
	Vector2i(54,40):304,
	Vector2i(34,26):305,
	Vector2i(44,30):306,
	Vector2i(49,11):307,
	Vector2i(47,33):308,
	Vector2i(37,30):309,
	Vector2i(13,44):310,
	Vector2i(47,30):311,
	Vector2i(62,18):312,
	Vector2i(44,33):407,
	Vector2i(10,33):402,
	Vector2i(34,33):403,
	Vector2i(16,24):404,
	Vector2i(37,26):405,
	Vector2i(57,26):406,
	Vector2i(13,36):401,
	Vector2i(48,23):408,
	Vector2i(34,13):409,
	Vector2i(34,23):410,
	Vector2i(37,33):501,
	Vector2i(10,36):502,
	Vector2i(16,44):503,
	Vector2i(45,26):504,
	Vector2i(57,33):505,
	Vector2i(37,23):506,
	Vector2i(29,13):507,
	Vector2i(18,17):508,
	Vector2i(34,30):509,
	Vector2i(13,33):510,
	Vector2i(29,32):601,
	Vector2i(77,11):602,
	Vector2i(73,33):603,
	Vector2i(35,18):604,
	Vector2i(24,12):605,
	Vector2i(26,18):606,
	Vector2i(15,57):701,
	Vector2i(17,11):702,
	Vector2i(44,9):703}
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
