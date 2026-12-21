extends RefCounted
## Движок воды (ТЗ C5). Правила без графики: сколько дождя в этом году, сколько воды
## стекает в цистерну с её водосбора, как слабеют родник и колодец после сухой зимы,
## на сколько месяцев хватит запаса.
##
## Движок включён на карте, у которой задан климат (world.climate). На карте без
## климата все функции отвечают прежними ровными числами: дождь 100%, водосбор 100%.

const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Terrain = preload("res://sim/terrain.gd")

enum { YEAR_DROUGHT, YEAR_LEAN, YEAR_NORMAL, YEAR_RICH }
const YEAR_KEYS := ["RAIN_DROUGHT", "RAIN_LEAN", "RAIN_NORMAL", "RAIN_RICH"]


static func is_on(world: RefCounted) -> bool:
	return Balance.WATER_CLIMATES.has(world.climate)


## Дождливая пора идёт с 8-го месяца одного года по 1-й месяц следующего.
## Возвращает год, в котором эта пора началась (для сухих месяцев — прошедшая пора).
static func season_year(year: int, month: int) -> int:
	return year if month >= Balance.RAINY_MONTHS[0] else year - 1


## Сколько дождя даёт пора, начавшаяся в году season, в процентах от обычного горного
## года. Число одно и то же для одной карты и одного года: его можно спросить заранее.
static func season_rain(seed_value: int, season: int, climate: String) -> int:
	if not Balance.WATER_CLIMATES.has(climate):
		return 100
	var c: Dictionary = Balance.WATER_CLIMATES[climate]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, season, "rain"])
	var drought := rng.randi_range(1, 100) <= int(c["drought"])
	var swing := rng.randi_range(-int(c["spread"]), int(c["spread"]))
	if drought:
		return maxi(1, int(c["mean"]) * Balance.DROUGHT_RAIN / 100)
	return maxi(1, int(c["mean"]) * (100 + swing) / 100)


## Дождь поры, которая идёт сейчас или только что прошла.
static func rain_now(world: RefCounted) -> int:
	return season_rain(world.seed_value, season_year(world.year, world.month), world.climate)


## Каким вышел год для своей местности: засуха, скудный, обычный или обильный.
static func year_kind(rain: int, climate: String) -> int:
	if not Balance.WATER_CLIMATES.has(climate):
		return YEAR_NORMAL
	var share: int = rain * 100 / int(Balance.WATER_CLIMATES[climate]["mean"])
	if share < Balance.RAIN_DROUGHT_BELOW:
		return YEAR_DROUGHT
	if share < Balance.RAIN_LEAN_BELOW:
		return YEAR_LEAN
	if share >= Balance.RAIN_RICH_FROM:
		return YEAR_RICH
	return YEAR_NORMAL


## Сколько дождя выпало в месяце m, в процентах от обычного дождливого месяца.
static func month_rain(world: RefCounted, m: int) -> int:
	if not Calendar.is_rainy(m):
		return 0
	if not is_on(world):
		return 100
	var rain := season_rain(world.seed_value, season_year(world.year, m), world.climate)
	return rain * int(Balance.RAIN_MONTH_WEIGHT[m]) / 100


## Сколько воды стекает с клетки c в хранилище, стоящее на высоте store_level, %.
## Вода течёт вниз: клетка ниже хранилища ему ничего не даёт.
static func runoff_at(world: RefCounted, c: Vector2i, store_level: int) -> int:
	if not world.in_bounds(c) or world.level_at(c) < store_level:
		return 0
	var id: int = world.building_at(c)
	if id != 0:
		var type: String = world.buildings[id]["type"]
		if Balance.RAIN_STORES.has(type) or type in Balance.RUNOFF_SOAK:
			return 0
		return Balance.RUNOFF_HARD
	if world.has_road(c) or world.has_house(c):
		return Balance.RUNOFF_HARD
	var t: int = world.terrain_at(c)
	if t == Terrain.ROCK:
		return Balance.RUNOFF_ROCK
	if t == Terrain.FOREST or t == Terrain.WATER or t == Terrain.SEA or t == Terrain.SPRING:
		return 0
	if Terrain.is_green(t) or t == Terrain.SAND:
		return Balance.RUNOFF_GREEN
	return Balance.RUNOFF_GROUND


## Клетки водосбора хранилища: кольцо шириной CATCH_RADIUS вокруг постройки
## (вместе с клетками за краем карты — они ничего не дают).
static func catchment_cells(world: RefCounted, id: int) -> Array[Vector2i]:
	var b: Dictionary = world.buildings[id]
	var size: int = Balance.BUILDINGS[b["type"]]["size"]
	var r: int = Balance.CATCH_RADIUS
	var cells: Array[Vector2i] = []
	for y in range(b["y"] - r, b["y"] + size + r):
		for x in range(b["x"] - r, b["x"] + size + r):
			if x >= b["x"] and x < b["x"] + size and y >= b["y"] and y < b["y"] + size:
				continue
			cells.append(Vector2i(x, y))
	return cells


## Водосбор каждого хранилища дождевой воды, в процентах от обычного набора
## (100 — как на пустой ровной земле). Клетку, до которой дотягиваются несколько
## хранилищ, они делят поровну. На карте без климата у всех 100.
static func catchments(world: RefCounted) -> Dictionary:
	var result := {}
	var stores := []
	for id: int in world.buildings:
		if Balance.RAIN_STORES.has(world.buildings[id]["type"]):
			stores.append(id)
	if not is_on(world):
		for id: int in stores:
			result[id] = 100
		return result
	var claims := {}
	var cells_of := {}
	for id: int in stores:
		cells_of[id] = catchment_cells(world, id)
		for c: Vector2i in cells_of[id]:
			claims[c] = claims.get(c, 0) + 1
	for id: int in stores:
		# Хранилище паводка наполняет русло, а не склон: водосбор ему не нужен.
		if Balance.RAIN_STORES[world.buildings[id]["type"]].has("flood"):
			result[id] = 100
			continue
		var level: int = world.level_at(Vector2i(world.buildings[id]["x"], world.buildings[id]["y"]))
		var total := 0.0
		for c: Vector2i in cells_of[id]:
			total += float(runoff_at(world, c, level)) / claims[c]
		var normal: int = cells_of[id].size() * Balance.RUNOFF_GROUND
		# Дождь падает и на саму площадку цистерны: совсем без воды она не остаётся.
		result[id] = clampi(roundi(total * 100.0 / normal), Balance.CATCH_MIN, Balance.CATCH_MAX)
	return result


## Сколько кувшинов хранилище набирает за месяц: обычный набор × дождь × водосбор.
static func store_gain(base_gain: int, rain: int, catchment: int) -> int:
	return base_gain * rain * catchment / 10000


## Насколько полон источник подземной воды, %: зависит от дождя прошедшей (или идущей)
## зимы, но не ниже low — родник и колодец слабеют, а не иссякают.
static func ground_water(world: RefCounted, low: int) -> int:
	if not is_on(world):
		return 100
	var mean: int = Balance.WATER_CLIMATES[world.climate]["mean"]
	return clampi(rain_now(world) * 100 / mean, low, Balance.SPRING_MAX)


## Сколько кувшинов родник даёт в месяце m.
static func spring_jugs(world: RefCounted, m: int) -> int:
	if not is_on(world):
		return Balance.SPRING_JUGS
	return Balance.SPRING_JUGS * int(Balance.SPRING_SEASON[m]) * ground_water(world, Balance.SPRING_MIN) / 10000


## Сколько кувшинов колодец даёт в месяц.
static func well_jugs(world: RefCounted) -> int:
	if not is_on(world):
		return Balance.WELL_JUGS
	return Balance.WELL_JUGS * mini(100, ground_water(world, Balance.WELL_MIN)) / 100


## Сколько кувшинов домашняя цистерна набирает за месяц m.
static func house_cistern_gain(world: RefCounted, m: int, capacity: int) -> int:
	if not Calendar.is_rainy(m):
		return 0
	if not is_on(world):
		return capacity
	return ceili(capacity * month_rain(world, m) / (100.0 * Balance.HOUSE_CISTERN_FILL_MONTHS))


## На сколько месяцев городу хватит воды, запасённой в водоёмах и цистернах
## (общих и домашних), если пить только её. -1 — в городе никто не живёт.
static func months_of_store(world: RefCounted) -> int:
	var need: int = world.population() * Balance.WATER_PER_PERSON
	if need <= 0:
		return -1
	var stored: int = world.water_stored()
	for i in world.houses:
		stored += world.houses[i]["cistern"]
	return stored / need


## Месяцев до начала дождей (0 — дожди идут).
static func months_to_rain(m: int) -> int:
	var n := 0
	while not Calendar.is_rainy(m) and n < 12:
		m = Calendar.next_month(m)
		n += 1
	return n


# --- Урожай от дождя ---

## Доля урожая поля, которое росло прошедшую зиму: меньше дождя — меньше хлеба.
static func crop_factor(world: RefCounted) -> float:
	if not is_on(world):
		return 1.0
	# Прошедшая зима всегда началась в прошлом году: и для весенней жатвы, и для осеннего сбора.
	var rain := season_rain(world.seed_value, world.year - 1, world.climate)
	return 1.0 + (clampi(rain, Balance.CROP_RAIN_MIN, Balance.CROP_RAIN_MAX) / 100.0 - 1.0) * Balance.CROP_RAIN_SHARE


## То же для деревьев, лозы и пастбища: сухой год они переносят легче.
static func tree_factor(world: RefCounted) -> float:
	if not is_on(world):
		return 1.0
	var rain := season_rain(world.seed_value, world.year - 1, world.climate)
	return 1.0 + (clampi(rain, Balance.CROP_RAIN_MIN, Balance.CROP_RAIN_MAX) / 100.0 - 1.0) * Balance.TREE_RAIN_SHARE


# --- Штукатурка, течь, ил ---

## Вырублена ли постройка в скале: скала не дальше ROCK_HOLD_REACH клеток.
static func in_rock(world: RefCounted, id: int) -> bool:
	var r: int = Balance.ROCK_HOLD_REACH
	for c: Vector2i in world.building_cells(id):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if world.in_bounds(n) and world.terrain_at(n) == Terrain.ROCK:
					return true
	return false


## Держит ли хранилище воду: цистерна — в скале или обмазанная известью;
## водоём и хранилище паводка обмазаны при постройке.
static func holds_water(world: RefCounted, id: int) -> bool:
	var b: Dictionary = world.buildings[id]
	if not (b["type"] in Balance.PLASTER_TYPES) or not is_on(world):
		return true
	return b["plaster"] or in_rock(world, id)


## Сколько кувшинов уходит в землю за месяц из хранилища, которое течёт.
static func leak(world: RefCounted, id: int) -> int:
	if holds_water(world, id):
		return 0
	return ceili(world.buildings[id]["stock"] * Balance.LEAK_SHARE / 100.0)


## Сколько ила приносит набранная вода.
static func silt_from(type: String, gained: int) -> int:
	var times: int = Balance.SILT_FLOOD_TIMES if Balance.RAIN_STORES[type].has("flood") else 1
	return gained * Balance.SILT_SHARE * times / 100


## Сколько кувшинов вмещает хранилище с учётом ила.
# В формате 8 сеть желобов хранит источник и направление каждого стока.
const RainNetwork = preload("res://sim/rain_network.gd")
static func networks(world: RefCounted) -> Dictionary:
	return RainNetwork.networks(world)
static func catch_of(world: RefCounted, c: Vector2i) -> int:
	return RainNetwork.catch_of(world, c)
static func receiver_of(world: RefCounted, id: int) -> int:
	return RainNetwork.receiver_of(world, id)
static func source_of(world: RefCounted, c: Vector2i) -> int:
	return RainNetwork.source_of(world, c)
static func max_silt() -> int:
	return RainNetwork.max_silt()
static func capacity(world, id: int = -1) -> int:
	if world is Dictionary:
		return RainNetwork.capacity(world)
	if world.SAVE_VERSION == 8:
		return RainNetwork.capacity(world.buildings[id])
	var b: Dictionary = world.buildings[id]
	return int(Balance.RAIN_STORES[b["type"]]["cap"]) - int(b["silt"])


static func silt_limit(type: String) -> int:
	return int(Balance.RAIN_STORES[type]["cap"]) * Balance.SILT_MAX_SHARE / 100


# --- Колодец ---

## Глубина до воды в клетке c, в ступенях. На карте без климата — высота клетки.
static func well_depth(world: RefCounted, c: Vector2i) -> int:
	if not is_on(world):
		return world.level_at(c)
	return int(Balance.WELL_BASE_DEPTH[world.climate]) + world.level_at(c)


static func can_dig_well(world: RefCounted, c: Vector2i) -> bool:
	if not is_on(world):
		return world.level_at(c) <= Balance.WELL_MAX_LEVEL
	return well_depth(world, c) <= Balance.WELL_MAX_DEPTH


## Цена колодца в клетке c: чем глубже вода, тем дороже.
static func well_cost(world: RefCounted, c: Vector2i) -> int:
	var base: int = Balance.COSTS["well"]
	if not is_on(world) or not world.in_bounds(c):
		return base
	return base * (1 + well_depth(world, c) * Balance.WELL_DEPTH_COST)


# --- Канал от родника ---

## Есть ли родник не дальше CANAL_REACH клеток от постройки.
static func spring_near(world: RefCounted, id: int) -> bool:
	var r: int = Balance.CANAL_REACH
	for c: Vector2i in world.building_cells(id):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if world.in_bounds(n) and world.terrain_at(n) == Terrain.SPRING:
					return true
	return false


## Сколько кувшинов в месяц канал приносит водоёму от родника (0 — канала нет).
static func canal_gain(world: RefCounted, id: int) -> int:
	if not is_on(world) or world.buildings[id]["type"] != "pool" or not spring_near(world, id):
		return 0
	return Balance.CANAL_GAIN * ground_water(world, Balance.SPRING_MIN) / 100


# --- Каналы, источники и водоносы (решение руководителя 2026-12-07) ---
# Вода идёт так: хранилища (цистерна, водоём, сбор паводка, колодец, родник) →
# каналы → источник → водонос → дома и мастерские.

## В каком порядке источник берёт воду: сперва проточную (она всё равно утечёт),
## потом открытый водоём (он испаряется), потом закрытые хранилища.
const FEED_ORDER := {"spring": 0, "well": 1, "pool": 2, "flood_store": 3, "cistern": 4}


## Сколько клеток между двумя квадратами (0 — стоят вплотную).
static func gap(a: Vector2i, a_size: int, b: Vector2i, b_size: int) -> int:
	var dx := maxi(0, maxi(b.x - (a.x + a_size - 1), a.x - (b.x + b_size - 1)) - 1)
	var dy := maxi(0, maxi(b.y - (a.y + a_size - 1), a.y - (b.y + b_size - 1)) - 1)
	return maxi(dx, dy)


## Ключ родника в списке хранилищ: отрицательное число по номеру клетки.
static func spring_key(world: RefCounted, c: Vector2i) -> int:
	return -world.index_of(c) - 1


## Хранилища, от которых к источнику id идёт канал: не дальше CHANNEL_REACH клеток
## и не ниже источника (вода течёт вниз). Каждое — [вид, ключ, клетка]; ключ — номер
## постройки или ключ родника. Порядок — в каком источник берёт воду.
static func feeders(world: RefCounted, id: int) -> Array:
	var b: Dictionary = world.buildings[id]
	return feeders_at(world, Vector2i(b["x"], b["y"]), Balance.BUILDINGS[b["type"]]["size"])


## То же для источника, который ещё только собираются поставить в клетку at.
static func feeders_at(world: RefCounted, at: Vector2i, size: int) -> Array:
	var level: int = world.level_at(at)
	var reach: int = Balance.CHANNEL_REACH
	var keyed := []
	for other: int in world.buildings:
		var o: Dictionary = world.buildings[other]
		var type: String = o["type"]
		if not FEED_ORDER.has(type):
			continue
		var cell := Vector2i(o["x"], o["y"])
		var d := gap(at, size, cell, Balance.BUILDINGS[type]["size"])
		if d <= reach and world.level_at(cell) >= level:
			keyed.append([FEED_ORDER[type] * 1000 + d, other, type, cell])
	for y in range(at.y - reach - 1, at.y + size + reach + 1):
		for x in range(at.x - reach - 1, at.x + size + reach + 1):
			var c := Vector2i(x, y)
			if world.in_bounds(c) and world.terrain_at(c) == Terrain.SPRING and world.level_at(c) >= level:
				keyed.append([gap(at, size, c, 1), spring_key(world, c), "spring", c])
	keyed.sort()
	var result := []
	for entry: Array in keyed:
		result.append([entry[2], entry[1], entry[3]])
	return result


## Сколько кувшинов хранилище может отдать в канал в месяце m.
static func feeder_jugs(world: RefCounted, feeder: Array, m: int) -> int:
	match feeder[0]:
		"spring": return spring_jugs(world, m)
		"well": return well_jugs(world)
	return world.buildings[feeder[1]]["stock"]


## Источники, к которым идёт (или пошёл бы) канал от хранилища вида type в клетке at.
static func sources_near(world: RefCounted, type: String, at: Vector2i) -> Array:
	var result := []
	if not world.in_bounds(at):
		return result
	var size: int = Balance.BUILDINGS[type]["size"] if Balance.BUILDINGS.has(type) else 1
	var source_size: int = Balance.BUILDINGS["source"]["size"]
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		if b["type"] != "source":
			continue
		var cell := Vector2i(b["x"], b["y"])
		if gap(cell, source_size, at, size) <= Balance.CHANNEL_REACH and world.level_at(at) >= world.level_at(cell):
			result.append(id)
	return result


## Идёт ли от постройки id канал хоть к одному источнику.
static func linked(world: RefCounted, id: int) -> bool:
	var b: Dictionary = world.buildings[id]
	return not sources_near(world, b["type"], Vector2i(b["x"], b["y"])).is_empty()
