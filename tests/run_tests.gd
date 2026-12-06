extends SceneTree
## Автоматические проверки правил. Запуск:
##   Godot_Console.exe --headless --path . --script res://tests/run_tests.gd
## Код выхода 0 — всё прошло, 1 — есть провалы.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const MapGen = preload("res://sim/map_gen.gd")
const SaveGame = preload("res://sim/save_game.gd")
const Iso = preload("res://view/iso.gd")
const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Clock = preload("res://sim/clock.gd")
const Roads = preload("res://sim/roads.gd")
const Month = preload("res://sim/month.gd")
const HouseInfo = preload("res://sim/house_info.gd")

var _passed := 0
var _failed := 0


func _init() -> void:
	_test_roads()
	_test_houses()
	_test_demolish()
	_test_map_gen()
	_test_save_roundtrip()
	_test_save_rejects_bad_data()
	_test_iso()
	_test_calendar()
	_test_clock()
	_test_road_distances()
	_test_buildings()
	_test_immigration()
	_test_water_distance()
	_test_water_sources()
	_test_workers()
	_test_field()
	_test_bread_chain()
	_test_hunger()
	_test_save_stage1()
	_test_troubles()
	_test_town_grows_or_starves()
	_test_house_info()
	_test_house_catalog()
	print("\nПройдено: %d, провалено: %d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, what: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		print("ПРОВАЛ: " + what)


func _flat_world(size: int = 10) -> RefCounted:
	var w := World.new()
	w.setup(size, size)
	return w


func _test_roads() -> void:
	var w := _flat_world()
	w.terrain[w.index_of(Vector2i(3, 3))] = Terrain.WATER
	w.terrain[w.index_of(Vector2i(4, 3))] = Terrain.WADI
	w.terrain[w.index_of(Vector2i(5, 3))] = Terrain.ROCK
	_check(w.place_road(Vector2i(1, 1)) == "", "дорога ставится на равнину")
	_check(w.has_road(Vector2i(1, 1)), "дорога записана")
	_check(w.place_road(Vector2i(1, 1)) == World.REFUSE_OCCUPIED, "вторая дорога на ту же клетку — отказ")
	_check(w.place_road(Vector2i(3, 3)) == World.REFUSE_TERRAIN, "дорога по воде — отказ")
	_check(w.place_road(Vector2i(5, 3)) == World.REFUSE_TERRAIN, "дорога по скале — отказ")
	_check(w.place_road(Vector2i(4, 3)) == "", "дорога через вади — можно (брод)")
	_check(w.place_road(Vector2i(-1, 0)) == World.REFUSE_OUT, "дорога за краем карты — отказ")
	_check(w.place_road(Vector2i(10, 0)) == World.REFUSE_OUT, "дорога за правым краем — отказ")
	_check(w.road_count() == 2, "счётчик дорог")


func _test_houses() -> void:
	var w := _flat_world()
	w.terrain[w.index_of(Vector2i(4, 3))] = Terrain.WADI
	w.terrain[w.index_of(Vector2i(6, 6))] = Terrain.FOREST
	_check(w.place_house(Vector2i(5, 5)) == "", "участок ставится на равнину")
	_check(w.place_house(Vector2i(5, 5)) == World.REFUSE_OCCUPIED, "участок на участок — отказ")
	_check(w.place_house(Vector2i(4, 3)) == World.REFUSE_TERRAIN, "участок в вади — отказ")
	_check(w.place_house(Vector2i(6, 6)) == World.REFUSE_TERRAIN, "участок в лесу — отказ")
	_check(w.place_road(Vector2i(5, 5)) == World.REFUSE_OCCUPIED, "дорога по участку — отказ")
	_check(not w.house_has_road(Vector2i(5, 5)), "без дороги участок не заселён")
	w.place_road(Vector2i(5, 8))
	_check(not w.house_has_road(Vector2i(5, 5)), "дорога в 3 клетках — далеко")
	w.place_road(Vector2i(5, 7))
	_check(w.house_has_road(Vector2i(5, 5)), "дорога в 2 клетках — на участке можно селиться")
	_check(w.settled_count() == 0, "пока никто не пришёл, заселённых участков нет")
	w.place_road(Vector2i(1, 1))
	_check(w.place_house(Vector2i(1, 1)) == World.REFUSE_OCCUPIED, "участок на дороге — отказ")

	# Обрыв выше одного уровня отрезает участок от дороги.
	var hill := _flat_world()
	hill.levels[hill.index_of(Vector2i(5, 5))] = 3
	hill.place_house(Vector2i(5, 5))
	hill.place_road(Vector2i(5, 6))
	_check(not hill.house_has_road(Vector2i(5, 5)), "дорога под обрывом в 3 уровня не считается")
	hill.levels[hill.index_of(Vector2i(5, 6))] = 2
	_check(hill.house_has_road(Vector2i(5, 5)), "дорога уровнем ниже считается")


func _test_demolish() -> void:
	var w := _flat_world()
	w.place_road(Vector2i(2, 2))
	w.place_house(Vector2i(3, 2))
	_check(w.demolish(Vector2i(2, 2)) == "", "дорога сносится")
	_check(not w.has_road(Vector2i(2, 2)), "дороги больше нет")
	_check(w.demolish(Vector2i(3, 2)) == "", "участок сносится")
	_check(not w.has_house(Vector2i(3, 2)), "участка больше нет")
	_check(w.demolish(Vector2i(3, 2)) == World.REFUSE_NOTHING, "сносить нечего — отказ")
	_check(w.demolish(Vector2i(99, 99)) == World.REFUSE_OUT, "снос за краем — отказ")
	_check(w.place_house(Vector2i(2, 2)) == "", "на месте снесённой дороги можно строить")


func _test_map_gen() -> void:
	var a := World.new()
	var b := World.new()
	var c := World.new()
	MapGen.generate(a, 80, 80, 1020)
	MapGen.generate(b, 80, 80, 1020)
	MapGen.generate(c, 80, 80, 7)
	_check(a.width == 80 and a.height == 80 and a.terrain.size() == 6400, "размер карты")
	_check(a.terrain == b.terrain and a.levels == b.levels, "одно зерно — одна карта")
	_check(a.terrain != c.terrain or a.levels != c.levels, "разные зёрна — разные карты")
	var counts := {}
	var max_level := 0
	for i in a.terrain.size():
		counts[a.terrain[i]] = counts.get(a.terrain[i], 0) + 1
		max_level = maxi(max_level, a.levels[i])
		if a.terrain[i] == Terrain.WADI:
			_check(a.levels[i] == 0, "вади лежит на уровне 0")
	_check(counts.get(Terrain.SPRING, 0) == 1, "на карте ровно один родник")
	_check(counts.get(Terrain.WADI, 0) >= 80, "вади проходит через всю карту")
	_check(counts.get(Terrain.FERTILE, 0) > 200, "есть пашня")
	_check(max_level >= 2 and max_level <= World.MAX_LEVEL, "есть холм, высота в пределах")
	var buildable := 0
	for i in a.terrain.size():
		if Terrain.can_build(a.terrain[i]):
			buildable += 1
	_check(buildable > 3200, "больше половины карты пригодно к застройке")


func _test_save_roundtrip() -> void:
	var w := World.new()
	MapGen.generate(w, 40, 30, 5)
	var placed := 0
	for y in 30:
		for x in 40:
			var c := Vector2i(x, y)
			if (x + y) % 5 == 0 and w.place_road(c) == "":
				placed += 1
			elif (x * 3 + y) % 7 == 0 and w.place_house(c) == "":
				placed += 1
	_check(placed > 50, "на пробной карте что-то построено")

	var copy: RefCounted = World.from_dict(w.to_dict())
	_check(copy != null and copy.to_dict() == w.to_dict(), "мир восстанавливается из словаря")

	var path := "user://tests/roundtrip.json"
	_check(SaveGame.save(w, path), "файл сохранения записан")
	var loaded: RefCounted = SaveGame.load_world(path)
	_check(loaded != null, "файл сохранения прочитан")
	if loaded != null:
		_check(loaded.to_dict() == w.to_dict(), "после загрузки мир тот же")
		_check(loaded.width == 40 and loaded.height == 30 and loaded.seed_value == 5, "размер и зерно сохранены")
		_check(loaded.houses.size() == w.houses.size() and loaded.road_count() == w.road_count(), "дороги и участки сохранены")
	DirAccess.remove_absolute(path)
	_check(SaveGame.load_world(path) == null, "нет файла — нет мира")


func _test_save_rejects_bad_data() -> void:
	var w := _flat_world(4)
	w.place_road(Vector2i(0, 0))
	w.place_house(Vector2i(1, 1))
	var good: Dictionary = w.to_dict()
	_check(World.from_dict(good) != null, "исправные данные принимаются")

	var d: Dictionary = good.duplicate()
	d["version"] = 999
	_check(World.from_dict(d) == null, "чужая версия отвергается")
	d = good.duplicate()
	d.erase("roads")
	_check(World.from_dict(d) == null, "без дорог — отвергается")
	d = good.duplicate()
	d["width"] = 5
	_check(World.from_dict(d) == null, "размер не сходится с данными — отвергается")
	d = good.duplicate()
	d["width"] = 100000
	_check(World.from_dict(d) == null, "слишком большая карта — отвергается")
	d = good.duplicate()
	d["houses"] = [_house_record(0)]
	_check(World.from_dict(d) == null, "участок на дороге — отвергается")
	d = good.duplicate()
	d["houses"] = [_house_record(16)]
	_check(World.from_dict(d) == null, "участок за краем — отвергается")
	d = good.duplicate()
	var bad_terrain := PackedByteArray()
	bad_terrain.resize(16)
	bad_terrain.fill(200)
	d["terrain"] = Marshalls.raw_to_base64(bad_terrain)
	_check(World.from_dict(d) == null, "неизвестный тип клетки — отвергается")

	var path := "user://tests/broken.json"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ это не сохранение")
	f.close()
	_check(SaveGame.load_world(path) == null, "испорченный файл не роняет игру")
	DirAccess.remove_absolute(path)


func _test_iso() -> void:
	var ok := true
	for c in [Vector2i(0, 0), Vector2i(7, 3), Vector2i(79, 79), Vector2i(0, 79)]:
		if Iso.flat_cell(Iso.cell_center(c, 0)) != c:
			ok = false
	_check(ok, "клетка -> экран -> клетка на плоскости")

	var w := World.new()
	MapGen.generate(w, 80, 80, 1020)
	var misses := 0
	var visible := 0
	for y in 80:
		for x in 80:
			var c := Vector2i(x, y)
			var hit := Iso.pick(w, Iso.cell_center(c, w.level_at(c)))
			# Центр клетки может заслонять только более высокая клетка, стоящая ближе к зрителю.
			var hidden: bool = hit != Iso.NO_CELL and hit.x + hit.y > x + y and w.level_at(hit) > w.level_at(c)
			if hit != c and not hidden:
				misses += 1
			if hit == c:
				visible += 1
	_check(misses == 0, "указатель в центре клетки попадает в неё или в заслоняющую её клетку (промахов: %d)" % misses)
	_check(visible > 5800, "почти все клетки видны и выбираются (%d из 6400)" % visible)
	_check(Iso.pick(w, Vector2(-100000, 0)) == Iso.NO_CELL, "указатель вне карты — нет клетки")


# ================= Этап 1 «Жизнь» =================

func _house_record(cell: int, people: int = 0, level: int = 1) -> Dictionary:
	return {"cell": cell, "people": people, "level": level, "bread": 0, "thirst": 0, "hunger": 0, "low_water": 0}


## Ровная карта с дорогой вдоль строки y от x = 0 до x = length - 1.
func _road_world(w: int, h: int, y: int, length: int = -1) -> RefCounted:
	var world := World.new()
	world.setup(w, h)
	for x in (w if length < 0 else length):
		world.place_road(Vector2i(x, y))
	return world


## Ставит участок и сразу селит в него people человек с запасом хлеба.
func _settle(world: RefCounted, c: Vector2i, people: int = 4, bread: int = 1000) -> Dictionary:
	world.place_house(c)
	var hs: Dictionary = world.houses[world.index_of(c)]
	hs["people"] = people
	hs["bread"] = bread
	return hs


func _building(world: RefCounted, c: Vector2i) -> Dictionary:
	return world.buildings[world.building_at(c)]


func _test_calendar() -> void:
	var rainy := []
	for m in range(1, 13):
		if Calendar.is_rainy(m):
			rainy.append(m)
	_check(rainy == [1, 8, 9, 10, 11, 12], "дождливые месяцы — с 8-го по 1-й, остальные сухие")
	_check(Calendar.name_key(1) == "MONTH_AVIV" and Calendar.name_key(2) == "MONTH_ZIV", "названия Авив и Зив")
	_check(Calendar.name_key(7) == "MONTH_ETANIM" and Calendar.name_key(8) == "MONTH_BUL", "названия Этаним и Бул")
	_check(Calendar.name_key(3) == "" and Calendar.name_key(12) == "", "остальные месяцы — по номерам")
	var farm_ok := true
	for m in range(1, 13):
		if not Calendar.FARM.has(m):
			farm_ok = false
	_check(farm_ok, "у каждого месяца есть работа сельского года")
	_check(Calendar.farm_key(3) == "FARM_WHEAT" and Calendar.farm_key(9) == "FARM_SOWING", "жатва пшеницы в 3-м месяце, сев в 9-м")
	_check(Calendar.next_month(12) == 1 and Calendar.next_month(7) == 8, "после 12-го месяца идёт 1-й")

	var w := _flat_world()
	_check(w.month == 7 and w.year == 1, "игра начинается в 7-м месяце 1-го года")
	for i in 5:
		Month.advance(w)
	_check(w.month == 12 and w.year == 1, "через 5 месяцев — 12-й месяц того же года")
	Month.advance(w)
	_check(w.month == 1 and w.year == 2, "после 12-го месяца начинается новый год")


func _test_clock() -> void:
	var c := Clock.new()
	_check(c.speed == 1, "игра начинается на обычной скорости")
	_check(c.tick(59.0) == 0, "за 59 секунд месяц не кончается")
	_check(c.tick(1.0) == 1, "месяц длится 60 секунд")
	c.set_speed(0)
	_check(c.tick(600.0) == 0, "на паузе время стоит")
	c.set_speed(2)
	_check(c.tick(30.0) == 1, "на второй скорости месяц идёт 30 секунд")
	c.set_speed(3)
	_check(c.tick(15.0) == 1, "на третьей скорости месяц идёт 15 секунд")
	_check(c.tick(45.0) == 3, "долгий кадр засчитывает несколько месяцев")
	c.set_speed(99)
	_check(c.speed == 3, "скорости больше третьей нет")
	c.set_speed(-5)
	_check(c.speed == 0, "скорость меньше паузы не бывает")


func _test_road_distances() -> void:
	var w := _road_world(20, 10, 5)
	var from := PackedInt32Array([w.index_of(Vector2i(0, 5))])
	var dist := Roads.distances(w, from)
	_check(dist[w.index_of(Vector2i(7, 5))] == 7, "расстояние по дороге считается в клетках")
	_check(dist[w.index_of(Vector2i(7, 4))] == -1, "вне дороги расстояния нет")
	w.demolish(Vector2i(4, 5))
	dist = Roads.distances(w, from)
	_check(dist[w.index_of(Vector2i(7, 5))] == -1, "разрыв дороги — пути нет")
	w.place_road(Vector2i(4, 5))
	w.levels[w.index_of(Vector2i(4, 5))] = 1
	_check(Roads.distances(w, from)[w.index_of(Vector2i(7, 5))] == 7, "подъём на один уровень проходим")
	w.levels[w.index_of(Vector2i(4, 5))] = 2
	_check(Roads.distances(w, from)[w.index_of(Vector2i(7, 5))] == -1, "обрыв в два уровня на дороге непроходим")
	w.levels[w.index_of(Vector2i(4, 5))] = 0

	var access := Roads.access(w, [Vector2i(10, 3)])
	_check(access.size() == 5 and access[0] == w.index_of(Vector2i(8, 5)), "вход с дороги — не дальше 2 клеток")
	_check(Roads.access(w, [Vector2i(10, 2)]).is_empty(), "дорога в 3 клетках — входа нет")
	_check(Roads.nearest(Roads.distances(w, from), access) == 8, "ближайшая клетка входа")
	var path := Roads.path(w, from, access)
	_check(path.size() == 9 and path[0] == Vector2i(0, 5) and path[8] == Vector2i(8, 5), "путь по дороге идёт клетка за клеткой")
	_check(Roads.path(w, from, PackedInt32Array()).is_empty(), "некуда идти — пути нет")


func _test_buildings() -> void:
	var w := _flat_world(12)
	_check(w.place_building("field", Vector2i(1, 1)) == "", "поле ставится")
	_check(w.building_cells(w.building_at(Vector2i(1, 1))).size() == 9, "поле занимает 3×3 клетки")
	_check(w.building_at(Vector2i(3, 3)) == w.building_at(Vector2i(1, 1)) and w.building_at(Vector2i(4, 4)) == 0, "клетки поля заняты, соседние свободны")
	_check(w.place_building("granary", Vector2i(3, 3)) == World.REFUSE_OCCUPIED, "постройка на постройку — отказ")
	_check(w.place_road(Vector2i(2, 2)) == World.REFUSE_OCCUPIED, "дорога по полю — отказ")
	_check(w.place_house(Vector2i(2, 2)) == World.REFUSE_OCCUPIED, "участок на поле — отказ")
	_check(w.place_building("granary", Vector2i(11, 5)) == World.REFUSE_OUT, "постройка за край карты — отказ")
	_check(w.place_building("granary", Vector2i(5, 5)) == "" and w.building_cells(w.building_at(Vector2i(6, 6))).size() == 4, "гумно занимает 2×2")
	_check(w.place_building("pool", Vector2i(8, 1)) == "" and w.building_at(Vector2i(9, 2)) != 0, "водоём занимает 2×2")
	for type in ["well", "quern", "bakery"]:
		var c := Vector2i(["well", "quern", "bakery"].find(type), 10)
		_check(w.place_building(type, c) == "" and w.building_cells(w.building_at(c)).size() == 1, type + " занимает одну клетку")
	w.terrain[w.index_of(Vector2i(9, 9))] = Terrain.ROCK
	_check(w.place_building("pool", Vector2i(8, 8)) == World.REFUSE_TERRAIN, "постройка на скале — отказ")
	w.terrain[w.index_of(Vector2i(9, 9))] = Terrain.PLAIN
	w.levels[w.index_of(Vector2i(9, 9))] = 1
	_check(w.place_building("pool", Vector2i(8, 8)) == World.REFUSE_UNEVEN, "постройка на неровной площадке — отказ")
	w.levels[w.index_of(Vector2i(9, 9))] = 0
	w.levels[w.index_of(Vector2i(11, 11))] = 1
	_check(w.place_building("well", Vector2i(11, 11)) == World.REFUSE_WELL_HIGH, "колодец на высоте — отказ")
	_check(w.place_building("quern", Vector2i(11, 11)) == "", "зернотёрку на высоте ставить можно")

	_check(w.demolish(Vector2i(3, 2)) == "", "постройка сносится с любой своей клетки")
	_check(w.building_at(Vector2i(1, 1)) == 0 and w.building_at(Vector2i(3, 3)) == 0, "после сноса все клетки поля свободны")
	_check(w.place_house(Vector2i(2, 2)) == "", "на месте снесённого поля можно строить")


func _test_immigration() -> void:
	var w := _road_world(20, 10, 5)
	for x in 5:
		w.place_house(Vector2i(x, 4))
	w.place_house(Vector2i(10, 0))
	var rep := Month.advance(w)
	_check(rep["arrived"] == 8 and w.population() == 8, "за месяц приходит не больше 8 переселенцев")
	_check(w.settled_count() == 2, "они занимают шатры по 4 человека")
	_check(w.houses[w.index_of(Vector2i(0, 4))]["bread"] == 24, "каждый приносит хлеба на 6 месяцев")
	_check(w.houses[w.index_of(Vector2i(10, 0))]["people"] == 0, "на участок без дороги никто не приходит")
	_check(w.free_housing() == 12, "свободные места считаются только у дороги")
	# Воды на карте нет: жажда останавливает приток.
	rep = Month.advance(w)
	_check(rep["arrived"] == 0 and rep["houses_thirsty"] == 2, "пока в городе жажда, переселенцы не приходят")
	_check(World.house_capacity(1) == 4 and World.house_capacity(2) == 6, "шатёр на 4 жильцов, хижина на 6")


func _test_water_distance() -> void:
	var w := _road_world(40, 10, 5)
	w.place_building("well", Vector2i(0, 4))
	var near := _settle(w, Vector2i(10, 4))
	var far := _settle(w, Vector2i(20, 4))
	var lost := _settle(w, Vector2i(30, 4))
	var rep := Month.advance(w)
	_check(near["water"] == World.WATER_FULL, "до колодца 6 клеток по дороге — воды хватает")
	_check(near["level"] == 2, "с водой шатёр становится хижиной")
	_check(far["water"] == World.WATER_LOW and far["level"] == 1, "до колодца 16 клеток — воды мало, дом не растёт")
	_check(lost["water"] == World.WATER_NONE and lost["thirst"] == 1, "до колодца 26 клеток — воды нет")
	_check(rep["houses_thirsty"] == 1 and rep["houses_low_water"] == 1, "итоги месяца считают дома без воды")
	_check(not near["sources"].is_empty() and lost["sources"].is_empty(), "дом помнит, куда ходил за водой")
	rep = Month.advance(w)
	_check(rep["left_thirst"] == 4 and w.houses[w.index_of(Vector2i(30, 4))]["people"] == 0, "два месяца без воды — семья уходит")
	_check(w.has_house(Vector2i(30, 4)), "участок после ухода остаётся")
	_check(far["people"] == 4 and far["thirst"] == 0, "дом, где воды мало, не уходит")
	_check(rep["arrived"] == 0, "в месяц, когда кто-то ушёл, переселенцы не приходят")
	rep = Month.advance(w)
	_check(rep["arrived"] == 6, "беда прошла — приходят снова: 2 в хижину и 4 на пустой участок")
	_check(near["people"] == 6, "в хижине живут шестеро")

	# Хижина, которой воды стало мало, через срок снова становится шатром.
	var w2 := _road_world(40, 10, 5)
	w2.place_building("well", Vector2i(0, 4))
	var hut := _settle(w2, Vector2i(20, 4), 6)
	hut["level"] = 2
	Month.advance(w2)
	_check(hut["level"] == 2 and hut["low_water"] == 1, "первый месяц без полной воды хижина держится")
	var rep2 := Month.advance(w2)
	_check(hut["level"] == 1 and hut["people"] == 4 and rep2["left_thirst"] == 2, "на второй месяц хижина становится шатром, лишние уходят")


func _test_water_sources() -> void:
	# Колодец поит 40 человек: одиннадцатому дому воды не хватает.
	var w := _road_world(40, 10, 5)
	w.place_building("well", Vector2i(0, 4))
	for x in range(3, 14):
		_settle(w, Vector2i(x, 4))
	var rep := Month.advance(w)
	_check(rep["houses_thirsty"] == 1 and rep["houses_low_water"] == 0, "колодец поит 40 человек, одиннадцатому дому не хватает")
	_check(w.houses[w.index_of(Vector2i(13, 4))]["water"] == World.WATER_NONE, "без воды остаётся самый дальний дом")
	w.place_building("well", Vector2i(15, 4))
	rep = Month.advance(w)
	_check(rep["houses_thirsty"] == 0, "второй колодец снимает нехватку")

	# Родник задан картой и поит 80 человек.
	var s := _road_world(40, 10, 5)
	s.terrain[s.index_of(Vector2i(0, 4))] = Terrain.SPRING
	_check(s.place_building("well", Vector2i(0, 4)) == World.REFUSE_TERRAIN, "на роднике строить нельзя")
	for x in range(2, 14):
		_settle(s, Vector2i(x, 4), 4)
		_settle(s, Vector2i(x, 6), 4)
	rep = Month.advance(s)
	_check(rep["houses_thirsty"] == 4, "родник поит 80 человек: из 24 домов четырём не хватает")
	var dry := _road_world(40, 10, 5)
	dry.terrain[dry.index_of(Vector2i(0, 0))] = Terrain.SPRING
	_settle(dry, Vector2i(3, 4))
	rep = Month.advance(dry)
	_check(rep["houses_thirsty"] == 1, "родник без дороги рядом воду не даёт")

	# Водоём наполняется дождём и испаряется летом.
	var p := _road_world(40, 10, 5)
	p.place_building("pool", Vector2i(0, 3))
	var pool := _building(p, Vector2i(0, 3))
	p.month = 7
	Month.advance(p)
	_check(pool["stock"] == 0, "в сухой месяц пустой водоём остаётся пустым")
	Month.advance(p)
	_check(pool["stock"] == 60, "в дождливый месяц водоём набирает 60 кувшинов")
	p.month = 2
	Month.advance(p)
	_check(pool["stock"] == 50, "в сухой месяц испаряется 10 кувшинов")
	pool["stock"] = 290
	p.month = 9
	Month.advance(p)
	_check(pool["stock"] == 300, "водоём не вмещает больше 300 кувшинов")
	var by_pool := _settle(p, Vector2i(5, 4))
	p.month = 4
	Month.advance(p)
	_check(by_pool["water"] == World.WATER_FULL and pool["stock"] == 286, "дом берёт воду из водоёма: 300 − 10 испарилось − 4 выпито")
	# Дом стал хижиной, в нём уже шестеро.
	pool["stock"] = 14
	Month.advance(p)
	_check(pool["stock"] == 0 and by_pool["water"] == World.WATER_LOW, "водоём пересох: после испарения осталось 4 кувшина на шестерых — воды мало")
	Month.advance(p)
	_check(by_pool["water"] == World.WATER_NONE, "пустой водоём воды не даёт")


func _test_workers() -> void:
	_check(World.house_workers(4) == 2 and World.house_workers(6) == 3 and World.house_workers(0) == 0, "работает половина жильцов")
	var w := _road_world(80, 10, 5)
	w.place_building("well", Vector2i(4, 4))
	w.place_building("field", Vector2i(0, 6))
	var field := _building(w, Vector2i(0, 6))
	_settle(w, Vector2i(5, 4))
	var rep := Month.advance(w)
	_check(field["workers"] == 2 and w.staffing(w.building_at(Vector2i(0, 6))) == 0.5, "один дом даёт полю 2 работников из 4")
	_check(rep["jobs"] == 4 and rep["employed"] == 2 and rep["idle_buildings"] == 0, "итоги месяца считают рабочие места")
	# В хижине теперь шестеро (пришли двое) — трое работают.
	rep = Month.advance(w)
	_check(field["workers"] == 3, "хижина на шестерых даёт 3 работников")
	_settle(w, Vector2i(6, 4))
	rep = Month.advance(w)
	_check(field["workers"] == 4, "работников берут не больше, чем нужно")
	w.place_building("bakery", Vector2i(8, 4))
	rep = Month.advance(w)
	_check(_building(w, Vector2i(8, 4))["workers"] == 2 and rep["employed"] == 6, "свободные работники идут в следующую постройку")

	var far := _road_world(80, 10, 5)
	far.place_building("field", Vector2i(0, 6))
	far.place_building("well", Vector2i(44, 4))
	_settle(far, Vector2i(36, 4))
	_settle(far, Vector2i(37, 4))
	rep = Month.advance(far)
	_check(_building(far, Vector2i(0, 6))["workers"] == 2, "ровно 30 клеток по дороге — на работу ещё ходят")
	far.demolish(Vector2i(36, 4))
	rep = Month.advance(far)
	_check(_building(far, Vector2i(0, 6))["workers"] == 0 and rep["idle_buildings"] == 1, "дальше 30 клеток по дороге на работу не ходят")
	_check(far.staffing(far.building_at(Vector2i(44, 4))) == 1.0, "колодцу работники не нужны")


## Город с полем на пашне, колодцем и домами на 8 работников.
func _farm_world(soil: int, houses: int) -> RefCounted:
	var w := _road_world(40, 10, 5)
	for c in World.footprint(Vector2i(0, 6), 3):
		w.terrain[w.index_of(c)] = soil
	w.place_building("field", Vector2i(0, 6))
	w.place_building("well", Vector2i(4, 4))
	for k in houses:
		_settle(w, Vector2i(6 + k, 4))
	return w


func _test_field() -> void:
	var w := _farm_world(Terrain.FERTILE, 2)
	var field := _building(w, Vector2i(0, 6))
	_check(w.field_fertility(w.building_at(Vector2i(0, 6))) == 1.0, "поле на пашне — полное плодородие")
	w.month = 8
	Month.advance(w)
	_check(field["sown"] == 0.0, "в 8-м месяце ещё не сеют")
	Month.advance(w)
	_check(field["sown"] == 1.0, "в 9-м месяце поле с работниками засеяно")
	w.month = 2
	var rep := Month.advance(w)
	_check(rep["harvest"] == 0 and field["stock"] == 0, "во 2-м месяце жатвы нет")
	rep = Month.advance(w)
	_check(rep["harvest"] == 240 and field["stock"] == 240, "в 3-м месяце поле на пашне даёт 240 мер пшеницы")
	_check(field["sown"] == 0.0, "после жатвы поле ждёт нового сева")
	_check(rep["fields_waiting"] == 1, "без гумна зерно лежит на поле")
	w.month = 3
	rep = Month.advance(w)
	_check(rep["harvest"] == 0 and field["stock"] == 240, "несеяное поле урожая не даёт")
	w.month = 8
	Month.advance(w)
	_check(field["stock"] == 240, "до сева зерно на поле ещё лежит")
	rep = Month.advance(w)
	_check(rep["lost_harvest"] == 240 and field["stock"] == 0, "к новому севу несобранное зерно пропадает")

	var late := _farm_world(Terrain.FERTILE, 2)
	late.month = 12
	Month.advance(late)
	_check(_building(late, Vector2i(0, 6))["sown"] == 1.0, "поздний сев в 12-м месяце засчитывается")

	var poor := _farm_world(Terrain.PLAIN, 2)
	_check(poor.field_fertility(poor.building_at(Vector2i(0, 6))) == 0.5, "поле не на пашне — половина плодородия")
	poor.month = 9
	Month.advance(poor)
	poor.month = 3
	_check(Month.advance(poor)["harvest"] == 120, "поле не на пашне даёт половину урожая")

	var few := _farm_world(Terrain.FERTILE, 1)
	few.month = 9
	Month.advance(few)
	_check(_building(few, Vector2i(0, 6))["sown"] == 0.5, "половина работников засевает половину поля")
	few.month = 3
	few.houses[few.index_of(Vector2i(6, 4))]["people"] = 4
	_check(Month.advance(few)["harvest"] == 60, "половина поля и половина жнецов — четверть урожая")

	var empty := _farm_world(Terrain.FERTILE, 0)
	empty.month = 9
	Month.advance(empty)
	_check(_building(empty, Vector2i(0, 6))["sown"] == 0.0, "без работников поле не засеяно")


func _test_bread_chain() -> void:
	var w := _farm_world(Terrain.FERTILE, 5)
	w.place_building("granary", Vector2i(4, 6))
	w.place_building("quern", Vector2i(7, 6))
	w.place_building("bakery", Vector2i(9, 6))
	for k in 5:
		w.houses[w.index_of(Vector2i(6 + k, 4))]["bread"] = 4
	var field := _building(w, Vector2i(0, 6))
	field["sown"] = 1.0
	w.month = 3
	var rep := Month.advance(w)
	_check(rep["harvest"] == 240 and field["stock"] == 0, "гумно забирает зерно с поля")
	_check(rep["fields_waiting"] == 0, "неубранных полей нет")
	_check(_building(w, Vector2i(4, 6))["stock"] == 200, "зернотёрка берёт из гумна 40 мер в месяц")
	_check(_building(w, Vector2i(7, 6))["stock"] == 0, "пекарня забирает всю муку")
	_check(_building(w, Vector2i(9, 6))["stock"] == 20, "из 40 хлебов дома взяли 20")
	_check(w.houses[w.index_of(Vector2i(10, 4))]["bread"] == 4, "дом запасся на два месяца и съел месячную долю")
	_check(w.houses[w.index_of(Vector2i(6, 4))]["bread"] == 4 + 12, "двое новых жильцов хижины принесли ещё 12 хлебов")
	_check(rep["houses_hungry"] == 0, "голодных нет")
	_check(w.wheat_total() == 200 and w.flour_total() == 0, "запасы зерна и муки на панели")
	_check(w.bread_total() == 20 + 5 * 4 + 8 * 6, "запас хлеба: пекарня, дома и принесённое восемью переселенцами")
	_check(w.transfers.size() == 3, "за месяц было три переноса: поле → гумно → зернотёрка → пекарня")

	# Гумно не вмещает больше 800 мер.
	_building(w, Vector2i(4, 6))["stock"] = 790
	field["stock"] = 100
	w.month = 4
	rep = Month.advance(w)
	_check(field["stock"] == 90 and rep["fields_waiting"] == 1, "полное гумно зерно не принимает")

	# Без работников гумно не принимает, зернотёрка и пекарня стоят.
	var idle := _road_world(40, 10, 5)
	idle.place_building("field", Vector2i(0, 6))
	idle.place_building("granary", Vector2i(4, 6))
	idle.place_building("quern", Vector2i(7, 6))
	_building(idle, Vector2i(0, 6))["stock"] = 100
	_building(idle, Vector2i(4, 6))["stock"] = 100
	rep = Month.advance(idle)
	_check(_building(idle, Vector2i(0, 6))["stock"] == 100 and _building(idle, Vector2i(7, 6))["stock"] == 0, "без работников зерно не носят и не мелют")
	_check(rep["idle_buildings"] == 3, "постройки без работников посчитаны")

	# Половина работников — половина муки.
	var half := _road_world(40, 10, 5)
	half.place_building("granary", Vector2i(4, 6))
	half.place_building("quern", Vector2i(7, 6))
	half.place_building("well", Vector2i(4, 4))
	_building(half, Vector2i(4, 6))["stock"] = 100
	_settle(half, Vector2i(6, 4), 4)
	_settle(half, Vector2i(7, 4), 2)
	Month.advance(half)
	_check(_building(half, Vector2i(7, 6))["stock"] == 20, "зернотёрка с одним работником из двух мелет 20 мер")

	# Зерно не носят дальше 30 клеток, за хлебом не ходят дальше 20.
	var far := _road_world(80, 10, 5)
	far.place_building("granary", Vector2i(0, 6))
	far.place_building("quern", Vector2i(36, 6))
	far.place_building("bakery", Vector2i(40, 6))
	far.place_building("well", Vector2i(38, 4))
	_building(far, Vector2i(0, 6))["stock"] = 100
	_building(far, Vector2i(40, 6))["stock"] = 50
	for k in 3:
		_settle(far, Vector2i(34 + k, 4), 4, 0)
	var distant := _settle(far, Vector2i(66, 4), 4, 0)
	rep = Month.advance(far)
	_check(_building(far, Vector2i(36, 6))["stock"] == 0 and _building(far, Vector2i(0, 6))["stock"] == 100, "гумно дальше 30 клеток — зернотёрка без зерна")
	_check(distant["bread"] == 0 and distant["hunger"] == 1, "пекарня дальше 20 клеток — дом без хлеба")
	_check(far.houses[far.index_of(Vector2i(34, 4))]["hunger"] == 0, "ближний дом хлеб получил")

	# Хлеба мало: сначала каждому дому на месяц, запас — потом.
	var fair := _road_world(40, 10, 5)
	fair.place_building("bakery", Vector2i(0, 4))
	_building(fair, Vector2i(0, 4))["stock"] = 12
	var first := _settle(fair, Vector2i(3, 4), 4, 0)
	var second := _settle(fair, Vector2i(4, 4), 4, 0)
	rep = Month.advance(fair)
	_check(rep["houses_hungry"] == 0 and first["bread"] == 4 and second["bread"] == 0, "12 хлебов на два дома: оба сыты, остаток взял ближний")


func _test_hunger() -> void:
	var w := _road_world(20, 10, 5)
	w.place_building("well", Vector2i(0, 4))
	# Колодец далеко: воды мало, дом остаётся шатром и новых жильцов не принимает.
	var hs := _settle(w, Vector2i(18, 4), 4, 5)
	var rep := Month.advance(w)
	_check(hs["bread"] == 1 and hs["hunger"] == 0, "дом съедает по хлебу на человека в месяц")
	rep = Month.advance(w)
	_check(hs["hunger"] == 1 and hs["bread"] == 0 and rep["houses_hungry"] == 1, "хлеба не хватило — дом голодает")
	_check(rep["arrived"] == 0, "пока в городе голод, переселенцы не приходят")
	rep = Month.advance(w)
	_check(rep["left_hunger"] == 4 and w.population() == 0, "два месяца без хлеба — семья уходит")

	var fed := _road_world(20, 10, 5)
	fed.place_building("well", Vector2i(0, 4))
	var hs2 := _settle(fed, Vector2i(3, 4), 4, 0)
	Month.advance(fed)
	hs2["bread"] = 100
	Month.advance(fed)
	_check(hs2["hunger"] == 0 and hs2["people"] > 0, "хлеб появился — счёт голодных месяцев обнуляется")


func _test_save_stage1() -> void:
	var w := _farm_world(Terrain.FERTILE, 3)
	w.place_building("granary", Vector2i(4, 6))
	w.place_building("pool", Vector2i(10, 6))
	w.month = 9
	for i in 8:
		Month.advance(w)
	_building(w, Vector2i(0, 6))["sown"] = 0.5
	var copy: RefCounted = World.from_dict(w.to_dict())
	_check(copy != null, "мир этапа 1 восстанавливается из словаря")
	if copy != null:
		_check(copy.to_dict() == w.to_dict(), "после восстановления мир тот же")
		_check(copy.month == w.month and copy.year == w.year, "месяц и год сохранены")
		_check(copy.population() == w.population() and copy.population() > 0, "жители сохранены")
		_check(copy.buildings.size() == 4 and copy.building_at(Vector2i(11, 7)) != 0, "постройки сохранены и занимают свои клетки")
		_check(copy.stock_of("pool") == w.stock_of("pool") and copy.stock_of("pool") > 0, "запас водоёма сохранён")
		_check(_building(copy, Vector2i(0, 6))["sown"] == 0.5, "засеянность поля сохранена")
		_check(copy.bread_total() == w.bread_total(), "хлеб в домах сохранён")
		Month.advance(copy)
		Month.advance(w)
		_check(copy.to_dict() == w.to_dict(), "загруженный мир живёт дальше так же, как исходный")
	var path := "user://tests/stage1.json"
	_check(SaveGame.save(w, path) and SaveGame.load_world(path) != null, "сохранение этапа 1 пишется и читается с диска")
	if SaveGame.load_world(path) != null:
		_check(SaveGame.load_world(path).to_dict() == w.to_dict(), "после чтения с диска мир тот же")
	DirAccess.remove_absolute(path)

	var good: Dictionary = w.to_dict()
	var d: Dictionary = good.duplicate(true)
	d["buildings"][0]["type"] = "palace"
	_check(World.from_dict(d) == null, "неизвестная постройка — отвергается")
	d = good.duplicate(true)
	d["buildings"].append(d["buildings"][0])
	_check(World.from_dict(d) == null, "две постройки на одном месте — отвергается")
	d = good.duplicate(true)
	d["buildings"][0]["x"] = 39
	_check(World.from_dict(d) == null, "постройка за краем карты — отвергается")
	d = good.duplicate(true)
	d["month"] = 13
	_check(World.from_dict(d) == null, "13-й месяц — отвергается")
	d = good.duplicate(true)
	d["houses"][0]["people"] = 50
	_check(World.from_dict(d) == null, "жильцов больше, чем вмещает дом, — отвергается")
	d = good.duplicate(true)
	d["houses"][0]["level"] = 9
	_check(World.from_dict(d) == null, "неизвестный уровень дома — отвергается")
	d = good.duplicate(true)
	d["houses"].append(d["houses"][0])
	_check(World.from_dict(d) == null, "два участка на одной клетке — отвергается")
	d = good.duplicate(true)
	d.erase("buildings")
	_check(World.from_dict(d) == null, "без списка построек — отвергается")

	# Сохранение этапа 0 читается: участки пустые, календарь с начала.
	var old := _flat_world(4)
	old.place_road(Vector2i(0, 0))
	var v1: Dictionary = old.to_dict()
	v1["version"] = 1
	v1["houses"] = [5]
	v1.erase("buildings")
	v1.erase("month")
	v1.erase("year")
	var from_old: RefCounted = World.from_dict(v1)
	_check(from_old != null and from_old.has_house(Vector2i(1, 1)) and from_old.population() == 0, "сохранение этапа 0 читается, участки пустые")
	_check(from_old != null and from_old.month == 7 and from_old.year == 1, "в старом сохранении календарь идёт с начала")


func _test_troubles() -> void:
	var w := _road_world(40, 10, 5)
	_check(Month.troubles(w).is_empty(), "в пустом городе бед нет")
	w.place_house(Vector2i(20, 0))
	_settle(w, Vector2i(3, 4), 4, 0)
	w.place_building("quern", Vector2i(6, 4))
	Month.advance(w)
	var keys := []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_NO_ROAD" in keys, "беда: участок без дороги")
	_check("TROUBLE_THIRST" in keys, "беда: дома без воды")
	_check("TROUBLE_HUNGER" in keys, "беда: дома без хлеба")
	_check("TROUBLE_BREAD_LOW" in keys, "беда: хлеба мало")
	_check("TROUBLE_NO_HOUSING" in keys, "беда: нет свободного жилья")
	Month.advance(w)
	keys = []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_LEFT_THIRST" in keys, "беда: ушли из-за жажды")
	w.demolish(Vector2i(3, 4))
	Month.advance(w)
	keys = []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_NO_WORKERS" in keys, "беда: постройка без работников")

	var csv := FileAccess.get_file_as_string("res://locale/strings.csv")
	var missing := []
	var wanted := ["REFUSE_UNEVEN", "REFUSE_WELL_HIGH", "TROUBLE_NO_ROAD", "TROUBLE_THIRST", "TROUBLE_LOW_WATER",
		"TROUBLE_HUNGER", "TROUBLE_LEFT_THIRST", "TROUBLE_LEFT_HUNGER", "TROUBLE_NO_WORKERS", "TROUBLE_FIELD_WAITING",
		"TROUBLE_LOST_HARVEST", "TROUBLE_BREAD_LOW", "TROUBLE_NO_HOUSING"]
	for type in Balance.BUILDINGS:
		wanted.append("BUILD_" + type.to_upper())
		wanted.append("TOOL_" + type.to_upper())
	for m in range(1, 13):
		wanted.append(Calendar.farm_key(m))
		if Calendar.name_key(m) != "":
			wanted.append(Calendar.name_key(m))
	for key in wanted:
		if not csv.contains("\n" + key + ","):
			missing.append(key)
	_check(missing.is_empty(), "у всех бед, построек и месяцев есть строки перевода (нет: %s)" % str(missing))


## Условие этапа: город либо растёт, либо голодает.
func _test_town_grows_or_starves() -> void:
	var fed := _plan_town(true)
	var hungry := _plan_town(false)
	var fed_left := 0
	var hungry_left := 0
	var fed_peak := 0
	var first_year_left := 0
	for i in 48:
		var rep := Month.advance(fed)
		if i >= 12:
			fed_left += rep["left_hunger"] + rep["left_thirst"]
		else:
			first_year_left += rep["left_hunger"]
		fed_peak = maxi(fed_peak, fed.population())
		hungry_left += Month.advance(hungry)["left_hunger"]
	_check(fed.population() >= 56, "город с водой и хлебом за 4 года вырос (жителей: %d)" % fed.population())
	_check(fed_left == 0, "после первого года из сытого города никто не уходит (ушло: %d)" % fed_left)
	_check(first_year_left == 0, "хорошо спланированный город переживает первый год до жатвы с запасом на 6 месяцев (ушло: %d)" % first_year_left)
	_check(fed.bread_total() > 0 and fed.wheat_total() > 0, "в сытом городе есть запасы хлеба и зерна")
	_check(hungry_left > 0, "из города без хлеба уходят от голода (ушло: %d)" % hungry_left)
	_check(hungry.population() < fed.population(), "город без хлеба меньше сытого (%d против %d)" % [hungry.population(), fed.population()])
	_check(hungry.bread_total() <= hungry.population() * 6, "в голодном городе хлеб только тот, что принесли с собой")


## Улица на 10 участков с двумя колодцами; с пищей — 4 поля, гумно, 2 зернотёрки, 2 пекарни.
func _plan_town(with_food: bool) -> RefCounted:
	var w := World.new()
	w.setup(60, 30)
	w.terrain.fill(Terrain.FERTILE)
	for x in 40:
		w.place_road(Vector2i(x, 10))
	w.place_building("well", Vector2i(8, 9))
	w.place_building("well", Vector2i(21, 9))
	for x in range(10, 20):
		w.place_house(Vector2i(x, 9))
	if with_food:
		for k in 4:
			w.place_building("field", Vector2i(k * 4, 11))
		w.place_building("granary", Vector2i(16, 11))
		w.place_building("quern", Vector2i(19, 11))
		w.place_building("quern", Vector2i(21, 11))
		w.place_building("bakery", Vector2i(23, 11))
		w.place_building("bakery", Vector2i(25, 11))
	return w

## Окно дома: что можно открыть и что окно показывает.
func _test_house_info() -> void:
	var w := _flat_world()
	var c := Vector2i(5, 5)
	_check(not HouseInfo.can_open(w, c), "пустую клетку открыть нельзя")
	_check(HouseInfo.describe(w, c).is_empty(), "у пустой клетки нет сведений дома")
	w.place_house(c)
	_check(not HouseInfo.can_open(w, c), "пустой участок без жильцов не открывается")
	var hs: Dictionary = w.houses[w.index_of(c)]
	hs["people"] = 4
	hs["bread"] = 13
	hs["water"] = World.WATER_FULL
	_check(HouseInfo.can_open(w, c), "дом с жильцами открывается")
	var info := HouseInfo.describe(w, c)
	_check(info["kind"] == "tent", "дом 1-го уровня — шатёр")
	_check(info["people"] == 4 and info["capacity"] == 4, "окно показывает жильцов и места")
	_check(info["workers"] == 2, "из 4 жильцов работают 2")
	_check(info["bread"] == 13 and info["bread_months"] == 3, "13 хлебов на 4 человек хватит на 3 месяца")
	_check(info["goods"].is_empty(), "товаров в доме пока нет")
	_check(info["warnings"].is_empty(), "сытому дому с водой ничего не грозит")
	_check(info["next"] == "HOUSE_NEXT_TENT", "шатру подсказано, как стать хижиной")
	_check(info["water"] == World.WATER_FULL, "окно показывает воду")

	hs["level"] = 2
	hs["people"] = 6
	hs["thirst"] = 1
	hs["hunger"] = 1
	hs["low_water"] = 1
	info = HouseInfo.describe(w, c)
	_check(info["kind"] == "hut", "дом 2-го уровня — хижина")
	_check(info["next"] == "", "хижине на этапе 1 расти некуда")
	var keys := []
	for warn in info["warnings"]:
		keys.append(warn[0])
		_check(warn[1] == 1, "до беды %s остался 1 месяц" % warn[0])
	_check(keys == ["HOUSE_WARN_THIRST", "HOUSE_WARN_HUNGER", "HOUSE_WARN_DOWNGRADE"], "окно предупреждает о жажде, голоде и упадке хижины")

	w.demolish(c)
	_check(not HouseInfo.can_open(w, c), "снесённый дом открыть нельзя")


## Девять домов по картинкам: у каждого есть описание, картинка и место в плане.
func _test_house_catalog() -> void:
	_check(HouseInfo.ORDER.size() == 9 and HouseInfo.CATALOG.size() == 9, "в каталоге девять домов")
	for level in HouseInfo.KINDS:
		var k: String = HouseInfo.KINDS[level]
		_check(HouseInfo.CATALOG.has(k) and HouseInfo.CATALOG[k]["level"] == level, "дом %d-го уровня (%s) есть в каталоге с тем же уровнем" % [level, k])
	for level in Balance.HOUSE_CAPACITY:
		var k: String = HouseInfo.kind(level)
		_check(HouseInfo.CATALOG[k]["people"] == Balance.HOUSE_CAPACITY[level], "жильцов в каталоге (%s) столько же, сколько в балансе" % k)
	for k in HouseInfo.ORDER:
		var info := HouseInfo.describe_kind(k)
		_check(info["showcase"] and info["kind"] == k, "дом выставки %s описан" % k)
		var has_picture := FileAccess.file_exists("res://assets/houses/%s_closed.png" % k) or FileAccess.file_exists("res://assets/houses/%s_open.png" % k)
		_check(has_picture, "у дома %s есть картинка" % k)
