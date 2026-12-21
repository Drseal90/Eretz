extends RefCounted
## Месячный расчёт (ТЗ C2: месяц — единица учёта). Порядок внутри месяца:
## работники -> дождь и водоёмы -> поля, сады и добыча -> гумно, зернотёрка, пекарня,
## мастерские, склады -> караваны -> хлеб в дома и еда -> торговцы разносят товары ->
## вода и цистерны -> ходоки с услугами -> уровни домов и уход -> казна (налоги и
## жалованье) -> переселенцы -> календарь.

const Balance = preload("res://giva8/data/balance.gd")
const Calendar = preload("res://giva8/sim/calendar.gd")
const Roads = preload("res://giva8/sim/roads.gd")
const Terrain = preload("res://giva8/sim/terrain.gd")
const World = preload("res://giva8/sim/world.gd")
const Water = preload("res://sim/water.gd")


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
		"goods_waiting": 0, "markets_no_warehouse": 0,
		"tax": 0, "wages": 0, "interest": 0, "built": 0, "houses_untaxed": 0, "debt": 0,
		"caravan": "", "sold": 0, "bought": 0, "yards_no_warehouse": 0,
		"rain_caught": 0, "cisterns_cleaned": 0, "clean_cost": 0,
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
	# Пути ходоков служб: заставы их останавливают. Носильщики, работники и те, кто
	# идёт за водой и хлебом, ходят к своей цели и заставы не замечают.
	var walk := {}
	var any_blocks: bool = world.roadblock_count() > 0
	for id: int in ids:
		if Balance.BUILDINGS[world.buildings[id]["type"]].has("service"):
			walk[id] = Roads.distances(world, Roads.access(world, world.building_cells(id)), true) if any_blocks else dist[id]

	_assign_workers(world, rep, ids, dist, house_ids, house_access)
	_rain_and_pools(world, rep, m, ids)
	_fields(world, rep, m, ids, dist)
	_orchards_and_digs(world, rep, m, ids, dist)
	_carry_and_make(world, rep, ids, dist)
	_caravans(world, rep, m, ids, dist)
	_bread(world, rep, ids, dist, house_ids, house_access)
	_trade(world, rep, ids, dist, walk, house_ids, house_access)
	_water(world, rep, m, ids, dist, house_ids, house_access)
	var served := _services(world, ids, walk, house_ids, house_access)
	_levels_and_leaving(world, rep, house_ids, served)
	_treasury(world, rep, ids, house_ids, served)
	_immigration(world, rep, house_ids)

	world.month = Calendar.next_month(m)
	if world.month == 1:
		world.year += 1
		world.books_last = world.books
		world.books = World.new_books()
	world.report = rep
	world.changed.emit()
	return rep


## Работники идут из домов в постройки не дальше WORK_REACH по дороге, из ближних домов
## сначала. Если людей на всех не хватает: сперва хлебные постройки и службы получают
## по одному работнику, чтобы ни одна не стояла пустой; потом добирают людей те, кто
## делает хлеб (поля, гумна, зернотёрки, пекарни). Только когда хлеб обеспечен
## людьми, работников получают склады и постройки, которые делают товары: сначала
## каждая по одному, потом до полного числа. Последними добирают людей службы.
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
	# Очередь: хлебные постройки, потом товары, потом службы.
	var rank := {}
	for id: int in hiring:
		rank[id] = _hire_rank(world.buildings[id]["type"])
	var queue := []
	for r in [1, 2, 3]:
		queue.append_array(hiring.filter(func(id): return rank[id] == r))
	hiring = queue
	# Круги: [какие очереди, только ли по одному работнику].
	for round: Array in [[[1, 3], true], [[1], false], [[2], true], [[2], false], [[3], false]]:
		var hired := true
		while hired:
			hired = false
			for id: int in hiring:
				var b: Dictionary = world.buildings[id]
				if not rank[id] in round[0]:
					continue
				if b["workers"] >= (1 if round[1] else Balance.BUILDINGS[b["type"]]["workers"]):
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


## Очередь найма: 1 — хлебные постройки, 2 — склады и товары, 3 — службы.
static func _hire_rank(type: String) -> int:
	if type in Balance.BREAD_BUILDINGS:
		return 1
	return 3 if Balance.BUILDINGS[type].has("service") else 2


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


## Дождь (art-prompts/water-system.md, «Год цистерн»). В дождливый месяц водоём
## набирает POOL_RAIN_GAIN, а водоём и цистерна — ещё и воду со своего водосбора
## (sim/water.gd). В начале каждой зимы цистерна без отстойника теряет часть
## вместимости от ила. В сухой месяц водоём испаряется, а пустую цистерну с илом
## чистят: ил уходит, казна платит CLEAN_COST.
static func _rain_and_pools(world: RefCounted, rep: Dictionary, m: int, ids: Array) -> void:
	var rainy := Calendar.is_rainy(m)
	var nets := Water.networks(world) if rainy else {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if not b["type"] in Balance.WATER_RECEIVERS:
			continue
		if rainy:
			var net: Dictionary = nets[id]
			if b["type"] == "cistern" and m == Balance.RAINY_MONTHS[0] and not net["settled"]:
				b["silt"] = mini(Water.max_silt(), b["silt"] + Balance.SILT_PER_WINTER)
			var gain: int = net["gain"] + (Balance.POOL_RAIN_GAIN if b["type"] == "pool" else 0)
			var before: int = b["stock"]
			b["stock"] = mini(Water.capacity(b), b["stock"] + gain)
			rep["rain_caught"] += maxi(0, b["stock"] - before)
		elif b["type"] == "pool":
			b["stock"] = maxi(0, b["stock"] - Balance.POOL_EVAPORATION)
		elif b["stock"] == 0 and b["silt"] > 0:
			b["silt"] = 0
			world.treasury -= Balance.CLEAN_COST
			world.books["build"] += Balance.CLEAN_COST
			rep["cisterns_cleaned"] += 1
			rep["clean_cost"] += Balance.CLEAN_COST


## Поле сеют в месяцы сева, жнут раз в год. Урожай зависит от того, какую долю поля
## успели засеять; жать выходят все, но если на поле нет ни одного работника,
## урожай пропадает на корню. Несобранное до нового сева зерно пропадает.
## Поле, которое к жатве взяло со склада орудия труда, даёт на четверть больше.
static func _fields(world: RefCounted, rep: Dictionary, m: int, ids: Array, dist: Dictionary) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if not Balance.FIELDS.has(b["type"]):
			continue
		var crop_info: Dictionary = Balance.FIELDS[b["type"]]
		var staff: float = world.staffing(id)
		if m == Balance.SOW_MONTHS[0] and b["stock"] > 0:
			rep["lost_harvest"] += b["stock"]
			b["stock"] = 0
		if m in Balance.SOW_MONTHS:
			b["sown"] = maxf(b["sown"], staff)
			b["grown"] = b["sown"]
		if m == crop_info["harvest"]:
			b["tooled"] = staff > 0.0 and b["sown"] > 0.0 and _take_tools(world, id, ids, dist, Balance.TOOLS_PER_HARVEST)
			var bonus: float = 1.0 + Balance.TOOLS_BONUS if b["tooled"] else 1.0
			var crop := roundi(crop_info["yield"] * world.field_fertility(id) * b["sown"] * bonus) if staff > 0.0 else 0
			b["stock"] += crop
			b["sown"] = 0.0
			if b["type"] == "field":
				rep["harvest"] += crop


## Сады, рощи и виноградники дают урожай раз в год, когда доросли до своего
## возраста (ТЗ C6); урожай — по числу работников в месяц сбора, прошлогодний
## несобранный остаток пропадает. Карьер и пастбище дают товар каждый месяц.
## Каменоломня с орудиями труда даёт на четверть больше.
static func _orchards_and_digs(world: RefCounted, rep: Dictionary, m: int, ids: Array, dist: Dictionary) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		if Balance.ORCHARDS.has(type):
			var info: Dictionary = Balance.ORCHARDS[type]
			if m == info["harvest"] and world.years_to_bear(id) == 0:
				rep["lost_harvest"] += b["stock"]
				b["stock"] = roundi(info["yield"] * world.staffing(id))
		elif Balance.DIGS.has(type):
			var info: Dictionary = Balance.DIGS[type]
			var share := 1.0
			if info.has("land"):
				share = world.land_share(id, Terrain.PASTURE)
			if type in Balance.TOOLS_MONTHLY_USERS:
				b["tooled"] = b["workers"] > 0 and b["stock"] < World.stock_cap(type) and _take_tools(world, id, ids, dist, Balance.TOOLS_PER_MONTH)
				if b["tooled"]:
					share *= 1.0 + Balance.TOOLS_BONUS
			var made := floori(info["per_month"] * world.staffing(id) * share)
			b["stock"] = mini(World.stock_cap(type), b["stock"] + made)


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
	for type: String in Balance.WORKSHOPS:
		if Balance.WORKSHOPS[type].has("takes"):
			_make_from_store(world, type, ids, dist)
		else:
			_make(world, type, Balance.WORKSHOPS[type]["from"], Balance.WORKSHOPS[type]["per_month"], ids, dist)
	_stockpile(world, rep, ids, dist)


## Склады не дальше GOODS_REACH по дороге от постройки id, от ближних к дальним.
static func _stores_near(world: RefCounted, id: int, ids: Array, dist: Dictionary) -> Array:
	return _buildings_near(world, id, ids, dist, func(src): return src["type"] == "warehouse")


## Сколько товара лежит на этих складах.
static func _on_shelves(world: RefCounted, stores: Array, good: String) -> int:
	var n := 0
	for store: int in stores:
		n += world.buildings[store]["goods"].get(good, 0)
	return n


## Забирает со складов до amount единиц товара, ближние склады сначала. Возвращает, сколько взято.
static func _take_from_stores(world: RefCounted, stores: Array, good: String, amount: int) -> int:
	var taken := 0
	for store: int in stores:
		var shelf: Dictionary = world.buildings[store]["goods"]
		var take: int = mini(amount - taken, shelf.get(good, 0))
		if take > 0:
			shelf[good] -= take
			taken += take
	return taken


## Кладёт на склады до amount единиц товара, пока есть место. Возвращает, сколько легло.
static func _put_to_stores(world: RefCounted, stores: Array, good: String, amount: int) -> int:
	var put := 0
	for store: int in stores:
		var shelf: Dictionary = world.buildings[store]["goods"]
		var add: int = mini(amount - put, Balance.WAREHOUSE_PER_GOOD - shelf.get(good, 0))
		if add > 0:
			shelf[good] = shelf.get(good, 0) + add
			put += add
	return put


## Постройка берёт count орудий труда со складов рядом: все или ни одного.
static func _take_tools(world: RefCounted, id: int, ids: Array, dist: Dictionary, count: int) -> bool:
	var stores := _stores_near(world, id, ids, dist)
	if _on_shelves(world, stores, "tools") < count:
		return false
	_take_from_stores(world, stores, "tools", count)
	return true


## Мастерская, которая работает на привозном сырье со склада (кузница: железо -> орудия).
static func _make_from_store(world: RefCounted, type: String, ids: Array, dist: Dictionary) -> void:
	var info: Dictionary = Balance.WORKSHOPS[type]
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != type:
			continue
		var can: int = mini(floori(info["per_month"] * world.staffing(id)), World.stock_cap(type) - b["stock"])
		var stores := _stores_near(world, id, ids, dist)
		var made := _take_from_stores(world, stores, info["takes"], can)
		b["stock"] += made
		if made > 0:
			world.transfers.append([stores[0], id])


## Караван (ТЗ C10) приходит в свои месяцы в город, где есть караванный двор с
## работниками, и торгует со складами не дальше GOODS_REACH от двора. Покупает у
## города товары, отмеченные «продавать», — только сверх запаса TRADE_KEEP и не
## больше своей квоты; продаёт городу отмеченные «покупать» — пока на складах
## меньше TRADE_BUY_UP_TO, есть место и деньги в казне. Казна получает пошлину.
static func _caravans(world: RefCounted, rep: Dictionary, m: int, ids: Array, dist: Dictionary) -> void:
	var stores := []
	var open := false
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != "caravan_yard":
			continue
		var near := _stores_near(world, id, ids, dist)
		if near.is_empty():
			rep["yards_no_warehouse"] += 1
		if b["workers"] == 0:
			continue
		open = true
		for store: int in near:
			if not store in stores:
				stores.append(store)
	if not open:
		return
	for caravan: Dictionary in Balance.CARAVANS:
		if not m in caravan["months"]:
			continue
		var deal := {"name": caravan["name"], "sold": {}, "bought": {}, "income": 0, "spend": 0, "duty": Balance.CARAVAN_DUTY}
		for good: String in caravan["buys"]:
			if world.trade.get(good, "") != "sell":
				continue
			var spare: int = _on_shelves(world, stores, good) - Balance.TRADE_KEEP
			var count := _take_from_stores(world, stores, good, clampi(spare, 0, caravan["buys"][good]))
			if count > 0:
				deal["sold"][good] = count
				deal["income"] += count * Balance.SELL_PRICES[good] / Balance.PRICE_PER
		for good: String in caravan["sells"]:
			if world.trade.get(good, "") != "buy":
				continue
			var price: int = Balance.BUY_PRICES[good]
			var money: int = world.treasury + deal["income"] + deal["duty"] - deal["spend"]
			var want: int = mini(caravan["sells"][good], Balance.TRADE_BUY_UP_TO - _on_shelves(world, stores, good))
			var count := _put_to_stores(world, stores, good, clampi(want, 0, maxi(0, money) * Balance.PRICE_PER / price))
			if count > 0:
				deal["bought"][good] = count
				deal["spend"] += ceili(float(count * price) / Balance.PRICE_PER)
		rep["caravan"] = caravan["name"]
		rep["sold"] += deal["income"] + deal["duty"]
		rep["bought"] += deal["spend"]
		world.treasury += deal["income"] + deal["duty"] - deal["spend"]
		world.books["sold"] += deal["income"] + deal["duty"]
		world.books["bought"] += deal["spend"]
		world.caravan_log = deal


## Носильщики склада забирают готовые товары у построек не дальше GOODS_REACH
## по дороге, от ближних к дальним, пока товара на складе меньше WAREHOUSE_PER_GOOD.
## Склад без работников товар не принимает.
static func _stockpile(world: RefCounted, rep: Dictionary, ids: Array, dist: Dictionary) -> void:
	var reached := {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != "warehouse" or b["workers"] == 0:
			continue
		for other: int in _buildings_near(world, id, ids, dist, func(src): return World.product_of(src["type"]) in Balance.STORED):
			reached[other] = true
			var src: Dictionary = world.buildings[other]
			var good := World.product_of(src["type"])
			var take: int = mini(src["stock"], Balance.WAREHOUSE_PER_GOOD - b["goods"].get(good, 0))
			if take > 0:
				src["stock"] -= take
				b["goods"][good] = b["goods"].get(good, 0) + take
				world.transfers.append([other, id])
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["stock"] > 0 and World.product_of(b["type"]) in Balance.STORED and not reached.has(id):
			rep["goods_waiting"] += 1


static func _make(world: RefCounted, type: String, from_type: String, per_month: int, ids: Array, dist: Dictionary) -> void:
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if b["type"] != type:
			continue
		var can := floori(per_month * world.staffing(id))
		_pull(world, id, from_type, mini(can, World.stock_cap(type) - b["stock"]), ids, dist)


## Постройка id забирает до amount единиц из построек вида from_type, ближние сначала.
## Единица сырья даёт единицу продукта: мера зерна -> мера муки -> хлеб.
static func _pull(world: RefCounted, id: int, from_type: String, amount: int, ids: Array, dist: Dictionary) -> void:
	for other: int in _buildings_near(world, id, ids, dist, func(src): return src["type"] == from_type and src["stock"] > 0):
		if amount <= 0:
			break
		var src: Dictionary = world.buildings[other]
		var take: int = mini(amount, src["stock"])
		src["stock"] -= take
		world.buildings[id]["stock"] += take
		amount -= take
		world.transfers.append([other, id])


## Номера построек не дальше GOODS_REACH по дороге от постройки id, для которых
## wanted(постройка) верно; от ближних к дальним.
static func _buildings_near(world: RefCounted, id: int, ids: Array, dist: Dictionary, wanted: Callable) -> Array:
	var keyed := []
	for other: int in ids:
		if other == id or not wanted.call(world.buildings[other]):
			continue
		var d := Roads.nearest(dist[id], Roads.access(world, world.building_cells(other)))
		if d >= 0 and d <= Balance.GOODS_REACH:
			keyed.append(d * 1000000 + other)
	keyed.sort()
	var result := []
	for k: int in keyed:
		result.append(k % 1000000)
	return result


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


## Торговец рынка с работниками берёт товары со складов не дальше GOODS_REACH от
## рынка и разносит по домам своего маршрута (SERVICE_REACH, до застав). Дом берёт только
## товары своего и следующего уровня: сначала каждый — на месяц, потом, если
## осталось, — про запас. Затем дома тратят месячную долю; товар, которого на
## месяц не хватило, считается отсутствующим, и дом запоминает причину.
static func _trade(world: RefCounted, rep: Dictionary, ids: Array, dist: Dictionary, walk: Dictionary, house_ids: Array, house_access: Dictionary) -> void:
	var markets := []
	var visited := {}
	var supplied := {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		if Balance.BUILDINGS[b["type"]].get("service", "") != "trader" or b["workers"] == 0:
			continue
		var stores := _buildings_near(world, id, ids, dist, func(src): return src["type"] == "warehouse")
		var route := _houses_by_distance(walk[id], house_ids, house_access, Balance.SERVICE_REACH)
		markets.append([id, stores, route])
		if stores.is_empty():
			rep["markets_no_warehouse"] += 1
		for i: int in route:
			visited[i] = true
			if not stores.is_empty():
				supplied[i] = true
	for months in range(1, Balance.HOUSE_GOODS_MONTHS + 1):
		for market: Array in markets:
			for i: int in market[2]:
				var hs: Dictionary = world.houses[i]
				if hs["people"] == 0:
					continue
				for good: String in World.wanted_goods(hs["level"]):
					var want: int = World.goods_use(good, hs["people"]) * months - hs["goods"].get(good, 0)
					for store: int in market[1]:
						if want <= 0:
							break
						var shelf: Dictionary = world.buildings[store]["goods"]
						var take: int = mini(want, shelf.get(good, 0))
						if take > 0:
							shelf[good] -= take
							hs["goods"][good] = hs["goods"].get(good, 0) + take
							want -= take
							if not [store, market[0]] in world.transfers:
								world.transfers.append([store, market[0]])
	for i: int in house_ids:
		var hs: Dictionary = world.houses[i]
		hs["used"] = {}
		hs["why"] = {}
		if hs["people"] == 0:
			continue
		for good: String in World.wanted_goods(hs["level"]):
			var need: int = World.goods_use(good, hs["people"])
			if hs["goods"].get(good, 0) >= need:
				hs["goods"][good] -= need
				hs["used"][good] = true
			elif not visited.has(i):
				hs["why"][good] = "WHY_NO_TRADER"
			elif not supplied.has(i):
				hs["why"][good] = "WHY_NO_WAREHOUSE"
			else:
				hs["why"][good] = "WHY_NO_STOCK"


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
		elif b["type"] in Balance.WATER_RECEIVERS:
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
## SERVICE_REACH и обслуживает дома у этих дорог. Через заставу ходок не проходит.
## Возвращает: номер дома -> {услуга: true}.
static func _services(world: RefCounted, ids: Array, walk: Dictionary, house_ids: Array, house_access: Dictionary) -> Dictionary:
	var served := {}
	for id: int in ids:
		var b: Dictionary = world.buildings[id]
		var service: String = Balance.BUILDINGS[b["type"]].get("service", "")
		if service == "" or b["workers"] == 0:
			continue
		for i: int in _houses_by_distance(walk[id], house_ids, house_access, Balance.SERVICE_REACH):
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


## Почему дому не хватает товара или вида пищи: ключ перевода или "", если
## потребность не про товары или причина неизвестна.
static func need_reason(hs: Dictionary, need: String) -> String:
	if need in Balance.GOODS:
		return hs["why"].get(need, "")
	if need == "food2" or need == "food3":
		for good: String in Balance.EXTRA_FOODS:
			if hs["why"].has(good):
				return hs["why"][good]
	return ""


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
		var foods := 1 if hs["hunger"] == 0 else 0
		for good: String in Balance.EXTRA_FOODS:
			if hs["used"].has(good):
				foods += 1
		status["food2"] = hs["hunger"] == 0 and foods >= 2
		status["food3"] = hs["hunger"] == 0 and foods >= 3
		for need: String in needs:
			if need in Balance.GOODS:
				status[need] = hs["used"].has(need)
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


## Целая часть суммы; дробный остаток копится в world.carry до следующего месяца,
## чтобы и малый город платил и получал своё.
static func _whole(world: RefCounted, key: String, amount: float) -> int:
	var total: float = world.carry[key] + amount
	var whole := floori(total + 0.0001)
	world.carry[key] = total - whole
	return whole


## Казна (ТЗ C9), по образцу Caesar III. Сборщик налогов — ходок, как у служб:
## дом на его маршруте платит, остальные не платят ничего. Налог города за месяц —
## (сумма: жильцы × множитель уровня) / 2 × ставка. В доме запоминается его вклад
## (жильцы × множитель); -1 — сборщик не дошёл. Казна платит жалованье всем
## работающим. Казна может уйти в долг, и долг растёт на проценты.
static func _treasury(world: RefCounted, rep: Dictionary, ids: Array, house_ids: Array, served: Dictionary) -> void:
	var points := 0
	for i: int in house_ids:
		var hs: Dictionary = world.houses[i]
		hs["tax"] = 0
		if hs["people"] == 0:
			continue
		var due: int = hs["people"] * Balance.TAX_MULTIPLIER[hs["level"]]
		if served.get(i, {}).has("tax"):
			hs["tax"] = due
			points += due
		else:
			hs["tax"] = -1
			if hs["level"] >= Balance.TAX_TROUBLE_LEVEL:
				rep["houses_untaxed"] += 1
	rep["tax"] = _whole(world, "tax", points / 2.0 * Balance.TAX_RATE / 100.0)
	var employed := 0
	for id: int in ids:
		employed += world.buildings[id]["workers"]
	rep["wages"] = _whole(world, "wages", Balance.WAGES_PER_10_YEAR * employed / 10.0 / Calendar.MONTHS)
	if world.treasury < 0:
		rep["interest"] = _whole(world, "interest", -world.treasury * Balance.DEBT_INTEREST / 100.0 / Calendar.MONTHS)
	rep["built"] = world.spent
	world.spent = 0
	world.treasury += rep["tax"] - rep["wages"] - rep["interest"]
	world.books["tax"] += rep["tax"]
	world.books["wages"] += rep["wages"]
	world.books["interest"] += rep["interest"]
	rep["debt"] = maxi(0, -world.treasury)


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
	# Город в долгу манит меньше: приходит только часть обычного числа.
	if world.treasury < 0:
		budget = mini(budget, floori(Balance.IMMIGRANTS_PER_MONTH * Balance.DEBT_IMMIGRANT_SHARE))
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
		["goods_waiting", "TROUBLE_GOODS_WAITING"], ["markets_no_warehouse", "TROUBLE_MARKET_NO_WAREHOUSE"],
		["houses_untaxed", "TROUBLE_UNTAXED"], ["yards_no_warehouse", "TROUBLE_YARD_NO_WAREHOUSE"],
		["cisterns_cleaned", "TROUBLE_CISTERN_CLEANED"],
	]:
		if rep.get(entry[0], 0) > 0:
			list.append([entry[1], rep[entry[0]]])
	if rep.get("employed", 0) < rep.get("jobs", 0) * Balance.SHORT_STAFF_SHARE:
		list.append(["TROUBLE_SHORT_STAFF", rep["jobs"] - rep["employed"]])
	if world.treasury < 0:
		list.append(["TROUBLE_DEBT", -world.treasury])
	if rep.get("food_low", 0) > 0:
		list.append(["TROUBLE_FOOD_LOW", world.fields_feed()])
	var people: int = world.population()
	# После еды в сытом городе остаётся хлеба на месяц с лишним; меньше месяца — тревога.
	if people > 0 and world.bread_total() < people * Balance.BREAD_PER_PERSON:
		list.append(["TROUBLE_BREAD_LOW", world.bread_total()])
	if people > 0 and world.free_housing() == 0:
		list.append(["TROUBLE_NO_HOUSING", 0])
	return list
