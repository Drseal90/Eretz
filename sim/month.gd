extends RefCounted
## Месячный расчёт (ТЗ C2: месяц — единица учёта). Порядок внутри месяца:
## работники -> дождь и водоёмы -> поля -> гумно, зернотёрка, пекарня ->
## хлеб в дома и еда -> вода и цистерны -> ходоки с услугами -> уровни домов и уход ->
## переселенцы -> календарь.

const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Roads = preload("res://sim/roads.gd")
const Terrain = preload("res://sim/terrain.gd")
const World = preload("res://sim/world.gd")


## Завершает текущий месяц мира и переводит календарь. Возвращает итоги месяца.
static func advance(world: RefCounted) -> Dictionary:
	var m: int = world.month
	var rep := {
		"arrived": 0, "left_thirst": 0, "left_hunger": 0,
		"houses_thirsty": 0, "houses_low_water": 0, "houses_hungry": 0,
		"harvest": 0, "lost_harvest": 0, "fields_waiting": 0,
		"jobs": 0, "employed": 0, "idle_buildings": 0,
		"houses_upgraded": 0, "houses_downgraded": 0, "houses_at_risk": 0,
		"left_downgrade": 0, "plots_no_water": 0, "food_low": 0,
	}
	world.transfers = []

	var house_ids: Array = world.houses.keys()
	house_ids.sort()
	var house_access := {}
	for i: int in house_ids:
		house_access[i] = Roads.access(world, [world.cell_of(i)])
	var ids: Array = world.buildings.keys()
	ids.sort()
	var dist := {}
	for id: int in ids:
		dist[id] = Roads.distances(world, Roads.access(world, world.building_cells(id)))

	_assign_workers(world, rep, ids, dist, house_ids, house_access)
	_rain_and_pools(world, m, ids)
	_fields(world, rep, m, ids)
	_carry_and_make(world, rep, ids, dist)
	_bread(world, rep, ids, dist, house_ids, house_access)
	_water(world, rep, m, ids, dist, house_ids, house_access)
	var served := _services(world, ids, dist, house_ids, house_access)
	_levels_and_leaving(world, rep, house_ids, served)
	_immigration(world, rep, house_ids)

	world.month = Calendar.next_month(m)
	if world.month == 1:
		world.year += 1
	world.report = rep
	world.changed.emit()
	return rep


## Работники идут из домов в постройки не дальше WORK_REACH по дороге, из ближних домов
## сначала. Если людей на всех не хватает: сперва каждая постройка получает по одному
## работнику, чтобы ни одна не стояла пустой; потом добирают людей те, кто делает
## хлеб (поля, гумна, зернотёрки, пекарни), и последними — службы.
static func _assign_workers(world: RefCounted, rep: Dictionary, ids: Array, dist: Dictionary, house_ids: Array, house_access: Dictionary) -> void:
	var free := {}
	for i: int in house_ids:
		free[i] = World.house_workers(world.houses[i]["people"], world.houses[i]["level"])
	var hiring := []
	var nearby := {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		var need: int = Balance.BUILDINGS[b["type"]]["workers"]
		b["workers"] = 0
		if need == 0:
			continue
		rep["jobs"] += need
		hiring.append(id)
		nearby[id] = _houses_by_distance(dist[id], house_ids, house_access, Balance.WORK_REACH)
	# Хлебные постройки в очереди стоят раньше служб.
	var services := hiring.filter(func(id): return Balance.BUILDINGS[world.buildings[id]["type"]].has("service"))
	hiring = hiring.filter(func(id): return not Balance.BUILDINGS[world.buildings[id]["type"]].has("service"))
	hiring.append_array(services)
	# Круги: 0 — всем по одному работнику, 1 — добирает хлеб, 2 — добирают службы.
	for round in 3:
		var hired := true
		while hired:
			hired = false
			for id: int in hiring:
				var b: Dictionary = world.buildings[id]
				if round > 0 and Balance.BUILDINGS[b["type"]].has("service") != (round == 2):
					continue
				if b["workers"] >= (1 if round == 0 else Balance.BUILDINGS[b["type"]]["workers"]):
					continue
				for i: int in nearby[id]:
					if free[i] > 0:
						free[i] -= 1
						b["workers"] += 1
						hired = true
						break
	for id: int in hiring:
		rep["employed"] += world.buildings[id]["workers"]
		if world.buildings[id]["workers"] == 0:
			rep["idle_buildings"] += 1


## Номера домов, до которых не дальше reach по дороге, от ближних к дальним.
static func _houses_by_distance(from: PackedInt32Array, house_ids: Array, house_access: Dictionary, reach: int) -> Array:
	var keyed := []
	for i: int in house_ids:
		var d := Roads.nearest(from, house_access[i])
		if d >= 0 and d <= reach:
			keyed.append(d * 1000000 + i)
	keyed.sort()
	var result := []
	for k: int in keyed:
		result.append(k % 1000000)
	return result


## Водоёмы наполняются в дождливые месяцы и испаряются в сухие.
static func _rain_and_pools(world: RefCounted, m: int, ids: Array) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != "pool":
			continue
		if Calendar.is_rainy(m):
			b["stock"] = mini(Balance.POOL_CAPACITY, b["stock"] + Balance.POOL_RAIN_GAIN)
		else:
			b["stock"] = maxi(0, b["stock"] - Balance.POOL_EVAPORATION)


## Поле сеют в месяцы сева, жнут раз в год. Урожай зависит от того, какую долю поля
## успели засеять; жать выходят все, но если на поле нет ни одного работника,
## урожай пропадает на корню. Несобранное до нового сева зерно пропадает.
static func _fields(world: RefCounted, rep: Dictionary, m: int, ids: Array) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != "field":
			continue
		var staff: float = world.staffing(id)
		if m == Balance.SOW_MONTHS[0] and b["stock"] > 0:
			rep["lost_harvest"] += b["stock"]
			b["stock"] = 0
		if m in Balance.SOW_MONTHS:
			b["sown"] = maxf(b["sown"], staff)
			b["grown"] = b["sown"]
		if m == Balance.HARVEST_MONTH:
			var crop := roundi(Balance.FIELD_YIELD * world.field_fertility(id) * b["sown"]) if staff > 0.0 else 0
			b["stock"] += crop
			b["sown"] = 0.0
			rep["harvest"] += crop


## Гумно забирает зерно с полей, зернотёрка мелет, пекарня печёт. Всё — в пределах
## GOODS_REACH по дороге; гумно без работников не принимает, мастерские работают
## в меру пришедших работников.
static func _carry_and_make(world: RefCounted, rep: Dictionary, ids: Array, dist: Dictionary) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] == "granary" and b["workers"] > 0:
			_pull(world, id, "field", Balance.GRANARY_CAPACITY - b["stock"], ids, dist)
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] == "field" and b["stock"] > 0:
			rep["fields_waiting"] += 1
	_make(world, "quern", "granary", Balance.QUERN_PER_MONTH, ids, dist)
	_make(world, "bakery", "quern", Balance.BAKERY_PER_MONTH, ids, dist)


static func _make(world: RefCounted, type: String, from_type: String, per_month: int, ids: Array, dist: Dictionary) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != type:
			continue
		var can := floori(per_month * world.staffing(id))
		_pull(world, id, from_type, mini(can, Balance.WORKSHOP_STOCK - b["stock"]), ids, dist)


## Постройка id забирает до amount единиц из построек вида from_type, ближние сначала.
## Единица сырья даёт единицу продукта: мера зерна -> мера муки -> хлеб.
static func _pull(world: RefCounted, id: int, from_type: String, amount: int, ids: Array, dist: Dictionary) -> void:
	var keyed := []
	for other: int in ids:
		var src: Dictionary = world.buildings[other]
		if src["type"] != from_type or src["stock"] <= 0:
			continue
		var d := Roads.nearest(dist[id], Roads.access(world, world.building_cells(other)))
		if d >= 0 and d <= Balance.GOODS_REACH:
			keyed.append(d * 1000000 + other)
	keyed.sort()
	for k: int in keyed:
		if amount <= 0:
			break
		var src: Dictionary = world.buildings[k % 1000000]
		var take: int = mini(amount, src["stock"])
		src["stock"] -= take
		world.buildings[id]["stock"] += take
		amount -= take
		world.transfers.append([k % 1000000, id])


## Дома берут хлеб в пекарне не дальше BREAD_REACH и едят его. Сначала каждый дом
## берёт на один месяц, и только потом, если хлеб остался, — про запас.
## Дом, которому не хватило хлеба, голодает.
static func _bread(world: RefCounted, rep: Dictionary, ids: Array, dist: Dictionary, house_ids: Array, house_access: Dictionary) -> void:
	for i: int in house_ids:
		world.houses[i]["bakery"] = false
	for months in range(1, Balance.HOUSE_BREAD_MONTHS + 1):
		for id: int in ids:
			var b: Dictionary = world.buildings[id]
			if b["type"] != "bakery":
				continue
			for i: int in _houses_by_distance(dist[id], house_ids, house_access, Balance.BREAD_REACH):
				var hs: Dictionary = world.houses[i]
				hs["bakery"] = true
				var want: int = hs["people"] * Balance.BREAD_PER_PERSON * months - hs["bread"]
				var take: int = clampi(want, 0, b["stock"])
				b["stock"] -= take
				hs["bread"] += take
	for i: int in house_ids:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0:
			continue
		var need: int = hs["people"] * Balance.BREAD_PER_PERSON
		if hs["bread"] >= need:
			hs["bread"] -= need
			hs["hunger"] = 0
		else:
			hs["bread"] = 0
			hs["hunger"] += 1
			rep["houses_hungry"] += 1


## Домочадцы сами ходят за водой (ТЗ C5). До WATER_NEAR по дороге воды хватает,
## до WATER_FAR доходит только часть, дальше воды нет. Источник даёт ограниченное
## число кувшинов в месяц; ближние к воде дома берут первыми. Дом с цистерной
## добирает недостающее из неё; цистерна наполняется в дождливые месяцы.
static func _water(world: RefCounted, rep: Dictionary, m: int, ids: Array, dist: Dictionary, house_ids: Array, house_access: Dictionary) -> void:
	# Источники: [карта расстояний, остаток кувшинов, клетки дороги у источника, номер водоёма или 0].
	var sources := []
	for i in world.terrain.size():
		if world.terrain[i] == Terrain.SPRING:
			var at := Roads.access(world, [world.cell_of(i)])
			sources.append([Roads.distances(world, at), Balance.SPRING_JUGS, at, 0])
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] == "well":
			sources.append([dist[id], Balance.WELL_JUGS, Roads.access(world, world.building_cells(id)), 0])
		elif b["type"] == "pool":
			sources.append([dist[id], b["stock"], Roads.access(world, world.building_cells(id)), id])

	# Очередь: дома от ближних к воде к дальним.
	var order := []
	var options := {}
	var empty_plots := []
	for i: int in house_ids:
		var list := []
		for s in sources.size():
			var d := Roads.nearest(sources[s][0], house_access[i])
			if d >= 0 and d <= Balance.WATER_FAR:
				list.append(d * 1000 + s)
		list.sort()
		options[i] = list
		if world.houses[i]["people"] == 0:
			world.houses[i]["water"] = World.WATER_NONE
			world.houses[i]["sources"] = PackedInt32Array()
			empty_plots.append(i)
			continue
		order.append((list[0] / 1000 if not list.is_empty() else 999999) * 1000000 + i)
	order.sort()

	for k: int in order:
		var i := k % 1000000
		var hs: Dictionary = world.houses[i]
		var need: int = hs["people"] * Balance.WATER_PER_PERSON
		var far_limit := ceili(need * Balance.WATER_FAR_SHARE)
		var got := 0
		hs["sources"] = PackedInt32Array()
		for option: int in options[i]:
			var src: Array = sources[option % 1000]
			var limit := need if option / 1000 <= Balance.WATER_NEAR else far_limit
			var take: int = clampi(limit - got, 0, src[1])
			if take > 0:
				src[1] -= take
				got += take
				if hs["sources"].is_empty():
					hs["sources"] = src[2]
				if src[3] != 0:
					world.buildings[src[3]]["stock"] -= take
		var capacity := World.cistern_capacity(hs["level"])
		if capacity > 0:
			if Calendar.is_rainy(m):
				hs["cistern"] = capacity
			var from_cistern: int = mini(need - got, hs["cistern"])
			hs["cistern"] -= from_cistern
			got += from_cistern
		if got >= need:
			hs["water"] = World.WATER_FULL
			hs["thirst"] = 0
		elif got >= far_limit:
			hs["water"] = World.WATER_LOW
			hs["thirst"] = 0
			rep["houses_low_water"] += 1
		else:
			hs["water"] = World.WATER_NONE
			hs["thirst"] += 1
			rep["houses_thirsty"] += 1

	# Пустые участки: дойдёт ли вода до будущей семьи из того, что осталось в источниках.
	for i: int in empty_plots:
		var need: int = World.house_capacity(1) * Balance.WATER_PER_PERSON
		var far_limit := ceili(need * Balance.WATER_FAR_SHARE)
		var got := 0
		var taken := []
		for option: int in options[i]:
			var src: Array = sources[option % 1000]
			var limit := need if option / 1000 <= Balance.WATER_NEAR else far_limit
			var take: int = clampi(limit - got, 0, src[1])
			got += take
			taken.append([src, take])
		world.houses[i]["water_ok"] = got >= far_limit
		if got >= far_limit:
			for pair in taken:
				pair[0][1] -= pair[1]

	# Жилые дома: скольких новых жильцов напоит то, что ещё осталось в ближних источниках.
	# Сначала — на свободные места нынешнего уровня, потом — про запас на уровень выше
	# (дом может вырасти в этом же месяце).
	for ahead in 2:
		for k: int in order:
			var hs: Dictionary = world.houses[k % 1000000]
			if ahead == 0:
				hs["water_room"] = 0
			var level: int = mini(hs["level"] + ahead, Balance.MAX_HOUSE_LEVEL)
			var want: int = (World.house_capacity(level) - hs["people"] - hs["water_room"]) * Balance.WATER_PER_PERSON
			if hs["water"] != World.WATER_FULL or want <= 0:
				continue
			var got := 0
			for option: int in options[k % 1000000]:
				if option / 1000 > Balance.WATER_NEAR:
					continue
				var src: Array = sources[option % 1000]
				var take: int = clampi(want - got, 0, src[1])
				src[1] -= take
				got += take
			hs["water_room"] += got / Balance.WATER_PER_PERSON


## Ходоки (ТЗ C4): ходок постройки с работниками обходит все дороги не дальше
## SERVICE_REACH и обслуживает дома у этих дорог.
## Возвращает: номер дома -> {услуга: true}.
static func _services(world: RefCounted, ids: Array, dist: Dictionary, house_ids: Array, house_access: Dictionary) -> Dictionary:
	var served := {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		var service: String = Balance.BUILDINGS[b["type"]].get("service", "")
		if service == "" or b["workers"] == 0:
			continue
		for i: int in _houses_by_distance(dist[id], house_ids, house_access, Balance.SERVICE_REACH):
			if not served.has(i):
				served[i] = {}
			served[i][service] = true
	return served


## Все потребности, от которых зависят уровни домов.
static func all_needs() -> Array:
	var list := []
	for level in Balance.LEVEL_NEEDS:
		list.append_array(Balance.LEVEL_NEEDS[level])
	return list


## Чего дому не хватает в этом месяце, чтобы подняться на следующий уровень.
static func next_level_missing(hs: Dictionary) -> Array:
	var list := []
	if hs["level"] >= Balance.MAX_HOUSE_LEVEL:
		return list
	for level in range(2, hs["level"] + 2):
		for need: String in Balance.LEVEL_NEEDS[level]:
			if not hs["status"].get(need, false):
				list.append(need)
	return list


## Потребности нынешнего уровня, которые пропали: дом опустится, когда счётчик
## дойдёт до DOWNGRADE_AFTER_MONTHS. Пары [потребность, месяцев без неё].
static func fading(hs: Dictionary) -> Array:
	var list := []
	for level in range(2, hs["level"] + 1):
		for need: String in Balance.LEVEL_NEEDS[level]:
			if hs["lack"].get(need, 0) > 0:
				list.append([need, hs["lack"][need]])
	return list


## Долгая жажда или голод — уходит вся семья. Иначе дом растёт или опускается:
## если в этом месяце есть всё нужное следующему уровню — поднимается на уровень;
## если потребности нынешнего уровня нет DOWNGRADE_AFTER_MONTHS месяцев подряд —
## опускается на уровень, лишние жильцы уходят. За месяц — не больше одного уровня.
static func _levels_and_leaving(world: RefCounted, rep: Dictionary, house_ids: Array, served: Dictionary) -> void:
	var needs := all_needs()
	for i: int in house_ids:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0:
			continue
		var status := {
			"water": hs["water"] == World.WATER_FULL,
			"bread": hs["bakery"] and hs["hunger"] == 0,
			"appeal": world.appeal_at(world.cell_of(i)) >= Balance.APPEAL_FOR_NOBLE,
		}
		for need: String in needs:
			if not status.has(need):
				status[need] = served.get(i, {}).has(need)
			hs["lack"][need] = 0 if status[need] else mini(hs["lack"].get(need, 0) + 1, 99)
		hs["status"] = status
		if hs["thirst"] >= Balance.LEAVE_AFTER_MONTHS:
			rep["left_thirst"] += hs["people"]
			world.houses[i] = World.new_house()
			continue
		if hs["hunger"] >= Balance.LEAVE_AFTER_MONTHS:
			rep["left_hunger"] += hs["people"]
			world.houses[i] = World.new_house()
			continue
		var lost := false
		for pair in fading(hs):
			if pair[1] >= Balance.DOWNGRADE_AFTER_MONTHS:
				lost = true
		if lost:
			hs["level"] -= 1
			var extra: int = maxi(0, hs["people"] - World.house_capacity(hs["level"]))
			hs["people"] -= extra
			hs["cistern"] = mini(hs["cistern"], World.cistern_capacity(hs["level"]))
			rep["left_downgrade"] += extra
			rep["houses_downgraded"] += 1
		elif hs["level"] < Balance.MAX_HOUSE_LEVEL and next_level_missing(hs).is_empty():
			hs["level"] += 1
			rep["houses_upgraded"] += 1
		if not fading(hs).is_empty():
			rep["houses_at_risk"] += 1


## Переселенцы приходят на свободные места участков с дорогой, если в городе
## нет голода и жажды. На пустой участок, куда не доходит вода, не приходят;
## в жилой дом подселяются, только пока ближним источникам хватает воды на новых. Каждый приносит запас хлеба. Первопоселенцы (PIONEERS) приходят
## в любой город; дальше — только пока засеянные поля могут всех прокормить.
static func _immigration(world: RefCounted, rep: Dictionary, house_ids: Array) -> void:
	for i: int in house_ids:
		var hs: Dictionary = world.houses[i]
		if hs["people"] == 0 and not hs["water_ok"] and world.house_has_road(world.cell_of(i)):
			rep["plots_no_water"] += 1
	if rep["houses_thirsty"] > 0 or rep["houses_hungry"] > 0:
		return
	if rep["left_thirst"] > 0 or rep["left_hunger"] > 0:
		return
	# Сверх первопоселенцев приходят, только пока поля могут всех прокормить.
	var room: int = maxi(Balance.PIONEERS, world.fields_feed()) - world.population()
	var budget: int = mini(Balance.IMMIGRANTS_PER_MONTH, room)
	if budget <= 0:
		if world.free_housing() > 0:
			rep["food_low"] = 1
		return
	# Новая семья занимает пустой участок целиком; когда пустых нет, люди подселяются
	# по одному туда, где жильцов меньше, — так город заселяется ровно.
	while budget > 0:
		var best := -1
		for i: int in house_ids:
			var hs: Dictionary = world.houses[i]
			if not world.house_has_road(world.cell_of(i)):
				continue
			if hs["people"] == 0 and not hs["water_ok"]:
				continue
			if hs["people"] >= World.house_capacity(hs["level"]) or (hs["people"] > 0 and hs["water_room"] <= 0):
				continue
			if best < 0 or hs["people"] < world.houses[best]["people"]:
				best = i
		if best < 0:
			break
		var home: Dictionary = world.houses[best]
		var add := 1
		if home["people"] == 0:
			add = mini(budget, World.house_capacity(home["level"]))
		else:
			home["water_room"] -= 1
		home["people"] += add
		home["bread"] += add * Balance.BREAD_BROUGHT_MONTHS * Balance.BREAD_PER_PERSON
		budget -= add
		rep["arrived"] += add


## Беды города для панели: пары [ключ перевода, число]. Пусто — всё спокойно.
static func troubles(world: RefCounted) -> Array:
	var list := []
	var rep: Dictionary = world.report
	var no_road := 0
	for i in world.houses:
		if not world.house_has_road(world.cell_of(i)):
			no_road += 1
	if no_road > 0:
		list.append(["TROUBLE_NO_ROAD", no_road])
	for entry in [
		["plots_no_water", "TROUBLE_PLOTS_NO_WATER"],
		["houses_thirsty", "TROUBLE_THIRST"], ["houses_low_water", "TROUBLE_LOW_WATER"],
		["houses_at_risk", "TROUBLE_AT_RISK"], ["houses_downgraded", "TROUBLE_DOWNGRADED"],
		["houses_hungry", "TROUBLE_HUNGER"], ["left_thirst", "TROUBLE_LEFT_THIRST"],
		["left_hunger", "TROUBLE_LEFT_HUNGER"], ["idle_buildings", "TROUBLE_NO_WORKERS"],
		["fields_waiting", "TROUBLE_FIELD_WAITING"], ["lost_harvest", "TROUBLE_LOST_HARVEST"],
	]:
		if rep.get(entry[0], 0) > 0:
			list.append([entry[1], rep[entry[0]]])
	if rep.get("employed", 0) < rep.get("jobs", 0) * Balance.SHORT_STAFF_SHARE:
		list.append(["TROUBLE_SHORT_STAFF", rep["jobs"] - rep["employed"]])
	if rep.get("food_low", 0) > 0:
		list.append(["TROUBLE_FOOD_LOW", world.fields_feed()])
	var people: int = world.population()
	# После еды в сытом городе остаётся хлеба на месяц с лишним; меньше месяца — тревога.
	if people > 0 and world.bread_total() < people * Balance.BREAD_PER_PERSON:
		list.append(["TROUBLE_BREAD_LOW", world.bread_total()])
	if people > 0 and world.free_housing() == 0:
		list.append(["TROUBLE_NO_HOUSING", 0])
	return list
