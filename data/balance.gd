extends RefCounted
## Числа баланса. Все правила в sim/ берут числа только отсюда.
## Этап 1 «Жизнь»: числа утверждены руководителем 2026-12-05 как стартовые.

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
## Уровень дома -> сколько жильцов вмещает. На этапе 1 — шатёр и хижина.
const HOUSE_CAPACITY := {1: 4, 2: 6}
const MAX_HOUSE_LEVEL := 2
## Сколько переселенцев приходит в месяц, если в городе нет голода и жажды.
const IMMIGRANTS_PER_MONTH := 8
## На сколько месяцев хлеба приносит с собой каждый переселенец.
## Руководитель 2026-12-05 оставил 6: первый год до жатвы — трудный.
const BREAD_BROUGHT_MONTHS := 6
## Через сколько месяцев подряд без воды или без хлеба семья уходит.
const LEAVE_AFTER_MONTHS := 2
## Через сколько месяцев подряд без полной воды хижина снова становится шатром.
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

# --- Постройки ---
## size — сторона квадрата в клетках, workers — сколько работников нужно.
const BUILDINGS := {
	"well": {"size": 1, "workers": 0},
	"pool": {"size": 2, "workers": 0},
	"field": {"size": 3, "workers": 4},
	"granary": {"size": 2, "workers": 2},
	"quern": {"size": 1, "workers": 2},
	"bakery": {"size": 1, "workers": 2},
}
