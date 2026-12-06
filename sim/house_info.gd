extends RefCounted
## Сведения о доме для окна дома: вид дома, жильцы, вода, еда, товары, что грозит
## и что нужно для роста. Чистая логика без графики.

const World = preload("res://sim/world.gd")
const Balance = preload("res://data/balance.gd")

## Вид дома по уровню (ТЗ C3). На этапе 1 растут только шатёр и хижина,
## остальные уровни появятся на этапе 2.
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
	var warnings := []
	if hs["thirst"] > 0:
		warnings.append(["HOUSE_WARN_THIRST", Balance.LEAVE_AFTER_MONTHS - hs["thirst"]])
	if hs["hunger"] > 0:
		warnings.append(["HOUSE_WARN_HUNGER", Balance.LEAVE_AFTER_MONTHS - hs["hunger"]])
	if hs["level"] == 2 and hs["low_water"] > 0:
		warnings.append(["HOUSE_WARN_DOWNGRADE", Balance.DOWNGRADE_AFTER_MONTHS - hs["low_water"]])
	var next := ""
	if hs["level"] < Balance.MAX_HOUSE_LEVEL:
		next = "HOUSE_NEXT_TENT"
	return {
		"kind": kind(hs["level"]),
		"showcase": false,
		"level": hs["level"],
		"people": people,
		"capacity": World.house_capacity(hs["level"]),
		"workers": World.house_workers(people),
		"water": hs["water"],
		"bread": hs["bread"],
		"bread_months": hs["bread"] / (people * Balance.BREAD_PER_PERSON),
		"goods": {},
		"warnings": warnings,
		"next": next,
	}
