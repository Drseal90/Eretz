extends RefCounted
## Числа баланса. Все правила в sim/ берут числа только отсюда.
## Этапы 1 «Жизнь» и 2 «Услуги и рост домов»: числа утверждены руководителем
## 2026-12-05 как стартовые.

# --- Время (ТЗ C2) ---
## Сколько секунд длится месяц на обычной скорости.
const SECONDS_PER_MONTH := 60.0
## Скорости: пауза и три скорости.
const SPEEDS := [0.0, 1.0, 2.0, 4.0]
const START_MONTH := 7
const START_YEAR := 1
## Дождливая пора: с 8-го месяца (Бул) по 1-й (Авив).
const RAINY_MONTHS := [8, 9, 10, 11, 12, 1]

# --- Дороги ---
## На каком расстоянии от участка или постройки должна быть дорога.
const ROAD_REACH := 2

# --- Жильё и население (ТЗ C3) ---
## Уровень дома -> сколько жильцов вмещает (ТЗ C3).
const HOUSE_CAPACITY := {1: 4, 2: 6, 3: 8, 4: 10, 5: 12, 6: 14}
const MAX_HOUSE_LEVEL := 6
## Уровень дома -> что нужно, чтобы до него дойти (сверх нужного уровням ниже).
## water — воды хватает; bread — пекарня рядом и дом сыт; appeal — привлекательное
## место; trader, priest, judge, scribe, healer, guard — услуги ходоков;
## pottery, oil, wine, cloth — товары (часть 3а); food2 и food3 — два и три вида
## пищи (хлеб и ещё один или два вида из EXTRA_FOODS).
## Таблица утверждена руководителем 2026-12-06.
const LEVEL_NEEDS := {
	2: ["water"],
	3: ["bread", "trader", "pottery"],
	4: ["priest", "judge", "food2", "oil"],
	5: ["scribe", "healer", "food3", "wine", "cloth"],
	6: ["guard", "appeal"],
}
## Дом уровня знати не даёт работников (ТЗ C3).
const NOBLE_LEVEL := 6
## Сколько переселенцев приходит в месяц, если в городе нет голода и жажды.
const IMMIGRANTS_PER_MONTH := 8
## Первопоселенцы: столько жителей приходит в любой город — они живут принесённым
## хлебом. Дальше новые семьи идут, только пока засеянные поля города способны
## прокормить всех жителей круглый год. Десятую часть урожая считаем запасом.
const PIONEERS := 48
const HARVEST_RESERVE := 0.1
## Если занято меньше этой доли рабочих мест, город предупреждает игрока.
const SHORT_STAFF_SHARE := 0.75
## На сколько месяцев хлеба приносит с собой каждый переселенец.
## Руководитель 2026-12-05 оставил 6: первый год до жатвы — трудный.
const BREAD_BROUGHT_MONTHS := 6
## Через сколько месяцев подряд без воды или без хлеба семья уходит.
const LEAVE_AFTER_MONTHS := 2
## Дом помнит любую потребность два месяца: на второй месяц подряд без неё
## он опускается на уровень.
const DOWNGRADE_AFTER_MONTHS := 2
## Доля жильцов, которые работают.
const WORKER_SHARE := 0.5
## Как далеко по дороге работники ходят на работу.
const WORK_REACH := 30

# --- Вода (ТЗ C5) ---
## Кувшинов на человека в месяц.
const WATER_PER_PERSON := 1
## До этого расстояния по дороге воды хватает полностью.
const WATER_NEAR := 12
## До этого — доходит только часть; дальше воды нет.
const WATER_FAR := 24
const WATER_FAR_SHARE := 0.5
const SPRING_JUGS := 80
const WELL_JUGS := 40
## Колодец копают только в низине: не выше этого уровня высоты.
const WELL_MAX_LEVEL := 0
const POOL_CAPACITY := 300
## Сколько кувшинов водоём набирает за дождливый месяц.
const POOL_RAIN_GAIN := 60
## Сколько испаряется за сухой месяц.
const POOL_EVAPORATION := 10

## С какого уровня у дома своя цистерна и сколько кувшинов на жильца она вмещает.
## Наполняется в дождливые месяцы, поит дом, когда воды из источников не хватает.
const CISTERN_LEVEL := 4
const CISTERN_JUGS_PER_PERSON := 6

# --- «Год цистерн»: дождевая вода Гивы (числа стартовые, утверждены руководителем
# 2026-12-07; описание — art-prompts/water-system.md, часть 2) ---
## Общая цистерна квартала 2×2: сколько кувшинов вмещает. Под землёй не испаряется.
const CISTERN_CAPACITY := 300
## Сколько кувшинов за дождливый месяц даёт клетка водосбора: дорога, крыша жилого
## дома, водосборная площадка. Клетка считается, если она не ниже цистерны (или
## желоба), рядом с которой лежит: вода течёт только вниз или по ровному.
const CATCH_JUGS := {"road": 2, "roof": 3, "catchment": 6}
## Без отстойника каждую зиму ил отнимает столько кувшинов вместимости цистерны,
## но не больше этой доли от полной вместимости.
const SILT_PER_WINTER := 30
const SILT_MAX_SHARE := 0.5
## Летом, когда цистерна пуста, её чистят сами горожане; казна платит столько шекелей.
const CLEAN_COST := 15
## Что принимает воду из желобов.
const WATER_RECEIVERS := ["cistern", "pool"]
## Что вода проходит по пути к цистерне.
const WATER_PATHS := ["channel", "settling"]
## Что вырубают прямо в скале: можно ставить на клетки скалы.
const ROCK_CUT := ["cistern", "channel", "catchment", "settling"]

# --- Услуги (ТЗ C4) ---
## Как далеко по дороге от своей постройки ходит ходок.
const SERVICE_REACH := 25

# --- Привлекательность места ---
## Считаются постройки и родники не дальше этого числа клеток от дома.
const APPEAL_RADIUS := 3
## Сколько очков даёт или отнимает сосед.
const APPEAL := {"garden": 2, "altar": 1, "pool": 1, "spring": 2, "granary": -1, "quern": -1, "bakery": -1}
## Сколько очков нужно дому знати.
const APPEAL_FOR_NOBLE := 4

# --- Пища (ТЗ C6) ---
## Урожай поля на пашне в год, мер пшеницы.
const FIELD_YIELD := 240
## Доля урожая с клетки, которая не пашня.
const POOR_SOIL_SHARE := 0.5
## Сев и поздний сев по календарю из Гезера.
const SOW_MONTHS := [9, 10, 11, 12]
## Жатва пшеницы.
const HARVEST_MONTH := 3
const GRANARY_CAPACITY := 800
const QUERN_PER_MONTH := 40
const BAKERY_PER_MONTH := 40
## Сколько муки или хлеба помещается в зернотёрке и пекарне.
const WORKSHOP_STOCK := 80
## Как далеко по дороге носят зерно и муку.
const GOODS_REACH := 30
## Как далеко по дороге дома ходят в пекарню.
const BREAD_REACH := 20
const BREAD_PER_PERSON := 1
## На сколько месяцев вперёд дом запасает хлеб из пекарни.
const HOUSE_BREAD_MONTHS := 2

# --- Товары для домов (ТЗ C3, C6–C8; часть 3а, числа стартовые) ---
## Товары, которые лежат на складе и которые торговец разносит по домам.
const GOODS := ["lentils", "figs", "pottery", "oil", "wine", "cloth"]
## Виды пищи сверх хлеба.
const EXTRA_FOODS := ["lentils", "figs"]
## С какого уровня дома нужен товар. Дом берёт товары своего и следующего уровня.
const GOOD_FROM_LEVEL := {"pottery": 3, "lentils": 4, "figs": 4, "oil": 4, "wine": 5, "cloth": 5}
## Сколько товара тратит один жилец в месяц (на дом округляется до целого, не меньше 1):
## пищи — мера на 4 жильцов, остального — единица на 10 жильцов.
const GOODS_PER_PERSON := {"lentils": 0.25, "figs": 0.25, "pottery": 0.1, "oil": 0.1, "wine": 0.1, "cloth": 0.1}
## На сколько месяцев вперёд дом запасает товары у торговца.
const HOUSE_GOODS_MONTHS := 2
## Сколько единиц каждого товара вмещает склад.
const WAREHOUSE_PER_GOOD := 400
## Поля: сеют в SOW_MONTHS, жнут раз в год. good — что растёт, yield — урожай на
## пашне в год, harvest — месяц жатвы.
const FIELDS := {
	"field": {"good": "wheat", "yield": FIELD_YIELD, "harvest": HARVEST_MONTH},
	"lentil_field": {"good": "lentils", "yield": 240, "harvest": 2},
}
## Сады и рощи: сбор раз в год. bears_year — на какой год после посадки первый
## урожай (ТЗ C6: лоза — на 4-й, олива — на 6-й).
const ORCHARDS := {
	"fig_orchard": {"good": "figs", "yield": 160, "harvest": 6, "bears_year": 1},
	"olive_grove": {"good": "olives", "yield": 240, "harvest": 8, "bears_year": 6},
	"vineyard": {"good": "grapes", "yield": 240, "harvest": 6, "bears_year": 4},
}
## Добыча каждый месяц. land — на какой земле добыча полная (на прочей —
## POOR_SOIL_SHARE); без land земля не важна.
const DIGS := {
	"clay_pit": {"good": "clay", "per_month": 40},
	"pasture": {"good": "wool", "per_month": 40, "land": "pasture"},
	"quarry": {"good": "stone", "per_month": 20},
	"woodcutter": {"good": "wood", "per_month": 20},
}
## Мастерские: берут сырьё у построек вида from не дальше GOODS_REACH по дороге,
## единица сырья даёт единицу товара.
const WORKSHOPS := {
	"pottery": {"from": "clay_pit", "good": "pottery", "per_month": 40},
	"oil_press": {"from": "olive_grove", "good": "oil", "per_month": 40},
	"winery": {"from": "vineyard", "good": "wine", "per_month": 40},
	"spinnery": {"from": "pasture", "good": "yarn", "per_month": 40},
	"weaver": {"from": "spinnery", "good": "cloth", "per_month": 40},
	"brickyard": {"from": "clay_pit", "good": "brick", "per_month": 40},
	# Кузница берёт не у постройки, а привозное железо со склада (takes).
	"smithy": {"from": "warehouse", "takes": "iron", "good": "tools", "per_month": 20},
}
## Сколько лет старым рощам и виноградникам, которые уже есть на карте.
const OLD_GROVE_YEARS := 20
## Сколько старых рощ и сколько старых виноградников на пробной карте.
const OLD_GROVES_ON_MAP := 2
## При нехватке людей первыми добирают работников хлебные постройки.
const BREAD_BUILDINGS := ["field", "granary", "quern", "bakery"]

# --- Казна (ТЗ C9). Баланс по образцу Caesar III / Augustus: утверждён
# руководителем 2026-12-06 ---
## Сколько шекелей в казне в начале игры.
const START_TREASURY := 8000
## Налог, как в Caesar III: за месяц город платит
## (сумма по домам: жильцы × множитель уровня) / 2 × TAX_RATE / 100.
## Платит дом, до которого дошёл сборщик.
const TAX_MULTIPLIER := {1: 1, 2: 1, 3: 2, 4: 2, 5: 3, 6: 9}
## Ставка налога в процентах.
const TAX_RATE := 7
## С какого уровня дом без сборщика попадает в беды города (шалаши платят гроши).
const TAX_TROUBLE_LEVEL := 2
## Жалованье, как в Caesar III: столько шекелей в год на 10 работников; казна
## платит всем работающим, двенадцатую часть каждый месяц.
const WAGES_PER_10_YEAR := 30
## Стройка не может увести казну в долг глубже этого числа шекелей.
const DEBT_LIMIT := 5000
## Долг растёт на столько процентов в год (двенадцатая часть каждый месяц).
const DEBT_INTEREST := 10
## Пока казна в долгу, переселенцев приходит эта доля от обычного.
const DEBT_IMMIGRANT_SHARE := 0.5
## Цена постройки в шекелях. Снос бесплатный, деньги за снесённое не возвращаются.
const COSTS := {
	"road": 4, "house": 10, "roadblock": 10, "garden": 12, "well": 5, "pool": 80,
	"cistern": 60, "channel": 2, "catchment": 8, "settling": 10,
	"field": 40, "granary": 100, "quern": 40, "bakery": 40,
	"market": 40, "altar": 50, "court": 75, "scribe_house": 50, "healer_house": 30,
	"guard_post": 30, "tax_house": 75,
	"warehouse": 70, "lentil_field": 40, "fig_orchard": 40, "clay_pit": 40, "pottery": 40,
	"olive_grove": 40, "oil_press": 50, "vineyard": 40, "winery": 45, "pasture": 40,
	"spinnery": 40, "weaver": 40,
	"quarry": 50, "woodcutter": 40, "brickyard": 40, "smithy": 50, "caravan_yard": 100,
}

# --- Материалы и торговля (ТЗ C7, C10; часть 3в, числа стартовые, утверждены
# руководителем 2026-12-06) ---
## Материалы: лежат на складе вместе с товарами для домов, но домам не нужны.
const MATERIALS := ["stone", "brick", "wood", "iron", "tools"]
## Всё, что хранит склад.
const STORED := ["lentils", "figs", "pottery", "oil", "wine", "cloth", "stone", "brick", "wood", "iron", "tools"]
## Какая земля должна быть рядом с постройкой (не дальше NEAR_REACH клеток).
const NEAR := {"quarry": "rock", "woodcutter": "forest"}
const NEAR_REACH := 2
## Орудия труда: постройка берёт их со склада не дальше GOODS_REACH и даёт больше.
## Поля берут TOOLS_PER_HARVEST к жатве, каменоломня — TOOLS_PER_MONTH каждый месяц.
const TOOLS_BONUS := 0.25
const TOOLS_PER_HARVEST := 6
const TOOLS_PER_MONTH := 1
const TOOLS_MONTHLY_USERS := ["quarry"]
## Караваны: в какие месяцы приходят, что и сколько покупают и продают за приход.
const CARAVANS := [
	{"name": "tyre", "months": [1, 7],
		"buys": {"oil": 60, "wine": 60, "lentils": 40, "figs": 40},
		"sells": {"iron": 40, "wood": 40}},
	{"name": "egypt", "months": [4, 10],
		"buys": {"oil": 40, "wine": 40, "cloth": 40, "pottery": 40, "stone": 40, "brick": 40, "tools": 20},
		"sells": {"iron": 20, "cloth": 20}},
]
## Цены — за PRICE_PER единиц товара (повозка), как в Caesar III.
const PRICE_PER := 100
## Сколько шекелей караван платит городу за PRICE_PER единиц товара.
const SELL_PRICES := {"lentils": 30, "figs": 30, "brick": 30, "stone": 140, "pottery": 140, "wood": 35, "oil": 140, "wine": 160, "cloth": 150, "tools": 180}
## Сколько шекелей город платит каравану за PRICE_PER единиц товара.
const BUY_PRICES := {"wood": 50, "cloth": 200, "iron": 60}
## Город продаёт только то, что сверх этого запаса на складах у караванного двора.
const TRADE_KEEP := 100
## Город покупает, пока на этих складах товара меньше этого числа.
const TRADE_BUY_UP_TO := 200
## Пошлина казне за каждый приход каравана.
const CARAVAN_DUTY := 20

# --- Постройки ---
## size — сторона квадрата в клетках, workers — сколько работников нужно,
## service — какую услугу разносит ходок этой постройки,
## cap — сколько своего товара вмещает (по умолчанию WORKSHOP_STOCK).
const BUILDINGS := {
	"warehouse": {"size": 2, "workers": 2},
	"lentil_field": {"size": 3, "workers": 2},
	"fig_orchard": {"size": 2, "workers": 1},
	"clay_pit": {"size": 2, "workers": 2},
	"pottery": {"size": 1, "workers": 2},
	"olive_grove": {"size": 3, "workers": 2},
	"oil_press": {"size": 1, "workers": 2},
	"vineyard": {"size": 3, "workers": 2},
	"winery": {"size": 2, "workers": 2, "cap": 240},
	"pasture": {"size": 3, "workers": 1},
	"spinnery": {"size": 1, "workers": 2},
	"weaver": {"size": 1, "workers": 2},
	"quarry": {"size": 2, "workers": 3},
	"woodcutter": {"size": 1, "workers": 2},
	"brickyard": {"size": 2, "workers": 2},
	"smithy": {"size": 1, "workers": 2},
	"caravan_yard": {"size": 3, "workers": 3},
	"market": {"size": 2, "workers": 4, "service": "trader"},
	"altar": {"size": 1, "workers": 2, "service": "priest"},
	"court": {"size": 2, "workers": 3, "service": "judge"},
	"scribe_house": {"size": 1, "workers": 2, "service": "scribe"},
	"healer_house": {"size": 1, "workers": 2, "service": "healer"},
	"guard_post": {"size": 1, "workers": 3, "service": "guard"},
	"tax_house": {"size": 1, "workers": 2, "service": "tax"},
	"garden": {"size": 1, "workers": 0},
	"well": {"size": 1, "workers": 0},
	"pool": {"size": 2, "workers": 0},
	"cistern": {"size": 2, "workers": 0},
	"channel": {"size": 1, "workers": 0},
	"catchment": {"size": 1, "workers": 0},
	"settling": {"size": 1, "workers": 0},
	"field": {"size": 3, "workers": 2},
	"granary": {"size": 2, "workers": 2},
	"quern": {"size": 1, "workers": 2},
	"bakery": {"size": 1, "workers": 2},
}

# --- Карты (ТЗ C1, E4) ---

## Сторона карты в клетках: наименьшая и наибольшая.
const MAP_MIN_SIZE := 80
const MAP_MAX_SIZE := 140
## Проверка карты: сколько клеток пашни и клеток под застройку должно быть
## доступно от точки входа переселенцев.
const MAP_MIN_FERTILE := 300
const MAP_MIN_BUILDABLE := 2000
