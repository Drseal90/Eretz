extends RefCounted
## Сведения о доме для окна дома: вид дома, жильцы, вода, еда, товары, что грозит
## и что нужно для роста. Чистая логика без графики.

const World = preload("res://giva8/sim/world.gd")
const Balance = preload("res://giva8/data/balance.gd")
const Month = preload("res://giva8/sim/month.gd")

## Вид дома по уровню (ТЗ C3).
const KINDS := {1: "tent", 2: "hut", 3: "two_room", 4: "four_room", 5: "two_storey", 6: "noble"}

## Все девять домов по картинкам руководителя: уровень дома (0 — не жильё по уровням),
## сторона участка в клетках, жильцов, с какого этапа дом появится в игре.
const CATALOG := {
	"tent": {"level": 1, "size": 1, "people": 4, "stage": 1},
	"hut": {"level": 2, "size": 1, "people": 6, "stage": 1},
	"two_room": {"level": 3, "size": 1, "people": 8, "stage": 2},
	"three_room": {"level": 3, "size": 2, "people": 8, "stage": 2},
	"four_room": {"level": 4, "size": 2, "people": 10, "stage": 2},
	"two_storey": {"level": 5, "size": 2, "people": 12, "stage": 2},
	"noble": {"level": 6, "size": 3, "people": 14, "stage": 2},
	"artisan": {"level": 0, "size": 1, "people": 6, "stage": 3},
	"palace": {"level": 0, "size": 4, "people": 0, "stage": 8},
}
## Порядок домов на выставке.
const ORDER := ["tent", "hut", "two_room", "three_room", "four_room", "two_storey", "artisan", "noble", "palace"]


static func kind(level: int) -> String:
	return KINDS.get(level, "tent")


## Сведения о доме с выставки: какой это дом и когда он появится в игре.
static func describe_kind(k: String) -> Dictionary:
	var entry: Dictionary = CATALOG[k]
	return {
		"kind": k,
		"showcase": true,
		"level": entry["level"],
		"capacity": entry["people"],
		"stage": entry["stage"],
	}


## Можно ли открыть дом: на участке живут люди. Пустой участок — ещё не дом.
static func can_open(world: RefCounted, c: Vector2i) -> bool:
	return world.has_house(c) and world.houses[world.index_of(c)]["people"] > 0


## Всё, что окно дома показывает о доме на клетке c. Пустой словарь — дома нет.
## goods — товары дома: название товара -> количество (появятся на этапе 3).
## warnings — ключи перевода с числом месяцев, что грозит семье.
static func describe(world: RefCounted, c: Vector2i) -> Dictionary:
	if not can_open(world, c):
		return {}
	var hs: Dictionary = world.houses[world.index_of(c)]
	var people: int = hs["people"]
	var level: int = hs["level"]
	var warnings := []
	if hs["thirst"] > 0:
		warnings.append(["HOUSE_WARN_THIRST", Balance.LEAVE_AFTER_MONTHS - hs["thirst"]])
	if hs["hunger"] > 0:
		warnings.append(["HOUSE_WARN_HUNGER", Balance.LEAVE_AFTER_MONTHS - hs["hunger"]])
	# Товары, которые дом хочет на своём уровне: ключ перевода -> сколько есть.
	var goods := {}
	for good in World.wanted_goods(level):
		goods["GOOD_" + good.to_upper()] = hs["goods"].get(good, 0)
	# Что пропало (дом опустится) и чего не хватает для роста — названия нужд.
	var fading := []
	for pair in Month.fading(hs):
		fading.append(pair[0])
	var missing := []
	if fading.is_empty() and level < Balance.MAX_HOUSE_LEVEL and not hs["status"].is_empty():
		missing = Month.next_level_missing(hs)
	return {
		"kind": kind(level),
		"showcase": false,
		"level": level,
		"people": people,
		"capacity": World.house_capacity(level),
		"workers": World.house_workers(people, level),
		"water": hs["water"],
		"bread": hs["bread"],
		"bread_months": hs["bread"] / maxi(1, people * Balance.BREAD_PER_PERSON),
		"goods": goods,
		"warnings": warnings,
		"fading": fading,
		"missing": missing,
		"top": level >= Balance.MAX_HOUSE_LEVEL,
	}
