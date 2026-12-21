extends RefCounted
## Состояние города: карта, дороги, жильё, постройки, календарь. Чистая логика без графики.
## Правила возвращают "" при успехе или ключ перевода с причиной отказа.
## Месячный расчёт (вода, хлеб, жители) — в sim/month.gd.

const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Water = preload("res://sim/water.gd")

const SAVE_VERSION := 7
const MAX_SIZE := 512
## Наибольшая высота клетки (ТЗ C1: уровни 0–4).
const MAX_LEVEL := 4
## Точка входа или выхода не задана.
const NO_CELL := Vector2i(-1, -1)

const REFUSE_OUT := "REFUSE_OUT"
const REFUSE_TERRAIN := "REFUSE_TERRAIN"
const REFUSE_OCCUPIED := "REFUSE_OCCUPIED"
const REFUSE_NOTHING := "REFUSE_NOTHING"
const REFUSE_UNEVEN := "REFUSE_UNEVEN"
const REFUSE_WELL_HIGH := "REFUSE_WELL_HIGH"
const REFUSE_NO_ROAD := "REFUSE_NO_ROAD"
const REFUSE_HAS_ROADBLOCK := "REFUSE_HAS_ROADBLOCK"
const REFUSE_NO_MONEY := "REFUSE_NO_MONEY"
const REFUSE_NEED_ROCK := "REFUSE_NEED_ROCK"
const REFUSE_NEED_FOREST := "REFUSE_NEED_FOREST"
const REFUSE_NEED_WADI := "REFUSE_NEED_WADI"
const REFUSE_WELL_DEEP := "REFUSE_WELL_DEEP"
const REFUSE_NOT_STORE := "REFUSE_NOT_STORE"
const REFUSE_NO_NEED := "REFUSE_NO_NEED"
const REFUSE_NO_LIME := "REFUSE_NO_LIME"
const REFUSE_LANDMARK := "REFUSE_LANDMARK"
## Названия земли в Balance.NEAR -> тип клетки и отказ, если её рядом нет.
const NEAR_LAND := {"rock": [Terrain.ROCK, REFUSE_NEED_ROCK], "forest": [Terrain.FOREST, REFUSE_NEED_FOREST], "wadi": [Terrain.WADI, REFUSE_NEED_WADI]}

## Значения клетки в массиве дорог: 0 — нет дороги, 1 — дорога, 2 — дорога с заставой.
const ROADBLOCK := 2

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
## Номер клетки -> участок. Сохраняются: people, level, bread, cistern (кувшинов в
## цистерне), thirst и hunger (месяцев подряд без воды и хлеба), lack (потребность ->
## месяцев подряд без неё), goods (товар -> сколько в доме).
## Пересчитываются каждый месяц: tax (сколько шекелей налога дом заплатил; -1 —
## сборщик не дошёл), used (товар -> израсходован ли в этом месяце),
## why (товар -> ключ перевода с причиной, почему его не хватило), water (WATER_*), sources
## (дороги у источника воды), status (потребность -> есть ли она в этом месяце),
## bakery (пекарня рядом), water_ok (на пустой участок доходит вода),
## water_room (скольких новых жильцов дом ещё может напоить).
var houses := {}
## Номер постройки -> type, x, y, stock (запас), sown (доля засеянного поля),
## grown (что засеяли в последний сев: помнится и после жатвы, до нового сева),
## workers (сколько работников пришло в последний месяц), goods (у склада:
## товар -> сколько лежит), planted (год постройки: по нему считается, когда
## сад, роща или виноградник начнут плодоносить), tooled (работает ли с орудиями
## труда; пересчитывается, в сохранение не идёт).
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
## Казна в шекелях (ТЗ C9); меньше нуля — долг.
var treasury: int = Balance.START_TREASURY
## Сколько потрачено на стройку с начала месяца.
var spent := 0
## Счета казны с начала года и за прошлый год: tax, wages, build.
var books := new_books()
var books_last := new_books()
## Торговля с караванами: товар -> "sell" (продавать) или "buy" (покупать);
## товара нет в словаре — не торговать.
var trade := {}
# Материалы от расчистки доступны до постройки первого склада.
var harvested := {"wood": 0, "stone": 0}
## Последний приход каравана (заполняет sim/month.gd, в сохранение не идёт):
## name, sold и bought (товар -> сколько), income, spend, duty.
var caravan_log := {}
## Доли шекеля, не дошедшие до целого в налогах, жалованье и процентах: копятся
## до следующего месяца (в сохранение не идут).
var carry := {"tax": 0.0, "wages": 0.0, "interest": 0.0}
## Название карты (папка в missions/); пусто — пробная карта из генератора.
var map_name := ""
## Климат карты (ТЗ C5): ключ из Balance.WATER_CLIMATES или "" — движок воды выключен,
## дождь каждый год одинаковый.
var climate := ""
## Настоящие высоты клеток, метры над морем (карты по спутниковой модели), и сторона
## клетки в метрах. Нужны только картинке (view/relief.gd): правила знают уровни 0–4.
## Пусто — высоты картинке дают уровни.
var ground := PackedFloat32Array()
var cell_size := 0.0
## Клетки, где переселенцы входят на карту и уходят с неё (ТЗ E3); NO_CELL — не заданы.
var entry := NO_CELL
var exit_point := NO_CELL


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
	treasury = Balance.START_TREASURY
	spent = 0
	books = new_books()
	books_last = new_books()
	trade = {}
	caravan_log = {}
	carry = {"tax": 0.0, "wages": 0.0, "interest": 0.0}
	map_name = ""
	climate = ""
	ground = PackedFloat32Array()
	cell_size = 0.0
	entry = NO_CELL
	exit_point = NO_CELL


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
	return in_bounds(c) and roads[index_of(c)] != 0


## Стоит ли на клетке дороги застава: ходоки служб и торговцы через неё не проходят.
func has_roadblock(c: Vector2i) -> bool:
	return in_bounds(c) and roads[index_of(c)] == ROADBLOCK


func roadblock_count() -> int:
	return roads.count(ROADBLOCK)


func has_house(c: Vector2i) -> bool:
	return in_bounds(c) and houses.has(index_of(c))


## Номер постройки на клетке или 0.
func building_at(c: Vector2i) -> int:
	return occupied[index_of(c)] if in_bounds(c) else 0


func is_free(c: Vector2i) -> bool:
	return not has_road(c) and not has_house(c) and building_at(c) == 0


func road_count() -> int:
	return roads.size() - roads.count(0)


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


## Сколько жильцов дома работает. Знать не работает.
static func house_workers(people: int, level: int = 1) -> int:
	return 0 if level >= Balance.NOBLE_LEVEL else floori(people * Balance.WORKER_SHARE)


## Сколько кувшинов вмещает цистерна дома; до CISTERN_LEVEL цистерны нет.
static func cistern_capacity(level: int) -> int:
	return house_capacity(level) * Balance.CISTERN_JUGS_PER_PERSON if level >= Balance.CISTERN_LEVEL else 0


## Привлекательность места: сумма очков построек и родников не дальше APPEAL_RADIUS клеток.
func appeal_at(c: Vector2i) -> int:
	var seen := {}
	var sum := 0
	var r: int = Balance.APPEAL_RADIUS
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var n := c + Vector2i(dx, dy)
			if not in_bounds(n):
				continue
			if terrain_at(n) == Terrain.SPRING:
				sum += Balance.APPEAL["spring"]
			var id := building_at(n)
			if id != 0 and not seen.has(id):
				seen[id] = true
				sum += Balance.APPEAL.get(buildings[id]["type"], 0)
	return sum


# --- Дороги ---

func check_road(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not is_free(c):
		return REFUSE_OCCUPIED
	if unusable89(index_of(c)): return refusal89(c)
	if not Terrain.can_road(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


func place_road(c: Vector2i) -> String:
	var refusal := check_road(c)
	if refusal == "":
		roads[index_of(c)] = 1
		changed.emit()
	return refusal


# --- Вход и выход переселенцев ---

## Вход и выход ставятся на клетку, по которой можно пройти (годится под дорогу).
func check_gate(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if unusable89(index_of(c)): return refusal89(c)
	if not Terrain.can_road(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


func set_entry(c: Vector2i) -> String:
	var refusal := check_gate(c)
	if refusal == "":
		entry = c
		changed.emit()
	return refusal


func set_exit(c: Vector2i) -> String:
	var refusal := check_gate(c)
	if refusal == "":
		exit_point = c
		changed.emit()
	return refusal


# --- Заставы ---

## Застава ставится только на готовую дорогу.
func check_roadblock(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not has_road(c):
		return REFUSE_NO_ROAD
	if has_roadblock(c):
		return REFUSE_HAS_ROADBLOCK
	return ""


func place_roadblock(c: Vector2i) -> String:
	var refusal := check_roadblock(c)
	if refusal == "":
		roads[index_of(c)] = ROADBLOCK
		changed.emit()
	return refusal


# --- Жильё ---

const SHORE_ONLY = ["shipyard", "ferry", "fishing_pier", "dock", "sea_export_warehouse"]
const BEACH_REFUSAL = "Пляж · оставьте одну клетку между зданием и водой"
var shore89=PackedFloat32Array()
var change89=PackedFloat32Array()
const FLOODED89="Затоплено · дождитесь спада воды"
const LOST89="Размытый берег · грунт ниже уровня моря"
func unusable89(i:int)->bool:
	return not change89.is_empty() and change89[i]>0.
func refusal89(c:Vector2i)->String:
	if in_bounds(c) and unusable89(index_of(c)):
		return LOST89 if change89[index_of(c)]==2. else FLOODED89
	return BEACH_REFUSAL

func beach_cell(c: Vector2i,original=false) -> bool:
	if map_name != "more_stend" or width != 96: return false
	for dx in range(-1,2):
		for dy in range(-1,2):
			var p := c + Vector2i(dx,dy)
			if not in_bounds(p): continue
			if original or shore89.is_empty():
				if terrain_at(p) in [Terrain.SEA,Terrain.WATER,Terrain.SPRING]: return true
			elif shore89[index_of(p)]>0 or terrain_at(p)==Terrain.SPRING: return true
	return false

func beach_blocks(c: Vector2i, kind: String = "house") -> bool:
	return (in_bounds(c) and unusable89(index_of(c))) or (kind not in SHORE_ONLY and beach_cell(c))

func check_house(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not is_free(c):
		return REFUSE_OCCUPIED
	if beach_blocks(c): return refusal89(c)
	if not Terrain.can_build(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


static func new_house() -> Dictionary:
	return {
		"people": 0, "level": 1, "bread": 0, "cistern": 0,
		"thirst": 0, "hunger": 0, "lack": {}, "goods": {}, "used": {}, "why": {}, "tax": 0,
		"water": WATER_NONE, "sources": PackedInt32Array(),
		"status": {}, "bakery": false, "water_ok": false, "water_room": 0, "water_why": "",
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
		if beach_blocks(c,type): return refusal89(c)
		if not Terrain.can_build(terrain_at(c)):
			return REFUSE_TERRAIN
		if level_at(c) != lv:
			return REFUSE_UNEVEN
	if type == "well" and not Water.can_dig_well(self, origin):
		return REFUSE_WELL_DEEP if Water.is_on(self) else REFUSE_WELL_HIGH
	if Balance.NEAR.has(type):
		var land: Array = NEAR_LAND[Balance.NEAR[type]]
		if not _land_near(cells, land[0]):
			return land[1]
	return ""


## Есть ли клетка нужной земли не дальше NEAR_REACH клеток от постройки.
func _land_near(cells: Array[Vector2i], land: int) -> bool:
	var r: int = Balance.NEAR_REACH
	for c in cells:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if in_bounds(n) and terrain_at(n) == land:
					return true
	return false


func place_building(type: String, origin: Vector2i) -> String:
	var refusal := check_building(type, origin)
	if refusal == "":
		var id := next_building_id
		next_building_id += 1
		buildings[id] = {"type": type, "x": origin.x, "y": origin.y, "stock": 0, "sown": 0.0, "grown": 0.0, "workers": 0, "goods": {}, "planted": year, "tooled": false, "plaster": false, "silt": 0, "dry": false}
		for c in building_cells(id):
			occupied[index_of(c)] = id
		changed.emit()
	return refusal


## Ставит старую рощу или виноградник: посажены давно и плодоносят сразу.
func place_old(type: String, origin: Vector2i) -> String:
	var id := next_building_id
	var refusal := place_building(type, origin)
	if refusal == "":
		buildings[id]["planted"] = year - Balance.OLD_GROVE_YEARS
	return refusal


## Плодородие поля от 0.5 до 1: клетки зелёной земли дают полный урожай, прочие — часть.
func field_fertility(id: int) -> float:
	return land_share(id, Terrain.FERTILE)


## Доля от 0.5 до 1: клетки нужной земли считаются целиком, прочие — частью.
## Зелёная земля одна и для полей, и для выпаса (решение руководителя 2026-12-06).
func land_share(id: int, land: int) -> float:
	var cells := building_cells(id)
	var sum := 0.0
	for c in cells:
		var t := terrain_at(c)
		var fits: bool = Terrain.is_green(t) if Terrain.is_green(land) else t == land
		sum += 1.0 if fits else Balance.POOR_SOIL_SHARE
	return sum / cells.size()


## Какой товар даёт постройка этого вида; "" — никакого.
static func product_of(type: String) -> String:
	for table: Dictionary in [Balance.FIELDS, Balance.ORCHARDS, Balance.DIGS, Balance.WORKSHOPS]:
		if table.has(type):
			return table[type]["good"]
	return ""


## Сколько своего товара вмещает постройка.
static func stock_cap(type: String) -> int:
	return Balance.BUILDINGS[type].get("cap", Balance.WORKSHOP_STOCK)


## Через сколько лет сад, роща или виноградник даст первый урожай; 0 — уже плодоносит.
func years_to_bear(id: int) -> int:
	var b: Dictionary = buildings[id]
	if not Balance.ORCHARDS.has(b["type"]):
		return 0
	return maxi(0, int(b["planted"]) + Balance.ORCHARDS[b["type"]]["bears_year"] - 1 - year)


## Сколько единиц товара дом с таким числом жильцов тратит в месяц: доля по числу
## жильцов, округлённая до целого, но не меньше единицы.
static func goods_use(good: String, people: int) -> int:
	return maxi(1, roundi(people * Balance.GOODS_PER_PERSON[good]))


## Какие товары берёт дом этого уровня: нужные ему и следующему уровню.
static func wanted_goods(level: int) -> Array:
	var list := []
	for good: String in Balance.GOODS:
		if level + 1 >= Balance.GOOD_FROM_LEVEL[good]:
			list.append(good)
	return list


## Сколько товара лежит на всех складах.
func load_harvest(data) -> bool:
	if not data is Dictionary or not _has_numbers(data, ["wood","stone"]): return false
	var inventory = _read_goods(data)
	if inventory == null: return false
	harvested = inventory
	return true

func goods_total(good: String) -> int:
	var n: int = harvested.get(good, 0)
	for id in buildings:
		n += buildings[id]["goods"].get(good, 0)
	return n


## Забирает со складов города amount единиц товара (склады — по порядку постройки).
func _take_goods(good: String, amount: int) -> void:
	if good in harvested:
		var used := mini(amount, harvested[good])
		harvested[good] -= used
		amount -= used
	var ids := buildings.keys()
	ids.sort()
	for id in ids:
		var shelf: Dictionary = buildings[id]["goods"]
		var take: int = mini(amount, shelf.get(good, 0))
		if take > 0:
			shelf[good] -= take
			amount -= take


## Скольких человек круглый год кормят поля города: считается только то, что
## засеяно в последний сев (новое поле до первого сева никого не кормит),
## и десятая часть урожая остаётся про запас.
func fields_feed() -> int:
	var crop := 0.0
	for id in buildings:
		if buildings[id]["type"] == "field":
			crop += Balance.FIELD_YIELD * field_fertility(id) * buildings[id]["grown"]
	return floori(crop * (1.0 - Balance.HARVEST_RESERVE) / (Calendar.MONTHS * Balance.BREAD_PER_PERSON))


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


## Сколько воды во всех водоёмах и цистернах города.
func water_stored() -> int:
	var n := 0
	for id in buildings:
		if Balance.RAIN_STORES.has(buildings[id]["type"]):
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


# --- Казна ---

static func new_books() -> Dictionary:
	return {"tax": 0, "wages": 0, "build": 0, "sold": 0, "bought": 0, "interest": 0}


# --- Торговля ---

## Что можно выбрать для товара: "" — не торговать, "sell" — если какой-то
## караван его покупает, "buy" — если какой-то караван его продаёт.
static func trade_options(good: String) -> Array:
	var list := [""]
	for kind in [["sell", "buys"], ["buy", "sells"]]:
		for caravan: Dictionary in Balance.CARAVANS:
			if caravan[kind[1]].has(good) and not kind[0] in list:
				list.append(kind[0])
	return list


## Переключает торговлю товаром на следующий вариант по кругу.
func cycle_trade(good: String) -> void:
	var options := trade_options(good)
	var next: String = options[(options.find(trade.get(good, "")) + 1) % options.size()]
	if next == "":
		trade.erase(good)
	else:
		trade[good] = next
	changed.emit()


## Цена инструмента в шекелях; снос и всё, чего нет в таблице, — бесплатно.
static func cost_of(tool: String) -> int:
	return Balance.COSTS.get(tool, 0)


## Цена в клетке c: колодец тем дороже, чем глубже до воды (ТЗ C5).
func cost_at(tool: String, c: Vector2i) -> int:
	return Water.well_cost(self, c) if tool == "well" else cost_of(tool)


## Хватает ли казны: стройка не может увести её в долг глубже DEBT_LIMIT.
func can_afford(tool: String, c: Vector2i = NO_CELL) -> bool:
	var cost := cost_at(tool, c)
	return cost == 0 or treasury - cost >= -Balance.DEBT_LIMIT


## Уход за хранилищем воды (ТЗ C5): «plaster» — обмазать цистерну известью, чтобы
## не текла; «clean» — вычистить ил, который отнимает вместимость.
func check_care(tool: String, c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	var id := building_at(c)
	if id == 0 or not Balance.RAIN_STORES.has(buildings[id]["type"]):
		return REFUSE_NOT_STORE
	var b: Dictionary = buildings[id]
	if tool == "plaster" and (not (b["type"] in Balance.PLASTER_TYPES) or b["plaster"]):
		return REFUSE_NO_NEED
	# Обмазка требует извести: её жгут в печи из камня и держат на складе.
	if tool == "plaster" and goods_total("lime") < Balance.PLASTER_LIME:
		return REFUSE_NO_LIME
	if tool == "clean" and b["silt"] <= 0:
		return REFUSE_NO_NEED
	return ""


func care(tool: String, c: Vector2i) -> String:
	var refusal := check_care(tool, c)
	if refusal == "":
		var b: Dictionary = buildings[building_at(c)]
		if tool == "plaster":
			b["plaster"] = true
			_take_goods("lime", Balance.PLASTER_LIME)
		else:
			b["silt"] = 0
		changed.emit()
	return refusal


func _place(tool: String, c: Vector2i, only_check: bool) -> String:
	match tool:
		"road": return check_road(c) if only_check else place_road(c)
		"house": return check_house(c) if only_check else place_house(c)
		"roadblock": return check_roadblock(c) if only_check else place_roadblock(c)
		"demolish": return check_demolish(c) if only_check else demolish(c)
		"plaster", "clean": return check_care(tool, c) if only_check else care(tool, c)
	return check_building(tool, c) if only_check else place_building(tool, c)


## Можно ли игроку построить это здесь: сначала место, потом деньги.
func check_buy(tool: String, c: Vector2i) -> String:
	var refusal := _place(tool, c, true)
	if refusal == "" and not can_afford(tool, c):
		return REFUSE_NO_MONEY
	return refusal


## Игрок строит за деньги казны. Правила place_* денег не берут: ими пользуются
## загрузка сохранения и создание карты.
func buy(tool: String, c: Vector2i) -> String:
	var refusal := check_buy(tool, c)
	if refusal == "":
		var cost := cost_at(tool, c)
		_place(tool, c, false)
		treasury -= cost
		spent += cost
		books["build"] += cost
		if cost > 0:
			changed.emit()
	return refusal


# --- Снос ---

func check_demolish(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if is_free(c):
		return REFUSE_NOTHING
	# Памятные постройки карты (древняя крепость, башня у родника) не сносятся.
	var landmark := building_at(c)
	if landmark != 0 and buildings[landmark]["type"] in Balance.LANDMARKS:
		return REFUSE_LANDMARK
	return ""


func demolish(c: Vector2i) -> String:
	var refusal := check_demolish(c)
	if refusal == "":
		var i := index_of(c)
		# Снос на заставе убирает только её: дорога остаётся.
		if roads[i] == ROADBLOCK:
			roads[i] = 1
			changed.emit()
			return refusal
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
			"cistern": hs["cistern"], "thirst": hs["thirst"], "hunger": hs["hunger"],
			"lack": hs["lack"].duplicate(), "goods": hs["goods"].duplicate(),
		})
	var ids := buildings.keys()
	ids.sort()
	var building_list := []
	for id in ids:
		var b: Dictionary = buildings[id]
		building_list.append({
			"type": b["type"], "x": b["x"], "y": b["y"], "stock": b["stock"], "sown": b["sown"], "grown": b["grown"],
			"goods": b["goods"].duplicate(), "planted": b["planted"], "plaster": b["plaster"], "silt": b["silt"],
		})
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
		"treasury": treasury,
		"spent": spent,
		"books": books.duplicate(),
		"books_last": books_last.duplicate(),
		"trade": trade.duplicate(),
		"harvested": harvested.duplicate(),
		"carry": carry.duplicate(),
		"map": map_name,
		"climate": climate,
		"ground": "" if ground.is_empty() else Marshalls.raw_to_base64(ground.to_byte_array()),
		"cell_size": cell_size,
		"entry": [entry.x, entry.y],
		"exit": [exit_point.x, exit_point.y],
	}


## Возвращает мир или null, если данные не годятся.
## Сохранения этапа 0 (версия 1) читаются: участки в них пустые, календарь с начала.
## Сохранения этапа 1 (версия 2) читаются целиком.
## Сохранения этапа 2 (версия 3) читаются целиком: товаров в них ещё нет.
## Сохранения части 3а (версия 4) читаются целиком: казна в них — стартовая.
## Сохранения части 3б (версия 5) читаются целиком: торговля в них не настроена.
## Сохранения части 3в (версия 6) читаются целиком: входа и выхода в них нет.
static func from_dict(d: Dictionary) -> RefCounted:
	for key in ["version", "width", "height", "seed", "terrain", "levels", "roads", "houses"]:
		if not d.has(key):
			return null
	if not _has_numbers(d, ["version","width","height","seed"]): return null
	for field in ["version","width","height","seed"]:
		if not is_finite(float(d[field])) or float(d[field]) != floor(float(d[field])): return null
	var version := int(d["version"])
	if version < 1 or version > SAVE_VERSION:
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
		if not Terrain.is_valid(t[i]) or l[i] > MAX_LEVEL or r[i] > ROADBLOCK:
			return null
		if r[i] != 0 and not Terrain.can_road(t[i]):
			return null
	world.terrain = t
	world.levels = l
	world.roads = r

	for value in d["houses"]:
		var hs := new_house()
		var i := -1
		if version == 1:
			i = int(value)
		elif value is Dictionary and _has_numbers(value, ["cell", "people", "level", "bread", "thirst", "hunger"]):
			i = int(value["cell"])
			for key in ["people", "level", "bread", "thirst", "hunger"]:
				hs[key] = int(value[key])
			if version == 2:
				if not _has_numbers(value, ["low_water"]):
					return null
				hs["lack"] = {"water": int(value["low_water"])}
			else:
				if not _has_numbers(value, ["cistern"]) or not (value.get("lack") is Dictionary):
					return null
				hs["cistern"] = int(value["cistern"])
				for need in value["lack"]:
					if not (need is String) or not _has_numbers(value["lack"], [need]) or int(value["lack"][need]) < 0:
						return null
					hs["lack"][need] = int(value["lack"][need])
				if version >= 4:
					var goods = _read_goods(value.get("goods"))
					if goods == null:
						return null
					hs["goods"] = goods
		else:
			return null
		if i < 0 or i >= w * h or world.houses.has(i) or world.check_house(world.cell_of(i)) != "":
			return null
		if not Balance.HOUSE_CAPACITY.has(hs["level"]):
			return null
		if hs["people"] < 0 or hs["people"] > house_capacity(hs["level"]):
			return null
		if hs["bread"] < 0 or hs["thirst"] < 0 or hs["hunger"] < 0:
			return null
		if hs["cistern"] < 0 or hs["cistern"] > cistern_capacity(hs["level"]):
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
		# В сохранениях до этапа 2 этого числа нет: поле считается таким, как засеяно.
		var grown := float(value["grown"]) if _has_numbers(value, ["grown"]) else sown
		if int(value["stock"]) < 0 or sown < 0.0 or sown > 1.0 or grown < 0.0 or grown > 1.0:
			return null
		world.buildings[id]["stock"] = int(value["stock"])
		world.buildings[id]["sown"] = sown
		world.buildings[id]["grown"] = grown
		# Обмазка и ил появились с движком воды; в старых файлах их нет.
		if value.has("plaster") or value.has("silt"):
			if not (value.get("plaster") is bool) or not _has_numbers(value, ["silt"]) or int(value["silt"]) < 0:
				return null
			world.buildings[id]["plaster"] = value["plaster"]
			world.buildings[id]["silt"] = int(value["silt"])
		if version >= 4:
			var goods = _read_goods(value.get("goods"))
			if goods == null or not _has_numbers(value, ["planted"]):
				return null
			if not goods.is_empty() and value["type"] != "warehouse":
				return null
			for good in goods:
				if goods[good] > Balance.WAREHOUSE_PER_GOOD:
					return null
			world.buildings[id]["goods"] = goods
			world.buildings[id]["planted"] = int(value["planted"])
	world.month = int(d["month"])
	world.year = int(d["year"])
	if not Calendar.is_valid(world.month) or world.year < 1:
		return null
	if version >= 5:
		if not _has_numbers(d, ["treasury", "spent"]) or int(d["spent"]) < 0:
			return null
		world.treasury = int(d["treasury"])
		world.spent = int(d["spent"])
		var book_keys := ["tax", "wages", "build"]
		if version >= 6:
			book_keys.append_array(["sold", "bought"])
			if d.has("harvested") and not world.load_harvest(d.harvested):
				return null
			if not (d.get("trade") is Dictionary):
				return null
			for good in d["trade"]:
				if not (good is String) or not (d["trade"][good] is String) or d["trade"][good] == "" or not (d["trade"][good] in trade_options(good)):
					return null
				world.trade[good] = d["trade"][good]
		for pair in [["books", world.books], ["books_last", world.books_last]]:
			if not (d.get(pair[0]) is Dictionary) or not _has_numbers(d[pair[0]], book_keys):
				return null
			for key in book_keys:
				if int(d[pair[0]][key]) < 0:
					return null
				pair[1][key] = int(d[pair[0]][key])
			# Проценты по долгу появились с балансом по Caesar III; в старых файлах их нет.
			if _has_numbers(d[pair[0]], ["interest"]) and int(d[pair[0]]["interest"]) >= 0:
				pair[1]["interest"] = int(d[pair[0]]["interest"])
	# Доли шекеля (баланс по Caesar III); в старых файлах их нет.
	if d.get("carry") is Dictionary:
		for key in world.carry:
			if _has_numbers(d["carry"], [key]) and float(d["carry"][key]) >= 0.0 and float(d["carry"][key]) < 1.0:
				world.carry[key] = float(d["carry"][key])
	if version >= 7:
		if not (d.get("map") is String):
			return null
		world.map_name = d["map"]
		# Климат появился с движком воды; в старых файлах его нет.
		if d.has("climate"):
			if not (d["climate"] is String) or not (d["climate"] == "" or Balance.WATER_CLIMATES.has(d["climate"])):
				return null
			world.climate = d["climate"]
		# Настоящие высоты (карты по спутниковой модели); в старых файлах их нет.
		# Отсутствие высот допустимо. Неполную сетку нельзя молча заменить пустой.
		var encoded = d.get("ground", "")
		if not (encoded is String):
			return null
		if encoded == "" and (world.map_name=="etzion_gever" or d.get("cell_size",0)!=0): return null
		if encoded != "":
			var scale_m = d.get("cell_size")
			if not (scale_m is float or scale_m is int) or not is_finite(float(scale_m)) or float(scale_m) <= 0.0:
				return null
			var raw := Marshalls.base64_to_raw(encoded)
			if raw.size() != world.width * world.height * 4:
				return null
			var meters := raw.to_float32_array()
			for value in meters:
				if not is_finite(value):
					return null
			world.ground = meters
			world.cell_size = float(scale_m)
		for pair in [["entry", "set_entry"], ["exit", "set_exit"]]:
			var c = _read_cell(d.get(pair[0]))
			if c == null:
				return null
			if c != NO_CELL and world.call(pair[1], c) != "":
				return null
	for id in world.buildings:
		var b: Dictionary = world.buildings[id]
		if version < 4:
			b["planted"] = world.year
		if b["planted"] > world.year:
			return null
	return world


## Товары из сохранения: словарь «товар -> неотрицательное число» или null.
static func _read_goods(value):
	if not (value is Dictionary):
		return null
	var goods := {}
	for good in value:
		if not (good is String) or not (good in Balance.STORED) or not _has_numbers(value, [good]) or int(value[good]) < 0:
			return null
		goods[good] = int(value[good])
	return goods


## Клетка из сохранения или файла карты: [x, y]; [-1, -1] — не задана; null — мусор.
static func _read_cell(value):
	if not (value is Array) or value.size() != 2:
		return null
	if not (value[0] is float or value[0] is int) or not (value[1] is float or value[1] is int):
		return null
	return Vector2i(int(value[0]), int(value[1]))


static func _has_numbers
(d: Dictionary, keys: Array) -> bool:
	for key in keys:
		if not (d.get(key) is float or d.get(key) is int):
			return false
	return true
