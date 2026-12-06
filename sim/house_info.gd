extends RefCounted
## Сведения о доме для окна дома: вид дома, жильцы, вода, еда, товары, что грозит
## и что нужно для роста. Чистая логика без графики.

const World = preload("res://sim/world.gd")
const Balance = preload("res://data/balance.gd")

## Виды домов по уровню (ТЗ C3). На этапе 1 их два: шатёр и хижина.
const KINDS := {1: "tent", 2: "hut"}


static func kind(level: int) -> String:
	return KINDS.get(level, "tent")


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
