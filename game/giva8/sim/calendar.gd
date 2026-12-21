extends RefCounted
## Календарь (ТЗ C2): 12 месяцев, дождливая и сухая пора, сельский год из Гезера.
## Дней и недель в игре нет.

const Balance = preload("res://giva8/data/balance.gd")

const MONTHS := 12
## Допленные названия есть только у четырёх месяцев; остальные идут по номерам.
const NAMED := {1: "MONTH_AVIV", 2: "MONTH_ZIV", 7: "MONTH_ETANIM", 8: "MONTH_BUL"}
## Сельский год по календарю из Гезера: месяц -> ключ перевода.
const FARM := {
	7: "FARM_OLIVES", 8: "FARM_OLIVES",
	9: "FARM_SOWING", 10: "FARM_SOWING",
	11: "FARM_LATE_SOWING", 12: "FARM_LATE_SOWING",
	1: "FARM_FLAX",
	2: "FARM_BARLEY",
	3: "FARM_WHEAT",
	4: "FARM_PRUNING", 5: "FARM_PRUNING",
	6: "FARM_SUMMER_FRUIT",
}


static func is_valid(month: int) -> bool:
	return month >= 1 and month <= MONTHS


static func is_rainy(month: int) -> bool:
	return month in Balance.RAINY_MONTHS


## Ключ названия месяца или "" для месяцев без названия.
static func name_key(month: int) -> String:
	return NAMED.get(month, "")


static func farm_key(month: int) -> String:
	return FARM[month]


static func next_month(month: int) -> int:
	return month % MONTHS + 1
