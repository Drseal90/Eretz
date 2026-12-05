extends RefCounted
## Состояние города: карта, дороги, жильё, постройки, календарь. Чистая логика без графики.
## Правила возвращают "" при успехе или ключ перевода с причиной отказа.
## Месячный расчёт (вода, хлеб, жители) — в sim/month.gd.

const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")

const SAVE_VERSION := 2
const MAX_SIZE := 512
## Наибольшая высота клетки (ТЗ C1: уровни 0–4).
const MAX_LEVEL := 4

const REFUSE_OUT := "REFUSE_OUT"
const REFUSE_TERRAIN := "REFUSE_TERRAIN"
const REFUSE_OCCUPIED := "REFUSE_OCCUPIED"
const REFUSE_NOTHING := "REFUSE_NOTHING"
const REFUSE_UNEVEN := "REFUSE_UNEVEN"
const REFUSE_WELL_HIGH := "REFUSE_WELL_HIGH"

## Вода в доме за последний месяц.
enum { WATER_NONE, WATER_LOW, WATER_FULL }

## Что-то на карте изменилось: отрисовке пора обновиться.
signal changed

var width := 0
var height := 0
var seed_value := 0
var terrain := PackedByteArray()
var levels := PackedByteArray()
var roads := PackedByteArray()
## Номер клетки -> участок: people, level, bread, thirst, hunger, low_water
## (счётчики месяцев подряд), water (WATER_*), sources (дороги у источника воды).
var houses := {}
## Номер постройки -> type, x, y, stock (запас), sown (доля засеянного поля),
## workers (сколько работников пришло в последний месяц).
var buildings := {}
## Номер клетки -> номер постройки, 0 — пусто.
var occupied := PackedInt32Array()
var next_building_id := 1
var month: int = Balance.START_MONTH
var year: int = Balance.START_YEAR
## Итоги последнего месяца (заполняет sim/month.gd).
var report := {}
## Кто кому носил товары в последний месяц: пары [откуда, куда] номеров построек.
var transfers := []


func setup(w: int, h: int) -> void:
	width = w
	height = h
	terrain.resize(w * h)
	terrain.fill(Terrain.PLAIN)
	levels.resize(w * h)
	levels.fill(0)
	roads.resize(w * h)
	roads.fill(0)
	occupied.resize(w * h)
	occupied.fill(0)
	houses.clear()
	buildings.clear()
	next_building_id = 1
	month = Balance.START_MONTH
	year = Balance.START_YEAR
	report = {}
	transfers = []


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func index_of(c: Vector2i) -> int:
	return c.y * width + c.x


func cell_of(index: int) -> Vector2i:
	return Vector2i(index % width, index / width)


func terrain_at(c: Vector2i) -> int:
	return terrain[index_of(c)]


func level_at(c: Vector2i) -> int:
	return levels[index_of(c)]


func has_road(c: Vector2i) -> bool:
	return in_bounds(c) and roads[index_of(c)] == 1


func has_house(c: Vector2i) -> bool:
	return in_bounds(c) and houses.has(index_of(c))


## Номер постройки на клетке или 0.
func building_at(c: Vector2i) -> int:
	return occupied[index_of(c)] if in_bounds(c) else 0


func is_free(c: Vector2i) -> bool:
	return not has_road(c) and not has_house(c) and building_at(c) == 0


func road_count() -> int:
	return roads.count(1)


## Сколько участков заселено.
func settled_count() -> int:
	var n := 0
	for i in houses:
		if houses[i]["people"] > 0:
			n += 1
	return n


func population() -> int:
	var n := 0
	for i in houses:
		n += houses[i]["people"]
	return n


## Сколько ещё людей могут принять участки, к которым подведена дорога.
func free_housing() -> int:
	var n := 0
	for i in houses:
		if house_has_road(cell_of(i)):
			n += house_capacity(houses[i]["level"]) - houses[i]["people"]
	return n


static func house_capacity(level: int) -> int:
	return Balance.HOUSE_CAPACITY[level]


## Сколько жильцов дома работает.
static func house_workers(people: int) -> int:
	return floori(people * Balance.WORKER_SHARE)


# --- Дороги ---

func check_road(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not is_free(c):
		return REFUSE_OCCUPIED
	if not Terrain.can_road(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


func place_road(c: Vector2i) -> String:
	var refusal := check_road(c)
	if refusal == "":
		roads[index_of(c)] = 1
		changed.emit()
	return refusal


# --- Жильё ---

func check_house(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not is_free(c):
		return REFUSE_OCCUPIED
	if not Terrain.can_build(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


static func new_house() -> Dictionary:
	return {
		"people": 0, "level": 1, "bread": 0,
		"thirst": 0, "hunger": 0, "low_water": 0,
		"water": WATER_NONE, "sources": PackedInt32Array(),
	}


func place_house(c: Vector2i) -> String:
	var refusal := check_house(c)
	if refusal == "":
		houses[index_of(c)] = new_house()
		changed.emit()
	return refusal


## На участке селятся, только если рядом есть дорога, до которой можно дойти:
## не дальше ROAD_REACH клеток и без обрыва выше одного уровня.
func house_has_road(c: Vector2i) -> bool:
	var lv := level_at(c)
	var reach: int = Balance.ROAD_REACH
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var n := c + Vector2i(dx, dy)
			if has_road(n) and absi(level_at(n) - lv) <= 1:
				return true
	return false


# --- Постройки ---

## Клетки квадрата со стороной size; origin — дальний от зрителя угол.
static func footprint(origin: Vector2i, size: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dy in size:
		for dx in size:
			cells.append(origin + Vector2i(dx, dy))
	return cells


func building_cells(id: int) -> Array[Vector2i]:
	var b: Dictionary = buildings[id]
	return footprint(Vector2i(b["x"], b["y"]), Balance.BUILDINGS[b["type"]]["size"])


func check_building(type: String, origin: Vector2i) -> String:
	var cells := footprint(origin, Balance.BUILDINGS[type]["size"])
	for c in cells:
		if not in_bounds(c):
			return REFUSE_OUT
	var lv := level_at(origin)
	for c in cells:
		if not is_free(c):
			return REFUSE_OCCUPIED
		if not Terrain.can_build(terrain_at(c)):
			return REFUSE_TERRAIN
		if level_at(c) != lv:
			return REFUSE_UNEVEN
	if type == "well" and lv > Balance.WELL_MAX_LEVEL:
		return REFUSE_WELL_HIGH
	return ""


func place_building(type: String, origin: Vector2i) -> String:
	var refusal := check_building(type, origin)
	if refusal == "":
		var id := next_building_id
		next_building_id += 1
		buildings[id] = {"type": type, "x": origin.x, "y": origin.y, "stock": 0, "sown": 0.0, "workers": 0}
		for c in building_cells(id):
			occupied[index_of(c)] = id
		changed.emit()
	return refusal


## Плодородие поля от 0.5 до 1: клетки пашни дают полный урожай, прочие — часть.
func field_fertility(id: int) -> float:
	var cells := building_cells(id)
	var sum := 0.0
	for c in cells:
		sum += 1.0 if terrain_at(c) == Terrain.FERTILE else Balance.POOR_SOIL_SHARE
	return sum / cells.size()


## Доля нужных работников, которая пришла в последний месяц. Без работников — 1.
func staffing(id: int) -> float:
	var b: Dictionary = buildings[id]
	var need: int = Balance.BUILDINGS[b["type"]]["workers"]
	return 1.0 if need == 0 else float(b["workers"]) / need


## Общий запас в постройках одного вида.
func stock_of(type: String) -> int:
	var n := 0
	for id in buildings:
		if buildings[id]["type"] == type:
			n += buildings[id]["stock"]
	return n


func wheat_total() -> int:
	return stock_of("field") + stock_of("granary")


func flour_total() -> int:
	return stock_of("quern")


func bread_total() -> int:
	var n := stock_of("bakery")
	for i in houses:
		n += houses[i]["bread"]
	return n


# --- Снос ---

func check_demolish(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if is_free(c):
		return REFUSE_NOTHING
	return ""


func demolish(c: Vector2i) -> String:
	var refusal := check_demolish(c)
	if refusal == "":
		var i := index_of(c)
		roads[i] = 0
		houses.erase(i)
		var id := building_at(c)
		if id != 0:
			for cell in building_cells(id):
				occupied[index_of(cell)] = 0
			buildings.erase(id)
		changed.emit()
	return refusal


# --- Сохранение ---

func to_dict() -> Dictionary:
	var house_cells := houses.keys()
	house_cells.sort()
	var house_list := []
	for i in house_cells:
		var hs: Dictionary = houses[i]
		house_list.append({
			"cell": i, "people": hs["people"], "level": hs["level"], "bread": hs["bread"],
			"thirst": hs["thirst"], "hunger": hs["hunger"], "low_water": hs["low_water"],
		})
	var ids := buildings.keys()
	ids.sort()
	var building_list := []
	for id in ids:
		var b: Dictionary = buildings[id]
		building_list.append({"type": b["type"], "x": b["x"], "y": b["y"], "stock": b["stock"], "sown": b["sown"]})
	return {
		"version": SAVE_VERSION,
		"width": width,
		"height": height,
		"seed": seed_value,
		"terrain": Marshalls.raw_to_base64(terrain),
		"levels": Marshalls.raw_to_base64(levels),
		"roads": Marshalls.raw_to_base64(roads),
		"houses": house_list,
		"buildings": building_list,
		"month": month,
		"year": year,
	}


## Возвращает мир или null, если данные не годятся.
## Сохранения этапа 0 (версия 1) читаются: участки в них пустые, календарь с начала.
static func from_dict(d: Dictionary) -> RefCounted:
	for key in ["version", "width", "height", "seed", "terrain", "levels", "roads", "houses"]:
		if not d.has(key):
			return null
	var version := int(d["version"])
	if version != SAVE_VERSION and version != 1:
		return null
	var w := int(d["width"])
	var h := int(d["height"])
	if w < 1 or h < 1 or w > MAX_SIZE or h > MAX_SIZE:
		return null
	if not (d["terrain"] is String and d["levels"] is String and d["roads"] is String and d["houses"] is Array):
		return null
	var world := new()
	world.setup(w, h)
	world.seed_value = int(d["seed"])
	var t := Marshalls.base64_to_raw(d["terrain"])
	var l := Marshalls.base64_to_raw(d["levels"])
	var r := Marshalls.base64_to_raw(d["roads"])
	if t.size() != w * h or l.size() != w * h or r.size() != w * h:
		return null
	for i in w * h:
		if not Terrain.is_valid(t[i]) or l[i] > MAX_LEVEL or r[i] > 1:
			return null
		if r[i] == 1 and not Terrain.can_road(t[i]):
			return null
	world.terrain = t
	world.levels = l
	world.roads = r

	for value in d["houses"]:
		var hs := new_house()
		var i := -1
		if version == 1:
			i = int(value)
		elif value is Dictionary and _has_numbers(value, ["cell", "people", "level", "bread", "thirst", "hunger", "low_water"]):
			i = int(value["cell"])
			for key in ["people", "level", "bread", "thirst", "hunger", "low_water"]:
				hs[key] = int(value[key])
		else:
			return null
		if i < 0 or i >= w * h or world.houses.has(i) or world.check_house(world.cell_of(i)) != "":
			return null
		if not Balance.HOUSE_CAPACITY.has(hs["level"]):
			return null
		if hs["people"] < 0 or hs["people"] > house_capacity(hs["level"]):
			return null
		if hs["bread"] < 0 or hs["thirst"] < 0 or hs["hunger"] < 0 or hs["low_water"] < 0:
			return null
		world.houses[i] = hs
	if version == 1:
		return world

	if not (d.get("buildings") is Array) or not _has_numbers(d, ["month", "year"]):
		return null
	for value in d["buildings"]:
		if not (value is Dictionary) or not (value.get("type") is String):
			return null
		if not Balance.BUILDINGS.has(value["type"]) or not _has_numbers(value, ["x", "y", "stock", "sown"]):
			return null
		var id: int = world.next_building_id
		if world.place_building(value["type"], Vector2i(int(value["x"]), int(value["y"]))) != "":
			return null
		var sown := float(value["sown"])
		if int(value["stock"]) < 0 or sown < 0.0 or sown > 1.0:
			return null
		world.buildings[id]["stock"] = int(value["stock"])
		world.buildings[id]["sown"] = sown
	world.month = int(d["month"])
	world.year = int(d["year"])
	if not Calendar.is_valid(world.month) or world.year < 1:
		return null
	return world


static func _has_numbers(d: Dictionary, keys: Array) -> bool:
	for key in keys:
		if not (d.get(key) is float or d.get(key) is int):
			return false
	return true
