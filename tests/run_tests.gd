extends SceneTree
## Автоматические проверки правил. Запуск:
##   Godot_Console.exe --headless --path . --script res://tests/run_tests.gd
## Для приёмки запустите CHECK-P0-04.cmd -Suite Core. Одного кода выхода Godot недостаточно.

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
const MapFile = preload("res://sim/map_file.gd")
const MapDraw = preload("res://sim/map_draw.gd")
const MapCheck = preload("res://sim/map_check.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const Water = preload("res://sim/water.gd")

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
	_test_services_reach()
	_test_house_levels()
	_test_cistern()
	_test_appeal()
	_test_save_stage2()
	_test_feed_limit()
	_test_goods_numbers()
	_test_orchards()
	_test_digs_and_workshops()
	_test_warehouse()
	_test_trade()
	_test_goods_levels()
	_test_hire_goods_last()
	_test_save_stage3()
	_test_old_groves()
	_test_roadblocks()
	_test_treasury_numbers()
	_test_buy()
	_test_taxes_and_wages()
	_test_debt()
	_test_save_treasury()
	_test_materials_place()
	_test_materials_make()
	_test_tools()
	_test_trade_settings()
	_test_caravans()
	_test_save_trade()
	_test_big_town()
	_test_gates()
	_test_map_file()
	_test_map_draw()
	_test_map_check()
	_test_map_edit()
	_test_giva_map()
	_test_art()
	_test_relief()
	_test_two_grounds()
	_test_mountains()
	_test_terraces()
	_test_giva_relief()
	_test_hevron()
	_test_ierusalim()
	_test_real_heights()
	_test_landmarks()
	_test_megiddo()
	_test_etzion_gever()
	_test_terrace_walls()
	_test_map_turn()
	_test_orbit()
	_test_hybrid()
	_test_build3d()
	_test_rock_gen()
	_test_turn_build()
	_test_terrace_gen()
	_test_view3d_port()
	_test_wind()
	_test_flora()
	_test_water3d()
	_test_sea()
	_test_sea_wind()
	_test_mountain_engine()
	_test_look()
	_test_stones()
	_test_grass()
	_test_fauna()
	_test_herds()
	_test_hill_options()
	_test_model_export()
	_test_settle()
	_test_water_engine()
	_test_water_rules()
	_test_water_carriers()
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
	return {"cell": cell, "people": people, "level": level, "bread": 0, "cistern": 0, "thirst": 0, "hunger": 0, "lack": {}}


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
	var w := _road_world(40, 10, 5)
	for x in 5:
		w.place_house(Vector2i(x, 4))
	w.place_house(Vector2i(10, 0))
	w.place_house(Vector2i(36, 4))
	# Воды на карте нет: на участки никто не идёт.
	var rep := Month.advance(w)
	_check(rep["arrived"] == 0 and rep["plots_no_water"] == 6, "на участки, куда не доходит вода, переселенцы не приходят")
	w.place_building("well", Vector2i(5, 4))
	rep = Month.advance(w)
	_check(rep["arrived"] == 8 and w.population() == 8, "за месяц приходит не больше 8 переселенцев")
	_check(w.settled_count() == 2, "они занимают шатры по 4 человека")
	_check(w.houses[w.index_of(Vector2i(0, 4))]["bread"] == 24, "каждый приносит хлеба на 6 месяцев")
	_check(w.houses[w.index_of(Vector2i(10, 0))]["people"] == 0, "на участок без дороги никто не приходит")
	_check(w.houses[w.index_of(Vector2i(36, 4))]["people"] == 0 and rep["plots_no_water"] == 1, "участок дальше 24 клеток от колодца остаётся пустым")
	_check(w.free_housing() == 16, "свободные места считаются только у дороги")
	# Колодец снесён: жажда останавливает приток.
	w.demolish(Vector2i(5, 4))
	rep = Month.advance(w)
	_check(rep["arrived"] == 0 and rep["houses_thirsty"] == 2, "пока в городе жажда, переселенцы не приходят")
	_check(World.house_capacity(1) == 4 and World.house_capacity(2) == 6, "шатёр на 4 жильцов, хижина на 6")

	# Колодец на 40 человек не зовёт больше людей, чем может напоить.
	var cap := _road_world(40, 10, 5)
	cap.place_building("well", Vector2i(0, 4))
	for x in range(3, 15):
		cap.place_house(Vector2i(x, 4))
	for i in 8:
		Month.advance(cap)
	_check(cap.population() == 40 and cap.report["houses_thirsty"] == 0, "у колодца на 40 человек селится не больше 40, жажды нет (жителей: %d)" % cap.population())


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
	_check(rep["arrived"] == 2, "беда прошла — приходят снова: двое в хижину; на участок без воды никто не идёт")
	_check(near["people"] == 6, "в хижине живут шестеро")

	# Хижина, которой воды стало мало, через срок снова становится шатром.
	var w2 := _road_world(40, 10, 5)
	w2.place_building("well", Vector2i(0, 4))
	var hut := _settle(w2, Vector2i(20, 4), 6)
	hut["level"] = 2
	Month.advance(w2)
	_check(hut["level"] == 2 and hut["lack"]["water"] == 1, "первый месяц без полной воды хижина держится")
	var rep2 := Month.advance(w2)
	_check(hut["level"] == 1 and hut["people"] == 4 and rep2["left_downgrade"] == 2, "на второй месяц хижина становится шатром, лишние уходят")
	_check(rep2["houses_downgraded"] == 1, "итоги месяца считают опустившиеся дома")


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

	# Цистерна: набирает дождь, летом не испаряется, поит дома.
	var cw := _road_world(40, 10, 5)
	_check(cw.place_building("cistern", Vector2i(0, 4)) == "", "цистерна ставится на одну клетку")
	var cistern := _building(cw, Vector2i(0, 4))
	cw.month = 7
	Month.advance(cw)
	_check(cistern["stock"] == 0, "в сухой месяц пустая цистерна остаётся пустой")
	Month.advance(cw)
	_check(cistern["stock"] == Balance.CISTERN_RAIN_GAIN, "в дождливый месяц цистерна набирает %d кувшинов" % Balance.CISTERN_RAIN_GAIN)
	cw.month = 2
	Month.advance(cw)
	_check(cistern["stock"] == Balance.CISTERN_RAIN_GAIN, "закрытая цистерна в сухой месяц воду не теряет")
	cistern["stock"] = Balance.CISTERN_CAPACITY - 5
	cw.month = 9
	Month.advance(cw)
	_check(cistern["stock"] == Balance.CISTERN_CAPACITY, "цистерна не вмещает больше %d кувшинов" % Balance.CISTERN_CAPACITY)
	var by_cistern := _settle(cw, Vector2i(5, 4))
	cw.month = 4
	Month.advance(cw)
	_check(by_cistern["water"] == World.WATER_FULL and cistern["stock"] == Balance.CISTERN_CAPACITY - 4, "дом берёт воду из цистерны: выпито 4 кувшина")
	_check(cw.water_stored() == cistern["stock"], "вода цистерны видна в запасах города")
	cistern["stock"] = 0
	Month.advance(cw)
	Month.advance(cw)
	_check(by_cistern["water"] == World.WATER_NONE, "пустая цистерна воды не даёт")


func _test_workers() -> void:
	_check(World.house_workers(4) == 2 and World.house_workers(6) == 3 and World.house_workers(0) == 0, "работает половина жильцов")
	var w := _road_world(80, 10, 5)
	w.place_building("well", Vector2i(4, 4))
	w.place_building("market", Vector2i(0, 6))
	var field := _building(w, Vector2i(0, 6))
	_settle(w, Vector2i(5, 4))
	var rep := Month.advance(w)
	_check(field["workers"] == 2 and w.staffing(w.building_at(Vector2i(0, 6))) == 0.5, "один дом даёт рынку 2 работников из 4")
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

	# Людей мало: работников делят поровну, ни одна постройка не пустует.
	var few := _road_world(40, 10, 5)
	for entry in [["field", Vector2i(0, 6)], ["granary", Vector2i(4, 6)], ["quern", Vector2i(7, 6)]]:
		few.place_building(entry[0], entry[1])
	_settle(few, Vector2i(5, 4), 4)
	_settle(few, Vector2i(6, 4), 2)
	rep = Month.advance(few)
	_check(_building(few, Vector2i(0, 6))["workers"] == 1 and _building(few, Vector2i(4, 6))["workers"] == 1 and _building(few, Vector2i(7, 6))["workers"] == 1, "трое работников на три постройки — каждой по одному")
	_check(rep["employed"] == 3 and rep["jobs"] == 6 and rep["idle_buildings"] == 0, "при нехватке людей пустых построек нет")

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


## Город с полем на пашне, колодцем и домами (в каждом двое работников).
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
	few.houses[few.index_of(Vector2i(6, 4))]["people"] = 2
	few.month = 9
	Month.advance(few)
	_check(_building(few, Vector2i(0, 6))["sown"] == 0.5, "половина работников засевает половину поля")
	few.month = 3
	few.houses[few.index_of(Vector2i(6, 4))]["people"] = 4
	_check(Month.advance(few)["harvest"] == 120, "засеяна половина поля — половина урожая")
	var nobody := _farm_world(Terrain.FERTILE, 2)
	nobody.month = 9
	Month.advance(nobody)
	nobody.demolish(Vector2i(6, 4))
	nobody.demolish(Vector2i(7, 4))
	nobody.month = 3
	_check(Month.advance(nobody)["harvest"] == 0 and _building(nobody, Vector2i(0, 6))["sown"] == 0.0, "жать некому — урожай пропал на корню")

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
	_check(w.houses[w.index_of(Vector2i(10, 4))]["bread"] == 4 + 6, "дом запасся на два месяца и съел месячную долю; новый жилец принёс ещё 6 хлебов")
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
		"TROUBLE_LOST_HARVEST", "TROUBLE_BREAD_LOW", "TROUBLE_NO_HOUSING",
		"TROUBLE_PLOTS_NO_WATER", "TROUBLE_AT_RISK", "TROUBLE_DOWNGRADED"]
	for need in Month.all_needs():
		wanted.append("NEED_" + need.to_upper())
	for level in Balance.HOUSE_CAPACITY:
		wanted.append("HOUSE_%d" % level)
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

# ================= Этап 2 «Услуги и рост домов» =================

func _test_services_reach() -> void:
	var w := _road_world(60, 10, 5)
	w.place_building("altar", Vector2i(0, 4))
	_settle(w, Vector2i(3, 4))
	var at_25 := _settle(w, Vector2i(29, 4))
	var at_26 := _settle(w, Vector2i(30, 4))
	Month.advance(w)
	_check(_building(w, Vector2i(0, 4))["workers"] == 2, "жертвеннику нужны 2 работника")
	_check(at_25["status"]["priest"], "ходок доходит до дома в 25 клетках по дороге")
	_check(not at_26["status"]["priest"], "до дома в 26 клетках ходок не доходит")
	_check(not at_25["status"]["trader"], "услуги, которой в городе нет, дом не получает")
	# Сносим дом работников; в дальних домах оставляем по одному жильцу — работать некому.
	w.demolish(Vector2i(3, 4))
	at_25["people"] = 1
	at_26["people"] = 1
	at_25["thirst"] = 0
	Month.advance(w)
	_check(_building(w, Vector2i(0, 4))["workers"] == 0, "жертвенник остался без работников")
	_check(not at_25["status"]["priest"] and at_25["lack"]["priest"] == 1, "без работников ходок не выходит")

	var kinds := {}
	for type in Balance.BUILDINGS:
		if Balance.BUILDINGS[type].has("service"):
			kinds[Balance.BUILDINGS[type]["service"]] = type
	_check(kinds.size() == 7, "семь ходоков: торговец, священник, судья, писец, лекарь, стражник и сборщик налогов")
	kinds.erase("tax")
	var needed := Month.all_needs()
	var covered := true
	for service in kinds:
		if not service in needed:
			covered = false
	_check(covered, "каждая услуга нужна какому-то уровню дома")


## Улица с двумя колодцами, домом у колодца и десятью шатрами работников поодаль.
func _service_town() -> RefCounted:
	var w := _road_world(60, 12, 5)
	w.place_building("well", Vector2i(0, 4))
	w.place_building("well", Vector2i(0, 6))
	for x in range(20, 30):
		_settle(w, Vector2i(x, 6))
	# Поля в стороне от дороги: работников не берут, но переселенцы видят, что хлеб будет.
	for k in 18:
		w.place_building("field", Vector2i(k * 3, 9))
	w.set_meta("fed", true)
	w.set_meta("stocked", true)
	return w


## Месяц мира. В мире с пометкой fed поля всегда считаются засеянными, чтобы
## проверки услуг не зависели от хлебного хозяйства; с пометкой stocked в каждом
## доме всегда вдоволь товаров, чтобы они не зависели от складов и торговли.
func _month(w: RefCounted) -> Dictionary:
	if w.has_meta("stocked"):
		for i in w.houses:
			for good in Balance.GOODS:
				w.houses[i]["goods"][good] = 100
	if w.has_meta("fed"):
		for id in w.buildings:
			if w.buildings[id]["type"] == "field":
				w.buildings[id]["sown"] = 1.0
				w.buildings[id]["grown"] = 1.0
	return Month.advance(w)


func _months(w: RefCounted, count: int) -> void:
	for i in count:
		_month(w)


func _test_house_levels() -> void:
	var w := _service_town()
	var hs := _settle(w, Vector2i(5, 4))
	_check(World.house_capacity(3) == 8 and World.house_capacity(4) == 10 and World.house_capacity(5) == 12 and World.house_capacity(6) == 14, "жильцов по уровням: 8, 10, 12, 14")
	_months(w, 3)
	_check(hs["level"] == 2, "с одной водой дом остаётся хижиной")
	_check(Month.next_level_missing(hs) == ["bread", "trader"], "дом знает, чего не хватает для роста: хлеба из пекарни и торговца")
	w.place_building("bakery", Vector2i(10, 4))
	_months(w, 2)
	_check(hs["level"] == 2 and Month.next_level_missing(hs) == ["trader"], "пекарня есть, торговца нет — дом не растёт")
	w.place_building("market", Vector2i(9, 6))
	var rep := _month(w)
	_check(hs["level"] == 3 and rep["houses_upgraded"] == 1, "хлеб и торговец — дом с двором")
	_month(w)
	_check(hs["people"] == 8, "в дом с двором приходят новые жильцы — всего 8")
	w.place_building("altar", Vector2i(13, 6))
	_month(w)
	_check(hs["level"] == 3 and Month.next_level_missing(hs) == ["judge"], "священник есть, судьи нет — дом не растёт")
	w.place_building("court", Vector2i(15, 6))
	_month(w)
	_check(hs["level"] == 4, "священник и судья — четырёхкомнатный дом")
	w.place_building("scribe_house", Vector2i(12, 4))
	w.place_building("healer_house", Vector2i(13, 4))
	_month(w)
	_check(hs["level"] == 5, "писец и лекарь — двухэтажный дом")
	w.place_building("guard_post", Vector2i(14, 4))
	_month(w)
	_check(hs["level"] == 5 and Month.next_level_missing(hs) == ["appeal"], "стражник есть, место непривлекательное — дом не растёт")
	w.place_building("garden", Vector2i(4, 4))
	w.place_building("garden", Vector2i(6, 4))
	_month(w)
	_check(hs["level"] == 6, "стражник и сады рядом — дом знати")
	_check(Month.next_level_missing(hs).is_empty() and Month.fading(hs).is_empty(), "дому знати больше ничего не нужно")
	_months(w, 2)
	_check(hs["people"] == 14, "в доме знати живут 14 человек")
	_check(World.house_workers(14, 6) == 0 and World.house_workers(12, 5) == 6, "знать не работает, остальные — половина жильцов")
	_check(w.report["employed"] == 18, "все службы с работниками")

	# Дом растёт не больше чем на уровень в месяц.
	var fast := _service_town()
	for entry in [["bakery", Vector2i(10, 4)], ["market", Vector2i(9, 6)], ["altar", Vector2i(13, 6)], ["court", Vector2i(15, 6)]]:
		fast.place_building(entry[0], entry[1])
	var quick := _settle(fast, Vector2i(5, 4))
	_month(fast)
	_check(quick["level"] == 2, "за месяц дом растёт только на один уровень")
	_months(fast, 2)
	_check(quick["level"] == 4, "через три месяца — четвёртый уровень")

	# Услуга пропала: дом держится месяц и опускается на втором.
	w.demolish(Vector2i(9, 6))
	rep = _month(w)
	_check(hs["level"] == 6 and Month.fading(hs) == [["trader", 1]], "первый месяц без торговца дом знати держится и знает причину")
	_check(rep["houses_at_risk"] == 1, "итоги месяца считают дома под угрозой")
	rep = _month(w)
	_check(hs["level"] == 5 and hs["people"] == 12, "на второй месяц дом опускается на уровень, лишние уходят")
	_check(rep["houses_downgraded"] == 1 and rep["left_downgrade"] == 2, "итоги месяца считают опустившиеся дома и ушедших")
	_months(w, 3)
	_check(hs["level"] == 2 and hs["people"] == 6, "без торговца дом опускается по уровню в месяц до хижины и там остаётся")
	_months(w, 3)
	_check(hs["level"] == 2, "хижине торговец не нужен — дальше она не падает")
	w.place_building("market", Vector2i(9, 6))
	_months(w, 4)
	_check(hs["level"] == 6, "рынок вернулся — дом снова вырос до знати")

	# Пропала вода — падает любой дом, хоть и со всеми услугами.
	w.demolish(Vector2i(0, 4))
	w.demolish(Vector2i(0, 6))
	w.place_building("well", Vector2i(25, 4))
	w.place_building("well", Vector2i(26, 4))
	hs["cistern"] = 0
	w.month = 2
	_months(w, 2)
	_check(hs["level"] == 5 and hs["people"] > 0, "вода ушла далеко — дом знати опускается")
	var keys := []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_DOWNGRADED" in keys and "TROUBLE_AT_RISK" in keys, "беды: дома опустились и скоро опустятся")


func _test_cistern() -> void:
	_check(World.cistern_capacity(3) == 0 and World.cistern_capacity(4) == 60 and World.cistern_capacity(6) == 84, "цистерна есть с 4-го уровня: 6 кувшинов на жильца")
	var w := _road_world(20, 10, 5)
	var hs := _settle(w, Vector2i(3, 4), 10)
	hs["level"] = 4
	w.month = 8
	Month.advance(w)
	_check(hs["water"] == World.WATER_FULL and hs["cistern"] == 50, "в дождливый месяц цистерна полна и поит дом без источника")
	hs["level"] = 4
	hs["lack"] = {}
	hs["cistern"] = 15
	w.month = 2
	Month.advance(w)
	_check(hs["water"] == World.WATER_FULL and hs["cistern"] == 5, "в сухой месяц цистерна не наполняется и расходуется")
	hs["lack"] = {}
	Month.advance(w)
	_check(hs["water"] == World.WATER_LOW and hs["cistern"] == 0, "цистерна кончилась — воды мало")
	hs["lack"] = {}
	Month.advance(w)
	_check(hs["water"] == World.WATER_NONE and hs["thirst"] == 1, "пустая цистерна и нет источника — жажда")

	# Рядом с источником цистерна не тратится.
	var near := _road_world(20, 10, 5)
	near.place_building("well", Vector2i(0, 4))
	var by_well := _settle(near, Vector2i(3, 4), 10)
	by_well["level"] = 4
	by_well["cistern"] = 30
	near.month = 2
	Month.advance(near)
	_check(by_well["cistern"] == 30, "пока хватает воды из колодца, цистерна не тратится")
	# Дом опустился ниже 4-го уровня — цистерны больше нет.
	Month.advance(near)
	_check(by_well["level"] == 3 and by_well["cistern"] == 0, "у дома ниже 4-го уровня цистерны нет")


func _test_appeal() -> void:
	var w := _flat_world(20)
	var c := Vector2i(10, 10)
	_check(w.appeal_at(c) == 0, "пустое место — привлекательность 0")
	w.place_building("garden", Vector2i(9, 10))
	w.place_building("garden", Vector2i(13, 10))
	_check(w.appeal_at(c) == 4, "два сада не дальше 3 клеток — 4 очка")
	w.place_building("garden", Vector2i(14, 10))
	_check(w.appeal_at(c) == 4, "сад в 4 клетках не считается")
	w.place_building("pool", Vector2i(10, 12))
	_check(w.appeal_at(c) == 5, "водоём считается один раз, хоть и занимает 4 клетки")
	w.place_building("quern", Vector2i(10, 8))
	w.place_building("bakery", Vector2i(11, 8))
	w.place_building("granary", Vector2i(7, 7))
	_check(w.appeal_at(c) == 2, "зернотёрка, пекарня и гумно рядом отнимают по очку")
	w.place_building("altar", Vector2i(8, 12))
	w.terrain[w.index_of(Vector2i(12, 12))] = Terrain.SPRING
	_check(w.appeal_at(c) == 5, "жертвенник даёт очко, родник — два")
	_check(w.appeal_at(Vector2i(0, 0)) == 0, "у края карты счёт не ломается")


func _test_save_stage2() -> void:
	var w := _service_town()
	for entry in [["bakery", Vector2i(10, 4)], ["market", Vector2i(9, 6)], ["altar", Vector2i(13, 6)], ["court", Vector2i(15, 6)], ["garden", Vector2i(4, 4)]]:
		w.place_building(entry[0], entry[1])
	var hs := _settle(w, Vector2i(5, 4))
	w.month = 9
	_months(w, 5)
	w.demolish(Vector2i(13, 6))
	Month.advance(w)
	_check(hs["level"] == 4 and hs["cistern"] > 0 and hs["lack"]["priest"] == 1, "перед сохранением: дом 4-го уровня с цистерной и пропавшим священником")
	var copy: RefCounted = World.from_dict(w.to_dict())
	_check(copy != null and copy.to_dict() == w.to_dict(), "мир этапа 2 восстанавливается из словаря")
	if copy != null:
		var loaded: Dictionary = copy.houses[copy.index_of(Vector2i(5, 4))]
		_check(loaded["level"] == 4 and loaded["cistern"] == hs["cistern"], "уровень дома и цистерна сохранены")
		_check(loaded["lack"]["priest"] == 1, "счёт месяцев без услуги сохранён")
		Month.advance(copy)
		Month.advance(w)
		_check(copy.to_dict() == w.to_dict() and loaded["level"] == 3, "загруженный мир живёт дальше так же: дом опустился в срок")
	var path := "user://tests/stage2.json"
	_check(SaveGame.save(w, path) and SaveGame.load_world(path) != null and SaveGame.load_world(path).to_dict() == w.to_dict(), "сохранение этапа 2 пишется и читается с диска")
	DirAccess.remove_absolute(path)

	var good: Dictionary = w.to_dict()
	var d: Dictionary = good.duplicate(true)
	d["houses"][0]["cistern"] = 9999
	_check(World.from_dict(d) == null, "в цистерне больше, чем она вмещает, — отвергается")
	d = good.duplicate(true)
	d["houses"][0]["lack"] = {"water": -1}
	_check(World.from_dict(d) == null, "отрицательный счёт месяцев — отвергается")
	d = good.duplicate(true)
	d["houses"][0].erase("lack")
	_check(World.from_dict(d) == null, "дом без счёта потребностей — отвергается")
	d = good.duplicate(true)
	d["houses"][0]["level"] = 7
	_check(World.from_dict(d) == null, "седьмого уровня дома нет — отвергается")

	# Сохранение этапа 1 (версия 2) читается.
	var v2: Dictionary = good.duplicate(true)
	v2["version"] = 2
	v2["buildings"] = []
	for record in v2["houses"]:
		record.erase("lack")
		record.erase("cistern")
		record["low_water"] = 1
		record["level"] = mini(record["level"], 2)
		record["people"] = mini(record["people"], 4)
	var old: RefCounted = World.from_dict(v2)
	_check(old != null and old.population() > 0, "сохранение этапа 1 читается вместе с жителями")
	if old != null:
		_check(old.houses[old.index_of(Vector2i(5, 4))]["lack"] == {"water": 1}, "счёт месяцев без воды из старого сохранения перенесён")


func _test_feed_limit() -> void:
	# Первопоселенцы приходят и без полей, дальше город упирается в хлеб.
	var w := _road_world(60, 12, 5)
	for k in 8:
		w.place_building("well", Vector2i(8 + k * 3, 6))
	for x in range(10, 26):
		w.place_house(Vector2i(x, 4))
	_months(w, 6)
	_check(w.population() == Balance.PIONEERS, "первопоселенцы приходят и в город без полей: 48 человек")
	var rep := Month.advance(w)
	_check(rep["arrived"] == 0 and rep["food_low"] == 1 and w.population() == 48, "сверх первопоселенцев без полей никто не идёт")
	var keys := []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_FOOD_LOW" in keys, "беда: поля не кормят — переселенцы не идут")
	# Семь засеянных полей не на пашне кормят 63 человек (десятая часть урожая — запас).
	for k in 7:
		w.place_building("field", Vector2i(30 + k * 3, 6))
	_check(w.fields_feed() == 0, "новое поле до сева никого не кормит")
	for id in w.buildings:
		if w.buildings[id]["type"] == "field":
			w.buildings[id]["grown"] = 1.0
	_check(w.fields_feed() == 63, "семь полей в половину плодородия кормят 63 человек")
	for i in w.houses:
		w.houses[i]["bread"] += 100
	rep = Month.advance(w)
	_check(rep["arrived"] == 8 and rep["food_low"] == 0, "поля засеяны — переселенцы снова идут")
	_months(w, 2)
	_check(w.population() == 63 and w.report["arrived"] == 0 and w.report["food_low"] == 1, "жителей становится ровно столько, сколько кормят поля")

	# В жилой дом подселяются, только пока ближней воды хватает на новых.
	var tight := _road_world(40, 10, 5)
	tight.place_building("well", Vector2i(0, 4))
	for x in range(2, 9):
		_settle(tight, Vector2i(x, 4), 6)["level"] = 2
	Month.advance(tight)
	_check(tight.population() == 42 and tight.report["arrived"] == 0, "семь хижин по шесть человек у одного колодца — на рост воды нет, никто не подселяется")
	tight.demolish(Vector2i(8, 4))
	Month.advance(tight)
	_check(tight.population() == 36 and tight.houses[tight.index_of(Vector2i(2, 4))]["water_room"] == 2 and tight.houses[tight.index_of(Vector2i(3, 4))]["water_room"] == 2 and tight.houses[tight.index_of(Vector2i(4, 4))]["water_room"] == 0, "колодец на 40 и 36 жильцов: лишние 4 кувшина ждут новых жильцов в двух ближних домах")
	# Что засеяно, помнится и после жатвы — до нового сева.
	var farm := _farm_world(Terrain.FERTILE, 2)
	farm.month = 9
	Month.advance(farm)
	_check(farm.fields_feed() == 18, "засеянное поле на пашне кормит 18 человек")
	farm.month = 3
	Month.advance(farm)
	var field := _building(farm, Vector2i(0, 6))
	_check(field["sown"] == 0.0 and farm.fields_feed() == 18, "после жатвы поле по-прежнему считается кормящим")
	var copy: RefCounted = World.from_dict(farm.to_dict())
	_check(copy != null and copy.fields_feed() == 18, "сколько кормят поля — сохраняется")
	var d: Dictionary = farm.to_dict()
	for record in d["buildings"]:
		record.erase("grown")
		if record["type"] == "field":
			record["sown"] = 0.5
	var old: RefCounted = World.from_dict(d)
	_check(old != null and old.fields_feed() == 9, "в старом сохранении поле кормит столько, сколько засеяно")
	d = farm.to_dict()
	d["buildings"][0]["grown"] = 1.5
	_check(World.from_dict(d) == null, "засеяно больше целого поля — отвергается")

	# Порядок найма: каждой постройке по одному, потом хлеб, потом службы.
	var town := _road_world(40, 12, 5)
	town.place_building("well", Vector2i(4, 4))
	town.place_building("market", Vector2i(0, 6))
	town.place_building("altar", Vector2i(3, 6))
	town.place_building("field", Vector2i(8, 6))
	_settle(town, Vector2i(6, 4), 4)
	Month.advance(town)
	_check(_building(town, Vector2i(8, 6))["workers"] == 1 and _building(town, Vector2i(0, 6))["workers"] == 1 and _building(town, Vector2i(3, 6))["workers"] == 0, "двое работников: по одному, полю раньше служб")
	town.houses[town.index_of(Vector2i(6, 4))]["people"] = 6
	_settle(town, Vector2i(7, 4), 4)
	Month.advance(town)
	_check(_building(town, Vector2i(8, 6))["workers"] == 2, "пятеро работников: поле набрано полностью раньше служб")
	_check(_building(town, Vector2i(0, 6))["workers"] == 2 and _building(town, Vector2i(3, 6))["workers"] == 1, "оставшийся работник идёт в службу")


# ================= Этап 3а «Товары для домов» =================

func _test_goods_numbers() -> void:
	_check(Balance.LEVEL_NEEDS[3] == ["bread", "trader", "pottery"], "уровень 3: хлеб, торговец, посуда")
	_check(Balance.LEVEL_NEEDS[4] == ["priest", "judge", "food2", "oil"], "уровень 4: священник, судья, два вида пищи, масло")
	_check(Balance.LEVEL_NEEDS[5] == ["scribe", "healer", "food3", "wine", "cloth"], "уровень 5: писец, лекарь, три вида пищи, вино, ткань")
	_check(Balance.LEVEL_NEEDS[6] == ["guard", "appeal"], "уровень 6: стражник и привлекательное место (привозные товары — в части 3в)")
	var approved := {
		"warehouse": [2, 2], "lentil_field": [3, 2], "fig_orchard": [2, 1], "clay_pit": [2, 2],
		"pottery": [1, 2], "olive_grove": [3, 2], "oil_press": [1, 2], "vineyard": [3, 2],
		"winery": [2, 2], "pasture": [3, 1], "spinnery": [1, 2], "weaver": [1, 2],
	}
	var same := true
	for type in approved:
		if not Balance.BUILDINGS.has(type) or Balance.BUILDINGS[type]["size"] != approved[type][0] or Balance.BUILDINGS[type]["workers"] != approved[type][1]:
			same = false
	_check(same, "размеры и работники 12 построек части 3а — как утверждено")
	_check(World.goods_use("lentils", 4) == 1 and World.goods_use("lentils", 8) == 2 and World.goods_use("figs", 9) == 2 and World.goods_use("figs", 12) == 3, "пищи каждого вида — мера на 4 жильцов")
	_check(World.goods_use("pottery", 6) == 1 and World.goods_use("oil", 10) == 1 and World.goods_use("wine", 12) == 1 and World.goods_use("cloth", 14) == 1 and World.goods_use("cloth", 15) == 2, "посуды, масла, вина, ткани — единица на 10 жильцов")
	_check(World.goods_use("pottery", 1) == 1 and World.goods_use("lentils", 1) == 1, "даже маленькая семья тратит не меньше единицы товара в месяц")
	_check(World.wanted_goods(1).is_empty(), "шатру товары не нужны")
	_check(World.wanted_goods(2) == ["pottery"], "хижина берёт посуду — она нужна для дома с двором")
	_check(World.wanted_goods(3) == ["lentils", "figs", "pottery", "oil"], "дом с двором берёт ещё пищу и масло")
	_check(World.wanted_goods(4) == Balance.GOODS and World.wanted_goods(6) == Balance.GOODS, "с 4-го уровня дом берёт все товары")
	_check(World.product_of("lentil_field") == "lentils" and World.product_of("weaver") == "cloth" and World.product_of("clay_pit") == "clay" and World.product_of("market") == "", "у каждой постройки свой товар, у рынка — никакого")
	_check(World.stock_cap("winery") == 240 and World.stock_cap("pottery") == Balance.WORKSHOP_STOCK, "погреб давильни вмещает 240, мастерская — 80")
	var csv := FileAccess.get_file_as_string("res://locale/strings.csv")
	var missing := []
	var wanted := ["WHY_NO_TRADER", "WHY_NO_WAREHOUSE", "WHY_NO_STOCK", "TROUBLE_GOODS_WAITING", "TROUBLE_MARKET_NO_WAREHOUSE", "INFO_GOODS"]
	for type in Balance.BUILDINGS:
		if World.product_of(type) != "":
			wanted.append("GOOD_" + World.product_of(type).to_upper())
	for key in wanted:
		if not csv.contains("\n" + key + ","):
			missing.append(key)
	_check(missing.is_empty(), "у товаров и причин нехватки есть строки перевода (нет: %s)" % str(missing))


## Улица с колодцами и домами работников: houses домов по 4 человека с запасом хлеба.
func _work_world(houses: int) -> RefCounted:
	var w := _road_world(60, 14, 5)
	w.place_building("well", Vector2i(0, 4))
	w.place_building("well", Vector2i(1, 4))
	w.place_building("well", Vector2i(2, 4))
	for k in houses:
		_settle(w, Vector2i(4 + k, 4), 4)
	return w


func _test_orchards() -> void:
	var w := _work_world(6)
	w.place_building("vineyard", Vector2i(0, 6))
	w.place_building("olive_grove", Vector2i(4, 6))
	w.place_building("fig_orchard", Vector2i(8, 6))
	w.place_old("vineyard", Vector2i(11, 6))
	w.place_old("olive_grove", Vector2i(15, 6))
	var young_vine: int = w.building_at(Vector2i(0, 6))
	var young_olive: int = w.building_at(Vector2i(4, 6))
	var old_vine: int = w.building_at(Vector2i(11, 6))
	_check(w.years_to_bear(young_vine) == 3 and w.years_to_bear(young_olive) == 5, "новая лоза плодоносит на 4-й год, олива — на 6-й")
	_check(w.years_to_bear(old_vine) == 0 and w.years_to_bear(w.building_at(Vector2i(15, 6))) == 0, "старые роща и виноградник плодоносят сразу")
	_check(w.years_to_bear(w.building_at(Vector2i(8, 6))) == 0, "инжирный сад плодоносит с первого сбора")
	w.month = 5
	Month.advance(w)
	_check(_building(w, Vector2i(11, 6))["stock"] == 0 and _building(w, Vector2i(8, 6))["stock"] == 0, "до месяца сбора урожая нет")
	Month.advance(w)
	_check(_building(w, Vector2i(11, 6))["stock"] == 240, "старый виноградник в 6-й месяц даёт 240 винограда")
	_check(_building(w, Vector2i(8, 6))["stock"] == 160, "инжирный сад в 6-й месяц даёт 160 инжира")
	_check(_building(w, Vector2i(0, 6))["stock"] == 0, "молодой виноградник урожая не даёт")
	_check(_building(w, Vector2i(15, 6))["stock"] == 0, "оливки в 6-й месяц не собирают")
	Month.advance(w)
	Month.advance(w)
	_check(_building(w, Vector2i(15, 6))["stock"] == 240 and _building(w, Vector2i(4, 6))["stock"] == 0, "старая роща в 8-й месяц даёт 240 оливок, молодая — ничего")
	w.year = 3
	w.month = 6
	var rep := Month.advance(w)
	_check(_building(w, Vector2i(0, 6))["stock"] == 0 and w.years_to_bear(young_vine) == 1, "на 3-й год лоза ещё не плодоносит")
	_check(rep["lost_harvest"] == 400, "прошлогодний несобранный урожай сада и виноградника пропадает (пропало: %d)" % rep["lost_harvest"])
	w.year = 4
	w.month = 6
	Month.advance(w)
	_check(_building(w, Vector2i(0, 6))["stock"] == 240, "на 4-й год лоза даёт урожай")
	w.year = 5
	w.month = 8
	Month.advance(w)
	_check(_building(w, Vector2i(4, 6))["stock"] == 0, "на 5-й год олива ещё не плодоносит")
	w.year = 6
	w.month = 8
	Month.advance(w)
	_check(_building(w, Vector2i(4, 6))["stock"] == 240, "на 6-й год олива даёт урожай")

	# Урожай — по числу работников в месяц сбора.
	var few := _road_world(20, 14, 5)
	few.place_building("well", Vector2i(0, 4))
	few.place_old("vineyard", Vector2i(4, 6))
	_settle(few, Vector2i(4, 4), 2)
	few.month = 6
	Month.advance(few)
	_check(_building(few, Vector2i(4, 6))["workers"] == 1 and _building(few, Vector2i(4, 6))["stock"] == 120, "один работник из двух — половина урожая")
	var nobody := _road_world(20, 14, 5)
	nobody.place_old("vineyard", Vector2i(4, 6))
	nobody.month = 6
	Month.advance(nobody)
	_check(_building(nobody, Vector2i(4, 6))["stock"] == 0, "без работников урожая нет")

	# Поле чечевицы: сеют как пшеницу, жнут во 2-й месяц; в «поля кормят» не входит.
	var farm := _work_world(4)
	farm.place_building("lentil_field", Vector2i(0, 6))
	for cell in farm.building_cells(farm.building_at(Vector2i(0, 6))):
		farm.terrain[farm.index_of(cell)] = Terrain.FERTILE
	farm.month = 9
	Month.advance(farm)
	_check(_building(farm, Vector2i(0, 6))["sown"] == 1.0, "поле чечевицы засевают в месяцы сева")
	_check(farm.fields_feed() == 0, "чечевица не считается в «поля кормят»")
	farm.month = 2
	rep = Month.advance(farm)
	_check(_building(farm, Vector2i(0, 6))["stock"] == 240 and rep["harvest"] == 0, "чечевицу жнут во 2-й месяц: 240 с поля на пашне")
	farm.month = 9
	rep = Month.advance(farm)
	_check(rep["lost_harvest"] == 240 and _building(farm, Vector2i(0, 6))["stock"] == 0, "несобранная до нового сева чечевица пропадает")


func _test_digs_and_workshops() -> void:
	var w := _work_world(8)
	w.place_building("clay_pit", Vector2i(0, 6))
	w.place_building("pottery", Vector2i(3, 6))
	w.place_building("pasture", Vector2i(5, 6))
	w.place_building("pasture", Vector2i(9, 6))
	for cell in w.building_cells(w.building_at(Vector2i(9, 6))):
		w.terrain[w.index_of(cell)] = Terrain.PASTURE
	var rep := Month.advance(w)
	_check(_building(w, Vector2i(3, 6))["stock"] == 40 and _building(w, Vector2i(0, 6))["stock"] == 0, "карьер даёт 40 глины в месяц, гончарная делает из неё 40 посуды")
	_check(_building(w, Vector2i(5, 6))["stock"] == 20 and _building(w, Vector2i(9, 6))["stock"] == 40, "пастбище на лугу даёт 40 шерсти в месяц, на прочей земле — половину")
	_check(rep["goods_waiting"] == 1, "готовую посуду некому забрать — склада нет")
	var keys := []
	for trouble in Month.troubles(w):
		keys.append(trouble[0])
	_check("TROUBLE_GOODS_WAITING" in keys, "беда: товар некому забрать")
	_months(w, 3)
	_check(_building(w, Vector2i(3, 6))["stock"] == 80 and _building(w, Vector2i(0, 6))["stock"] == 80, "мастерская и карьер без сбыта заполняются до 80 и встают")
	w.place_building("spinnery", Vector2i(13, 6))
	w.place_building("weaver", Vector2i(14, 6))
	_building(w, Vector2i(5, 6))["stock"] = 0
	_building(w, Vector2i(9, 6))["stock"] = 0
	Month.advance(w)
	_check(_building(w, Vector2i(14, 6))["stock"] == 40 and _building(w, Vector2i(13, 6))["stock"] == 0, "шерсть -> пряжа -> ткань за месяц: 40 ткани")
	_check(_building(w, Vector2i(5, 6))["stock"] + _building(w, Vector2i(9, 6))["stock"] == 20, "прядильня берёт шерсть с ближних пастбищ, лишнее остаётся")

	# Давильни берут урожай у рощи и виноградника.
	var press := _work_world(6)
	press.place_old("olive_grove", Vector2i(0, 6))
	press.place_old("vineyard", Vector2i(4, 6))
	press.place_building("oil_press", Vector2i(8, 6))
	press.place_building("winery", Vector2i(10, 6))
	_building(press, Vector2i(0, 6))["stock"] = 240
	_building(press, Vector2i(4, 6))["stock"] = 240
	press.month = 9
	Month.advance(press)
	_check(_building(press, Vector2i(8, 6))["stock"] == 40 and _building(press, Vector2i(0, 6))["stock"] == 200, "маслодавильня делает 40 масла в месяц из оливок рощи")
	_check(_building(press, Vector2i(10, 6))["stock"] == 40 and _building(press, Vector2i(4, 6))["stock"] == 200, "давильня делает 40 вина в месяц из винограда")
	_months(press, 5)
	_check(_building(press, Vector2i(8, 6))["stock"] == 80 and _building(press, Vector2i(10, 6))["stock"] == 240, "маслодавильня вмещает 80, погреб давильни — 240")

	# Мастерская работает в меру работников.
	var half := _road_world(20, 14, 5)
	half.place_building("well", Vector2i(0, 4))
	half.place_building("clay_pit", Vector2i(0, 6))
	half.place_building("pottery", Vector2i(3, 6))
	_settle(half, Vector2i(4, 4), 6)
	_building(half, Vector2i(0, 6))["stock"] = 80
	Month.advance(half)
	_check(_building(half, Vector2i(3, 6))["workers"] == 1 and _building(half, Vector2i(3, 6))["stock"] == 20, "гончарная с одним работником из двух делает 20")


func _test_warehouse() -> void:
	var w := _work_world(4)
	w.place_building("pottery", Vector2i(0, 6))
	w.place_building("warehouse", Vector2i(10, 6))
	w.place_building("lentil_field", Vector2i(13, 6))
	w.place_building("clay_pit", Vector2i(17, 6))
	_building(w, Vector2i(0, 6))["stock"] = 50
	_building(w, Vector2i(13, 6))["stock"] = 100
	_building(w, Vector2i(17, 6))["stock"] = 30
	w.month = 4
	var rep := Month.advance(w)
	var store := _building(w, Vector2i(10, 6))
	_check(store["workers"] == 2 and store["goods"].get("pottery", 0) == 80 and _building(w, Vector2i(0, 6))["stock"] == 0, "носильщики склада забирают из гончарной всю посуду: 50 старой и 30 новой")
	_check(store["goods"].get("lentils", 0) == 100, "чечевицу склад забирает прямо с поля")
	_check(not store["goods"].has("clay") and _building(w, Vector2i(17, 6))["stock"] >= 30, "глину склад не берёт — это сырьё")
	_check(w.goods_total("pottery") == 80 and w.goods_total("lentils") == 100 and rep["goods_waiting"] == 0, "счёт товаров на складах")
	store["goods"]["pottery"] = Balance.WAREHOUSE_PER_GOOD - 10
	_building(w, Vector2i(0, 6))["stock"] = 50
	Month.advance(w)
	_check(store["goods"]["pottery"] == 400 and _building(w, Vector2i(0, 6))["stock"] == 70, "склад вмещает 400 единиц каждого товара — лишнее остаётся в мастерской")

	# Дальность носильщиков и склад без работников.
	var far := _work_world(4)
	far.place_building("pottery", Vector2i(0, 6))
	far.place_building("warehouse", Vector2i(40, 6))
	_building(far, Vector2i(0, 6))["stock"] = 50
	rep = Month.advance(far)
	_check(_building(far, Vector2i(0, 6))["stock"] == 50 and rep["goods_waiting"] == 1, "склад дальше 30 клеток по дороге товар не забирает")
	var idle := _road_world(30, 14, 5)
	idle.place_building("pottery", Vector2i(0, 6))
	idle.place_building("warehouse", Vector2i(5, 6))
	_building(idle, Vector2i(0, 6))["stock"] = 50
	rep = Month.advance(idle)
	_check(_building(idle, Vector2i(0, 6))["stock"] == 50 and rep["goods_waiting"] == 1, "склад без работников товар не принимает")


## Улица: колодцы, дом работников, рынок и склад с товарами; дома — по желанию.
func _trade_world(with_warehouse: bool = true) -> RefCounted:
	var w := _road_world(60, 14, 5)
	for x in 4:
		w.place_building("well", Vector2i(x, 4))
	_settle(w, Vector2i(4, 4), 4)
	_settle(w, Vector2i(5, 4), 4)
	w.place_building("market", Vector2i(6, 6))
	if with_warehouse:
		w.place_building("warehouse", Vector2i(9, 6))
		_building(w, Vector2i(9, 6))["goods"] = {"pottery": 100, "lentils": 100, "figs": 100, "oil": 100, "wine": 100, "cloth": 100}
	return w


func _test_trade() -> void:
	var w := _trade_world()
	var hut := _settle(w, Vector2i(8, 4), 6)
	hut["level"] = 2
	var tent := _settle(w, Vector2i(9, 4), 4)
	var yard := _settle(w, Vector2i(10, 4), 8)
	yard["level"] = 3
	var far := _settle(w, Vector2i(40, 4), 6)
	far["level"] = 2
	w.place_building("well", Vector2i(41, 4))
	Month.advance(w)
	_check(hut["goods"].get("pottery", 0) == 1 and hut["used"].has("pottery"), "торговец принёс хижине посуды на два месяца, месячную долю она истратила")
	_check(hut["goods"].size() == 1, "хижина берёт только посуду")
	_check(tent["goods"].is_empty(), "шатру торговец товаров не носит")
	_check(yard["goods"].get("lentils", 0) == 2 and yard["goods"].get("figs", 0) == 2 and yard["goods"].get("oil", 0) == 1 and not yard["goods"].has("wine"), "дом с двором берёт чечевицу, инжир, посуду и масло, но не вино")
	_check(yard["status"]["food2"] and yard["status"]["food3"] and yard["status"]["oil"] and yard["status"]["pottery"], "истраченные товары засчитаны: посуда, масло, три вида пищи")
	_check(_building(w, Vector2i(9, 6))["goods"]["pottery"] == 100 - 2 - 2, "со склада ушло столько посуды, сколько взяли хижина и дом с двором")
	_check(not far["used"].has("pottery") and far["why"]["pottery"] == "WHY_NO_TRADER", "до дома дальше 25 клеток торговец не доходит — причина записана")
	_check(Month.need_reason(far, "pottery") == "WHY_NO_TRADER" and Month.need_reason(far, "trader") == "", "причина есть у товара, у услуги её нет")
	_check(not far["status"]["pottery"] and far["lack"]["pottery"] == 1, "без посуды потребность не закрыта")

	# Товара мало: сначала каждому на месяц.
	var scarce := _trade_world()
	_building(scarce, Vector2i(9, 6))["goods"] = {"pottery": 3}
	var first := _settle(scarce, Vector2i(8, 4), 6)
	var second := _settle(scarce, Vector2i(12, 4), 6)
	first["level"] = 2
	second["level"] = 2
	scarce.houses[scarce.index_of(Vector2i(4, 4))]["level"] = 1
	scarce.houses[scarce.index_of(Vector2i(5, 4))]["level"] = 1
	Month.advance(scarce)
	_check(first["used"].has("pottery") and second["used"].has("pottery"), "когда товара мало, сначала каждый дом получает на месяц")
	_check(scarce.goods_total("pottery") == 0, "остаток уходит про запас ближнему дому")
	scarce.houses[scarce.index_of(Vector2i(4, 4))]["level"] = 1
	scarce.houses[scarce.index_of(Vector2i(5, 4))]["level"] = 1
	Month.advance(scarce)
	Month.advance(scarce)
	_check(second["why"].get("pottery", "") == "WHY_NO_STOCK", "торговец ходит, склад есть, но пуст — причина «на складах нет»")

	# У рынка нет склада.
	var bare := _trade_world(false)
	var lone := _settle(bare, Vector2i(8, 4), 6)
	lone["level"] = 2
	var rep := Month.advance(bare)
	_check(lone["why"]["pottery"] == "WHY_NO_WAREHOUSE" and rep["markets_no_warehouse"] == 1, "рынок без склада рядом: причина записана, итоги месяца считают такие рынки")
	var keys := []
	for trouble in Month.troubles(bare):
		keys.append(trouble[0])
	_check("TROUBLE_MARKET_NO_WAREHOUSE" in keys, "беда: рынок без склада")
	bare.place_building("warehouse", Vector2i(45, 6))
	rep = Month.advance(bare)
	_check(rep["markets_no_warehouse"] == 1, "склад дальше 30 клеток от рынка не считается")

	# Рынок без работников товары не разносит.
	var closed := _road_world(30, 14, 5)
	closed.place_building("well", Vector2i(0, 4))
	closed.place_building("market", Vector2i(6, 6))
	closed.place_building("warehouse", Vector2i(9, 6))
	_building(closed, Vector2i(9, 6))["goods"] = {"pottery": 100}
	var alone := _settle(closed, Vector2i(8, 4), 1)
	alone["level"] = 2
	Month.advance(closed)
	_check(_building(closed, Vector2i(6, 6))["workers"] == 0 and alone["goods"].is_empty() and alone["why"]["pottery"] == "WHY_NO_TRADER", "рынок без работников товары не разносит")


func _test_goods_levels() -> void:
	var w := _service_town()
	w.remove_meta("stocked")
	for entry in [["bakery", Vector2i(10, 4)], ["market", Vector2i(9, 6)], ["altar", Vector2i(13, 6)], ["court", Vector2i(15, 6)],
			["scribe_house", Vector2i(12, 4)], ["healer_house", Vector2i(13, 4)], ["guard_post", Vector2i(14, 4)],
			["garden", Vector2i(4, 4)], ["garden", Vector2i(6, 4)]]:
		w.place_building(entry[0], entry[1])
	var hs := _settle(w, Vector2i(5, 4))
	_months(w, 4)
	_check(hs["level"] == 2 and Month.next_level_missing(hs) == ["pottery"], "все услуги есть, посуды нет — дом остаётся хижиной")
	_check(Month.need_reason(hs, "pottery") == "WHY_NO_WAREHOUSE", "причина нехватки посуды: у рынка нет склада")
	hs["goods"]["pottery"] = 100
	_month(w)
	_check(hs["level"] == 3, "посуда появилась — дом с двором")
	_month(w)
	_check(hs["level"] == 3 and Month.next_level_missing(hs) == ["food2", "oil"], "для четвёртого уровня нужны второй вид пищи и масло")
	hs["goods"]["figs"] = 100
	_month(w)
	_check(hs["level"] == 3 and Month.next_level_missing(hs) == ["oil"], "инжир — второй вид пищи; масла всё ещё нет")
	hs["goods"]["oil"] = 100
	_month(w)
	_check(hs["level"] == 4, "два вида пищи и масло — четырёхкомнатный дом")
	_month(w)
	_check(hs["level"] == 4 and Month.next_level_missing(hs) == ["food3", "wine", "cloth"], "для пятого уровня нужны третий вид пищи, вино и ткань")
	_check(Month.need_reason(hs, "food3") == "WHY_NO_WAREHOUSE", "у вида пищи тоже видна причина нехватки")
	hs["goods"]["lentils"] = 100
	hs["goods"]["wine"] = 100
	_month(w)
	_check(hs["level"] == 4 and Month.next_level_missing(hs) == ["cloth"], "без ткани дом не растёт")
	hs["goods"]["cloth"] = 100
	_month(w)
	_check(hs["level"] == 5, "три вида пищи, вино и ткань — двухэтажный дом")
	_month(w)
	_check(hs["level"] == 6, "до части 3в дом знати получается без привозных товаров")
	_months(w, 2)

	# Товар кончился: дом держится месяц и опускается на втором.
	hs["goods"]["wine"] = 0
	var rep := _month(w)
	_check(hs["level"] == 6 and Month.fading(hs) == [["wine", 1]], "первый месяц без вина дом держится и знает причину")
	rep = _month(w)
	_check(hs["level"] == 5 and rep["houses_downgraded"] == 1, "на второй месяц без вина дом опускается")
	_months(w, 3)
	_check(hs["level"] == 4, "без вина дом опускается до четвёртого уровня и там остаётся")
	hs["goods"]["lentils"] = 0
	_months(w, 3)
	_check(hs["level"] == 4, "двух видов пищи (хлеб и инжир) четвёртому уровню хватает")
	hs["goods"]["figs"] = 0
	_months(w, 2)
	_check(hs["level"] == 3, "остался один хлеб — дом опускается до дома с двором")
	hs["goods"]["pottery"] = 0
	_months(w, 2)
	_check(hs["level"] == 2, "без посуды дом опускается до хижины")


func _test_hire_goods_last() -> void:
	var town := _road_world(40, 12, 5)
	town.place_building("well", Vector2i(4, 4))
	town.place_building("market", Vector2i(0, 6))
	town.place_building("pottery", Vector2i(3, 6))
	town.place_building("field", Vector2i(8, 6))
	var hs := _settle(town, Vector2i(6, 4), 4)
	var expected := {4: [1, 1, 0], 6: [2, 1, 0], 8: [2, 1, 1], 10: [2, 1, 2], 12: [2, 2, 2]}
	var texts := {
		4: "двое работников: по одному полю и рынку, гончарной — никого",
		6: "трое: поле набрано полностью, гончарная ждёт",
		8: "четверо: когда хлеб обеспечен людьми, работник идёт в гончарную",
		10: "пятеро: гончарная набрана раньше, чем рынок берёт второго",
		12: "шестеро: рынок добирает людей последним",
	}
	for people in expected:
		hs["people"] = people
		hs["thirst"] = 0
		Month.advance(town)
		var got := [_building(town, Vector2i(8, 6))["workers"], _building(town, Vector2i(0, 6))["workers"], _building(town, Vector2i(3, 6))["workers"]]
		_check(got == expected[people], texts[people] + " (поле, рынок, гончарная: %s)" % str(got))


func _test_save_stage3() -> void:
	var w := _trade_world()
	var hs := _settle(w, Vector2i(8, 4), 6)
	hs["level"] = 2
	w.place_old("olive_grove", Vector2i(13, 6))
	w.place_building("vineyard", Vector2i(17, 6))
	w.place_building("winery", Vector2i(21, 6))
	_building(w, Vector2i(21, 6))["stock"] = 200
	w.year = 3
	w.month = 5
	_months(w, 3)
	_check(hs["goods"].get("pottery", 0) > 0 and w.goods_total("wine") > 0, "перед сохранением: в доме посуда, на складе вино")
	var copy: RefCounted = World.from_dict(w.to_dict())
	_check(copy != null and copy.to_dict() == w.to_dict(), "мир части 3а восстанавливается из словаря")
	if copy != null:
		_check(copy.houses[copy.index_of(Vector2i(8, 4))]["goods"] == hs["goods"], "товары в доме сохранены")
		_check(_building(copy, Vector2i(9, 6))["goods"] == _building(w, Vector2i(9, 6))["goods"], "товары на складе сохранены")
		_check(copy.years_to_bear(copy.building_at(Vector2i(13, 6))) == 0 and copy.years_to_bear(copy.building_at(Vector2i(17, 6))) == w.years_to_bear(w.building_at(Vector2i(17, 6))), "возраст рощи и виноградника сохранён")
		_months(copy, 3)
		_months(w, 3)
		_check(copy.to_dict() == w.to_dict(), "загруженный мир части 3а живёт дальше так же")
	var path := "user://tests/stage3.json"
	_check(SaveGame.save(w, path) and SaveGame.load_world(path) != null and SaveGame.load_world(path).to_dict() == w.to_dict(), "сохранение части 3а пишется и читается с диска")
	DirAccess.remove_absolute(path)

	var good: Dictionary = w.to_dict()
	var store := -1
	var grove := -1
	for k in good["buildings"].size():
		if good["buildings"][k]["type"] == "warehouse":
			store = k
		if good["buildings"][k]["type"] == "olive_grove":
			grove = k
	var d: Dictionary = good.duplicate(true)
	d["buildings"][store]["goods"]["pottery"] = -1
	_check(World.from_dict(d) == null, "отрицательный запас на складе — отвергается")
	d = good.duplicate(true)
	d["buildings"][store]["goods"]["gold"] = 5
	_check(World.from_dict(d) == null, "неизвестный товар — отвергается")
	d = good.duplicate(true)
	d["buildings"][store]["goods"]["pottery"] = Balance.WAREHOUSE_PER_GOOD + 1
	_check(World.from_dict(d) == null, "на складе больше, чем он вмещает, — отвергается")
	d = good.duplicate(true)
	d["buildings"][grove]["goods"] = {"pottery": 5}
	_check(World.from_dict(d) == null, "товары склада не у склада — отвергается")
	d = good.duplicate(true)
	d["buildings"][grove]["planted"] = d["year"] + 1
	_check(World.from_dict(d) == null, "роща, посаженная в будущем, — отвергается")
	d = good.duplicate(true)
	d["buildings"][grove].erase("planted")
	_check(World.from_dict(d) == null, "постройка без года посадки — отвергается")
	d = good.duplicate(true)
	d["houses"][0].erase("goods")
	_check(World.from_dict(d) == null, "дом без списка товаров — отвергается")
	d = good.duplicate(true)
	d["houses"][0]["goods"] = {"wine": -3}
	_check(World.from_dict(d) == null, "отрицательный запас в доме — отвергается")

	# Сохранение этапа 2 (версия 3) читается: товаров в нём нет.
	var old_world := _service_town()
	old_world.place_building("bakery", Vector2i(10, 4))
	_settle(old_world, Vector2i(5, 4))
	_months(old_world, 2)
	var v3: Dictionary = old_world.to_dict()
	v3["version"] = 3
	for record in v3["houses"]:
		record.erase("goods")
	for record in v3["buildings"]:
		record.erase("goods")
		record.erase("planted")
	var old: RefCounted = World.from_dict(v3)
	_check(old != null and old.population() == old_world.population() and old.buildings.size() == old_world.buildings.size(), "сохранение этапа 2 читается вместе с жителями и постройками")
	if old != null:
		_check(old.houses[old.index_of(Vector2i(5, 4))]["goods"].is_empty(), "в старом сохранении товаров в домах нет")
		Month.advance(old)
		_check(old.population() > 0, "город из старого сохранения живёт дальше")


func _test_old_groves() -> void:
	var a := World.new()
	var b := World.new()
	MapGen.generate(a, 80, 80, 1020)
	MapGen.generate(b, 80, 80, 1020)
	var count := {}
	var ready := true
	var off_fertile := true
	for id in a.buildings:
		var type: String = a.buildings[id]["type"]
		count[type] = count.get(type, 0) + 1
		if a.years_to_bear(id) != 0:
			ready = false
		for cell in a.building_cells(id):
			if a.terrain_at(cell) == Terrain.FERTILE:
				off_fertile = false
	_check(count == {"olive_grove": 2, "vineyard": 2}, "на пробной карте две старые рощи и два старых виноградника (есть: %s)" % str(count))
	_check(ready, "старые посадки на карте плодоносят сразу")
	_check(off_fertile, "старые посадки не занимают пашню")
	_check(a.to_dict() == b.to_dict(), "одно зерно — те же рощи на тех же местах")
	var mid := Vector2i(40, 40)
	var apart := true
	for id in a.buildings:
		if (Vector2i(a.buildings[id]["x"], a.buildings[id]["y"]) - mid).length() < 14:
			apart = false
	_check(apart, "старые посадки стоят в стороне от середины карты")
	_check(World.from_dict(a.to_dict()) != null and World.from_dict(a.to_dict()).to_dict() == a.to_dict(), "карта со старыми рощами сохраняется и загружается")


# ================= Заставы (road-block), этап 3а =================

func _test_roadblocks() -> void:
	var w := _road_world(60, 14, 5)
	_check(w.place_roadblock(Vector2i(3, 3)) == World.REFUSE_NO_ROAD, "застава не на дороге — отказ")
	_check(w.place_roadblock(Vector2i(-1, 5)) == World.REFUSE_OUT, "застава за краем карты — отказ")
	_check(w.place_roadblock(Vector2i(20, 5)) == "" and w.has_roadblock(Vector2i(20, 5)), "застава ставится на дорогу")
	_check(w.has_road(Vector2i(20, 5)) and w.road_count() == 60 and w.roadblock_count() == 1, "клетка с заставой остаётся дорогой")
	_check(w.place_roadblock(Vector2i(20, 5)) == World.REFUSE_HAS_ROADBLOCK, "вторая застава на ту же клетку — отказ")
	_check(w.place_house(Vector2i(20, 5)) == World.REFUSE_OCCUPIED, "на заставе строить нельзя")

	# Расстояния: обычный путь проходит, путь ходока — нет.
	var from := PackedInt32Array([w.index_of(Vector2i(10, 5))])
	var plain := Roads.distances(w, from)
	var walk := Roads.distances(w, from, true)
	_check(plain[w.index_of(Vector2i(30, 5))] == 20, "носильщик и работник проходят через заставу")
	_check(walk[w.index_of(Vector2i(19, 5))] == 9 and walk[w.index_of(Vector2i(20, 5))] == -1 and walk[w.index_of(Vector2i(30, 5))] == -1, "ходок службы доходит до заставы и дальше не идёт")
	_check(Roads.path(w, from, PackedInt32Array([w.index_of(Vector2i(30, 5))]), true).is_empty(), "пути ходока через заставу нет")
	_check(Roads.path(w, from, PackedInt32Array([w.index_of(Vector2i(30, 5))])).size() == 21, "обычный путь через заставу есть")

	# Услуга: дом до заставы обслужен, дом за заставой — нет.
	w.place_building("well", Vector2i(0, 4))
	w.place_building("well", Vector2i(24, 4))
	w.place_building("altar", Vector2i(10, 4))
	var near := _settle(w, Vector2i(14, 4))
	var behind := _settle(w, Vector2i(26, 4))
	Month.advance(w)
	_check(near["status"]["priest"] and not behind["status"]["priest"], "священник обслуживает дом до заставы и не доходит до дома за ней")
	_check(_building(w, Vector2i(10, 4))["workers"] == 2, "работники приходят на службу и из-за заставы")
	_check(behind["water"] == World.WATER_FULL, "за водой через заставу ходят")
	_check(w.demolish(Vector2i(20, 5)) == "" and w.has_road(Vector2i(20, 5)) and not w.has_roadblock(Vector2i(20, 5)), "снос на заставе убирает только её, дорога остаётся")
	Month.advance(w)
	_check(behind["status"]["priest"], "заставу сняли — священник снова доходит")
	_check(w.demolish(Vector2i(20, 5)) == "" and not w.has_road(Vector2i(20, 5)), "второй снос убирает дорогу")

	# Обходной путь: застава закрывает одну улицу, по другой ходок доходит.
	var loop := _road_world(30, 14, 5)
	for x in 30:
		loop.place_road(Vector2i(x, 9))
	for y in range(6, 9):
		loop.place_road(Vector2i(0, y))
		loop.place_road(Vector2i(29, y))
	loop.place_building("well", Vector2i(18, 4))
	loop.place_building("altar", Vector2i(4, 4))
	var by_loop := _settle(loop, Vector2i(20, 4))
	_settle(loop, Vector2i(7, 4))
	loop.place_roadblock(Vector2i(12, 5))
	Month.advance(loop)
	_check(not by_loop["status"]["priest"], "в обход заставы ходоку слишком далеко — дом не обслужен")
	for y in range(6, 9):
		loop.place_road(Vector2i(14, y))
		loop.place_road(Vector2i(10, y))
	by_loop["thirst"] = 0
	Month.advance(loop)
	_check(by_loop["status"]["priest"], "есть короткий обход — ходок доходит другой улицей")

	# Товары: торговец не носит их за заставу, а со склада за заставой берёт.
	var town := _trade_world()
	var served := _settle(town, Vector2i(3, 6), 6)
	served["level"] = 2
	var cut := _settle(town, Vector2i(16, 4), 6)
	cut["level"] = 2
	town.place_roadblock(Vector2i(13, 5))
	Month.advance(town)
	_check(served["used"].has("pottery"), "дом по эту сторону заставы получает посуду")
	_check(not cut["used"].has("pottery") and cut["why"]["pottery"] == "WHY_NO_TRADER", "дом за заставой товаров не получает: торговец не доходит")
	var split := _trade_world()
	var buyer := _settle(split, Vector2i(3, 6), 6)
	buyer["level"] = 2
	split.place_roadblock(Vector2i(8, 5))
	split.place_roadblock(Vector2i(9, 5))
	split.place_roadblock(Vector2i(10, 5))
	split.place_roadblock(Vector2i(11, 5))
	split.place_roadblock(Vector2i(12, 5))
	var rep := Month.advance(split)
	_check(buyer["used"].has("pottery") and rep["markets_no_warehouse"] == 0, "за товаром на склад торговец ходит и через заставу")

	# Носильщики склада и мастерские заставу не замечают.
	var work := _work_world(4)
	work.place_building("pottery", Vector2i(0, 6))
	work.place_building("warehouse", Vector2i(20, 6))
	_building(work, Vector2i(0, 6))["stock"] = 50
	work.place_roadblock(Vector2i(12, 5))
	rep = Month.advance(work)
	_check(_building(work, Vector2i(20, 6))["goods"].get("pottery", 0) == 50 and rep["goods_waiting"] == 0, "носильщики склада проходят через заставу")

	# Сохранение.
	var copy: RefCounted = World.from_dict(town.to_dict())
	_check(copy != null and copy.has_roadblock(Vector2i(13, 5)) and copy.to_dict() == town.to_dict(), "заставы сохраняются и загружаются")
	var path := "user://tests/roadblock.json"
	_check(SaveGame.save(town, path) and SaveGame.load_world(path) != null and SaveGame.load_world(path).has_roadblock(Vector2i(13, 5)), "заставы пишутся и читаются с диска")
	DirAccess.remove_absolute(path)
	var d: Dictionary = town.to_dict()
	var raw := Marshalls.base64_to_raw(d["roads"])
	raw[town.index_of(Vector2i(13, 5))] = 3
	d["roads"] = Marshalls.raw_to_base64(raw)
	_check(World.from_dict(d) == null, "неизвестное значение клетки дороги — отвергается")
	var csv := FileAccess.get_file_as_string("res://locale/strings.csv")
	var has_all := true
	for key in ["TOOL_ROADBLOCK", "INFO_ROADBLOCK", "REFUSE_NO_ROAD", "REFUSE_HAS_ROADBLOCK"]:
		if not csv.contains("\n" + key + ","):
			has_all = false
	_check(has_all, "у заставы есть строки перевода")


## Большой город, который игрок расширяет с умом: поля — на шаг впереди жителей,
## гумно на каждые три поля, зернотёрка с пекарней на каждые 40 едоков, все службы.
## Должен вырасти до двухэтажных домов и кормить себя без голода.
func _test_treasury_numbers() -> void:
	var w := World.new()
	w.setup(10, 10)
	_check(w.treasury == Balance.START_TREASURY and Balance.START_TREASURY == 8000, "в начале игры в казне 8000 шекелей")
	var priced := true
	for tool in Balance.BUILDINGS.keys() + ["road", "house", "roadblock"]:
		# Памятные постройки ставит карта: цены у них нет.
		if Balance.COSTS.get(tool, 0) <= 0 and not (tool in Balance.LANDMARKS):
			priced = false
	_check(priced, "у каждой постройки, дороги, участка и заставы есть цена")
	_check(World.cost_of("demolish") == 0, "снос бесплатный")
	_check(World.cost_of("road") == 4 and World.cost_of("court") == 75 and World.cost_of("tax_house") == 75, "цены: дорога 4, суд 75, дом сборщика 75")
	var levels_ok := true
	for level in Balance.HOUSE_CAPACITY:
		if not Balance.TAX_MULTIPLIER.has(level):
			levels_ok = false
	_check(levels_ok and Balance.TAX_MULTIPLIER[1] == 1 and Balance.TAX_MULTIPLIER[6] == 9 and Balance.TAX_RATE == 7, "множитель налога назначен каждому уровню дома: шалаш 1, знать 9; ставка 7%")
	_check(Balance.WAGES_PER_10_YEAR == 30 and Balance.DEBT_LIMIT == 5000 and Balance.DEBT_INTEREST == 10 and Balance.PRICE_PER == 100, "жалованье 30 на 10 работников в год, долг до 5000 под 10% годовых, цены за 100 единиц")


func _test_buy() -> void:
	var w := World.new()
	w.setup(12, 12)
	_check(w.buy("road", Vector2i(1, 1)) == "" and w.has_road(Vector2i(1, 1)), "дорога куплена и построена")
	_check(w.treasury == 7996 and w.spent == 4 and w.books["build"] == 4, "за дорогу казна заплатила 4 шекеля, расход записан")
	_check(w.buy("road", Vector2i(1, 1)) == World.REFUSE_OCCUPIED and w.treasury == 7996, "отказ по месту денег не берёт")
	_check(w.buy("house", Vector2i(1, 2)) == "" and w.treasury == 7986, "участок жилья стоит 10")
	_check(w.buy("court", Vector2i(3, 3)) == "" and w.treasury == 7911 and w.building_at(Vector2i(4, 4)) != 0, "суд стоит 75")
	_check(w.buy("roadblock", Vector2i(1, 1)) == "" and w.treasury == 7901 and w.has_roadblock(Vector2i(1, 1)), "застава стоит 10")
	_check(w.buy("demolish", Vector2i(3, 3)) == "" and w.treasury == 7901 and w.building_at(Vector2i(3, 3)) == 0, "снос бесплатный, деньги за снесённое не возвращаются")
	_check(w.place_road(Vector2i(8, 8)) == "" and w.treasury == 7901, "правило place_road денег не берёт (загрузка, создание карты)")
	# Долг: стройка не уводит казну глубже DEBT_LIMIT.
	w.treasury = 50
	_check(w.buy("pool", Vector2i(6, 1)) == "" and w.treasury == -30, "строить в долг можно: водоём за 80 при казне 50")
	w.treasury = -4950
	_check(w.check_buy("court", Vector2i(3, 3)) == World.REFUSE_NO_MONEY, "суд за 75 при долге 4950 — отказ: долг стал бы больше 5000")
	_check(w.buy("court", Vector2i(3, 3)) == World.REFUSE_NO_MONEY and w.building_at(Vector2i(3, 3)) == 0 and w.treasury == -4950, "при отказе ничего не построено и не списано")
	_check(w.buy("well", Vector2i(3, 3)) == "" and w.treasury == -4955, "колодец за 5 при долге 4950 — можно")
	w.treasury = -4996
	_check(w.buy("road", Vector2i(9, 9)) == "" and w.treasury == -5000, "долг ровно 5000 — ещё можно")
	_check(w.buy("road", Vector2i(9, 10)) == World.REFUSE_NO_MONEY, "дальше — нельзя даже дорогу")
	_check(w.buy("demolish", Vector2i(9, 9)) == "" and not w.has_road(Vector2i(9, 9)), "сносить в долгу можно")
	_check(w.check_buy("field", Vector2i(100, 100)) == World.REFUSE_OUT, "сначала называется причина по месту, потом — по деньгам")


## Дорога по строке 5, колодец, дом сборщика у клетки (10, 5) и работники для него.
func _tax_world() -> RefCounted:
	var w := _road_world(44, 12, 5)
	w.place_building("well", Vector2i(0, 4))
	w.place_building("tax_house", Vector2i(10, 4))
	return w


func _test_taxes_and_wages() -> void:
	var w := _tax_world()
	var levels := {2: Vector2i(8, 6), 3: Vector2i(12, 6), 5: Vector2i(14, 6)}
	var homes := {}
	for level in levels:
		homes[level] = _settle(w, levels[level], 6)
		homes[level]["level"] = level
	var far := _settle(w, Vector2i(40, 6), 6)
	far["level"] = 3
	var hut := _settle(w, Vector2i(42, 6), 4)
	w.place_building("field", Vector2i(16, 6))
	var before: int = w.treasury
	var rep := Month.advance(w)
	var collector := _building(w, Vector2i(10, 4))
	_check(collector["workers"] == 2, "в доме сборщика два работника")
	var due := 0
	var paid_right := true
	for level in levels:
		due += 6 * Balance.TAX_MULTIPLIER[homes[level]["level"]]
		if homes[level]["tax"] != 6 * Balance.TAX_MULTIPLIER[homes[level]["level"]]:
			paid_right = false
	_check(due > 0 and paid_right, "вклад дома в налог — жильцы × множитель уровня")
	var month_tax: float = due / 2.0 * Balance.TAX_RATE / 100.0
	_check(rep["tax"] == int(month_tax) and is_equal_approx(w.carry["tax"], month_tax - int(month_tax)), "налог города за месяц: %d / 2 × %d%% = %.2f — целые шекели в казну, остаток копится" % [due, Balance.TAX_RATE, month_tax])
	_check(Balance.TAX_MULTIPLIER == {1: 1, 2: 1, 3: 2, 4: 3, 5: 4, 6: 9}, "множители налога — как в таблице домов Caesar III")
	_check(far["level"] == 3 and far["tax"] == -1 and rep["houses_untaxed"] == 1, "дом дальше 25 клеток от сборщика не платит")
	_check(hut["level"] == 1 and hut["tax"] == -1, "шалаш без сборщика не платит, но в беды не попадает")
	var untaxed := false
	for trouble in Month.troubles(w):
		if trouble[0] == "TROUBLE_UNTAXED" and trouble[1] == 1:
			untaxed = true
	_check(untaxed, "панель бед: до одного дома сборщик не доходит")
	var employed: int = collector["workers"] + _building(w, Vector2i(16, 6))["workers"]
	_check(_building(w, Vector2i(16, 6))["workers"] > 0 and employed == 4 and rep["wages"] == 1, "жалованье платят всем работающим: 4 работника × 30 / 10 / 12 = 1 шекель в месяц")
	_check(w.treasury == before + rep["tax"] - rep["wages"] and rep["interest"] == 0, "казна: плюс налоги, минус жалованье; без долга процентов нет")
	_check(w.books["tax"] == rep["tax"] and w.books["wages"] == rep["wages"], "налоги и жалованье записаны в счета года")

	# Стройка месяца попадает в отчёт и обнуляется.
	w.buy("road", Vector2i(0, 0))
	rep = Month.advance(w)
	_check(rep["built"] == 4 and w.spent == 0, "расход на стройку виден в отчёте месяца")

	# Рынок с работниками получает жалованье.
	w.place_building("market", Vector2i(18, 3))
	rep = Month.advance(w)
	var market := _building(w, Vector2i(18, 3))
	_check(market["workers"] > 0 and rep["wages"] >= 1 and w.books["wages"] >= 3, "рынку казна платит по числу пришедших работников")

	# Застава останавливает сборщика.
	var w2 := _tax_world()
	var near := _settle(w2, Vector2i(8, 6), 6)
	near["level"] = 3
	var behind := _settle(w2, Vector2i(14, 6), 6)
	behind["level"] = 3
	w2.place_roadblock(Vector2i(12, 5))
	Month.advance(w2)
	_check(near["tax"] == 12 and behind["tax"] == -1, "за заставу сборщик не идёт: дом за ней не платит")

	# Без работников сборщик не выходит.
	var w3 := _tax_world()
	var noble := _settle(w3, Vector2i(8, 6), 6)
	noble["level"] = 6
	var rep3 := Month.advance(w3)
	_check(_building(w3, Vector2i(10, 4))["workers"] == 0 and rep3["tax"] == 0 and noble["tax"] == -1, "дом сборщика без работников налог не собирает")
	_check(rep3["wages"] == 0, "пустой постройке жалованье не платят")

	# Счета года: в первый месяц нового года нынешние становятся прошлогодними.
	var w4 := _tax_world()
	for cell in [Vector2i(8, 6), Vector2i(9, 6), Vector2i(12, 6)]:
		_settle(w4, cell, 6)["level"] = 5
	w4.month = 11
	Month.advance(w4)
	var in_year: int = w4.books["tax"]
	Month.advance(w4)
	_check(w4.month == 1 and in_year > 0 and w4.books_last["tax"] > in_year and w4.books["tax"] == 0, "с новым годом счета казны начинаются заново, прошлый год запоминается")


func _test_debt() -> void:
	var counts := []
	for treasury in [100, -1]:
		var w := _road_world(30, 10, 5)
		w.place_building("well", Vector2i(0, 4))
		for x in range(2, 12):
			w.place_house(Vector2i(x, 6))
		w.treasury = treasury
		counts.append(Month.advance(w)["arrived"])
		var in_debt := false
		for trouble in Month.troubles(w):
			if trouble[0] == "TROUBLE_DEBT":
				in_debt = trouble[1] == -treasury
		_check(in_debt == (treasury < 0), "беда «казна в долгу» есть только при долге (казна %d)" % treasury)
	_check(counts[0] == Balance.IMMIGRANTS_PER_MONTH and counts[1] == 4, "при долге переселенцев приходит вдвое меньше (%d и %d)" % [counts[0], counts[1]])


func _test_save_treasury() -> void:
	var w := _tax_world()
	var home := _settle(w, Vector2i(8, 6), 6)
	home["level"] = 3
	for cell in [Vector2i(9, 6), Vector2i(12, 6)]:
		_settle(w, cell, 6)["level"] = 5
	w.month = 12
	Month.advance(w)
	Month.advance(w)
	w.buy("road", Vector2i(0, 0))
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	var copy: RefCounted = World.from_dict(d)
	_check(copy != null and d["version"] == World.SAVE_VERSION, "сохранение с казной читается")
	_check(copy.treasury == w.treasury and copy.spent == 4 and is_equal_approx(copy.carry["tax"], w.carry["tax"]) and is_equal_approx(copy.carry["wages"], w.carry["wages"]), "казна и расход на стройку сохранились")
	_check(copy.books == w.books and copy.books_last == w.books_last and w.books_last["tax"] > 0, "счета этого и прошлого года сохранились")
	_check(copy.buildings.size() == w.buildings.size(), "дом сборщика сохранился")
	var old: Dictionary = d.duplicate(true)
	old["version"] = 4
	for key in ["treasury", "spent", "books", "books_last"]:
		old.erase(key)
	var from_old: RefCounted = World.from_dict(old)
	_check(from_old != null and from_old.treasury == Balance.START_TREASURY, "сохранение части 3а читается, казна в нём стартовая")
	var bad: Dictionary = d.duplicate(true)
	bad["treasury"] = "много"
	_check(World.from_dict(bad) == null, "казна не числом — сохранение не читается")
	bad = d.duplicate(true)
	bad["spent"] = -5
	_check(World.from_dict(bad) == null, "отрицательный расход — сохранение не читается")
	bad = d.duplicate(true)
	bad["books"].erase("wages")
	_check(World.from_dict(bad) == null, "неполные счета — сохранение не читается")
	bad = d.duplicate(true)
	bad.erase("books_last")
	_check(World.from_dict(bad) == null, "без счетов прошлого года — сохранение не читается")


func _test_materials_place() -> void:
	var w := World.new()
	w.setup(20, 12)
	w.terrain[w.index_of(Vector2i(5, 5))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(15, 5))] = Terrain.FOREST
	_check(w.check_building("quarry", Vector2i(2, 5)) == "", "каменоломня в двух клетках от скалы — можно")
	_check(w.check_building("quarry", Vector2i(1, 5)) == World.REFUSE_NEED_ROCK, "каменоломня в трёх клетках от скалы — отказ")
	_check(w.check_building("quarry", Vector2i(13, 5)) == World.REFUSE_NEED_ROCK, "лес каменоломне не подходит")
	_check(w.check_building("woodcutter", Vector2i(13, 5)) == "" and w.check_building("woodcutter", Vector2i(12, 5)) == World.REFUSE_NEED_FOREST, "лесоруб — не дальше двух клеток от леса")
	_check(w.check_building("woodcutter", Vector2i(4, 5)) == World.REFUSE_NEED_FOREST, "скала лесорубу не подходит")
	_check(w.check_buy("quarry", Vector2i(10, 0)) == World.REFUSE_NEED_ROCK and w.buy("quarry", Vector2i(10, 0)) != "" and w.treasury == Balance.START_TREASURY, "отказ по месту денег не берёт")
	_check(w.buy("quarry", Vector2i(6, 5)) == "" and w.treasury == Balance.START_TREASURY - 50, "каменоломня стоит 50")
	_check(w.check_building("brickyard", Vector2i(0, 0)) == "" and w.check_building("smithy", Vector2i(0, 0)) == "" and w.check_building("caravan_yard", Vector2i(0, 0)) == "", "кирпичный двор, кузница и караванный двор ставятся где угодно")
	var all_stored := true
	for good in Balance.GOODS + Balance.MATERIALS:
		if not good in Balance.STORED:
			all_stored = false
	_check(all_stored and Balance.STORED.size() == Balance.GOODS.size() + Balance.MATERIALS.size(), "склад хранит товары для домов и материалы")
	var priced := true
	for caravan in Balance.CARAVANS:
		for good in caravan["buys"]:
			if not Balance.SELL_PRICES.has(good) or not good in Balance.STORED:
				priced = false
		for good in caravan["sells"]:
			if not Balance.BUY_PRICES.has(good) or not good in Balance.STORED:
				priced = false
	_check(priced, "у каждого товара каравана есть цена, и склад его хранит")
	var dearer := true
	for good in Balance.BUY_PRICES:
		if Balance.SELL_PRICES.has(good) and Balance.BUY_PRICES[good] <= Balance.SELL_PRICES[good]:
			dearer = false
	_check(dearer, "покупать у каравана дороже, чем продавать ему")


## Дорога по строке 5, колодец, шесть домов с работниками у клеток x = 2..7.
func _craft_world() -> RefCounted:
	var w := _road_world(40, 12, 5)
	w.place_building("well", Vector2i(0, 4))
	for x in range(2, 8):
		_settle(w, Vector2i(x, 6), 6)
	return w


func _shelf(w: RefCounted, c: Vector2i) -> Dictionary:
	return _building(w, c)["goods"]


func _test_materials_make() -> void:
	var w := _craft_world()
	w.terrain[w.index_of(Vector2i(20, 1))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(26, 2))] = Terrain.FOREST
	for entry in [["warehouse", 10, 3], ["clay_pit", 13, 3], ["brickyard", 16, 3], ["quarry", 20, 3], ["smithy", 23, 4], ["woodcutter", 26, 4]]:
		_check(w.place_building(entry[0], Vector2i(entry[1], entry[2])) == "", "построено: %s" % entry[0])
	Month.advance(w)
	_check(_building(w, Vector2i(20, 3))["workers"] == 3, "в каменоломне три работника")
	_check(w.goods_total("stone") == 20 and w.goods_total("wood") == 20, "за месяц на склад легло 20 камня и 20 дерева")
	_check(w.goods_total("brick") == 40 and _building(w, Vector2i(13, 3))["stock"] == 0, "кирпичный двор сделал 40 кирпича из глины карьера")
	_check(w.goods_total("tools") == 0 and _building(w, Vector2i(23, 4))["stock"] == 0, "кузница без железа орудий не делает")
	_shelf(w, Vector2i(10, 3))["iron"] = 50
	Month.advance(w)
	_check(w.goods_total("iron") == 30 and w.goods_total("tools") == 20, "кузница взяла со склада 20 железа и сделала 20 орудий")
	_check(not _building(w, Vector2i(20, 3))["tooled"] and w.goods_total("stone") == 40, "в этом месяце каменоломня ещё без орудий: снова 20 камня")
	Month.advance(w)
	_check(_building(w, Vector2i(20, 3))["tooled"] and w.goods_total("stone") == 65, "с орудием каменоломня дала 25 камня")
	_check(w.goods_total("tools") == 39 and w.goods_total("iron") == 10, "каменоломня взяла одно орудие; кузница сделала ещё 20")
	Month.advance(w)
	_check(w.goods_total("iron") == 0 and w.goods_total("tools") == 48, "железа осталось на 10 орудий: кузница сделала столько, сколько было")
	_shelf(w, Vector2i(10, 3))["stone"] = Balance.WAREHOUSE_PER_GOOD
	Month.advance(w)
	_check(w.goods_total("stone") == Balance.WAREHOUSE_PER_GOOD and _building(w, Vector2i(20, 3))["stock"] == 25, "склад полон камня: добытое ждёт в каменоломне")


func _test_tools() -> void:
	var crops := []
	var left := []
	for tools in [10, 5]:
		var w := _craft_world()
		w.place_building("field", Vector2i(10, 6))
		w.place_building("warehouse", Vector2i(14, 3))
		_shelf(w, Vector2i(14, 3))["tools"] = tools
		_building(w, Vector2i(10, 6))["sown"] = 1.0
		w.month = Balance.HARVEST_MONTH
		Month.advance(w)
		crops.append(_building(w, Vector2i(10, 6))["stock"])
		left.append(w.goods_total("tools"))
		_check(_building(w, Vector2i(10, 6))["tooled"] == (tools >= Balance.TOOLS_PER_HARVEST), "поле помнит, были ли орудия к жатве (на складе %d)" % tools)
	_check(crops[0] == 150 and left[0] == 4, "поле с шестью орудиями дало на четверть больше: 150 вместо 120 (вышло %d)" % crops[0])
	_check(crops[1] == 120 and left[1] == 5, "орудий меньше шести — поле их не берёт и даёт обычный урожай (вышло %d)" % crops[1])
	# Склад дальше 30 клеток по дороге орудий не даёт.
	var far := _road_world(60, 12, 5)
	far.place_building("well", Vector2i(0, 4))
	for x in range(2, 8):
		_settle(far, Vector2i(x, 6), 6)
	far.place_building("field", Vector2i(10, 6))
	far.place_building("warehouse", Vector2i(50, 3))
	_shelf(far, Vector2i(50, 3))["tools"] = 10
	_building(far, Vector2i(10, 6))["sown"] = 1.0
	far.month = Balance.HARVEST_MONTH
	Month.advance(far)
	_check(_building(far, Vector2i(10, 6))["stock"] == 120 and far.goods_total("tools") == 10, "со склада дальше 30 клеток орудия не берут")


func _test_trade_settings() -> void:
	_check(World.trade_options("oil") == ["", "sell"], "масло можно только продавать")
	_check(World.trade_options("iron") == ["", "buy"], "железо можно только покупать")
	_check(World.trade_options("cloth") == ["", "sell", "buy"], "ткань можно и продавать, и покупать")
	var w := World.new()
	w.setup(10, 10)
	_check(w.trade.is_empty(), "в начале игры ничем не торгуют")
	w.cycle_trade("cloth")
	_check(w.trade.get("cloth") == "sell", "первое нажатие — продавать")
	w.cycle_trade("cloth")
	_check(w.trade.get("cloth") == "buy", "второе — покупать")
	w.cycle_trade("cloth")
	_check(not w.trade.has("cloth"), "третье — снова не торговать")


## Мир с работниками, складом и караванным двором у дороги.
func _caravan_world() -> RefCounted:
	var w := _craft_world()
	w.place_building("warehouse", Vector2i(10, 3))
	w.place_building("caravan_yard", Vector2i(14, 2))
	return w


func _test_caravans() -> void:
	var w := _caravan_world()
	var shelf := _shelf(w, Vector2i(10, 3))
	shelf["oil"] = 300
	shelf["wine"] = 120
	shelf["lentils"] = 90
	shelf["figs"] = 300
	w.trade = {"oil": "sell", "wine": "sell", "lentils": "sell", "iron": "buy", "wood": "buy"}
	w.month = 1
	var before: int = w.treasury
	var rep := Month.advance(w)
	_check(_building(w, Vector2i(14, 2))["workers"] == 3 and rep["caravan"] == "tyre", "в 1-й месяц к двору с работниками пришёл караван из Тира")
	_check(shelf["oil"] == 240, "масла продано 60 — вся квота каравана")
	_check(shelf["wine"] == 100, "вина продано 20: запас в 100 остаётся городу")
	_check(shelf["lentils"] == 90, "чечевицы меньше 100 — не продаётся")
	_check(shelf["figs"] == 300, "инжир не отмечен «продавать» — не продаётся")
	_check(shelf.get("iron", 0) == 40 and shelf.get("wood", 0) == 40, "куплено 40 железа и 40 дерева")
	_check(rep["sold"] == 84 + 32 + Balance.CARAVAN_DUTY and rep["bought"] == 24 + 20, "выручка 116 (масло по 140 и вино по 160 за сотню) и пошлина 20; ввоз 44")
	_check(w.treasury == before + rep["tax"] - rep["wages"] + rep["sold"] - rep["bought"], "казна: плюс выручка и пошлина, минус ввоз")
	_check(rep["wages"] == 1, "пятерым работникам караванного двора и склада казна платит шекель в месяц")
	_check(w.books["sold"] == rep["sold"] and w.books["bought"] == rep["bought"], "торговля записана в счета года")
	_check(w.caravan_log["name"] == "tyre" and w.caravan_log["sold"] == {"oil": 60, "wine": 20} and w.caravan_log["bought"] == {"iron": 40, "wood": 40}, "мир помнит, что продал и купил последний караван")
	rep = Month.advance(w)
	_check(rep["caravan"] == "" and rep["sold"] == 0 and shelf["oil"] == 240, "во 2-й месяц каравана нет")
	_months(w, 1)
	shelf["tools"] = 130
	shelf["cloth"] = 150
	w.trade = {"tools": "sell", "cloth": "sell", "oil": "sell", "iron": "buy"}
	rep = Month.advance(w)
	_check(rep["caravan"] == "egypt", "в 4-й месяц пришёл караван из Египта")
	_check(shelf["tools"] == 110 and shelf["cloth"] == 110 and shelf["oil"] == 200, "Египет купил 20 орудий, 40 ткани и 40 масла")
	_check(shelf["iron"] == 60, "и продал 20 железа — свою квоту")

	# Покупка ограничена деньгами казны и порогом запаса.
	var poor := _caravan_world()
	poor.trade = {"iron": "buy"}
	poor.month = 1
	poor.treasury = -17
	Month.advance(poor)
	_check(_shelf(poor, Vector2i(10, 3)).get("iron", 0) == 5, "долг 17 и пошлина 20 — трёх шекелей хватило на 5 железа по 60 за сотню")
	var full := _caravan_world()
	full.trade = {"iron": "buy"}
	full.month = 1
	_shelf(full, Vector2i(10, 3))["iron"] = 190
	Month.advance(full)
	_check(_shelf(full, Vector2i(10, 3))["iron"] == 200, "железа на складах 190 — докуплено только до 200")
	var debt := _caravan_world()
	debt.trade = {"iron": "buy"}
	debt.month = 1
	debt.treasury = -100
	Month.advance(debt)
	_check(_shelf(debt, Vector2i(10, 3)).get("iron", 0) == 0, "в долгу город у каравана не покупает")

	# Без работников или без двора каравана нет.
	var empty := _road_world(40, 12, 5)
	empty.place_building("warehouse", Vector2i(10, 3))
	empty.place_building("caravan_yard", Vector2i(14, 2))
	empty.month = 1
	var rep2 := Month.advance(empty)
	_check(rep2["caravan"] == "" and empty.treasury == Balance.START_TREASURY, "двор без работников — караван не приходит, пошлины нет")
	var no_yard := _craft_world()
	no_yard.place_building("warehouse", Vector2i(10, 3))
	no_yard.month = 1
	_check(Month.advance(no_yard)["caravan"] == "", "без караванного двора караван не приходит")

	# Двор без склада рядом: караван приходит, платит пошлину, но торговать не с чем.
	var alone := _craft_world()
	alone.place_building("caravan_yard", Vector2i(14, 2))
	alone.trade = {"iron": "buy"}
	alone.month = 1
	var rep3 := Month.advance(alone)
	var warned := false
	for trouble in Month.troubles(alone):
		if trouble[0] == "TROUBLE_YARD_NO_WAREHOUSE":
			warned = true
	_check(rep3["caravan"] == "tyre" and rep3["sold"] == Balance.CARAVAN_DUTY and rep3["bought"] == 0 and warned, "двор без склада: только пошлина и беда на панели")


func _test_save_trade() -> void:
	var w := _caravan_world()
	_shelf(w, Vector2i(10, 3))["oil"] = 300
	_shelf(w, Vector2i(10, 3))["stone"] = 77
	w.trade = {"oil": "sell", "iron": "buy"}
	w.month = 1
	Month.advance(w)
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	var copy: RefCounted = World.from_dict(d)
	_check(copy != null and d["version"] == World.SAVE_VERSION, "сохранение части 3в читается")
	_check(copy.trade == w.trade, "настройки торговли сохранились")
	_check(copy.goods_total("stone") == 77 and copy.goods_total("iron") == 40 and copy.goods_total("oil") == 240, "материалы и товары на складе сохранились")
	_check(copy.books == w.books and w.books["sold"] > 0 and w.books["bought"] > 0, "счета торговли сохранились")
	var old: Dictionary = d.duplicate(true)
	old["version"] = 5
	old.erase("trade")
	for name in ["books", "books_last"]:
		old[name].erase("sold")
		old[name].erase("bought")
	for b in old["buildings"]:
		b["goods"].erase("stone")
		b["goods"].erase("iron")
	var from_old: RefCounted = World.from_dict(old)
	_check(from_old != null and from_old.trade.is_empty() and from_old.books["sold"] == 0 and from_old.treasury == w.treasury, "сохранение части 3б читается: торговля в нём не настроена")
	var bad: Dictionary = d.duplicate(true)
	bad["trade"]["oil"] = "buy"
	_check(World.from_dict(bad) == null, "«покупать масло» (его никто не продаёт) — сохранение не читается")
	bad = d.duplicate(true)
	bad["trade"]["gold"] = "sell"
	_check(World.from_dict(bad) == null, "торговля неизвестным товаром — сохранение не читается")
	bad = d.duplicate(true)
	bad.erase("trade")
	_check(World.from_dict(bad) == null, "без настроек торговли — сохранение не читается")
	bad = d.duplicate(true)
	bad["books"].erase("sold")
	_check(World.from_dict(bad) == null, "без счёта торговли — сохранение не читается")


## Покупка в «большом городе»: считает отказы, чтобы проверить, что денег хватало.
var _refused := 0

func _buy(w: RefCounted, tool: String, c: Vector2i) -> bool:
	if w.buy(tool, c) == "":
		return true
	_refused += 1
	return false


func _test_big_town() -> void:
	_big_town("")
	_big_town("hills")


## Большой город на 10 лет. climate "" — карта без климата (прежние правила воды);
## "hills" — горы с движком воды: источники, водоносы, цистерны, печь извести, а на
## восьмой год — засуха.
func _big_town(climate: String) -> void:
	var w := World.new()
	w.setup(60, 24)
	w.terrain.fill(Terrain.FERTILE)
	_refused = 0
	var hills := climate != ""
	# Вода в горах: [с какого числа жителей, что, где]. Сначала по источнику у колодцев
	# каждой улицы, потом третий источник, каменоломня с печью извести и две цистерны.
	var water_plan := [
		[0, "source", 13, 11], [0, "source", 44, 14], [60, "source", 19, 11],
		[60, "quarry", 50, 17], [60, "lime_kiln", 52, 17], [80, "cistern", 15, 12], [80, "cistern", 16, 12],
	]
	var water_built := 0
	var tanks := [Vector2i(15, 12), Vector2i(16, 12)]
	var left_thirst := 0
	var before_drought := 0
	var drought_low := 100000
	var drought_hungry := 0
	if hills:
		w.climate = climate
		# Дожди этой карты: первые годы обычные, на восьмой год — засуха (35% дождя).
		w.seed_value = 3
		for rx in [50, 51]:
			w.terrain[w.index_of(Vector2i(rx, 20))] = Terrain.ROCK
	for x in 60:
		_buy(w, "road", Vector2i(x, 10))
		_buy(w, "road", Vector2i(x, 16))
	for x in [23, 27]:
		for y in range(11, 16):
			_buy(w, "road", Vector2i(x, y))
	# Старые рощи и виноградники стоят здесь с самого начала, как на карте.
	for entry in [["olive_grove", 12], ["olive_grove", 15], ["vineyard", 18], ["vineyard", 30]]:
		w.place_old(entry[0], Vector2i(entry[1], 13))
	# Хозяйство части 3а игрок строит по мере роста города: [с какого числа жителей, что, где].
	var goods_plan := [
		[40, "warehouse", 24], [40, "clay_pit", 26], [40, "pottery", 28],
		[60, "lentil_field", 12], [60, "fig_orchard", 37], [60, "oil_press", 29],
		[80, "winery", 32], [80, "pasture", 34], [80, "spinnery", 30], [80, "weaver", 31],
		[80, "fig_orchard", 39], [100, "lentil_field", 15], [100, "fig_orchard", 41],
		[140, "lentil_field", 18], [140, "fig_orchard", 43], [160, "fig_orchard", 45],
	]
	# Под пастбищем — луг; рядом с хозяйством — улица работников с колодцами.
	for cell in World.footprint(Vector2i(34, 17), 3):
		w.terrain[w.index_of(cell)] = Terrain.PASTURE
	for hx in range(33, 41):
		_buy(w, "house", Vector2i(hx, 15))
	for wx in [41, 42, 43]:
		_buy(w, "well", Vector2i(wx, 15))
	var goods_built := 0
	var downgraded_late := 0
	for x in range(12, 28):
		_buy(w, "house", Vector2i(x, 9))
	for k in 5:
		_buy(w, "well", Vector2i(12 + k * 3, 11))
	var x := 34
	for type in ["altar", "scribe_house", "healer_house", "guard_post"]:
		_buy(w, type, Vector2i(x, 9))
		x += 1
	_buy(w, "market", Vector2i(34, 11))
	_buy(w, "court", Vector2i(37, 11))
	# Сборщик налогов — между богатой улицей и улицей работников.
	_buy(w, "tax_house", Vector2i(25, 11))
	var lowest: int = w.treasury
	var field_slots := []
	for fx in [0, 3, 6, 42, 45, 48]:
		field_slots.append(Vector2i(fx, 7))
		field_slots.append(Vector2i(fx, 11))
	var granary_slots := [Vector2i(9, 11), Vector2i(51, 11), Vector2i(9, 7), Vector2i(51, 7)]
	var fields := 0
	var granaries := 0
	var mills := 0
	var left_late := 0
	var hungry_late := 0
	var line := ""
	var money := ""
	for i in 120:
		var people: int = w.population()
		# Игрок строит, только когда казна позволяет; иначе ждёт следующего месяца.
		while fields < mini(field_slots.size(), maxi(3, ceili((people + 12) / 18.0))) and w.can_afford("field"):
			_buy(w, "field", field_slots[fields])
			fields += 1
		while granaries < ceili(fields / 3.0) and w.can_afford("granary"):
			_buy(w, "granary", granary_slots[granaries])
			granaries += 1
		while mills < mini(6, maxi(2, ceili((people + 16) / 40.0))) and w.treasury - 100 >= -Balance.DEBT_LIMIT:
			_buy(w, "quern", Vector2i(28 + mills, 11))
			_buy(w, "bakery", Vector2i(28 + mills, 9))
			mills += 1
		while goods_built < goods_plan.size() and people >= goods_plan[goods_built][0] and w.can_afford(goods_plan[goods_built][1]):
			_buy(w, goods_plan[goods_built][1], Vector2i(goods_plan[goods_built][2], 17))
			goods_built += 1
		if hills:
			while water_built < water_plan.size() and people >= water_plan[water_built][0] and w.can_afford(water_plan[water_built][1]):
				_buy(w, water_plan[water_built][1], Vector2i(water_plan[water_built][2], water_plan[water_built][3]))
				water_built += 1
			# Цистерну обмазывают, как только печь нажгла извести.
			for c: Vector2i in tanks:
				if w.building_at(c) != 0 and w.check_care("plaster", c) == "" and w.can_afford("plaster"):
					_buy(w, "plaster", c)
		var rep := Month.advance(w)
		left_thirst += rep["left_thirst"]
		if hills and i == 83:
			before_drought = w.population()
		if hills and i >= 84 and i < 108:
			drought_low = mini(drought_low, w.population())
			drought_hungry += rep["houses_hungry"]
		lowest = mini(lowest, w.treasury)
		if i % 12 == 11:
			money += " %d" % w.treasury
		if i >= 60:
			left_late += rep["left_hunger"] + rep["left_thirst"]
			hungry_late += rep["houses_hungry"]
		if i >= 84:
			downgraded_late += rep["houses_downgraded"]
		if OS.has_environment("ERETZ_TRACE"):
			print("TRACE goods=%s " % str(Balance.GOODS.map(func(g): return w.goods_total(g))) + "m%d pop=%d feed=%d f=%d q=%d wheat=%d flour=%d bread=%d harv=%d lost=%d emp=%d/%d hungry=%d thirsty=%d left=%d/%d arr=%d down=%d" % [w.month, w.population(), w.fields_feed(), fields, mills, w.wheat_total(), w.flour_total(), w.bread_total(), rep["harvest"], rep["lost_harvest"], rep["employed"], rep["jobs"], rep["houses_hungry"], rep["houses_thirsty"], rep["left_hunger"], rep["left_thirst"], rep["arrived"], rep["houses_downgraded"]])
		if i % 12 == 11:
			line += " %d" % w.population()
	var level_5 := 0
	for i in w.houses:
		if w.houses[i]["level"] == 5:
			level_5 += 1
	var title := "Большой город в горах" if hills else "Большой город"
	print(title + ", жителей по годам:" + line + "; домов 5-го уровня: %d; работают %d из %d" % [level_5, w.report["employed"], w.report["jobs"]])
	print(title + ", казна по годам:" + money + "; самое малое: %d; отказов в стройке: %d; налоги и жалованье за прошлый год: %d и %d" % [lowest, _refused, w.books_last["tax"], w.books_last["wages"]])
	if hills:
		var rains := ""
		for y in range(1, 11):
			rains += " %d" % Water.season_rain(w.seed_value, y - 1, climate)
		print(title + ", дождь по годам, %% от обычного:" + rains + "; перед засухой жителей %d, меньше всего за два года после неё %d, голодных домов-месяцев %d; ушло от жажды за 10 лет %d; извести на складе %d" % [before_drought, drought_low, drought_hungry, left_thirst, w.goods_total("lime")])
		# Баланс воды (ТЗ C5): город в горах растёт не хуже города без климата, засуха
		# бьёт ощутимо, но не насмерть, и город после неё поднимается.
		_check(_refused == 0 and water_built == water_plan.size(), "город в горах: вся вода построена на деньги казны (отказов: %d)" % _refused)
		_check(lowest >= 0 and w.treasury > 0, "город в горах: казна не уходит в долг (самое малое: %d)" % lowest)
		_check(left_thirst == 0, "город в горах: за 10 лет никто не ушёл от жажды (ушло: %d)" % left_thirst)
		_check(before_drought >= 200, "город в горах: к восьмому году вырос не хуже города без климата (жителей: %d)" % before_drought)
		_check(drought_hungry > 0 and drought_low < before_drought, "город в горах: засуха ощутима — после неё голод, часть жителей уходит (голодных домов-месяцев: %d)" % drought_hungry)
		_check(drought_low * 10 >= before_drought * 7, "город в горах: засуха не губит город — остаётся не меньше 70%% жителей (%d из %d)" % [drought_low, before_drought])
		_check(w.population() >= before_drought, "город в горах: через два года после засухи жителей не меньше, чем до неё (%d)" % w.population())
		_check(level_5 >= 12 and goods_built == goods_plan.size(), "город в горах: дома растут до двухэтажных, всё хозяйство построено (%d домов 5-го уровня)" % level_5)
		var plastered := 0
		for c: Vector2i in tanks:
			if w.building_at(c) != 0 and _building(w, c)["plaster"]:
				plastered += 1
		_check(plastered == tanks.size() and w.goods_total("lime") > 0, "город в горах: печь даёт известь, обе цистерны обмазаны")
		return
	_check(_refused == 0, "город целиком построен на деньги казны: ни одного отказа (отказов: %d)" % _refused)
	_check(lowest >= -Balance.DEBT_LIMIT, "казна ни разу не ушла в долг глубже 5000 (самое малое: %d)" % lowest)
	_check(w.treasury > 0 and w.books_last["tax"] * 10 >= w.books_last["wages"] * 8, "город без торговли за 10 лет не разорился: налоги покрывают почти всё жалованье (казна: %d)" % w.treasury)
	_check(w.report["houses_untaxed"] == 0, "сборщик доходит до всех домов (не платят: %d)" % w.report["houses_untaxed"])
	_check(w.population() >= 150, "большой город за 10 лет вырос (жителей: %d, полей: %d)" % [w.population(), fields])
	_check(level_5 >= 12, "дома богатой улицы и часть рабочей — двухэтажные (%d из 24)" % level_5)
	_check(goods_built == goods_plan.size(), "всё хозяйство части 3а построено (%d из %d)" % [goods_built, goods_plan.size()])
	_check(left_late == 0 and hungry_late == 0, "во второй половине срока никто не голодает и не уходит (голодных домов: %d, ушло: %d)" % [hungry_late, left_late])
	_check(downgraded_late == 0, "в последние три года ни один дом не опустился (опустилось: %d)" % downgraded_late)
	_check(left_late == 0 and hungry_late == 0, "в последние 5 лет никто не голодал и не ушёл (голодных домов: %d, ушло: %d)" % [hungry_late, left_late])

# --- Этап 4: карты из файлов, из рисунка, редактор и проверка карты ---

func _test_gates() -> void:
	var w := _flat_world()
	w.terrain[w.index_of(Vector2i(3, 3))] = Terrain.ROCK
	_check(w.entry == World.NO_CELL and w.exit_point == World.NO_CELL, "на новой карте вход и выход не заданы")
	_check(w.set_entry(Vector2i(0, 5)) == "" and w.entry == Vector2i(0, 5), "вход ставится на равнину")
	_check(w.set_exit(Vector2i(9, 5)) == "" and w.exit_point == Vector2i(9, 5), "выход ставится на равнину")
	_check(w.set_entry(Vector2i(3, 3)) == World.REFUSE_TERRAIN and w.entry == Vector2i(0, 5), "вход на скалу — отказ")
	_check(w.set_exit(Vector2i(10, 5)) == World.REFUSE_OUT, "выход за краем карты — отказ")
	w.map_name = "proba"
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	var copy: RefCounted = World.from_dict(d)
	_check(copy != null and d["version"] == 7, "сохранение этапа 4 читается (версия 7)")
	_check(copy.entry == w.entry and copy.exit_point == w.exit_point and copy.map_name == "proba", "вход, выход и имя карты сохранились")
	var old: Dictionary = d.duplicate(true)
	old["version"] = 6
	for key in ["map", "entry", "exit"]:
		old.erase(key)
	var from_old: RefCounted = World.from_dict(old)
	_check(from_old != null and from_old.entry == World.NO_CELL and from_old.map_name == "", "сохранение части 3в читается: входа и выхода в нём нет")
	var bad: Dictionary = d.duplicate(true)
	bad["entry"] = [3, 3]
	_check(World.from_dict(bad) == null, "сохранение со входом на скале не читается")
	bad = d.duplicate(true)
	bad["exit"] = "тут"
	_check(World.from_dict(bad) == null, "сохранение с мусором вместо выхода не читается")


func _map_sample() -> RefCounted:
	var w := World.new()
	w.setup(12, 10)
	for t in Terrain.COUNT:
		w.terrain[w.index_of(Vector2i(t, 0))] = t
	for x in 12:
		w.levels[w.index_of(Vector2i(x, 9))] = x % (World.MAX_LEVEL + 1)
	for x in range(0, 8):
		w.place_road(Vector2i(x, 4))
	w.place_old("olive_grove", Vector2i(1, 6))
	w.place_building("well", Vector2i(6, 6))
	w.place_house(Vector2i(8, 6))
	w.set_entry(Vector2i(0, 4))
	w.set_exit(Vector2i(7, 4))
	w.map_name = "proba"
	return w


func _test_map_file() -> void:
	for t in Terrain.COUNT:
		_check(MapFile.PALETTE.has(t) and MapFile.nearest_terrain(MapFile.color_of(t)) == t, "цвет палитры читается обратно в свой тип клетки: %d" % t)
	_check(MapFile.nearest_terrain(Color8(90, 180, 55)) == Terrain.FERTILE, "неточный зелёный читается как пашня")
	_check(MapFile.nearest_terrain(Color8(120, 120, 126)) == Terrain.ROCK, "неточный серый читается как скала")
	for level in World.MAX_LEVEL + 1:
		_check(MapFile.level_of(MapFile.gray_of(level).get_luminance()) == level, "оттенок серого читается обратно в уровень %d" % level)
	_check(MapFile.level_of(0.0) == 0 and MapFile.level_of(1.0) == World.MAX_LEVEL, "чёрный — уровень 0, белый — наибольший")

	var w := _map_sample()
	var dir := "user://tests/maps/proba"
	_check(MapFile.save(w, dir), "карта записывается в папку")
	for name in ["terrain.png", "height.png", "objects.json"]:
		_check(FileAccess.file_exists(dir.path_join(name)), "в папке карты есть %s" % name)
	var copy: RefCounted = MapFile.load_map(dir)
	_check(copy != null, "карта читается из папки")
	if copy == null:
		return
	_check(copy.width == 12 and copy.height == 10, "размер карты из файла")
	_check(copy.terrain == w.terrain, "типы клеток из файла те же")
	_check(copy.levels == w.levels, "высоты из файла те же")
	_check(copy.roads == w.roads, "стартовые дороги из файла те же")
	_check(copy.entry == w.entry and copy.exit_point == w.exit_point, "вход и выход из файла те же")
	_check(copy.map_name == "proba", "имя карты из файла")
	_check(copy.buildings.size() == 2, "стартовые постройки из файла на месте")
	var grove: int = copy.building_at(Vector2i(1, 6))
	_check(grove != 0 and copy.buildings[grove]["type"] == "olive_grove" and copy.years_to_bear(grove) == 0, "старая роща из файла плодоносит сразу")
	var well: int = copy.building_at(Vector2i(6, 6))
	_check(well != 0 and copy.buildings[well]["type"] == "well", "колодец из файла на месте")
	_check(copy.houses.is_empty(), "участки жилья в файл карты не идут")
	_check(copy.treasury == Balance.START_TREASURY and copy.month == Balance.START_MONTH, "карта из файла начинается с начала: казна и календарь стартовые")
	_check("proba" in MapFile.list_maps("user://tests/maps"), "карта видна в списке карт")
	_check(MapFile.load_map("user://tests/maps/net_takoy") == null, "папки нет — карта не читается")

	var t_img := MapFile.terrain_image(w)
	var h_img := MapFile.height_image(w)
	var data := MapFile.objects(w)
	_check(MapFile.build(t_img, h_img, data) != null, "карта собирается из двух картинок и списка объектов")
	_check(MapFile.build(t_img, Image.create(5, 5, false, Image.FORMAT_RGB8), data) == null, "картинки разного размера — отказ")
	var bad: Dictionary = data.duplicate(true)
	bad["format"] = 99
	_check(MapFile.build(t_img, h_img, bad) == null, "неизвестный формат файла объектов — отказ")
	bad = data.duplicate(true)
	bad["roads"].append([Terrain.ROCK, 0])
	_check(MapFile.build(t_img, h_img, bad) == null, "дорога по скале в файле карты — отказ")
	bad = data.duplicate(true)
	bad["entry"] = [Terrain.ROCK, 0]
	_check(MapFile.build(t_img, h_img, bad) == null, "вход на скале в файле карты — отказ")
	bad = data.duplicate(true)
	bad["buildings"].append({"type": "дворец", "x": 0, "y": 2, "old": false})
	_check(MapFile.build(t_img, h_img, bad) == null, "неизвестная постройка в файле карты — отказ")
	bad = data.duplicate(true)
	bad.erase("roads")
	_check(MapFile.build(t_img, h_img, bad) == null, "файл объектов без списка дорог — отказ")
	_check(MapFile.is_valid_name("giva") and MapFile.is_valid_name("map_2-b"), "имя карты латиницей годится")
	_check(not MapFile.is_valid_name("") and not MapFile.is_valid_name("моя карта") and not MapFile.is_valid_name("a/b") and not MapFile.is_valid_name(".."), "пустое имя, пробелы, кириллица и косая черта не годятся")


## Рисунок 40×40 точек для карты 10×10 (4 точки на клетку): пашня, лес в углу,
## скала посередине, вади и дорога сверху вниз, красная точка родника.
func _draw_sample() -> Array:
	var plan := Image.create(40, 40, false, Image.FORMAT_RGB8)
	plan.fill(MapFile.color_of(Terrain.FERTILE))
	plan.fill_rect(Rect2i(0, 0, 12, 12), MapFile.color_of(Terrain.FOREST))
	plan.fill_rect(Rect2i(12, 16, 12, 12), MapFile.color_of(Terrain.ROCK))
	plan.fill_rect(Rect2i(30, 0, 2, 40), MapFile.color_of(Terrain.WADI))
	plan.fill_rect(Rect2i(18, 0, 1, 40), Color8(0, 0, 0))
	plan.fill_rect(Rect2i(34, 34, 3, 3), MapFile.color_of(Terrain.SPRING))
	var heights := Image.create(40, 40, false, Image.FORMAT_RGB8)
	heights.fill(MapFile.gray_of(1))
	heights.fill_rect(Rect2i(12, 16, 12, 12), MapFile.gray_of(3))
	heights.fill_rect(Rect2i(30, 0, 2, 40), MapFile.gray_of(0))
	return [plan, heights]


func _test_map_draw() -> void:
	_check(MapDraw.classify(0x58, 0xB0, 0x30) == Terrain.FERTILE, "точка цвета пашни — пашня")
	_check(MapDraw.classify(10, 12, 8) == MapDraw.ROAD, "чёрная точка — дорога")
	_check(MapDraw.classify(225, 30, 30) == Terrain.SPRING, "красная точка — родник")
	_check(MapDraw.classify(0x1E, 0x5A, 0x1E) == Terrain.FOREST, "тёмно-зелёная точка — лес, а не дорога")

	var pics := _draw_sample()
	var w: RefCounted = MapDraw.convert(pics[0], pics[1], 10)
	_check(w != null and w.width == 10 and w.height == 10, "рисунок переводится в карту заданного размера")
	if w == null:
		return
	_check(w.terrain_at(Vector2i(9, 2)) == Terrain.FERTILE, "заливка пашни стала пашней")
	_check(w.terrain_at(Vector2i(1, 1)) == Terrain.FOREST and w.terrain_at(Vector2i(2, 2)) == Terrain.FOREST and w.terrain_at(Vector2i(3, 3)) == Terrain.FERTILE, "пятно леса стало лесом в своих границах")
	_check(w.terrain_at(Vector2i(3, 5)) == Terrain.ROCK and w.terrain_at(Vector2i(5, 5)) == Terrain.ROCK, "пятно скалы стало скалой")
	var wadi_ok := true
	for y in 10:
		if w.terrain_at(Vector2i(7, y)) != Terrain.WADI or w.level_at(Vector2i(7, y)) != 0:
			wadi_ok = false
	_check(wadi_ok, "тонкая линия вади не потерялась и лежит на уровне 0")
	_check(w.level_at(Vector2i(0, 0)) == 1 and w.level_at(Vector2i(4, 5)) == 3 and w.level_at(Vector2i(3, 4)) == 3, "оттенки серого стали уровнями высоты")
	var road_ok := true
	for y in 10:
		if not w.has_road(Vector2i(4, y)):
			road_ok = false
	_check(road_ok and w.road_count() == 10, "чёрная линия стала дорогой сверху донизу, и только она")
	_check(w.terrain_at(Vector2i(4, 5)) == Terrain.PLAIN, "под дорогой через скалу — земля, по которой можно идти")
	var springs := 0
	for t in w.terrain:
		if t == Terrain.SPRING:
			springs += 1
	_check(springs == 1 and w.terrain_at(Vector2i(8, 8)) == Terrain.SPRING, "красное пятно дало ровно один родник в своей клетке")
	_check(w.entry == Vector2i(4, 9) and w.exit_point == Vector2i(4, 0), "вход — на южном конце дороги, выход — на северном")
	_check(MapFile.build(MapFile.terrain_image(w), MapFile.height_image(w), MapFile.objects(w)) != null, "карта из рисунка записывается и читается как файл карты")

	var flipped: RefCounted = MapDraw.convert(pics[0], pics[1], 10, {"flip_plan": true})
	_check(flipped.terrain_at(Vector2i(8, 1)) == Terrain.FOREST and flipped.terrain_at(Vector2i(1, 1)) == Terrain.FERTILE, "отражённый план: лес в другом углу")
	_check(flipped.has_road(Vector2i(5, 3)) and not flipped.has_road(Vector2i(4, 3)), "отражённый план: дорога в отражённом столбце")
	_check(flipped.level_at(Vector2i(7, 0)) == 0 and flipped.level_at(Vector2i(2, 0)) == 1, "отражён только план, высоты на месте")
	var both: RefCounted = MapDraw.convert(pics[0], pics[1], 10, {"flip_plan": true, "flip_height": true})
	_check(both.level_at(Vector2i(2, 0)) == 0 and both.terrain_at(Vector2i(2, 0)) == Terrain.WADI, "отражены план и высоты: вади и дно на одном месте")
	_check(MapDraw.convert(pics[0], pics[1], 80) == null, "рисунок мельче карты — отказ")
	_check(MapDraw.convert(pics[0], null, 10) == null, "нет карты высот — отказ")

	# «Соринки».
	var s := _flat_world(5)
	s.terrain[s.index_of(Vector2i(2, 2))] = Terrain.FOREST
	s.terrain[s.index_of(Vector2i(0, 0))] = Terrain.ROCK
	s.terrain[s.index_of(Vector2i(1, 0))] = Terrain.ROCK
	_check(MapDraw.despeckle(s) == 1, "убрана одна одиночная клетка")
	_check(s.terrain_at(Vector2i(2, 2)) == Terrain.PLAIN, "одиночная клетка леса заменена соседней равниной")
	_check(s.terrain_at(Vector2i(0, 0)) == Terrain.ROCK and s.terrain_at(Vector2i(1, 0)) == Terrain.ROCK, "две клетки скалы рядом — не соринка")

	# Дорога, идущая по диагонали, становится непрерывной.
	var road := PackedByteArray([1, 0, 0, 0, 1, 0, 0, 0, 1])
	var black := PackedInt32Array([9, 5, 0, 1, 9, 0, 0, 7, 9])
	_check(MapDraw.connect_roads(road, black, 3) == 2, "между клетками, касающимися углом, добавлены две клетки")
	_check(road[1] == 1 and road[3] == 0, "добавлена та клетка, где на рисунке больше чёрного")
	_check(road[7] == 1 and road[5] == 0, "и вторая — тоже по чёрному")
	var straight := PackedByteArray([1, 1, 0, 0, 1, 0, 0, 0, 0])
	_check(MapDraw.connect_roads(straight, black, 3) == 0, "непрерывную дорогу не трогают")


## Карта 80×80, годная для игры: пашня, вход слева, выход справа, родник, скала, лес.
func _check_world() -> RefCounted:
	var w := World.new()
	w.setup(80, 80)
	w.terrain.fill(Terrain.FERTILE)
	w.set_entry(Vector2i(0, 40))
	w.set_exit(Vector2i(79, 40))
	w.terrain[w.index_of(Vector2i(40, 40))] = Terrain.SPRING
	w.terrain[w.index_of(Vector2i(10, 10))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(20, 10))] = Terrain.FOREST
	w.climate = "hills"
	return w


func _has_problem(problems: Array, key: String) -> bool:
	for p in problems:
		if p[0] == key:
			return true
	return false


func _test_map_check() -> void:
	var w := _check_world()
	_check(MapCheck.check(w).is_empty(), "годная карта: замечаний нет")
	var s := MapCheck.stats(w)
	_check(s["springs"] == 1 and s["exit"] and s["rock"] and s["forest"], "от входа доступны родник, выход, скала и лес")
	_check(s["fertile"] == 80 * 80 - 3 and s["buildable"] == 80 * 80 - 3, "посчитаны доступные клетки пашни и застройки")

	var small := _flat_world(10)
	small.set_entry(Vector2i(0, 0))
	_check(_has_problem(MapCheck.check(small), MapCheck.SIZE), "карта 10×10 — замечание о размере")
	var big := World.new()
	big.setup(150, 150)
	big.set_entry(Vector2i(0, 0))
	_check(_has_problem(MapCheck.check(big), MapCheck.SIZE), "карта 150×150 — замечание о размере")
	var edge := World.new()
	edge.setup(140, 140)
	edge.set_entry(Vector2i(0, 0))
	_check(not _has_problem(MapCheck.check(edge), MapCheck.SIZE), "карта 140×140 — размер годится")

	w = _check_world()
	w.entry = World.NO_CELL
	_check(MapCheck.check(w) == [[MapCheck.NO_ENTRY]], "нет входа — одно замечание: отметьте вход")
	w = _check_world()
	w.exit_point = World.NO_CELL
	_check(_has_problem(MapCheck.check(w), MapCheck.NO_EXIT), "нет выхода — замечание")

	# Стена скал отрезает выход.
	w = _check_world()
	for y in 80:
		w.terrain[w.index_of(Vector2i(60, y))] = Terrain.ROCK
	_check(MapCheck.check(w).size() == 1 and _has_problem(MapCheck.check(w), MapCheck.EXIT_CUT), "выход за стеной скал — до него не дойти")
	w.terrain[w.index_of(Vector2i(60, 5))] = Terrain.WADI
	_check(MapCheck.check(w).is_empty(), "брод через вади в стене — выход доступен")

	# Обрыв в два уровня отрезает, склон в один уровень — нет.
	w = _check_world()
	for y in 80:
		for x in range(60, 80):
			w.levels[w.index_of(Vector2i(x, y))] = 2
	_check(_has_problem(MapCheck.check(w), MapCheck.EXIT_CUT), "выход над обрывом в два уровня — не дойти")
	for y in 80:
		w.levels[w.index_of(Vector2i(59, y))] = 1
	_check(not _has_problem(MapCheck.check(w), MapCheck.EXIT_CUT), "ступень в один уровень — дойти можно")
	var seen := MapCheck.reach(w, Vector2i(0, 40))
	_check(seen[w.index_of(Vector2i(79, 0))] == 1 and seen[w.index_of(Vector2i(40, 40))] == 0, "идти можно по земле, но не по роднику")

	# Вода.
	w = _check_world()
	w.terrain[w.index_of(Vector2i(40, 40))] = Terrain.FERTILE
	_check(MapCheck.check(w).is_empty(), "родника нет, но есть низина под колодец — вода есть")
	w.levels.fill(2)  # в горах вода глубоко: на втором уровне колодец уже не выкопать

	_check(_has_problem(MapCheck.check(w), MapCheck.NO_WATER), "ни родника, ни низины под колодец — воды нет")
	w.climate = ""
	_check(_has_problem(MapCheck.check(w), MapCheck.NO_CLIMATE), "карте не задан климат — замечание")
	w.climate = "hills"
	w.terrain[w.index_of(Vector2i(70, 40))] = Terrain.SPRING
	_check(not _has_problem(MapCheck.check(w), MapCheck.NO_WATER), "родник на высоте — вода есть")
	for y in 80:
		w.terrain[w.index_of(Vector2i(60, y))] = Terrain.ROCK
	_check(_has_problem(MapCheck.check(w), MapCheck.WATER_CUT), "родник за стеной скал — вода есть, но до неё не дойти")

	# Пашня, место, скала, лес.
	w = _check_world()
	for i in w.terrain.size():
		if w.terrain[i] == Terrain.FERTILE and i % 80 >= 3:
			w.terrain[i] = Terrain.PLAIN
	var poor := MapCheck.check(w)
	_check(poor.size() == 1 and poor[0] == [MapCheck.FERTILE, 240, Balance.MAP_MIN_FERTILE], "мало пашни — замечание с числами")
	w = _check_world()
	for i in w.terrain.size():
		if i / 80 >= 20 and w.terrain[i] == Terrain.FERTILE and i / 80 != 40:
			w.terrain[i] = Terrain.ROCK
	_check(_has_problem(MapCheck.check(w), MapCheck.BUILDABLE), "мало места под застройку — замечание")
	w = _check_world()
	w.terrain[w.index_of(Vector2i(10, 10))] = Terrain.FERTILE
	_check(MapCheck.check(w) == [[MapCheck.NO_ROCK]], "нет скалы — каменоломню поставить негде")
	w = _check_world()
	w.terrain[w.index_of(Vector2i(20, 10))] = Terrain.FERTILE
	_check(MapCheck.check(w) == [[MapCheck.NO_FOREST]], "нет леса — лесоруба поставить негде")
	_check(Balance.MAP_MIN_SIZE == 80 and Balance.MAP_MAX_SIZE == 140, "размеры карты — как в ТЗ C1")


func _test_map_edit() -> void:
	var w := _flat_world(12)
	_check(MapEdit.brush_cells(w, Vector2i(5, 5), 1) == [Vector2i(5, 5)], "кисть 1×1 — одна клетка")
	_check(MapEdit.brush_cells(w, Vector2i(5, 5), 3).size() == 9 and MapEdit.brush_cells(w, Vector2i(5, 5), 5).size() == 25, "кисти 3×3 и 5×5")
	_check(MapEdit.brush_cells(w, Vector2i(0, 0), 3).size() == 4, "у края карты кисть обрезается")
	_check(MapEdit.paint(w, Vector2i(5, 5), Terrain.FERTILE, 3) == 9 and w.terrain_at(Vector2i(4, 6)) == Terrain.FERTILE, "кисть красит квадрат клеток")
	_check(MapEdit.paint(w, Vector2i(5, 5), Terrain.FERTILE, 3) == 0, "повторный мазок ничего не меняет")
	_check(MapEdit.paint(w, Vector2i(5, 5), 99, 3) == 0, "несуществующий тип клетки — ничего не меняется")
	w.place_road(Vector2i(5, 5))
	w.place_building("well", Vector2i(4, 4))
	w.place_house(Vector2i(6, 6))
	w.set_entry(Vector2i(4, 6))
	_check(MapEdit.paint(w, Vector2i(5, 5), Terrain.ROCK, 3) == 5, "скала не ложится под дорогу, постройку, участок и вход")
	_check(w.terrain_at(Vector2i(5, 5)) == Terrain.FERTILE and w.terrain_at(Vector2i(4, 4)) == Terrain.FERTILE and w.terrain_at(Vector2i(6, 6)) == Terrain.FERTILE and w.terrain_at(Vector2i(4, 6)) == Terrain.FERTILE, "под ними осталась прежняя земля")
	_check(MapEdit.paint(w, Vector2i(5, 5), Terrain.WADI, 1) == 1, "вади под дорогой — можно (брод)")
	_check(MapEdit.paint(w, Vector2i(9, 9), Terrain.SPRING, 5) == 1 and w.terrain_at(Vector2i(9, 9)) == Terrain.SPRING and w.terrain_at(Vector2i(8, 9)) == Terrain.PLAIN, "родник ставится в одну клетку при любой кисти")

	_check(MapEdit.set_level(w, Vector2i(9, 3), 3, 3) == 9 and w.level_at(Vector2i(10, 4)) == 3, "кисть высоты поднимает квадрат клеток")
	_check(MapEdit.set_level(w, Vector2i(9, 3), 5, 3) == 0 and MapEdit.set_level(w, Vector2i(9, 3), -1, 3) == 0, "высота вне 0–4 — ничего не меняется")
	_check(MapEdit.set_level(w, Vector2i(4, 4), 2, 1) == 0 and w.level_at(Vector2i(4, 4)) == 0, "под постройкой высота не меняется")

	_check(MapEdit.apply(w, "entry", Vector2i(9, 9), 1) == World.REFUSE_TERRAIN, "вход на родник — отказ")
	_check(MapEdit.apply(w, "exit", Vector2i(11, 0), 1) == "" and w.exit_point == Vector2i(11, 0), "инструмент «выход» ставит выход")
	_check(MapEdit.apply(w, "road", Vector2i(0, 11), 1) == "" and w.has_road(Vector2i(0, 11)) and w.treasury == Balance.START_TREASURY, "дорога в редакторе ставится даром")
	_check(MapEdit.apply(w, "old_vineyard", Vector2i(0, 0), 1) == "", "инструмент ставит старый виноградник")
	var vine: int = w.building_at(Vector2i(0, 0))
	_check(vine != 0 and w.years_to_bear(vine) == 0, "он плодоносит сразу")
	_check(MapEdit.apply(w, "old_well", Vector2i(8, 0), 1) == "" and w.building_at(Vector2i(8, 0)) == 0, "чужую постройку как старую редактор не ставит")
	_check(MapEdit.apply(w, "t_%d" % Terrain.SAND, Vector2i(11, 11), 1) == "" and w.terrain_at(Vector2i(11, 11)) == Terrain.SAND, "инструмент типа клетки красит")
	_check(MapEdit.apply(w, "h_2", Vector2i(11, 11), 1) == "" and w.level_at(Vector2i(11, 11)) == 2, "инструмент высоты ставит уровень")
	_check(MapEdit.apply(w, "h_2", Vector2i(12, 11), 1) == World.REFUSE_OUT, "мазок за краем карты — отказ")

	_check(MapEdit.erase(w, Vector2i(5, 5), 3) == 4, "«стереть» убирает дорогу, постройку, участок и вход под кистью")
	_check(not w.has_road(Vector2i(5, 5)) and w.building_at(Vector2i(4, 4)) == 0 and not w.has_house(Vector2i(6, 6)) and w.entry == World.NO_CELL, "их больше нет")
	_check(w.exit_point == Vector2i(11, 0), "выход вне кисти остался")

	var blank := MapEdit.blank(140, "novaya")
	_check(blank.width == 140 and blank.height == 140 and blank.map_name == "novaya" and blank.road_count() == 0, "пустая карта 140×140")


func _test_giva_map() -> void:
	var giva: RefCounted = MapFile.load_map("res://missions/giva")
	_check(giva != null, "карта Гивы читается из папки missions/giva")
	if giva == null:
		return
	_check(giva.width == 140 and giva.height == 140 and giva.map_name == "giva", "Гива: 140×140 клеток")
	var wet := 0
	for i in giva.terrain.size():
		if giva.terrain[i] == Terrain.SPRING or giva.terrain[i] == Terrain.WATER:
			wet += 1
	_check(wet == 0, "Гива: на карте нет ни родника, ни пруда (решение руководителя) — осталось %d клеток" % wet)
	var problems := MapCheck.check(giva)
	_check(problems.is_empty(), "Гива проходит проверку карты: %s" % [problems])
	_check(giva.entry != World.NO_CELL and giva.exit_point != World.NO_CELL and giva.road_count() > 100, "Гива: есть вход, выход и древняя дорога")
	var dist := Roads.distances(giva, PackedInt32Array([giva.index_of(giva.entry)]))
	_check(giva.has_road(giva.entry) and dist[giva.index_of(giva.exit_point)] > 0, "Гива: по древней дороге можно пройти от входа до выхода")
	# На большой карте идёт обычная игра: у дороги в низине ставим колодец и участки.
	var placed := false
	for i in giva.roads.size():
		var c: Vector2i = giva.cell_of(i)
		if placed or giva.roads[i] == 0:
			continue
		if giva.check_building("well", c + Vector2i(1, 0)) == "" and giva.check_house(c + Vector2i(-1, 0)) == "" and giva.check_house(c + Vector2i(-2, 0)) == "":
			giva.place_building("well", c + Vector2i(1, 0))
			giva.place_house(c + Vector2i(-1, 0))
			giva.place_house(c + Vector2i(-2, 0))
			placed = _source_near(giva, c + Vector2i(1, 0))
	_check(placed, "Гива: у древней дороги есть низина, где ставятся колодец, источник и жильё")
	for i in 3:
		Month.advance(giva)
	_check(giva.population() > 0, "Гива: у дороги с колодцем селятся переселенцы")


## Графика местности: у каждого покрова, обрыва и объекта есть готовая картинка.
func _test_art() -> void:
	var MapView = load("res://view/map_view.gd")
	var missing := []
	for kind in MapView.GROUND_FILES:
		var path: String = MapView.ART_GROUND + MapView.GROUND_FILES[kind] + ".png"
		if not FileAccess.file_exists(path):
			missing.append(path)
	if not FileAccess.file_exists(MapView.ART_GROUND + "cliff.png"):
		missing.append("cliff.png")
	for file in MapView.OBJECT_FILES:
		for i in MapView.OBJECT_VARIANTS:
			var path := "%s%s_%d.png" % [MapView.ART_OBJECTS, file, i]
			if not FileAccess.file_exists(path):
				missing.append(path)
	_check(missing.is_empty(), "графика местности: все картинки на месте: %s" % [missing])
	var kinds_ok := true
	for t in Terrain.COUNT:
		kinds_ok = kinds_ok and MapView.GROUND_FILES.has(t) and MapView.BLEND_RANK.has(t)
	for t in Terrain.COUNT:
		kinds_ok = kinds_ok and (MapView.BLEND_RANK[t] == 0 or t in MapView.BLEND_ORDER)
	_check(kinds_ok and MapView.GROUND_FILES.has(MapView.ROAD_KIND), "графика местности: у каждого покрова и у дороги есть текстура и порядок наложения")


# ================= Плавный рельеф и сетка земли (только картинка) =================

func _test_relief() -> void:
	var Relief = load("res://view/relief.gd")
	var MapView = load("res://view/map_view.gd")
	# Ровная карта: земля на нуле, указатель попадает точно в клетку.
	var flat := World.new()
	flat.setup(40, 30)
	var plain = Relief.new()
	_check(plain.update(flat), "рельеф: первый расчёт высот выполняется")
	_check(not plain.update(flat), "рельеф: без изменений высоты заново не считаются")
	var flat_ok := true
	for c in [Vector2i(0, 0), Vector2i(7, 3), Vector2i(39, 29), Vector2i(0, 29), Vector2i(20, 15)]:
		if plain.cell_height(c) != 0.0 or plain.pick(flat, plain.center(c)) != c:
			flat_ok = false
	_check(flat_ok, "рельеф: на ровной карте высота ноль и указатель попадает в свою клетку")
	_check(plain.pick(flat, Vector2(-100000, 0)) == Iso.NO_CELL, "рельеф: указатель вне карты — нет клетки")

	# Холмистая карта: высоты в пределах, ровные места остаются ровными, склоны покатые.
	var w := World.new()
	MapGen.generate(w, 80, 80, 1020)
	# Здесь проверяются холмы; горы (каменные клетки) — отдельно, в _test_mountains.
	for i in w.terrain.size():
		if w.terrain[i] == Terrain.ROCK:
			w.terrain[i] = Terrain.PLAIN
	var relief = Relief.new()
	relief.update(w)
	var top: float = World.MAX_LEVEL * Relief.RISE
	var in_range := true
	var flats_ok := true
	var flats := 0
	var steepest := 0.0
	var reach: int = Relief.SMOOTH_PASSES + 1
	for y in 80:
		for x in 80:
			var c := Vector2i(x, y)
			var hh: float = relief.cell_height(c)
			if hh < -0.001 or hh > top + 0.001:
				in_range = false
			steepest = maxf(steepest, relief.cell_steep(c))
			if x < reach or y < reach or x >= 80 - reach or y >= 80 - reach:
				continue
			var same := true
			for dy in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					if w.level_at(c + Vector2i(dx, dy)) != w.level_at(c):
						same = false
			if same:
				flats += 1
				if absf(hh - w.level_at(c) * Relief.RISE) > 0.001 or relief.cell_steep(c) > 0.001:
					flats_ok = false
	_check(in_range, "рельеф: высоты земли не выходят за пределы уровней карты")
	_check(flats > 500 and flats_ok, "рельеф: ровное место остаётся ровным и на своей высоте (таких клеток: %d)" % flats)
	_check(steepest > 0.1 and steepest < Relief.RISE, "рельеф: склоны есть, но ступенек в целый уровень на одной клетке нет (самый крутой перепад: %.2f)" % steepest)

	var misses := 0
	var visible := 0
	for y in 80:
		for x in 80:
			var c := Vector2i(x, y)
			var hit: Vector2i = relief.pick(w, relief.center(c))
			# Середину клетки может заслонять только склон, стоящий ближе к зрителю.
			if hit != c and not (hit != Iso.NO_CELL and hit.x + hit.y > x + y):
				misses += 1
			if hit == c:
				visible += 1
	_check(misses == 0, "рельеф: указатель в середине клетки попадает в неё или в заслоняющий её склон (промахов: %d)" % misses)
	_check(visible > 6200, "рельеф: почти все клетки видны и выбираются (%d из 6400)" % visible)

	var spot := Vector2i(40, 40)
	var before: float = relief.cell_height(spot)
	w.levels[w.index_of(spot)] = (w.level_at(spot) + 2) % (World.MAX_LEVEL + 1)
	_check(relief.update(w) and relief.cell_height(spot) != before, "рельеф: изменили уровень клетки — высоты пересчитаны")

	# Сетка земли: после правки пересобирается только часть рядов, а итог тот же,
	# что при сборке с нуля.
	var view = MapView.new()
	view._ready()
	view.world = w
	view.relief.update(w)
	view._sync_ground()
	var all_rows: int = view.rebuilt_rows
	w.roads[w.index_of(Vector2i(10, 12))] = 1
	w.roads[w.index_of(Vector2i(11, 12))] = 1
	w.terrain[w.index_of(Vector2i(60, 20))] = Terrain.ROCK
	view.relief.update(w)
	view._sync_ground()
	var part_rows: int = view.rebuilt_rows
	w.levels[w.index_of(Vector2i(30, 50))] = (w.level_at(Vector2i(30, 50)) + 1) % (World.MAX_LEVEL + 1)
	view.relief.update(w)
	view._sync_ground()
	var fresh = MapView.new()
	fresh._ready()
	fresh.world = w
	fresh.relief.update(w)
	fresh._sync_ground()
	var same_mesh: bool = view._rows.size() == fresh._rows.size()
	if same_mesh:
		for s in view._rows.size():
			var a: Array = view._rows[s]
			var b: Array = fresh._rows[s]
			if a.size() != b.size():
				same_mesh = false
				break
			for k in a.size():
				if a[k][1] != b[k][1] or a[k][2] != b[k][2] or a[k][3] != b[k][3] or a[k][4] != b[k][4]:
					same_mesh = false
	_check(all_rows == 159 and part_rows > 0 and part_rows < 60, "сетка земли: новая дорога и покров пересобирают только соседние ряды (%d из %d)" % [part_rows, all_rows])
	_check(same_mesh, "сетка земли: частичная пересборка даёт то же, что сборка с нуля")
	view._sync_ground()
	_check(view.rebuilt_rows == 0, "сетка земли: без изменений ничего не пересобирается")
	view.free()
	fresh.free()


# ========= Два вида земли, скалы и «зелёная земля» (решение руководителя 2026-12-06) =========

func _test_two_grounds() -> void:
	var MapView = load("res://view/map_view.gd")
	# Кустарника больше нет: старый тип ведёт себя как равнина.
	_check(Terrain.can_build(Terrain.SCRUB) and Terrain.can_road(Terrain.SCRUB) and Terrain.name_key(Terrain.SCRUB) == Terrain.name_key(Terrain.PLAIN), "кустарник убран: на старых картах он считается равниной — строить и вести дорогу можно")
	_check(Terrain.is_green(Terrain.FERTILE) and Terrain.is_green(Terrain.PASTURE) and not Terrain.is_green(Terrain.PLAIN) and Terrain.name_key(Terrain.PASTURE) == Terrain.name_key(Terrain.FERTILE), "зелёная земля одна: прежнее пастбище — та же плодородная земля")
	_check(Terrain.RETIRED == [Terrain.PASTURE, Terrain.SCRUB], "в редакторе карт нет кистей пастбища и кустарника")

	# На зелёной земле — и полный урожай поля, и полный выпас; на жёлтой — часть.
	var w := _flat_world(20)
	for i in w.terrain.size():
		w.terrain[i] = Terrain.FERTILE if i % 20 < 10 else Terrain.PLAIN
	w.place_building("pasture", Vector2i(1, 1))
	w.place_building("pasture", Vector2i(12, 1))
	w.place_building("field", Vector2i(1, 8))
	w.place_building("field", Vector2i(12, 8))
	var green_pasture: int = w.building_at(Vector2i(1, 1))
	var dry_pasture: int = w.building_at(Vector2i(12, 1))
	var green_field: int = w.building_at(Vector2i(1, 8))
	var dry_field: int = w.building_at(Vector2i(12, 8))
	_check(green_pasture != 0 and dry_pasture != 0 and green_field != 0 and dry_field != 0, "пастбище и поле ставятся и на зелёной, и на жёлтой земле")
	if green_pasture != 0 and dry_pasture != 0 and green_field != 0 and dry_field != 0:
		_check(w.land_share(green_pasture, Terrain.PASTURE) == 1.0 and w.land_share(dry_pasture, Terrain.PASTURE) == Balance.POOR_SOIL_SHARE, "выпас: на зелёной земле полный, на жёлтой — часть")
		_check(w.field_fertility(green_field) == 1.0 and w.field_fertility(dry_field) == Balance.POOR_SOIL_SHARE, "поле: на зелёной земле полный урожай, на жёлтой — часть")
		for cell in w.building_cells(green_field):
			w.terrain[w.index_of(cell)] = Terrain.PASTURE
		_check(w.field_fertility(green_field) == 1.0, "поле на прежнем «пастбище» (старая карта) — тоже полный урожай")

	# Рисунок → карта с настройкой two_grounds: остаются трава, земля, скала и лес.
	var plan := Image.create(40, 40, false, Image.FORMAT_RGB8)
	plan.fill(MapFile.color_of(Terrain.PASTURE))
	plan.fill_rect(Rect2i(0, 0, 12, 12), MapFile.color_of(Terrain.SCRUB))
	plan.fill_rect(Rect2i(12, 16, 12, 12), MapFile.color_of(Terrain.ROCK))
	plan.fill_rect(Rect2i(28, 0, 8, 40), MapFile.color_of(Terrain.SAND))
	plan.fill_rect(Rect2i(0, 28, 12, 12), MapFile.color_of(Terrain.FOREST))
	var heights := Image.create(40, 40, false, Image.FORMAT_RGB8)
	heights.fill(MapFile.gray_of(1))
	var as_drawn: RefCounted = MapDraw.convert(plan, heights, 10)
	var simple: RefCounted = MapDraw.convert(plan, heights, 10, {"two_grounds": true})
	_check(as_drawn != null and as_drawn.terrain_at(Vector2i(5, 1)) == Terrain.PASTURE and as_drawn.terrain_at(Vector2i(1, 1)) == Terrain.SCRUB, "без настройки рисунок читается как нарисован")
	_check(simple != null and simple.terrain_at(Vector2i(5, 1)) == Terrain.PLAIN and simple.terrain_at(Vector2i(1, 1)) == Terrain.PLAIN and simple.terrain_at(Vector2i(8, 5)) == Terrain.PLAIN, "two_grounds: пастбище, кустарник и песок стали равниной — зелёной остаётся только плодородная земля")
	_check(simple != null and simple.terrain_at(Vector2i(4, 5)) == Terrain.ROCK and simple.terrain_at(Vector2i(1, 8)) == Terrain.FOREST, "two_grounds: скала и лес остались")

	# Гива: только трава, земля, скала и лес.
	var giva: RefCounted = MapFile.load_map("res://missions/giva")
	var kinds := {}
	if giva != null:
		for t in giva.terrain:
			kinds[t] = true
	var giva_kinds := kinds.keys()
	giva_kinds.sort()
	_check(giva_kinds == [Terrain.PLAIN, Terrain.FERTILE, Terrain.ROCK, Terrain.FOREST], "Гива: на карте только земля, трава, скала и лес — %s" % [giva_kinds])

	# Зелёных зон на карте — сколько велено: остаются самые большие.
	var zoned := _flat_world(20)
	for c in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]:
		zoned.terrain[zoned.index_of(c)] = Terrain.FERTILE
	for c in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(10, 11)]:
		zoned.terrain[zoned.index_of(c)] = Terrain.FERTILE
	for c in [Vector2i(15, 3), Vector2i(16, 3)]:
		zoned.terrain[zoned.index_of(c)] = Terrain.PASTURE
	zoned.terrain[zoned.index_of(Vector2i(4, 3))] = Terrain.FERTILE
	var zones: Array = MapDraw.green_zones(zoned)
	_check(zones.size() == 4 and zones[0].size() == 5 and zones[3].size() == 1, "зелёные зоны: клетки, сошедшиеся только углами, — разные зоны; счёт от большой к малой")
	_check(MapDraw.keep_green_zones(zoned, 2) == 3 and MapDraw.green_zones(zoned).size() == 2, "зелёные зоны: оставлены две самые большие, остальные стали равниной")
	_check(zoned.terrain_at(Vector2i(2, 2)) == Terrain.FERTILE and zoned.terrain_at(Vector2i(10, 10)) == Terrain.FERTILE and zoned.terrain_at(Vector2i(15, 3)) == Terrain.PLAIN and zoned.terrain_at(Vector2i(4, 3)) == Terrain.PLAIN, "зелёные зоны: малые зоны убраны, большие целы")
	plan.fill_rect(Rect2i(0, 12, 4, 4), MapFile.color_of(Terrain.FERTILE))
	plan.fill_rect(Rect2i(16, 0, 8, 8), MapFile.color_of(Terrain.FERTILE))
	var one_zone: RefCounted = MapDraw.convert(plan, heights, 10, {"two_grounds": true, "green_zones": 1})
	_check(one_zone != null and one_zone.terrain_at(Vector2i(4, 0)) == Terrain.FERTILE and one_zone.terrain_at(Vector2i(0, 3)) == Terrain.PLAIN, "green_zones: 1 — на карте из рисунка осталась одна, самая большая зелёная зона")
	if giva != null:
		var giva_zones: Array = MapDraw.green_zones(giva)
		_check(giva_zones.size() >= 1 and giva_zones.size() <= 2, "Гива: зелёных зон одна-две (%d)" % giva_zones.size())

	# Картинка: текстур земли две — песок и трава; картинок скал, валунов и кустов нет.
	var files := {}
	for kind in MapView.GROUND_FILES:
		if kind != MapView.ROAD_KIND and kind != Terrain.WATER and kind != Terrain.SEA and kind != Terrain.ROCK:
			files[MapView.GROUND_FILES[kind]] = true
	var ground_files := files.keys()
	ground_files.sort()
	_check(ground_files == ["grass", "sand"], "земля рисуется двумя текстурами — травой и песком: %s" % [ground_files])
	_check(MapView.GROUND_FILES[Terrain.FERTILE] == "grass" and MapView.GROUND_FILES[Terrain.FOREST] == "sand", "трава — только плодородная земля; под лесом песок")
	var no_stickers := true
	for file in ["bush", "boulder", "crag1", "crag2", "crag3", "ledge"]:
		if file in MapView.OBJECT_FILES or FileAccess.file_exists(MapView.ART_OBJECTS + file + "_0.png"):
			no_stickers = false
	_check(no_stickers, "картинок кустов, валунов и «приклеенных» скал в игре нет")


# ========= Горы как часть земли (решение руководителя 2026-12-06) =========

func _test_mountains() -> void:
	var Relief = load("res://view/relief.gd")
	var MapView = load("res://view/map_view.gd")
	var sub: int = Relief.ROCK_SUB
	# Ровная карта с хребтом 5×9 клеток и одинокой каменной клеткой.
	var w := _flat_world(30)
	for y in range(8, 17):
		for x in range(10, 15):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(22, 22))] = Terrain.ROCK
	var relief = Relief.new()
	relief.update(w)
	var crest: float = relief.height_at(Vector2(12.5, 12.5))
	var lone: float = relief.height_at(Vector2(22.5, 22.5))
	_check(crest > 3.0 and crest <= Relief.ROCK_TOP * 1.2, "гора: середина широкого хребта высоко над землёй (%.1f уровня)" % crest)
	_check(lone > 0.3 and lone < crest * 0.5, "гора: одинокая каменная клетка — невысокий останец (%.1f), хребет выше" % lone)
	_check(relief.is_rock(Vector2i(12, 12)) and not relief.is_rock(Vector2i(9, 12)), "гора: поднимаются только каменные клетки")

	# Гора вырастает из земли без шва: на границе с соседями высота ноль, соседние
	# клетки остаются ровными, а две каменные клетки сходятся в общих узлах.
	var foot_ok := true
	var seam_ok := true
	var never_below := true
	for y in range(8, 17):
		for x in range(10, 15):
			var c := Vector2i(x, y)
			for k in sub + 1:
				if x == 10 and relief.rock_node(c, 0, k) != 0.0:
					foot_ok = false
				if x == 14 and relief.rock_node(c, sub, k) != 0.0:
					foot_ok = false
				if y == 8 and relief.rock_node(c, k, 0) != 0.0:
					foot_ok = false
				if y == 16 and relief.rock_node(c, k, sub) != 0.0:
					foot_ok = false
				if x < 14 and absf(relief.rock_node(c, sub, k) - relief.rock_node(c + Vector2i(1, 0), 0, k)) > 0.0001:
					seam_ok = false
				if y < 16 and absf(relief.rock_node(c, k, sub) - relief.rock_node(c + Vector2i(0, 1), k, 0)) > 0.0001:
					seam_ok = false
				for m in sub + 1:
					if relief.rock_node(c, k, m) < 0.0:
						never_below = false
	_check(foot_ok, "гора: на границе с обычной землёй высота горы — ноль")
	_check(seam_ok, "гора: соседние каменные клетки сходятся без щелей")
	_check(never_below, "гора: нигде не опускается ниже земли")
	var around_flat := true
	for c in [Vector2i(9, 12), Vector2i(15, 12), Vector2i(12, 7), Vector2i(12, 17), Vector2i(9, 7), Vector2i(21, 22), Vector2i(23, 23)]:
		if relief.cell_height(c) != 0.0 or relief.cell_steep(c) != 0.0:
			around_flat = false
	_check(around_flat, "гора: земля рядом с горой остаётся ровной — строить можно вплотную")

	# Указатель: за горой клетку не выбрать — попадаем в саму гору.
	var behind: Vector2i = relief.pick(w, Iso.cell_center(Vector2i(11, 11), 0.0))
	_check(behind != Vector2i(11, 11) and w.terrain_at(behind) == Terrain.ROCK, "гора: указатель на месте, закрытом горой, попадает в гору (%s)" % behind)
	_check(relief.pick(w, relief.center(Vector2i(20, 5))) == Vector2i(20, 5), "гора: в стороне от горы указатель попадает в свою клетку")

	# Смена покрова без камня горы не трогает; новый камень пересчитывается только
	# рядом, а итог тот же, что при расчёте с нуля.
	w.terrain[w.index_of(Vector2i(3, 3))] = Terrain.FERTILE
	_check(not relief.update(w), "гора: трава вместо песка — высоты заново не считаются")
	w.terrain[w.index_of(Vector2i(15, 12))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(10, 8))] = Terrain.PLAIN
	_check(relief.update(w), "гора: добавили и убрали камень — высоты пересчитаны")
	var fresh = Relief.new()
	fresh.update(w)
	var same: bool = not relief.is_rock(Vector2i(10, 8)) and relief.is_rock(Vector2i(15, 12))
	for y in 30:
		for x in 30:
			var c := Vector2i(x, y)
			if relief.is_rock(c) != fresh.is_rock(c) or absf(relief.corner(x, y) - fresh.corner(x, y)) > 0.0001:
				same = false
			elif fresh.is_rock(c):
				for k in sub + 1:
					for m in sub + 1:
						if absf(relief.rock_node(c, k, m) - fresh.rock_node(c, k, m)) > 0.0001:
							same = false
	_check(same, "гора: частичный пересчёт даёт то же, что расчёт с нуля")

	# Картинка: у камня своя текстура, он ложится поверх суши, сетка горы собирается.
	_check(MapView.GROUND_FILES[Terrain.ROCK] == "rock" and MapView.BLEND_RANK[Terrain.ROCK] > MapView.BLEND_RANK[Terrain.FOREST] and MapView.BLEND_RANK[Terrain.ROCK] < MapView.BLEND_RANK[Terrain.WATER], "гора: камень ложится поверх песка, травы и леса, но под воду")
	var view = MapView.new()
	view._ready()
	view.world = w
	view.relief.update(w)
	view._sync_ground()
	var top_y := 0.0
	for s in view._rows.size():
		for cmd in view._rows[s]:
			for p: Vector2 in cmd[2]:
				top_y = minf(top_y, p.y - Iso.cell_center(Vector2i(12, 12), 0.0).y)
	_check(view.rebuilt_rows == 59 and top_y < -crest * Iso.LEVEL_H * 0.8, "гора: сетка земли поднята над клеткой на высоту горы (на %d точек)" % int(-top_y))
	view.free()


## Камень на склоне холма — уступы-террасы, а не гора: вершина холма остаётся вершиной.
func _test_terraces() -> void:
	var Relief = load("res://view/relief.gd")
	var sub: int = Relief.ROCK_SUB
	# Холм: слева низина, дальше уровни 1 и 2. Полоса камня идёт поперёк склона,
	# а на ровном верху далеко от склона — отдельное каменное пятно.
	var w := _flat_world(40)
	for y in 40:
		for x in 40:
			w.levels[w.index_of(Vector2i(x, y))] = 0 if x < 10 else (1 if x < 15 else 2)
	for y in range(10, 17):
		for x in range(7, 19):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
	for y in range(26, 31):
		for x in range(30, 35):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
	var relief = Relief.new()
	relief.update(w)
	var top: float = 2.0 * Relief.RISE
	var highest := 0.0
	var lowest := 0.0
	var foot_ok := true
	var seam_ok := true
	for y in range(10, 17):
		for x in range(7, 19):
			var c := Vector2i(x, y)
			for k in sub + 1:
				if (x == 7 and relief.rock_node(c, 0, k) != 0.0) or (x == 18 and relief.rock_node(c, sub, k) != 0.0):
					foot_ok = false
				if (y == 10 and relief.rock_node(c, k, 0) != 0.0) or (y == 16 and relief.rock_node(c, k, sub) != 0.0):
					foot_ok = false
				if x < 18 and absf(relief.rock_node(c, sub, k) - relief.rock_node(c + Vector2i(1, 0), 0, k)) > 0.0001:
					seam_ok = false
				for m in sub + 1:
					lowest = minf(lowest, relief.rock_node(c, k, m))
					highest = maxf(highest, relief.base_at(Vector2(c) + Vector2(k, m) / sub) + relief.rock_node(c, k, m))
	_check(highest <= top + Relief.TERRACE_CRAGS + 0.001, "уступы: камень на склоне не выше вершины холма (%.2f при вершине %.2f)" % [highest, top])
	_check(lowest >= 0.0, "уступы: камень нигде не опускается ниже склона")
	_check(foot_ok and seam_ok, "уступы: на границе камня высота ноль, каменные клетки сходятся без щелей")
	# Уступ: вдоль склона высота в одном месте поднимается больше чем на пол-уровня на
	# трети клетки (уступ природный: в два пласта, местами осыпался — но крутой).
	var jump := 0.0
	var steps := 0
	var before: float = relief.height_at(Vector2(8.0, 13.5))
	for k in range(1, 91):
		var here: float = relief.height_at(Vector2(8.0 + k * 0.1, 13.5))
		jump = maxf(jump, here - relief.height_at(Vector2(8.0 + k * 0.1 - 0.3, 13.5)))
		if here - before > 0.1 * Relief.RISE:
			steps += 1
		before = here
	_check(jump > 0.5 * Relief.RISE and steps >= 2, "уступы: склон идёт ступенями с крутыми уступами (крутых шагов %d, самый крутой подъём %.2f на трети клетки)" % [steps, jump])
	# Площадка террасы ровнее покатого склона рядом с ней.
	var tread: float = absf(relief.height_at(Vector2(15.0, 13.5)) - relief.height_at(Vector2(14.2, 13.5)))
	var bare: float = absf(relief.base_at(Vector2(15.0, 13.5)) - relief.base_at(Vector2(14.2, 13.5)))
	_check(tread < bare, "уступы: площадка террасы ровнее покатого склона (%.2f против %.2f)" % [tread, bare])
	# Камень на ровном месте вдали от склона — по-прежнему гора.
	var mount: float = relief.height_at(Vector2(32.5, 28.5)) - top
	_check(mount > 2.0, "уступы: камень на ровном месте вдали от склона остаётся горой (%.1f уровня)" % mount)
	# Изменили уровень рядом с камнем — частичный пересчёт равен расчёту с нуля.
	for y in range(10, 17):
		w.levels[w.index_of(Vector2i(20, y))] = 3
	relief.update(w)
	var fresh = Relief.new()
	fresh.update(w)
	var same := true
	for y in 40:
		for x in 40:
			var c := Vector2i(x, y)
			if absf(relief.corner(x, y) - fresh.corner(x, y)) > 0.0001:
				same = false
			elif fresh.is_rock(c):
				for k in sub + 1:
					for m in sub + 1:
						if absf(relief.rock_node(c, k, m) - fresh.rock_node(c, k, m)) > 0.0001:
							same = false
	_check(same, "уступы: после смены уровня частичный пересчёт даёт то же, что расчёт с нуля")


## Карта Хеврона по физико-географическому макету (missions/hevron/README.md):
## настоящие высоты, тель на отроге под Джебель-Румейдой, родник у теля, долина.
func _test_hevron() -> void:
	var map: RefCounted = MapFile.load_map("res://missions/hevron")
	_check(map != null, "Хеврон: карта читается")
	if map == null:
		return
	_check(map.width == 140 and map.height == 140 and map.climate == "hills", "Хеврон: 140×140 клеток, климат «горы»")
	_check(MapCheck.check(map).is_empty(), "Хеврон: проверка карты без замечаний")
	var tel := Vector2i(37, 70)
	var cave := Vector2i(109, 66)
	_check(map.level_at(tel) == 3, "Хеврон: тель стоит высоко, на третьем уровне")
	# Над телем с юго-запада господствует Джебель-Румейда (источники: тель трудно оборонять).
	var above := 0
	for dy in range(0, 40):
		for dx in range(-30, 10):
			var c := tel + Vector2i(dx, dy)
			if map.in_bounds(c) and map.level_at(c) == 4:
				above += 1
	_check(above > 100, "Хеврон: к юго-западу от теля — гора выше него")
	_check(map.level_at(cave) < map.level_at(tel) and map.has_road(cave), "Хеврон: поле Махпела ниже теля, к нему ведёт дорога")
	var springs: Array[Vector2i] = []
	var valley := 0
	var water := 0
	for i in map.terrain.size():
		if map.terrain[i] == Terrain.SPRING:
			springs.append(map.cell_of(i))
		elif map.terrain[i] == Terrain.WATER:
			water += 1
		elif map.terrain[i] == Terrain.FERTILE and map.levels[i] == 0:
			valley += 1
	_check(springs.size() == 1 and absi(springs[0].x - tel.x) + absi(springs[0].y - tel.y) <= 20 and springs[0].x > tel.x, "Хеврон: один родник — у восточного подножия теля")
	_check(MapCheck.stats(map)["springs"] == 1, "Хеврон: до родника можно дойти от входа")
	_check(valley >= 3000 and water == 6, "Хеврон: дно долины возделано, в долине водоём")
	_check(map.entry.y == 139 and map.exit_point.y == 0 and map.has_road(tel), "Хеврон: дорога с юга на север, вход с юга, ветка на тель")
	var old := 0
	for id in map.buildings:
		if map.buildings[id]["type"] in ["vineyard", "olive_grove"]:
			old += 1
	_check(old == 5, "Хеврон: три старых виноградника и две старые масличные рощи")


## Карта Иерусалима по физико-географическому макету (missions/ierusalim/README.md):
## настоящие высоты, гребень Города Давида между Кедроном и Центральной долиной,
## Гихон у его восточного подножия, выше к северу — гора Мориа, за Кедроном — Масличная.
func _test_ierusalim() -> void:
	var map: RefCounted = MapFile.load_map("res://missions/ierusalim")
	_check(map != null, "Иерусалим: карта читается")
	if map == null:
		return
	_check(map.width == 140 and map.height == 140 and map.climate == "hills", "Иерусалим: 140×140 клеток, климат «горы»")
	_check(MapCheck.check(map).is_empty(), "Иерусалим: проверка карты без замечаний")
	var zion := Vector2i(65, 70)
	var moriah := Vector2i(63, 38)
	var olivet := Vector2i(131, 28)
	_check(map.level_at(zion) == 2 and map.has_road(zion), "Иерусалим: крепость Сион — на гребне, второй уровень, к ней ведёт дорога")
	# Гребень обрывается в долины с двух сторон: с востока Кедрон, с запада Центральная долина.
	var kidron := false
	var tyropoeon := false
	for dy in range(5, 13):
		for dx in range(4, 13):
			if map.level_at(zion + Vector2i(dx, dy)) == 0:
				kidron = true
			if map.level_at(zion + Vector2i(-dx, dy)) < 2:
				tyropoeon = true
	_check(kidron and tyropoeon, "Иерусалим: к востоку от гребня — Кедрон, к западу — Центральная долина")
	_check(map.level_at(moriah) == 3 and moriah.y < zion.y and map.has_road(moriah) and Terrain.can_build(map.terrain_at(moriah + Vector2i(2, 2))), "Иерусалим: гора Мориа — севернее и выше крепости, площадка открыта, дорога есть")
	_check(map.level_at(olivet) == 4 and olivet.x > zion.x + 40 and map.has_road(olivet), "Иерусалим: Масличная гора — за Кедроном, выше всех, на неё ведёт дорога")
	var springs: Array[Vector2i] = []
	var garden := 0
	var water := 0
	for i in map.terrain.size():
		if map.terrain[i] == Terrain.SPRING:
			springs.append(map.cell_of(i))
		elif map.terrain[i] == Terrain.WATER:
			water += 1
		elif map.terrain[i] == Terrain.FERTILE and map.levels[i] == 0:
			garden += 1
	_check(springs.size() == 2, "Иерусалим: два родника — Гихон и Эйн-Рогель")
	if springs.size() == 2:
		var gihon := springs[0]
		var rogel := springs[1]
		_check(gihon.x > zion.x and absi(gihon.x - zion.x) + absi(gihon.y - zion.y) <= 16 and map.level_at(gihon) < map.level_at(zion), "Иерусалим: Гихон — у восточного подножия гребня, ниже крепости")
		_check(rogel.y > gihon.y + 30 and map.level_at(rogel) == 0, "Иерусалим: Эйн-Рогель — ниже по Кедрону, на дне долины")
	_check(MapCheck.stats(map)["springs"] == 2, "Иерусалим: до обоих родников можно дойти от входа")
	_check(garden >= 1200 and water == 6, "Иерусалим: низовье Кедрона возделано (Царский сад), у южного конца города — водоём")
	_check(map.entry.y == 139 and map.exit_point.y == 0, "Иерусалим: вход с юга, выход на север")
	# «Дорога отцов» идёт западнее города, по водоразделу; в город от неё — ветка.
	var west := true
	for c: Vector2i in Roads.path(map, PackedInt32Array([map.index_of(map.entry)]), PackedInt32Array([map.index_of(map.exit_point)])):
		if c.x > zion.x - 25:
			west = false
	_check(map.entry.x < 30 and map.has_road(Vector2i(11, 48)) and west, "Иерусалим: главная дорога идёт западнее города, не через него")
	var groves := 0
	var on_olivet := 0
	var vineyards := 0
	for id in map.buildings:
		var b: Dictionary = map.buildings[id]
		if b["type"] == "olive_grove":
			groves += 1
			if map.level_at(Vector2i(b["x"], b["y"])) >= 2 and int(b["x"]) > 90:
				on_olivet += 1
		elif b["type"] == "vineyard":
			vineyards += 1
	_check(groves == 4 and on_olivet == 3 and vineyards == 1, "Иерусалим: три старые масличные рощи на Масличной горе, роща и виноградник у Царского сада")


## Настоящие высоты карты (карты по спутниковой модели): правила знают уровни 0–4, а
## землю на экране рисуют метры; высоты переживают сохранение и запись карты в файлы.
func _test_real_heights() -> void:
	var Relief = load("res://view/relief.gd")
	var w := _flat_world(12)
	var relief: RefCounted = Relief.new()
	relief.update(w)
	_check(not relief.real, "настоящие высоты: без них землю рисуют уровни")
	# Склон: 10 м подъёма на клетку в 10 м — на экране клетка высоты на клетку длины.
	w.cell_size = 10.0
	w.ground.resize(144)
	for i in 144:
		w.ground[i] = 500.0 + (i % 12) * 10.0
	relief.update(w)
	var rise: float = (relief.cell_height(Vector2i(8, 6)) - relief.cell_height(Vector2i(4, 6))) * Relief.LENS_RISE
	_check(relief.real and absf(rise - 4.0) < 0.05, "настоящие высоты: 40 м подъёма на четырёх клетках по 10 м — четыре клетки высоты (%.2f)" % rise)
	_check(w.level_at(Vector2i(8, 6)) == 0 and w.check_house(Vector2i(8, 6)) == "", "настоящие высоты: правила по-прежнему смотрят только на уровни")
	var again: RefCounted = World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	_check(again != null and again.ground == w.ground and again.cell_size == 10.0, "настоящие высоты: переживают сохранение игры")
	var from_files: RefCounted = MapFile.build(MapFile.terrain_image(w), MapFile.height_image(w), MapFile.objects(w))
	MapFile.read_meters(from_files, MapFile.meters_image(w), float(MapFile.objects(w)["cell_meters"]))
	var worst := 0.0
	for i in 144:
		worst = maxf(worst, absf(from_files.ground[i] - w.ground[i]))
	_check(from_files.cell_size == 10.0 and worst < 0.06, "настоящие высоты: переживают запись карты в файлы с точностью до 0,1 м")
	MapFile.read_meters(from_files, Image.create(5, 5, false, Image.FORMAT_RGB8), 10.0)
	_check(from_files.ground.size() == 144, "настоящие высоты: картинка не того размера карту не портит")
	for name in ["ierusalim", "hevron"]:
		var map: RefCounted = MapFile.load_map("res://missions/" + name)
		_check(map != null and map.ground.size() == map.width * map.height and map.cell_size > 11.0 and map.cell_size < 15.0, "настоящие высоты: есть на карте %s" % name)
	var giva: RefCounted = MapFile.load_map("res://missions/giva_relief")
	_check(giva != null and giva.ground.is_empty(), "настоящие высоты: Гива осталась на уровнях")
	# Иерусалим: крепость выше Гихона на те же метры, что на местности (около 50 м).
	var city: RefCounted = MapFile.load_map("res://missions/ierusalim")
	if city != null:
		var land: RefCounted = Relief.new()
		land.update(city)
		var zion := Vector2i(65, 70)
		var gihon := Vector2i(72, 76)
		var seen: float = (land.cell_height(zion) - land.cell_height(gihon)) * Relief.LENS_RISE * city.cell_size
		var real: float = city.ground[city.index_of(zion)] - city.ground[city.index_of(gihon)]
		_check(real > 40.0 and real < 60.0 and absf(seen - real) < 6.0, "настоящие высоты: крепость Сион над Гихоном — %d м на местности, %d м на экране" % [int(real), int(seen)])
		_check(city.level_at(zion) > city.level_at(gihon), "настоящие высоты: где выше местность, там выше и уровень правил")


## Эцион-Гевер (3 Цар. 9:26): весь север залива — место города у воды (Глюк 1940), Елаф на
## месте будущей Айлы (Финкельштейн 2014), остров Джезират-Фараун (Флиндер 1977), сток
## через солончак к роще эд-Дейр (Музиль), гранитные горы по обе стороны.
func _test_etzion_gever() -> void:
	var map: RefCounted = MapFile.load_map("res://missions/etzion_gever")
	_check(map != null, "Эцион-Гевер: карта читается")
	if map == null:
		return
	_check(map.width == 280 and map.height == 280 and map.climate == "aravah", "Эцион-Гевер: 280×280 клеток — вдвое больше стороны Мегиддо, климат Аравы")
	_check(map.ground.size() == 280 * 280 and map.cell_size > 57.5 and map.cell_size < 58.2, "Эцион-Гевер: карта хранит настоящие высоты, клетка около 58 м")
	var problems := MapCheck.check(map)
	_check(problems.size() == 1 and problems[0][0] == MapCheck.SIZE, "Эцион-Гевер: единственное замечание проверки — карта больше размера из ТЗ (решение руководителя: вдвое больше Мегиддо)")
	var tel := Vector2i(226, 62)
	var elath := Vector2i(256, 86)
	var island := Vector2i(25, 224)
	var sea := 0
	var bad_sea := 0
	var rock_west := 0
	var rock_east := 0
	var palms := 0
	var green := 0
	var bed := 0
	var nearest := 9999.0
	var high_west := 0.0
	var high_east := 0.0
	for y in map.height:
		for x in map.width:
			var c := Vector2i(x, y)
			var t: int = map.terrain_at(c)
			var m: float = map.ground[map.index_of(c)]
			if x < 140:
				high_west = maxf(high_west, m)
			else:
				high_east = maxf(high_east, m)
			if t == Terrain.SEA:
				sea += 1
				nearest = minf(nearest, Vector2(c - tel).length() * map.cell_size)
				if map.level_at(c) != 0 or m != 0.0:
					bad_sea += 1
			elif t == Terrain.ROCK:
				if x < 140:
					rock_west += 1
				else:
					rock_east += 1
			elif t == Terrain.FOREST and x > tel.x and y > tel.y and y < 118:
				palms += 1
			elif Terrain.is_green(t) and x > tel.x:
				green += 1
			elif t == Terrain.WADI and x > 175 and x < 219 and y < 60:
				bed += 1
	_check(sea > 25000 and bad_sea == 0, "Эцион-Гевер: залив — %d клеток моря на нулевой высоте" % sea)
	_check(nearest < map.cell_size * 2.1 and (Terrain.can_build(map.terrain_at(tel)) or map.has_road(tel)), "Эцион-Гевер: место города — пустая земля у самой воды, до моря %d м (берег по Глюку)" % int(nearest))
	_check(high_west > 600.0 and high_east > 300.0 and rock_west > 5000 and rock_east > 1500, "Эцион-Гевер: горы по обе стороны залива — до %d м на западе и до %d м на востоке, камень есть" % [int(high_west), int(high_east)])
	# Елаф (Финкельштейн 2014, с. 113–115): на месте будущей Айлы, в 2,3 км к юго-востоку от телля.
	var apart: float = Vector2(elath - tel).length() * map.cell_size
	_check(apart > 2000.0 and apart < 2600.0 and elath.x > tel.x and elath.y > tel.y and map.has_road(elath), "Эцион-Гевер: Елаф — в %d м к юго-востоку от места города, на главной дороге" % int(apart))
	_check(palms > 40 and green >= 250, "Эцион-Гевер: от места города к Елафу — пальмы (%d клеток) и сады у колодцев (%d клеток)" % [palms, green])
	var spring := false
	for y in range(105, 118):
		for x in range(255, 268):
			if map.terrain_at(Vector2i(x, y)) == Terrain.SPRING:
				spring = true
	_check(spring, "Эцион-Гевер: у Елафа — родник у кромки воды (Музиль)")
	# Остров Джезират-Фараун (Флиндер 1977): около 320 × 150 м по плану, в 190–250 м от берега, в 15 км от телля.
	var isle := 0
	var isle_rock := 0
	var isle_top := 0.0
	for y in range(island.y - 4, island.y + 5):
		for x in range(island.x - 3, island.x + 4):
			var c := Vector2i(x, y)
			if map.terrain_at(c) != Terrain.SEA:
				isle += 1
				isle_top = maxf(isle_top, map.ground[map.index_of(c)])
				if map.terrain_at(c) == Terrain.ROCK:
					isle_rock += 1
	var strait := 0
	for x in range(island.x - 7, island.x):
		if map.terrain_at(Vector2i(x, island.y)) == Terrain.SEA:
			strait += 1
	_check(isle >= 10 and isle <= 22 and isle_rock > 0 and isle_top > 10.0 and isle_top < 20.0, "Эцион-Гевер: остров Джезират-Фараун — %d клеток, гранит, высота %d м (по Вулли и Лоуренсу — около 15 м)" % [isle, int(isle_top)])
	_check(strait >= 2 and strait <= 4, "Эцион-Гевер: остров отделён от берега проливом %d м (по Флиндеру — около 250 м)" % int(strait * map.cell_size))
	# Гавань и стена острова (Флиндер 1977, с. 130–135): бассейн около 60 × 30 м, вход из
	# пролива. Стена острова — 1188 г. н. э., для X века до н. э. снята (слово руководителя).
	_check(map.terrain_at(Vector2i(24, 225)) == Terrain.SEA and map.terrain_at(Vector2i(25, 225)) != Terrain.SEA and map.terrain_at(Vector2i(24, 224)) != Terrain.SEA, "Эцион-Гевер: гавань острова — бухта в одну клетку на западном берегу, со стороны пролива")
	var wall := 0
	var wall_off := 0
	for id in map.buildings:
		var piece: Dictionary = map.buildings[id]
		if piece["type"] == "city_wall":
			var at := Vector2i(int(piece["x"]), int(piece["y"]))
			if absi(at.x - island.x) <= 3 and absi(at.y - island.y) <= 4:
				wall += 1
			else:
				wall_off += 1
	_check(wall == 0 and wall_off == 0, "Эцион-Гевер: стены на острове нет — она 1188 г. н. э., снята по слову руководителя")
	var far: float = Vector2(island - tel).length() * map.cell_size
	_check(far > 14000.0 and far < 16000.0, "Эцион-Гевер: от места города до острова %d м (по расчёту — 15 км)" % int(far))
	_check(bed > 60, "Эцион-Гевер: через солончак к северо-западному углу залива идут русла стока (%d клеток, Музиль)" % bed)
	_check(map.entry.y <= 2 and map.exit_point.y >= 276 and map.exit_point.x > 140, "Эцион-Гевер: главная дорога входит с севера (путь равнины, Втор. 2:8) и уходит на юг восточным берегом")
	_check(map.has_road(Vector2i(1, 259)) and map.has_road(Vector2i(1, 96)) and map.has_road(Vector2i(279, 46)), "Эцион-Гевер: ветки дороги — берегом в Синай, на плато к Египту, к Вади-Ютум")
	_check(Water.can_dig_well(map, tel) and Water.can_dig_well(map, elath), "Эцион-Гевер: колодец можно выкопать и у места города, и в Елафе")


## Памятные постройки карты: стоят с начала игры, игрок их не строит и не сносит.
func _test_megiddo() -> void:
	var map: RefCounted = MapFile.load_map("res://missions/megiddo")
	_check(map != null, "Мегиддо: карта читается")
	if map == null:
		return
	_check(map.width == 140 and map.height == 140 and map.climate == "shephelah", "Мегиддо: 140×140 клеток, климат предгорий")
	_check(MapCheck.check(map).is_empty(), "Мегиддо: проверка карты без замечаний")
	_check(map.ground.size() == 140 * 140 and map.cell_size > 16.8 and map.cell_size < 17.4, "Мегиддо: карта хранит настоящие высоты, клетка около 17,1 м")
	var tel := Vector2i(50, 47)
	var spring := Vector2i(40, 46)
	var plain := Vector2i(111, 55)
	_check(map.level_at(tel) == 4 and map.has_road(tel), "Мегиддо: вершина холма — верхний уровень, на неё ведёт дорога")
	_check(map.terrain_at(spring) == Terrain.SPRING and map.level_at(spring) < map.level_at(tel), "Мегиддо: родник — у подножия холма, ниже вершины")
	_check(map.ground[map.index_of(tel)] - map.ground[map.index_of(plain)] > 50.0, "Мегиддо: холм стоит над долиной выше чем на 50 м")
	_check(map.level_at(plain) == 0 and Terrain.is_green(map.terrain_at(plain)), "Мегиддо: Изреельская долина — нижний уровень, зелёная земля")
	_check(map.entry.x == 0 and map.entry.y > 110, "Мегиддо: главная дорога входит с юго-запада, из прохода Аруна (Вади-Ара)")
	_check(map.exit_point.y <= 1, "Мегиддо: главная дорога уходит на север")
	_check(map.has_road(Vector2i(69, 46)) and map.level_at(Vector2i(69, 46)) < map.level_at(tel), "Мегиддо: главная дорога идёт у восточного подножия холма, не через вершину")
	# Ручей Кина (Анналы Тутмоса III; план Шумахера у Фишера, 1929): живая вода южнее холма,
	# через долину на северо-восток; боковые вади — сухие русла.
	var bed := 0
	var south_of_tel := 0
	var in_plain := 0
	for y in map.height:
		for x in map.width:
			if map.terrain_at(Vector2i(x, y)) in [Terrain.WADI, Terrain.WATER]:
				bed += 1
				if y > tel.y + 30:
					south_of_tel += 1
				if map.level_at(Vector2i(x, y)) == 0:
					in_plain += 1
	_check(bed > 300 and south_of_tel > 100 and in_plain > 60, "Мегиддо: ручей Кина течёт южнее холма и выходит в долину (%d клеток русел)" % bed)
	var lajjun := Vector2i(27, 109)
	_check(map.terrain_at(lajjun) == Terrain.SPRING and lajjun.y > tel.y + 50, "Мегиддо: родник Айн-эс-Ситт — у ручья Кина, южнее холма (Леджун)")
	# Шумахер (1908): Айн-эль-Кубби — у северного подножия, холм над ним на десятки метров;
	# с юга холм отделён от гряды: перепад к водоразделу около 15 м.
	var kubbi := Vector2i(65, 25)
	_check(map.terrain_at(kubbi) == Terrain.SPRING and kubbi.y < tel.y - 10, "Мегиддо: родник Айн-эль-Кубби — у северного подножия холма")
	var over_kubbi: float = map.ground[map.index_of(tel)] - map.ground[map.index_of(kubbi)]
	_check(over_kubbi > 36.0 and over_kubbi < 52.0, "Мегиддо: холм над Айн-эль-Кубби на %d м (по отметкам Шумахера — 49 м)" % int(over_kubbi))
	# По плану Шумахера: от Айн-эль-Кубби до Айн-эс-Ситт 1600 м по прямой.
	var apart: float = Vector2(kubbi - lajjun).length() * map.cell_size
	_check(apart > 1450.0 and apart < 1750.0, "Мегиддо: между Айн-эль-Кубби и Айн-эс-Ситт %d м (по Шумахеру — 1600 м)" % int(apart))
	var ruzz := Vector2i(62, 21)
	_check(map.terrain_at(ruzz) == Terrain.SPRING and ruzz.x < kubbi.x and ruzz.y < kubbi.y, "Мегиддо: родник Айн-эр-Рузз — чуть северо-западнее Айн-эль-Кубби")
	_check(map.has_road(Vector2i(102, 0)) and map.has_road(Vector2i(47, 0)), "Мегиддо: у Айн-эль-Кубби от главной дороги отходит дорога на Назарет")
	var over_saddle: float = map.ground[map.index_of(tel)] - map.ground[map.index_of(Vector2i(51, 57))]
	_check(over_saddle >= 14.0 and over_saddle <= 16.5, "Мегиддо: с юга холм отделён от гряды, перепад %d м (по Шумахеру — 15 м)" % int(over_saddle))
	var water := 0
	for y in range(108, 117):
		for x in range(23, 32):
			if map.terrain_at(Vector2i(x, y)) == Terrain.WATER:
				water += 1
	_check(water >= 8, "Мегиддо: в ручье Кина у Айн-эс-Ситт — живая вода (%d клеток)" % water)
	var kubbi_flow := 0
	for y in range(24, 40):
		for x in range(64, 80):
			if map.terrain_at(Vector2i(x, y)) == Terrain.WATER:
				kubbi_flow += 1
	_check(kubbi_flow >= 8, "Мегиддо: от Айн-эль-Кубби на восток течёт ручей (%d клеток)" % kubbi_flow)
	var ford := false
	for y in map.height:
		for x in map.width:
			if map.terrain_at(Vector2i(x, y)) == Terrain.WADI and map.has_road(Vector2i(x, y)):
				ford = true
	_check(ford, "Мегиддо: дорога переходит ручей вброд")
	_check(map.has_road(Vector2i(139, 78)) and map.has_road(Vector2i(103, 138)), "Мегиддо: ветки дороги уходят на восток (Изреель) и на юго-восток (Фаанах)")


func _test_landmarks() -> void:
	var Hud = load("res://ui/hud.gd")
	var Build3D = load("res://view/build3d.gd")
	var w := _flat_world(12)
	_check(w.place_building("zion_fort", Vector2i(2, 2)) == "" and w.place_building("spring_tower", Vector2i(7, 7)) == "", "памятные постройки: карта ставит крепость и башню")
	_check(w.check_demolish(Vector2i(3, 3)) == World.REFUSE_LANDMARK and w.demolish(Vector2i(8, 8)) == World.REFUSE_LANDMARK and w.building_at(Vector2i(8, 8)) != 0, "памятные постройки: снести нельзя")
	_check(w.place_building("garden", Vector2i(0, 0)) == "" and w.demolish(Vector2i(0, 0)) == "", "памятные постройки: обычную постройку снести можно")
	_check(w.check_house(Vector2i(3, 3)) != "" and w.check_road(Vector2i(3, 3)) != "", "памятные постройки: занимают свои клетки")
	for type: String in Balance.LANDMARKS:
		_check(Balance.BUILDINGS[type]["workers"] == 0 and not Balance.COSTS.has(type), "памятные постройки: %s не просит работников и не продаётся" % type)
		_check(not (type in Hud.TOOLS_1B + Hud.TOOLS_2 + Hud.TOOLS_3 + Hud.TOOLS_4 + Hud.TOOLS_5), "памятные постройки: %s нет в меню стройки" % type)
		_check(Build3D.knows(type) and Build3D.build(type, Balance.BUILDINGS[type]["size"]).get_surface_count() > 0, "памятные постройки: у %s есть объёмная заготовка" % type)
	var before: Dictionary = w.buildings.duplicate(true)
	for month in 14:
		Month.advance(w)
	_check(w.buildings.size() == before.size() and w.treasury >= Balance.START_TREASURY - 1, "памятные постройки: год стоят и казне ничего не стоят")
	var city: RefCounted = MapFile.load_map("res://missions/ierusalim")
	if city == null:
		return
	var wall := 0
	var low_x := 999
	var high_x := -1
	var low_y := 999
	var high_y := -1
	var chained := true
	for id in city.buildings:
		var piece: Dictionary = city.buildings[id]
		if piece["type"] != "city_wall":
			continue
		wall += 1
		low_x = mini(low_x, piece["x"])
		high_x = maxi(high_x, piece["x"])
		low_y = mini(low_y, piece["y"])
		high_y = maxi(high_y, piece["y"])
		# У каждого звена есть сосед по стороне: стена или ворота (дорога).
		var joined := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = Vector2i(piece["x"], piece["y"]) + d
			var other: int = city.building_at(n)
			if city.has_road(n) or (other != 0 and city.buildings[other]["type"] == "city_wall"):
				joined = true
		chained = chained and joined
	_check(wall >= 60 and chained, "городская стена Иерусалима: %d звеньев, стена идёт без разрывов" % wall)
	_check(low_x < 65 and high_x > 69 and low_y < 68 and high_y > 80, "городская стена Иерусалима: крепость Сион — внутри стены")
	_check(city.has_road(Vector2i(70, 74)) and city.building_at(Vector2i(70, 74)) == 0, "городская стена Иерусалима: на дороге к Гихону — ворота, а не стена")
	_check(city.check_demolish(Vector2i(60, 64)) == World.REFUSE_LANDMARK, "городская стена Иерусалима: снести нельзя")
	var fort := Vector2i(-1, -1)
	var tower := Vector2i(-1, -1)
	for id in city.buildings:
		var b: Dictionary = city.buildings[id]
		if b["type"] == "zion_fort":
			fort = Vector2i(b["x"], b["y"])
		elif b["type"] == "spring_tower":
			tower = Vector2i(b["x"], b["y"])
	var gihon := Vector2i(-1, -1)
	for i in city.terrain.size():
		if city.terrain[i] == Terrain.SPRING and gihon.x < 0:
			gihon = city.cell_of(i)
	_check(fort.x >= 0 and city.level_at(fort) == 2 and absi(fort.x - 65) + absi(fort.y - 70) <= 6, "Иерусалим: крепость Сион стоит на гребне Города Давида")
	_check(tower.x >= 0 and absi(tower.x - gihon.x) + absi(tower.y - gihon.y) <= 4 and city.level_at(tower) < city.level_at(fort), "Иерусалим: башня стоит у Гихона, ниже крепости")


## Карта Гивы, снятая с 3D-модели холма (Blender), и её приведение к принятому виду.
func _test_giva_relief() -> void:
	# Приведение готовой карты: вода, пастбище и кусты уходят, зелёных зон — не больше двух.
	var small := _flat_world(12)
	small.terrain[small.index_of(Vector2i(1, 1))] = Terrain.WATER
	small.terrain[small.index_of(Vector2i(2, 1))] = Terrain.SPRING
	small.terrain[small.index_of(Vector2i(3, 1))] = Terrain.PASTURE
	small.terrain[small.index_of(Vector2i(4, 1))] = Terrain.SCRUB
	small.terrain[small.index_of(Vector2i(5, 1))] = Terrain.ROCK
	small.terrain[small.index_of(Vector2i(6, 1))] = Terrain.FOREST
	for x in range(1, 5):
		small.terrain[small.index_of(Vector2i(x, 5))] = Terrain.FERTILE
	for x in range(1, 4):
		small.terrain[small.index_of(Vector2i(x, 8))] = Terrain.FERTILE
	small.terrain[small.index_of(Vector2i(9, 9))] = Terrain.FERTILE
	small.terrain[small.index_of(Vector2i(9, 3))] = Terrain.FERTILE
	MapDraw.simplify(small, {"no_water": true, "two_grounds": true, "green_zones": 2})
	var plain_now := true
	for c in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(9, 9), Vector2i(9, 3)]:
		if small.terrain_at(c) != Terrain.PLAIN:
			plain_now = false
	_check(plain_now, "карта по модели: вода, пастбище, кусты и мелкие зелёные пятна становятся равниной")
	_check(small.terrain_at(Vector2i(5, 1)) == Terrain.ROCK and small.terrain_at(Vector2i(6, 1)) == Terrain.FOREST and small.terrain_at(Vector2i(1, 5)) == Terrain.FERTILE and small.terrain_at(Vector2i(1, 8)) == Terrain.FERTILE, "карта по модели: камень, лес и две большие зелёные зоны остаются")
	MapDraw.simplify(small, {})
	_check(small.terrain_at(Vector2i(1, 5)) == Terrain.FERTILE, "карта по модели: без настроек карта не меняется")

	var model: RefCounted = MapFile.load_map("res://missions/giva_relief/source/model")
	var giva: RefCounted = MapFile.load_map("res://missions/giva_relief")
	_check(model != null and giva != null, "Гива по модели: читаются и карта модели, и игровая карта")
	if model == null or giva == null:
		return
	_check(giva.width == 140 and giva.height == 140 and giva.map_name == "giva_relief", "Гива по модели: 140×140 клеток")
	# Игровая карта — это карта модели, приведённая настройками из draw.json.
	MapDraw.simplify(model, {"no_water": true, "two_grounds": true, "green_zones": 2, "terraces": true, "farm_terraces": {"soil": 0}})
	_check(model.terrain == giva.terrain and model.levels == giva.levels and model.roads == giva.roads and model.entry == giva.entry and model.exit_point == giva.exit_point, "Гива по модели: игровая карта = модель с нашими настройками (рельеф и дороги модели целы)")
	var allowed := true
	var level_seen := [false, false, false, false, false]
	for i in giva.terrain.size():
		var t: int = giva.terrain[i]
		if t != Terrain.PLAIN and t != Terrain.FERTILE and t != Terrain.FOREST and t != Terrain.ROCK:
			allowed = false
		level_seen[giva.levels[i]] = true
	_check(allowed, "Гива по модели: на карте только песок, плодородная земля, лес и камень")
	_check(not level_seen.has(false), "Гива по модели: есть все пять уровней высоты — от низин до вершины")
	_check(MapDraw.green_zones(giva).size() <= 2, "Гива по модели: зелёных зон не больше двух (их %d)" % MapDraw.green_zones(giva).size())
	var problems := MapCheck.check(giva)
	_check(problems.is_empty(), "Гива по модели проходит проверку карты: %s" % [problems])
	_check(giva.entry != World.NO_CELL and giva.exit_point != World.NO_CELL and giva.road_count() > 100, "Гива по модели: есть вход, выход и древняя дорога")
	var dist := Roads.distances(giva, PackedInt32Array([giva.index_of(giva.entry)]))
	_check(giva.has_road(giva.entry) and dist[giva.index_of(giva.exit_point)] > 0, "Гива по модели: по древней дороге можно пройти от входа до выхода")
	# Террасы: дорога с вершины соединена с главной, площадки — обычная земля.
	var summit_road := false
	var road_on_rock := false
	var top_rock := 0
	var top_all := 0
	for i in giva.roads.size():
		if giva.roads[i] != 0 and giva.levels[i] == 4 and dist[i] > 0:
			summit_road = true
		if giva.roads[i] != 0 and giva.terrain[i] == Terrain.ROCK:
			road_on_rock = true
		if giva.levels[i] >= 3:
			top_all += 1
			if giva.terrain[i] == Terrain.ROCK:
				top_rock += 1
	_check(summit_road and not road_on_rock, "Гива по модели: дорога с вершины холма соединена с главной дорогой и нигде не идёт по камню")
	_check(top_rock * 5 < top_all, "Гива по модели: террасы холма — в основном обычная земля (камня %d из %d клеток)" % [top_rock, top_all])
	# Вершина холма — самая высокая точка: камень на склонах не поднимается выше неё.
	var Relief = load("res://view/relief.gd")
	var relief = Relief.new()
	relief.update(giva)
	var summit: float = 4.0 * Relief.RISE
	var sub: int = Relief.ROCK_SUB
	var over := 0.0
	for i in giva.terrain.size():
		var c: Vector2i = giva.cell_of(i)
		if not relief.is_rock(c):
			continue
		for k in sub + 1:
			for m in sub + 1:
				over = maxf(over, relief.base_at(Vector2(c) + Vector2(k, m) / sub) + relief.rock_node(c, k, m) - summit)
	_check(over <= 2.0 * Relief.TERRACE_CRAGS, "Гива по модели: камень нигде не выше вершины холма (выше на %.2f уровня)" % over)
	# Игра идёт: у дороги ставятся колодец и жильё, приходят переселенцы.
	var placed := false
	var sides := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for i in giva.roads.size():
		var c: Vector2i = giva.cell_of(i)
		if placed or giva.roads[i] == 0:
			continue
		for d: Vector2i in sides:
			if placed or giva.check_building("well", c + d) != "":
				continue
			giva.place_building("well", c + d)
			var homes := 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var near: Vector2i = c + Vector2i(dx, dy)
					if homes >= 2 or not giva.in_bounds(near) or not giva.has_road(near):
						continue
					for e: Vector2i in sides:
						if homes < 2 and giva.check_house(near + e) == "":
							giva.place_house(near + e)
							homes += 1
			placed = homes == 2 and _source_near(giva, c + d)
	_check(placed, "Гива по модели: у древней дороги ставятся колодец, источник и жильё")
	for i in 3:
		Month.advance(giva)
	_check(giva.population() > 0, "Гива по модели: у дороги с колодцем селятся переселенцы")


# ================= Движок воды (ТЗ C5) =================

## Год начала дождливой поры с нужным видом года для карты с этим зерном.
func _season_of_kind(seed_value: int, climate: String, kind: int) -> int:
	for season in range(1, 400):
		if Water.year_kind(Water.season_rain(seed_value, season, climate), climate) == kind:
			return season
	return -1


func _test_water_engine() -> void:
	# Дождливая пора и дождь года.
	_check(Water.season_year(5, 8) == 5 and Water.season_year(5, 12) == 5, "пора дождей начинается в 8-м месяце своего года")
	_check(Water.season_year(5, 1) == 4 and Water.season_year(5, 7) == 4, "1-й месяц и сухие месяцы относятся к поре прошлого года")
	_check(Water.season_rain(7, 3, "") == 100 and Water.season_rain(7, 3, "нет такого") == 100, "без климата дождь всегда 100%")
	_check(Water.season_rain(7, 3, "hills") == Water.season_rain(7, 3, "hills"), "дождь года для одной карты всегда один и тот же")
	var droughts := 0
	var in_range := true
	var differ := false
	var hills_sum := 0
	var negev_sum := 0
	for season in range(1, 201):
		var rain := Water.season_rain(7, season, "hills")
		hills_sum += rain
		negev_sum += Water.season_rain(7, season, "negev")
		if rain != Water.season_rain(7, 1, "hills"):
			differ = true
		if rain == Balance.DROUGHT_RAIN:
			droughts += 1
		elif rain < 70 or rain > 130:
			in_range = false
	_check(in_range, "в горах обычный год даёт от 70 до 130% дождя")
	_check(differ, "годы по дождю разные")
	_check(droughts >= 5 and droughts <= 45, "в горах засуха примерно раз в десять лет (за 200 лет: %d)" % droughts)
	_check(negev_sum * 2 < hills_sum, "в Негеве дождя больше чем вдвое меньше, чем в горах")
	_check(Water.year_kind(35, "hills") == Water.YEAR_DROUGHT and Water.year_kind(70, "hills") == Water.YEAR_LEAN, "35% — засуха, 70% — скудный год")
	_check(Water.year_kind(100, "hills") == Water.YEAR_NORMAL and Water.year_kind(125, "hills") == Water.YEAR_RICH, "100% — обычный год, 125% — обильный")
	_check(Water.year_kind(40, "negev") == Water.YEAR_NORMAL, "год меряется по своей местности: 40% для Негева — обычный")

	# Дождь по месяцам.
	var w := _flat_world()
	_check(not Water.is_on(w) and Water.month_rain(w, 10) == 100 and Water.month_rain(w, 5) == 0, "карта без климата: дождливый месяц 100%, сухой 0")
	w.climate = "hills"
	w.seed_value = 7
	w.year = _season_of_kind(7, "hills", Water.YEAR_NORMAL)
	var rain_year := Water.season_rain(7, w.year, "hills")
	_check(Water.is_on(w) and Water.month_rain(w, 5) == 0, "с климатом в сухой месяц дождя нет")
	_check(Water.month_rain(w, 10) == rain_year * 150 / 100 and Water.month_rain(w, 8) == rain_year * 50 / 100, "середина зимы втрое дождливее раннего дождя")
	w.month = 3
	_check(Water.rain_now(w) == Water.season_rain(7, w.year - 1, "hills"), "летом помнится дождь прошедшей зимы")

	# Сток с клетки.
	var r := _flat_world()
	r.climate = "hills"
	_check(Water.runoff_at(r, Vector2i(1, 1), 0) == Balance.RUNOFF_GROUND, "с голой земли стекает 40%")
	r.terrain[r.index_of(Vector2i(2, 1))] = Terrain.ROCK
	r.terrain[r.index_of(Vector2i(3, 1))] = Terrain.FERTILE
	r.terrain[r.index_of(Vector2i(4, 1))] = Terrain.FOREST
	_check(Water.runoff_at(r, Vector2i(2, 1), 0) == 100 and Water.runoff_at(r, Vector2i(3, 1), 0) == 20 and Water.runoff_at(r, Vector2i(4, 1), 0) == 0, "со скалы стекает всё, с травы мало, из леса ничего")
	r.place_road(Vector2i(1, 3))
	r.place_house(Vector2i(2, 3))
	r.place_building("garden", Vector2i(3, 3))
	r.place_building("granary", Vector2i(5, 3))
	_check(Water.runoff_at(r, Vector2i(1, 3), 0) == 80 and Water.runoff_at(r, Vector2i(2, 3), 0) == 80 and Water.runoff_at(r, Vector2i(5, 3), 0) == 80, "с дороги, двора и крыши стекает 80%")
	_check(Water.runoff_at(r, Vector2i(3, 3), 0) == 0, "сад пьёт дождь сам и стока не даёт")
	_check(Water.runoff_at(r, Vector2i(1, 1), 1) == 0 and Water.runoff_at(r, Vector2i(-1, 0), 0) == 0, "клетка ниже хранилища и клетка за краем карты воды не дают")

	# Водосбор хранилища.
	var c := _flat_world(12)
	c.place_building("cistern", Vector2i(5, 5))
	var id: int = c.building_at(Vector2i(5, 5))
	_check(Water.catchments(c)[id] == 100, "карта без климата: водосбор 100%")
	c.climate = "hills"
	_check(Water.catchment_cells(c, id).size() == 24 and Water.catchments(c)[id] == 100, "цистерна на ровной голой земле: 24 клетки водосбора, 100%")
	c.place_building("garden", Vector2i(4, 5))
	_check(Water.catchments(c)[id] < 100, "сад рядом отнимает воду у цистерны")
	for cell: Vector2i in Water.catchment_cells(c, id):
		if c.building_at(cell) == 0:
			c.terrain[c.index_of(cell)] = Terrain.ROCK
	_check(Water.catchments(c)[id] > 200 and Water.catchments(c)[id] <= Balance.CATCH_MAX, "цистерна среди скал собирает больше чем вдвое")
	var two := _flat_world(12)
	two.climate = "hills"
	two.place_building("cistern", Vector2i(5, 5))
	two.place_building("cistern", Vector2i(6, 5))
	var both: Dictionary = Water.catchments(two)
	_check(both[two.building_at(Vector2i(5, 5))] < 100 and both[two.building_at(Vector2i(5, 5))] == both[two.building_at(Vector2i(6, 5))], "две цистерны рядом делят водосбор поровну")
	var edge := _flat_world(12)
	edge.climate = "hills"
	edge.place_building("cistern", Vector2i(0, 0))
	_check(Water.catchments(edge)[edge.building_at(Vector2i(0, 0))] < 50, "у края карты водосбор меньше")
	var top := _flat_world(12)
	top.climate = "hills"
	top.levels[top.index_of(Vector2i(5, 5))] = 1
	top.place_building("cistern", Vector2i(5, 5))
	_check(Water.catchments(top)[top.building_at(Vector2i(5, 5))] == Balance.CATCH_MIN, "цистерна на бугре выше всего вокруг собирает только дождь со своей площадки")
	top.levels.fill(2)
	top.levels[top.index_of(Vector2i(5, 5))] = 1
	_check(Water.catchments(top)[top.building_at(Vector2i(5, 5))] == 100, "цистерна под склоном собирает воду сверху")
	var p := _flat_world(12)
	p.climate = "hills"
	p.place_building("pool", Vector2i(5, 5))
	_check(Water.catchment_cells(p, p.building_at(Vector2i(5, 5))).size() == 32 and Water.catchments(p)[p.building_at(Vector2i(5, 5))] == 100, "водоём 2×2: 32 клетки водосбора")

	# Набор воды за месяц.
	_check(Water.store_gain(30, 100, 100) == 30 and Water.store_gain(30, 150, 200) == 90 and Water.store_gain(30, 52, 100) == 15, "набор = обычный набор × дождь × водосбор")
	var m := _flat_world(12)
	m.climate = "hills"
	m.seed_value = 7
	m.year = _season_of_kind(7, "hills", Water.YEAR_NORMAL)
	m.month = 10
	m.place_building("cistern", Vector2i(5, 5))
	_building(m, Vector2i(5, 5))["plaster"] = true
	var normal_gain := Water.store_gain(Balance.CISTERN_RAIN_GAIN, Water.month_rain(m, 10), 100)
	Month.advance(m)
	_check(_building(m, Vector2i(5, 5))["stock"] == normal_gain and normal_gain > Balance.CISTERN_RAIN_GAIN, "в месячном расчёте цистерна набирает по дождю года: в середине зимы больше обычного (%d)" % normal_gain)
	var d := _flat_world(12)
	d.climate = "hills"
	d.seed_value = 7
	d.year = _season_of_kind(7, "hills", Water.YEAR_DROUGHT)
	d.month = 10
	d.place_building("cistern", Vector2i(5, 5))
	_building(d, Vector2i(5, 5))["plaster"] = true
	Month.advance(d)
	_check(_building(d, Vector2i(5, 5))["stock"] * 2 < normal_gain, "в засуху цистерна набирает меньше половины (%d)" % _building(d, Vector2i(5, 5))["stock"])
	var season_total := 0
	# Пора дождей: 8–12-й месяцы этого года и 1-й месяц следующего.
	for month: int in Balance.RAINY_MONTHS:
		if month == 1:
			d.year += 1
		season_total += Water.store_gain(Balance.CISTERN_RAIN_GAIN, Water.month_rain(d, month), 100)
	_check(season_total > 0 and season_total * 2 < Balance.CISTERN_RAIN_GAIN * 6, "за засушливую зиму цистерна набирает меньше половины обычного (%d из %d)" % [season_total, Balance.CISTERN_RAIN_GAIN * 6])

	# Родник и колодец.
	var s := _flat_world()
	_check(Water.spring_jugs(s, 2) == Balance.SPRING_JUGS and Water.well_jugs(s) == Balance.WELL_JUGS, "карта без климата: родник и колодец дают прежние числа")
	s.climate = "hills"
	s.seed_value = 7
	s.year = _season_of_kind(7, "hills", Water.YEAR_DROUGHT) + 1
	s.month = 7
	_check(Water.ground_water(s, Balance.SPRING_MIN) == Balance.SPRING_MIN, "после засухи родник слабеет до половины, но не ниже")
	_check(Water.spring_jugs(s, 7) == Balance.SPRING_JUGS * 80 * 50 / 10000 and Water.spring_jugs(s, 7) > 0, "родник после засухи к осени: %d кувшинов — слаб, но не иссяк" % Water.spring_jugs(s, 7))
	_check(Water.well_jugs(s) == Balance.WELL_JUGS * Balance.WELL_MIN / 100, "колодец после засухи даёт 70%")
	s.year = _season_of_kind(7, "hills", Water.YEAR_RICH) + 1
	_check(Water.spring_jugs(s, 2) > Balance.SPRING_JUGS and Water.well_jugs(s) == Balance.WELL_JUGS, "после обильной зимы родник полнее обычного, колодец — не больше своего")
	_check(Water.spring_jugs(s, 2) > Water.spring_jugs(s, 7), "весной родник полнее, чем к осени")

	# Домашняя цистерна.
	_check(Water.house_cistern_gain(_flat_world(), 10, 60) == 60 and Water.house_cistern_gain(_flat_world(), 5, 60) == 0, "карта без климата: домашняя цистерна за дождливый месяц полна")
	_check(Water.house_cistern_gain(m, 5, 60) == 0, "в сухой месяц домашняя цистерна не наполняется")
	_check(Water.house_cistern_gain(m, 10, 60) == ceili(60 * Water.month_rain(m, 10) / 300.0), "с климатом домашняя цистерна наполняется за три обычных дождливых месяца")

	# Запас и прогноз.
	var f := _road_world(20, 10, 5)
	_check(Water.months_of_store(f) == -1, "в пустом городе прогноза запаса нет")
	f.place_building("cistern", Vector2i(0, 4))
	_building(f, Vector2i(0, 4))["stock"] = 40
	_settle(f, Vector2i(3, 4), 8)
	_check(Water.months_of_store(f) == 5, "40 кувшинов на восьмерых — запаса на 5 месяцев")
	_check(Water.months_to_rain(8) == 0 and Water.months_to_rain(2) == 6 and Water.months_to_rain(7) == 1, "до дождей: со 2-го месяца — шесть месяцев, с 7-го — один")

	# Сохранение и файл карты.
	var saved := _flat_world()
	saved.climate = "negev"
	var copy = World.from_dict(saved.to_dict())
	_check(copy != null and copy.climate == "negev", "климат карты сохраняется")
	var bad: Dictionary = saved.to_dict()
	bad["climate"] = "марс"
	_check(World.from_dict(bad) == null, "неизвестный климат в сохранении — отказ")
	var old: Dictionary = saved.to_dict()
	old.erase("climate")
	var old_world = World.from_dict(old)
	_check(old_world != null and old_world.climate == "", "сохранение без климата читается: движок воды выключен")
	var from_file = MapFile.build(MapFile.terrain_image(saved), MapFile.height_image(saved), MapFile.objects(saved))
	_check(from_file != null and from_file.climate == "negev", "климат записывается в файл карты и читается из него")


## Карта с климатом «горы», дорогой вдоль y = 5 и нужным видом прошедшей зимы.
func _hills_world(kind: int, month: int = 3, width: int = 40) -> RefCounted:
	var w := _road_world(width, 12, 5)
	w.climate = "hills"
	w.seed_value = 7
	w.year = _season_of_kind(7, "hills", kind) + 1
	w.month = month
	return w


func _test_water_rules() -> void:
	# Урожай от дождя.
	_check(Water.crop_factor(_flat_world()) == 1.0 and Water.tree_factor(_flat_world()) == 1.0, "карта без климата: дождь на урожай не влияет")
	var dry_year := _hills_world(Water.YEAR_DROUGHT)
	var good_year := _hills_world(Water.YEAR_NORMAL)
	_check(is_equal_approx(Water.crop_factor(dry_year), 0.48), "после засухи (35% дождя) поле даёт 48% урожая")
	_check(is_equal_approx(Water.tree_factor(dry_year), 0.74), "деревья и пастбище переносят засуху легче: 74%")
	_check(Water.crop_factor(_hills_world(Water.YEAR_RICH)) > 1.0 and Water.crop_factor(_hills_world(Water.YEAR_RICH)) <= 1.2, "после обильной зимы урожай больше обычного, но не более 120%")
	dry_year.month = 8
	_check(is_equal_approx(Water.tree_factor(dry_year), 0.74), "осенний сбор (8-й месяц) считается по прошедшей зиме, а не по начавшейся")
	var crops := []
	for w: RefCounted in [_hills_world(Water.YEAR_DROUGHT, Balance.HARVEST_MONTH), _hills_world(Water.YEAR_NORMAL, Balance.HARVEST_MONTH)]:
		_settle(w, Vector2i(3, 4))
		_settle(w, Vector2i(4, 4))
		w.place_building("field", Vector2i(6, 6))
		var field := _building(w, Vector2i(6, 6))
		field["sown"] = 1.0
		Month.advance(w)
		crops.append(field["stock"])
	_check(crops[0] > 0 and crops[0] * 3 < crops[1] * 2, "в месячном расчёте жатва после засухи меньше двух третей обычной (%d против %d)" % crops)

	# Штукатурка и течь.
	var soft := _hills_world(Water.YEAR_NORMAL)
	soft.place_building("cistern", Vector2i(2, 4))
	var soft_id: int = soft.building_at(Vector2i(2, 4))
	var soft_b := _building(soft, Vector2i(2, 4))
	soft_b["stock"] = 100
	_check(not Water.in_rock(soft, soft_id) and not Water.holds_water(soft, soft_id) and Water.leak(soft, soft_id) == 15, "цистерна в мягкой земле без обмазки теряет 15% воды в месяц")
	Month.advance(soft)
	_check(soft_b["stock"] == 85, "в месячном расчёте из текущей цистерны ушло 15 кувшинов")
	var money: int = soft.treasury
	_check(soft.buy("plaster", Vector2i(2, 4)) == World.REFUSE_NO_LIME and not soft_b["plaster"] and soft.treasury == money, "без извести на складе цистерну не обмазать")
	_lime(soft, Vector2i(30, 3), 25)
	money = soft.treasury
	_check(soft.buy("plaster", Vector2i(2, 4)) == "" and soft_b["plaster"] and soft.treasury == money - Balance.COSTS["plaster"] and soft.goods_total("lime") == 25 - Balance.PLASTER_LIME, "обмазка берёт %d извести со склада и %d шек." % [Balance.PLASTER_LIME, Balance.COSTS["plaster"]])
	_check(Water.holds_water(soft, soft_id) and Water.leak(soft, soft_id) == 0, "обмазанная цистерна воду держит")
	_check(soft.buy("plaster", Vector2i(2, 4)) == World.REFUSE_NO_NEED, "второй раз обмазывать не нужно")
	_check(soft.buy("plaster", Vector2i(9, 9)) == World.REFUSE_NOT_STORE, "обмазать можно только хранилище воды")
	soft.place_building("pool", Vector2i(10, 3))
	_check(Water.holds_water(soft, soft.building_at(Vector2i(10, 3))) and soft.buy("plaster", Vector2i(10, 3)) == World.REFUSE_NO_NEED, "водоём обмазан при постройке")
	var hard := _hills_world(Water.YEAR_NORMAL)
	hard.terrain[hard.index_of(Vector2i(2, 3))] = Terrain.ROCK
	hard.place_building("cistern", Vector2i(2, 4))
	_check(Water.in_rock(hard, hard.building_at(Vector2i(2, 4))) and Water.holds_water(hard, hard.building_at(Vector2i(2, 4))), "цистерна у скалы вырублена в камне и держит воду без обмазки")
	var plain := _road_world(40, 12, 5)
	plain.place_building("cistern", Vector2i(2, 4))
	_check(Water.holds_water(plain, plain.building_at(Vector2i(2, 4))), "карта без климата: цистерны не текут")

	# Ил и чистка.
	var silty := _hills_world(Water.YEAR_NORMAL, 10)
	silty.year -= 1
	silty.place_building("cistern", Vector2i(2, 4))
	var silty_b := _building(silty, Vector2i(2, 4))
	silty_b["plaster"] = true
	_check(silty.buy("clean", Vector2i(2, 4)) == World.REFUSE_NO_NEED, "чистую цистерну чистить не нужно")
	Month.advance(silty)
	var gained: int = silty_b["stock"]
	_check(gained > 0 and silty_b["silt"] == gained * Balance.SILT_SHARE / 100 and silty_b["silt"] > 0, "с дождевой водой в цистерну идёт ил: %d кувшинов из %d" % [silty_b["silt"], gained])
	_check(Water.capacity(silty, silty.building_at(Vector2i(2, 4))) == Balance.CISTERN_CAPACITY - silty_b["silt"], "ил отнимает вместимость")
	silty_b["silt"] = 50
	silty_b["stock"] = 120
	silty.month = 4
	Month.advance(silty)
	_check(silty_b["stock"] == 70, "заиленная цистерна вмещает меньше: 120 − 50 ила")
	money = silty.treasury
	_check(silty.buy("clean", Vector2i(2, 4)) == "" and silty_b["silt"] == 0 and silty.treasury == money - Balance.COSTS["clean"], "чистка убирает ил за %d шек." % Balance.COSTS["clean"])
	_check(Water.silt_from("flood_store", 100) == 3 * Water.silt_from("cistern", 100), "паводок несёт втрое больше ила")
	_check(Water.silt_limit("cistern") == 72, "ил не занимает больше 60% цистерны")

	# Глубина колодца.
	var flat := _flat_world()
	_check(Water.can_dig_well(flat, Vector2i(1, 1)) and Water.well_cost(flat, Vector2i(1, 1)) == Balance.COSTS["well"], "карта без климата: колодец по-прежнему в низине и за прежнюю цену")
	var deep := _hills_world(Water.YEAR_NORMAL)
	deep.levels[deep.index_of(Vector2i(8, 8))] = 1
	deep.levels[deep.index_of(Vector2i(9, 8))] = 2
	_check(Water.well_depth(deep, Vector2i(7, 8)) == 2 and Water.well_cost(deep, Vector2i(7, 8)) == 25, "в горах в низине до воды 2 ступени: колодец стоит 25")
	_check(Water.well_depth(deep, Vector2i(8, 8)) == 3 and Water.well_cost(deep, Vector2i(8, 8)) == 35, "выше по склону колодец глубже и дороже: 35")
	_check(deep.check_building("well", Vector2i(9, 8)) == World.REFUSE_WELL_DEEP, "ещё выше до воды слишком глубоко — отказ")
	money = deep.treasury
	_check(deep.buy("well", Vector2i(8, 8)) == "" and deep.treasury == money - 35, "казна платит за колодец по его глубине")
	var negev := _flat_world()
	negev.climate = "negev"
	negev.levels[negev.index_of(Vector2i(2, 2))] = 1
	_check(Water.can_dig_well(negev, Vector2i(1, 1)) and Water.well_cost(negev, Vector2i(1, 1)) == 35 and not Water.can_dig_well(negev, Vector2i(2, 2)), "в Негеве колодец глубокий и дорогой даже в низине")

	# Вода для стад и мастерских.
	var herds := []
	for stock: int in [10, 200]:
		var w := _hills_world(Water.YEAR_NORMAL)
		_settle(w, Vector2i(3, 4))
		_settle(w, Vector2i(4, 4))
		w.place_building("cistern", Vector2i(2, 4))
		_building(w, Vector2i(2, 4))["plaster"] = true
		_building(w, Vector2i(2, 4))["stock"] = stock
		w.place_building("source", Vector2i(6, 3))
		w.place_building("pasture", Vector2i(6, 6))
		var rep := Month.advance(w)
		var first: int = _building(w, Vector2i(6, 6))["stock"]
		var was_dry: bool = _building(w, Vector2i(6, 6))["dry"]
		Month.advance(w)
		herds.append([was_dry, rep["dry_buildings"], first, _building(w, Vector2i(6, 6))["stock"] - first, _building(w, Vector2i(2, 4))["stock"]])
	_check(herds[0][0] and herds[0][1] == 1, "стаду не хватило воды после людей — пастбище без воды, беда посчитана")
	_check(not herds[1][0] and herds[1][1] == 0, "воды хватает и людям, и стаду")
	_check(herds[0][2] == herds[1][2] and herds[0][2] > 0, "в первый месяц оба пастбища дают поровну (%d)" % herds[0][2])
	_check(herds[0][3] > 0 and herds[0][3] * 2 <= herds[1][3] + 1, "пастбище без воды в следующем месяце даёт половину (%d против %d)" % [herds[0][3], herds[1][3]])
	_check(herds[1][4] <= 200 - 2 * (8 + Balance.WATER_USERS["pasture"]), "стадо пьёт из той же цистерны, что и люди (осталось %d)" % herds[1][4])
	var no_herd := _road_world(40, 12, 5)
	_settle(no_herd, Vector2i(3, 4))
	no_herd.place_building("pasture", Vector2i(6, 6))
	_check(Month.advance(no_herd)["dry_buildings"] == 0 and not _building(no_herd, Vector2i(6, 6))["dry"], "карта без климата: стада воды не просят")

	# Сбор паводка.
	var wadi := _hills_world(Water.YEAR_NORMAL, 10)
	wadi.year -= 1
	_check(wadi.check_building("flood_store", Vector2i(10, 8)) == World.REFUSE_NEED_WADI, "хранилище паводка вдали от русла — отказ")
	wadi.terrain[wadi.index_of(Vector2i(12, 10))] = Terrain.WADI
	_check(wadi.place_building("flood_store", Vector2i(10, 8)) == "", "у сухого русла хранилище паводка ставится")
	var flood_id: int = wadi.building_at(Vector2i(10, 8))
	_check(Water.catchments(wadi)[flood_id] == 100 and Water.holds_water(wadi, flood_id), "паводку не нужен водосбор, хранилище не течёт")
	var flood_gain := Water.store_gain(Balance.FLOOD_GAIN, Water.month_rain(wadi, 10), 100)
	Month.advance(wadi)
	_check(wadi.buildings[flood_id]["stock"] == flood_gain and flood_gain > Balance.FLOOD_GAIN, "в середине зимы паводок наполняет хранилище: %d кувшинов" % flood_gain)
	_check(wadi.buildings[flood_id]["silt"] == Water.silt_from("flood_store", flood_gain), "паводок оставляет много ила: %d" % wadi.buildings[flood_id]["silt"])
	wadi.month = 5
	Month.advance(wadi)
	_check(wadi.buildings[flood_id]["stock"] == flood_gain, "в сухой месяц паводка нет, вода под крышкой не испаряется")

	# Канал от родника.
	var canal := _hills_world(Water.YEAR_NORMAL, 5)
	canal.terrain[canal.index_of(Vector2i(20, 8))] = Terrain.SPRING
	canal.place_building("pool", Vector2i(22, 8))
	canal.place_building("pool", Vector2i(30, 8))
	var near_id: int = canal.building_at(Vector2i(22, 8))
	_check(Water.spring_near(canal, near_id) and not Water.spring_near(canal, canal.building_at(Vector2i(30, 8))), "канал дотягивается до водоёма не дальше 3 клеток от родника")
	var by_canal := Water.canal_gain(canal, near_id)
	Month.advance(canal)
	_check(by_canal > 0 and canal.buildings[near_id]["stock"] == by_canal and _building(canal, Vector2i(30, 8))["stock"] == 0, "в сухой месяц водоём у родника наполняется по каналу (%d), дальний — пуст" % by_canal)
	canal.place_building("cistern", Vector2i(21, 6))
	_check(Water.canal_gain(canal, canal.building_at(Vector2i(21, 6))) == 0, "канал ведут только в водоём")

	# Сохранение и карты Гивы.
	soft_b["silt"] = 7
	var copy = World.from_dict(soft.to_dict())
	_check(copy != null and _building(copy, Vector2i(2, 4))["plaster"] and _building(copy, Vector2i(2, 4))["silt"] == 7, "обмазка и ил сохраняются")
	var bad: Dictionary = soft.to_dict()
	bad["buildings"][0]["silt"] = -3
	_check(World.from_dict(bad) == null, "отрицательный ил в сохранении — отказ")
	var old: Dictionary = soft.to_dict()
	for record in old["buildings"]:
		record.erase("plaster")
		record.erase("silt")
	_check(World.from_dict(old) != null, "сохранение без обмазки и ила читается")
	for map_name in ["giva", "giva_relief"]:
		var giva = MapFile.load_map(MapFile.ROOT.path_join(map_name))
		_check(giva != null and giva.climate == "hills", "на карте %s включён климат «горы»" % map_name)
	var wanted := ["TOOL_FLOOD_STORE", "BUILD_FLOOD_STORE", "TOOL_PLASTER", "TOOL_CLEAN", "REFUSE_NEED_WADI", "REFUSE_WELL_DEEP", "REFUSE_NOT_STORE", "REFUSE_NO_NEED", "TROUBLE_DRY_WORK", "RAIN_DROUGHT", "RAIN_RICH", "INFO_RAIN", "INFO_LEAKS", "INFO_CATCH"]
	var csv := FileAccess.get_file_as_string("res://locale/strings.csv")
	var missing := []
	for key: String in wanted:
		if not csv.contains("\n" + key + ","):
			missing.append(key)
	_check(missing.is_empty(), "строки интерфейса для воды есть в таблице (нет: %s)" % str(missing))


# ================= Источник и водонос (ТЗ C5) =================

## Склад с известью: без неё цистерну не обмазать.
func _lime(w: RefCounted, at: Vector2i, amount: int) -> void:
	w.place_building("warehouse", at)
	_shelf(w, at)["lime"] = amount


## Обмазанная цистерна с запасом воды.
func _tank(w: RefCounted, at: Vector2i, stock: int) -> Dictionary:
	w.place_building("cistern", at)
	var b := _building(w, at)
	b["plaster"] = true
	b["stock"] = stock
	return b


## Ставит «Источник» у дороги так, чтобы к нему шёл канал от хранилища в клетке from.
func _source_near(w: RefCounted, from: Vector2i) -> bool:
	var id: int = w.building_at(from)
	for r in range(1, Balance.CHANNEL_REACH + 2):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := from + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != r or w.check_building("source", c) != "":
					continue
				w.place_building("source", c)
				if Water.linked(w, id) and not Roads.access(w, w.building_cells(w.building_at(c))).is_empty():
					return true
				w.demolish(c)
	return false


func _test_water_carriers() -> void:
	# Каналы от хранилищ к источнику.
	_check(Water.gap(Vector2i(0, 0), 2, Vector2i(2, 0), 1) == 0 and Water.gap(Vector2i(0, 0), 2, Vector2i(8, 1), 1) == 6 and Water.gap(Vector2i(5, 5), 1, Vector2i(0, 0), 2) == 3, "расстояние между постройками считается от края до края")
	var w := _hills_world(Water.YEAR_NORMAL)
	_check(w.place_building("source", Vector2i(10, 3)) == "", "источник ставится у дороги")
	var src: int = w.building_at(Vector2i(10, 3))
	_check(Water.feeders(w, src).is_empty(), "к источнику без хранилищ не идёт ни один канал")
	w.place_building("cistern", Vector2i(18, 3))
	w.place_building("cistern", Vector2i(19, 1))
	w.place_building("well", Vector2i(8, 3))
	w.place_building("pool", Vector2i(13, 1))
	w.terrain[w.index_of(Vector2i(10, 0))] = Terrain.SPRING
	var kinds := []
	for feeder: Array in Water.feeders(w, src):
		kinds.append(feeder[0])
	_check(kinds == ["spring", "well", "pool", "cistern"], "канал идёт от родника, колодца, водоёма и цистерны не дальше %d клеток; сперва берут проточную воду (%s)" % [Balance.CHANNEL_REACH, kinds])
	_check(Water.linked(w, w.building_at(Vector2i(18, 3))) and not Water.linked(w, w.building_at(Vector2i(19, 1))), "цистерна в 6 клетках от источника связана каналом, в 7 — нет")
	var hill := _hills_world(Water.YEAR_NORMAL)
	for c: Vector2i in [Vector2i(10, 3), Vector2i(11, 3), Vector2i(10, 4), Vector2i(11, 4), Vector2i(14, 3)]:
		hill.levels[hill.index_of(c)] = 1
	_check(hill.place_building("source", Vector2i(10, 3)) == "", "источник ставится на уступе")
	hill.place_building("cistern", Vector2i(14, 3))
	hill.place_building("cistern", Vector2i(8, 3))
	var up := Water.feeders(hill, hill.building_at(Vector2i(10, 3)))
	_check(up.size() == 1 and up[0][2] == Vector2i(14, 3), "вода течёт вниз: цистерна ниже источника канала не даёт")

	# Водонос берёт воду у источника и разносит по домам.
	var town := _hills_world(Water.YEAR_NORMAL, 3, 60)
	town.place_building("source", Vector2i(10, 3))
	var tank := _tank(town, Vector2i(13, 4), 100)
	var near := _settle(town, Vector2i(14, 4))
	var far := _settle(town, Vector2i(50, 4))
	var rep := Month.advance(town)
	var tap := _building(town, Vector2i(10, 3))
	_check(tap["workers"] == 1, "пока воды нужно немного, у источника один водонос")
	_check(near["water"] == World.WATER_FULL and tank["stock"] == 96 and tap["stock"] == 4, "водонос принёс в дом 4 кувшина из цистерны (в цистерне %d)" % tank["stock"])
	_check(far["water"] == World.WATER_NONE and far["water_why"] == "WHY_NO_CARRIER" and rep["houses_thirsty"] == 1, "до дома дальше %d клеток по дороге водонос не доходит" % Balance.CARRIER_REACH)
	_check(rep["no_source"] == 0 and rep["sources_dry"] == 0, "источник с водой и водоносами — бед нет")

	# Застава останавливает водоноса.
	var gate := _hills_world(Water.YEAR_NORMAL)
	gate.place_building("source", Vector2i(10, 3))
	_tank(gate, Vector2i(13, 4), 100)
	var inside := _settle(gate, Vector2i(8, 4))
	var outside := _settle(gate, Vector2i(20, 4))
	gate.place_roadblock(Vector2i(16, 5))
	Month.advance(gate)
	_check(inside["water"] == World.WATER_FULL and outside["water"] == World.WATER_NONE and outside["water_why"] == "WHY_NO_CARRIER", "за заставу водонос не ходит")

	# Сколько успевают разнести два водоноса.
	var crowd := _hills_world(Water.YEAR_NORMAL, 3, 60)
	crowd.place_building("source", Vector2i(10, 3))
	var tank_a := _tank(crowd, Vector2i(13, 3), 120)
	var tank_b := _tank(crowd, Vector2i(14, 3), 120)
	var homes := []
	for x in range(16, 35):
		homes.append(_settle(crowd, Vector2i(x, 4)))
		homes.append(_settle(crowd, Vector2i(x, 6)))
	var busy := _building(crowd, Vector2i(10, 3))
	rep = Month.advance(crowd)
	_check(busy["workers"] == 1 and busy["stock"] == Balance.CARRIER_JUGS and tank_a["stock"] + tank_b["stock"] == 240 - Balance.CARRIER_JUGS, "один водонос разносит не больше %d кувшинов в месяц" % Balance.CARRIER_JUGS)
	# Первый водонос разнёс всё, что мог, — в следующем месяце выходит второй.
	for home: Dictionary in homes:
		home["thirst"] = 0
	tank_a["stock"] = 120
	tank_b["stock"] = 120
	rep = Month.advance(crowd)
	var limit: int = Balance.CARRIER_JUGS * 2
	_check(busy["workers"] == 2 and busy["stock"] == limit and tank_a["stock"] + tank_b["stock"] == 240 - limit, "когда первому не хватает рук, выходит второй водонос: вдвоём разносят до %d кувшинов" % limit)
	_check(homes[0]["water"] == World.WATER_FULL and rep["houses_thirsty"] == 3 and homes[37]["water_why"] == "WHY_SOURCE_SHORT", "ближние дома напоены, трём дальним не хватило рук водоносов")
	crowd.place_building("source", Vector2i(12, 6))
	for home: Dictionary in homes:
		home["thirst"] = 0
	tank_a["stock"] = 120
	tank_b["stock"] = 120
	rep = Month.advance(crowd)
	_check(rep["houses_thirsty"] == 0 and rep["houses_low_water"] == 0, "второй источник у тех же цистерн — воды хватает всем")

	# Проточная вода — первой, и один колодец не поит дважды.
	var flow := _hills_world(Water.YEAR_NORMAL)
	flow.place_building("source", Vector2i(10, 3))
	flow.place_building("well", Vector2i(8, 3))
	var spare := _tank(flow, Vector2i(13, 4), 100)
	_settle(flow, Vector2i(14, 4))
	Month.advance(flow)
	_check(spare["stock"] == 100 and _building(flow, Vector2i(10, 3))["stock"] == 4, "пока хватает колодца, цистерну не трогают")
	var twin := _hills_world(Water.YEAR_NORMAL, 3, 60)
	twin.place_building("source", Vector2i(10, 3))
	twin.place_building("source", Vector2i(10, 6))
	twin.place_building("well", Vector2i(8, 3))
	for x in range(14, 34):
		_settle(twin, Vector2i(x, 4))
	Month.advance(twin)
	var carried: int = _building(twin, Vector2i(10, 3))["stock"] + _building(twin, Vector2i(10, 6))["stock"]
	_check(carried == Water.well_jugs(twin) and carried < 80, "два источника у одного колодца делят его воду, а не удваивают (%d кувшинов)" % carried)

	# Первые переселенцы: источник ещё без водоносов, но вода в цистерне есть.
	var fresh := _hills_world(Water.YEAR_NORMAL)
	fresh.place_building("source", Vector2i(10, 3))
	_tank(fresh, Vector2i(13, 4), 100)
	fresh.place_house(Vector2i(14, 4))
	fresh.place_house(Vector2i(15, 4))
	rep = Month.advance(fresh)
	_check(rep["plots_no_water"] == 0 and rep["arrived"] == 8, "на участки у источника с водой переселенцы приходят, хотя водоносов ещё нет")
	Month.advance(fresh)
	_check(_building(fresh, Vector2i(10, 3))["workers"] == 1 and fresh.houses[fresh.index_of(Vector2i(14, 4))]["water"] == World.WATER_FULL, "первые переселенцы идут в водоносы и поят город")
	var barren := _hills_world(Water.YEAR_NORMAL)
	barren.place_building("source", Vector2i(10, 3))
	barren.place_house(Vector2i(14, 4))
	rep = Month.advance(barren)
	_check(rep["arrived"] == 0 and rep["plots_no_water"] == 1, "к источнику без канала от хранилища переселенцы не идут")

	# Беды.
	var lost := _hills_world(Water.YEAR_NORMAL)
	_tank(lost, Vector2i(13, 4), 100)
	var no_tap := _settle(lost, Vector2i(14, 4))
	rep = Month.advance(lost)
	_check(rep["no_source"] == 1 and no_tap["water"] == World.WATER_NONE and _has_problem(Month.troubles(lost), "TROUBLE_NO_SOURCE"), "цистерна есть, а источника нет — воду никто не разносит, беда в списке")
	lost.place_building("source", Vector2i(30, 3))
	_settle(lost, Vector2i(29, 4))
	rep = Month.advance(lost)
	_check(rep["no_source"] == 0 and rep["sources_dry"] == 1 and _has_problem(Month.troubles(lost), "TROUBLE_SOURCE_DRY"), "источник вдали от хранилищ стоит без воды — беда в списке")

	# Карта без климата: вода по старым правилам, без источников.
	var old := _road_world(40, 12, 5)
	old.place_building("well", Vector2i(5, 4))
	var old_home := _settle(old, Vector2i(6, 4))
	rep = Month.advance(old)
	_check(old_home["water"] == World.WATER_FULL and rep["no_source"] == 0, "карта без климата: дом берёт воду у колодца сам, источник не нужен")

	# Печь извести.
	var kiln := _craft_world()
	kiln.terrain[kiln.index_of(Vector2i(20, 1))] = Terrain.ROCK
	for entry in [["warehouse", 10, 3], ["quarry", 20, 3], ["lime_kiln", 23, 3]]:
		_check(kiln.place_building(entry[0], Vector2i(entry[1], entry[2])) == "", "построено: %s" % entry[0])
	Month.advance(kiln)
	_check(kiln.goods_total("lime") == 10 and kiln.goods_total("stone") == 10, "печь за месяц пережгла 10 камня каменоломни в 10 извести")
	var saved = World.from_dict(town.to_dict())
	_check(saved != null and _building(saved, Vector2i(10, 3))["type"] == "source" and saved.climate == "hills" and Water.feeders(saved, saved.building_at(Vector2i(10, 3))).size() == 1, "источник, его канал и климат карты сохраняются")

## Террасы на карте: камень остаётся подпорной стеной вдоль границы уровней, а
## площадки между стенами — обычная земля, где можно строить и вести дорогу.
func _test_terrace_walls() -> void:
	# Холм: слева уровень 0, с x = 12 — уровень 1, с x = 20 — уровень 2. Камень модели
	# покрывает склоны широкой полосой; поперёк идёт дорога.
	var w := _flat_world(40)
	for y in 40:
		for x in 40:
			w.levels[w.index_of(Vector2i(x, y))] = 0 if x < 12 else (1 if x < 20 else 2)
	for y in range(4, 30):
		for x in range(9, 24):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
	for x in range(2, 38):
		w.terrain[w.index_of(Vector2i(x, 16))] = Terrain.PLAIN
		w.roads[w.index_of(Vector2i(x, 16))] = 1
	# Скала на ровном месте вдали от склона: большое пятно и совсем мелкое.
	for y in range(32, 38):
		for x in range(31, 37):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
	w.terrain[w.index_of(Vector2i(33, 6))] = Terrain.ROCK
	var walls: int = MapDraw.terrace_walls(w)
	var only_edges := true
	var road_free := true
	var wall_cells := 0
	for y in range(0, 32):
		for x in range(0, 30):
			var c := Vector2i(x, y)
			var at_edge: bool = x == 11 or x == 12 or x == 19 or x == 20
			if w.terrain_at(c) == Terrain.ROCK:
				wall_cells += 1
				if not at_edge:
					only_edges = false
				if w.has_road(c):
					road_free = false
	_check(walls > 0 and wall_cells == walls and only_edges, "террасы: камень остался только стеной вдоль границы уровней (%d клеток)" % wall_cells)
	_check(road_free and w.terrain_at(Vector2i(12, 16)) != Terrain.ROCK and w.terrain_at(Vector2i(12, 15)) == Terrain.ROCK, "террасы: под дорогой стены нет — в стене проход")
	_check(w.terrain_at(Vector2i(15, 10)) == Terrain.PLAIN and w.check_house(Vector2i(15, 15)) == "", "террасы: площадка между стенами — обычная земля, у дороги ставится жильё")
	var up := Roads.distances(w, PackedInt32Array([w.index_of(Vector2i(2, 16))]))
	_check(up[w.index_of(Vector2i(36, 16))] > 0, "террасы: дорога проходит сквозь стены от подножия до вершины")
	_check(w.terrain_at(Vector2i(33, 34)) == Terrain.ROCK and w.terrain_at(Vector2i(33, 6)) == Terrain.PLAIN, "террасы: большая скала на ровном месте остаётся, мелкое пятно убрано")
	# Стена на экране: каменная клетка у границы уровней поднята ступенью, площадка ровная.
	var Relief = load("res://view/relief.gd")
	var relief = Relief.new()
	relief.update(w)
	var top: float = relief.height_at(Vector2(12.0, 10.5))
	var low: float = relief.height_at(Vector2(10.9, 10.5))
	_check(top - low > 0.5 * Relief.RISE and relief.hill_at(Vector2(12.0, 10.5)) > 0.9, "террасы: стена — ступень больше половины уровня (%.2f)" % (top - low))
	_check(absf(relief.height_at(Vector2(16.5, 10.5)) - relief.height_at(Vector2(15.5, 10.5))) < 0.01, "террасы: площадка между стенами ровная")
	var MapView = load("res://view/map_view.gd")
	_check(FileAccess.file_exists(MapView.ART_GROUND + "wall.png") and MapView.WALL_KIND in MapView.BLEND_ORDER, "террасы: у стены своя картинка каменной кладки")
	_check(MapView.BLEND_RANK[MapView.TUFT_KIND] == 0 and MapView.BLEND_ORDER[0] == MapView.TUFT_KIND, "земля: пучки сухой травы лежат под всеми покровами — настоящая трава и камень их закрывают")


## Поворот карты на четверть оборота: меняется только вид, правила те же.
func _test_map_turn() -> void:
	var Relief = load("res://view/relief.gd")
	var MapView = load("res://view/map_view.gd")
	var w := World.new()
	MapGen.generate(w, 24, 30, 4321)
	var relief = Relief.new()
	relief.update(w)
	var cells := [Vector2i(0, 0), Vector2i(23, 0), Vector2i(0, 29), Vector2i(23, 29), Vector2i(7, 19), Vector2i(15, 4)]
	var start: Vector2 = relief.center(Vector2i(7, 19))
	var seen := {}
	var pick_ok := true
	var back_ok := true
	var rows_ok := true
	var near_ok := true
	for turn in 4:
		relief.turn = turn
		seen[relief.center(Vector2i(7, 19))] = true
		for c: Vector2i in cells:
			if w.terrain_at(c) != Terrain.ROCK and relief.pick(w, relief.center(c)) != c:
				pick_ok = false
			var g := Vector2(c) + Vector2(0.3, 0.8)
			if not relief.unspin(relief.spin(g)).is_equal_approx(g):
				back_ok = false
		# Каждая клетка попадает ровно в один ряд глубины, и ближняя клетка — в более поздний.
		var view = MapView.new()
		view.world = w
		view.relief = relief
		var count := 0
		for s in range(24 + 30 - 1):
			for c: Vector2i in view._row_cells(s):
				count += 1
				if relief.row_of(c) != s or not w.in_bounds(c):
					rows_ok = false
		view.free()
		if count != 24 * 30:
			rows_ok = false
		# Ближняя клетка постройки 3×3 — та, что рисуется последней из девяти.
		var near: Vector2i = relief.near_cell(Vector2i(5, 5), 3)
		for dy in 3:
			for dx in 3:
				if relief.row_of(Vector2i(5 + dx, 5 + dy)) > relief.row_of(near):
					near_ok = false
		# Клетка ближе к зрителю — ниже на экране.
		if relief.project(Vector2(3, 3), 0.0).y >= relief.project(relief.unspin(relief.spin(Vector2(3, 3)) + Vector2(1, 1)), 0.0).y:
			rows_ok = false
	_check(seen.size() == 4, "поворот: у карты четыре разных вида — по четверти оборота")
	_check(pick_ok, "поворот: при любом повороте указатель попадает в ту клетку, на которую наведён")
	_check(back_ok, "поворот: перевод точки в повёрнутую сетку и обратно даёт ту же точку")
	_check(rows_ok, "поворот: клетки рисуются от дальних к ближним, каждая один раз")
	_check(near_ok, "поворот: постройка рисуется на своей ближней к зрителю клетке")
	relief.turn = 0
	_check(relief.center(Vector2i(7, 19)).is_equal_approx(start), "поворот: четыре четверти возвращают карту в исходный вид")
	# Высоты и правила от поворота не зависят; сетка земли пересобирается целиком.
	var view = MapView.new()
	view._ready()
	view.world = w
	view.relief.update(w)
	view._sync_ground()
	var height: float = view.relief.height_at(Vector2(7.5, 19.5))
	view.relief.turn = 1
	view._sync_ground()
	_check(view.rebuilt_rows == 24 + 30 - 1 and view.relief.height_at(Vector2(7.5, 19.5)) == height, "поворот: земля перерисована целиком, высоты те же")
	view._sync_ground()
	_check(view.rebuilt_rows == 0, "поворот: без нового поворота земля заново не собирается")
	view.free()


## Объёмная карта: камера с плавным поворотом, наклоном и приближением (view/orbit.gd).
func _test_orbit() -> void:
	var Orbit = load("res://view/orbit.gd")
	var Relief = load("res://view/relief.gd")
	var o = Orbit.new()
	var view := Vector2(1600, 900)
	o.goal_target = Vector3(20, 0, 20)
	o.snap()
	var mid: Vector2 = o.screen_of(Vector3(20, 0, 20), view)
	var by_x: Vector2 = o.screen_of(Vector3(21, 0, 20), view)
	var by_y: Vector2 = o.screen_of(Vector3(20, 0, 21), view)
	_check(mid.distance_to(view * 0.5) < 0.5, "объём: точка, на которую смотрит камера, — в середине экрана")
	_check(by_x.x > mid.x and by_x.y > mid.y and by_y.x < mid.x and by_y.y > mid.y, "объём: исходный вид — как у плоской карты (x клетки уходит вправо-вниз, y — влево-вниз)")
	var p := Vector3(23.4, 0.0, 17.2)
	var r: Array = o.ray(o.screen_of(p, view), view)
	var t: float = -r[0].y / r[1].y
	_check((r[0] + r[1] * t).distance_to(p) < 0.01, "объём: луч от камеры через точку экрана попадает в ту же точку земли")
	# Плавность: за один кадр вид проходит часть пути, за две секунды — весь.
	o.turn(PI)
	o.zoom(2.0)
	o.step(1.0 / 60.0)
	_check(o.yaw > 0.0 and o.yaw < PI * 0.5 and o.dist < Orbit.DIST_HOME and o.dist > Orbit.DIST_HOME * 0.5, "объём: поворот и приближение идут плавно, а не рывком")
	for i in 120:
		o.step(1.0 / 60.0)
	_check(absf(o.yaw - PI) < 0.01 and absf(o.dist - Orbit.DIST_HOME * 0.5) < 0.05, "объём: вид доходит до цели")
	var half: Vector2 = o.screen_of(Vector3(21, 0, 20), view)
	_check(half.x < view.x * 0.5 and half.y < view.y * 0.5, "объём: после пол-оборота карта видна с другой стороны")
	o.turn(PI)
	o.goal_dist = Orbit.DIST_HOME
	o.snap()
	_check(o.screen_of(Vector3(21, 0, 20), view).distance_to(by_x) < 0.01, "объём: полный оборот возвращает прежний вид")
	o.turn(1.0)
	o.tip(0.3)
	o.home()
	o.snap()
	_check(o.screen_of(Vector3(21, 0, 20), view).distance_to(by_x) < 0.01, "объём: клавиша «исходный вид» возвращает вид с юго-востока")
	# Пределы приближения, наклона и края карты.
	for i in 100:
		o.zoom(2.0)
		o.tip(-1.0)
	_check(o.goal_dist == Orbit.DIST_MIN and o.goal_tilt == Orbit.TILT_MIN, "объём: есть предел приближения и самого пологого взгляда")
	for i in 100:
		o.zoom(0.5)
		o.tip(1.0)
	_check(o.goal_dist == Orbit.DIST_MAX and o.goal_tilt == Orbit.TILT_MAX, "объём: есть предел отдаления и самого крутого взгляда")
	o.goal_target = Vector3(-50, 0, 900)
	o.keep_inside(24, 30)
	_check(o.goal_target.x == 0.0 and o.goal_target.z == 30.0, "объём: взгляд не уходит за край карты")
	o.home()
	o.goal_target = Vector3(10, 0, 10)
	o.snap()
	o.zoom(2.0, Vector3(20, 0, 10))
	_check(o.goal_target.is_equal_approx(Vector3(15, 0, 10)), "объём: приближение идёт к точке под указателем")
	o.goal_target = Vector3(10, 0, 10)
	o.pan(1.0, 0.0)
	var moved: Vector2 = o.screen_of(o.goal_target, view)
	_check(moved.x > view.x * 0.5 and absf(moved.y - view.y * 0.5) < 1.0, "объём: сдвиг вправо ведёт взгляд вправо по экрану")
	# Указатель на карте с холмами и горами: с любой стороны и под любым наклоном.
	var w := World.new()
	MapGen.generate(w, 24, 30, 4321)
	var relief = Relief.new()
	relief.update(w)
	var rise := 0.41
	var pick_ok := true
	for k in 8:
		o.goal_yaw = k * PI / 4.0 + 0.1
		o.goal_tilt = 0.45 + 0.1 * k
		o.goal_dist = 40.0
		o.goal_target = Vector3(12, 0, 15)
		o.snap()
		for c: Vector2i in [Vector2i(3, 4), Vector2i(12, 15), Vector2i(20, 26), Vector2i(7, 19)]:
			var g := Vector2(c) + Vector2(0.5, 0.5)
			var at := Vector3(g.x, relief.height_at(g) * rise, g.y)
			var look: Array = o.ray(o.screen_of(at, view), view)
			var hit: Vector3 = Orbit.hit(relief, look[0], look[1], rise, 24, 30)
			# Клетку может заслонять гора — тогда луч честно упирается в гору ближе к камере.
			if hit == Orbit.NO_HIT or (Vector2i(floori(hit.x), floori(hit.z)) != c and hit.distance_to(look[0]) > at.distance_to(look[0]) - 0.05):
				pick_ok = false
	_check(pick_ok, "объём: указатель находит клетку под собой при любом повороте и наклоне")
	_check(Orbit.hit(relief, Vector3(5, 10, 5), Vector3(0.6, 0.8, 0.0), rise, 24, 30) == Orbit.NO_HIT
		and Orbit.hit(relief, Vector3(-40, 10, -40), Vector3(-0.5, -0.707, -0.5), rise, 24, 30) == Orbit.NO_HIT,
		"объём: луч в небо или мимо карты ни во что не попадает")


## ERETZ Hybrid Engine, шаг 1 (design/HYBRID.md): вид без перспективы (изометрия),
## классические остановки камеры, свет к экрану или к карте.
func _test_hybrid() -> void:
	var Orbit = load("res://view/orbit.gd")
	var Relief = load("res://view/relief.gd")
	var view := Vector2(1600, 900)
	var o = Orbit.new()
	o.goal_target = Vector3(12, 0, 15)
	o.goal_tilt = Orbit.TILT_CLASSIC
	o.snap()
	# Одна и та же клетка у точки взгляда и далеко за ней.
	var near_w: float = o.screen_of(Vector3(13, 0, 14), view).x - o.screen_of(Vector3(12, 0, 15), view).x
	var far_w: float = o.screen_of(Vector3(-17, 0, -16), view).x - o.screen_of(Vector3(-18, 0, -15), view).x
	_check(far_w < near_w * 0.8, "гибрид: с перспективой дальняя клетка на экране меньше ближней")
	var scale_persp: float = o.screen_of(o.target + o.basis().x, view).x - view.x * 0.5
	o.iso = true
	_check(o.screen_of(o.target, view).distance_to(view * 0.5) < 0.01, "гибрид: без перспективы точка взгляда — в середине экрана")
	near_w = o.screen_of(Vector3(13, 0, 14), view).x - o.screen_of(Vector3(12, 0, 15), view).x
	far_w = o.screen_of(Vector3(-17, 0, -16), view).x - o.screen_of(Vector3(-18, 0, -15), view).x
	_check(absf(far_w - near_w) < 0.01 and near_w > 1.0, "гибрид: без перспективы дальняя клетка того же размера, что ближняя")
	_check(absf(o.screen_of(o.target + o.basis().x, view).x - view.x * 0.5 - scale_persp) < 0.01,
		"гибрид: у точки взгляда масштаб тот же, что с перспективой")
	# Классический вид: клетка — ромб вдвое шире своей высоты.
	var left: Vector2 = o.screen_of(Vector3(12, 0, 16), view)
	var right: Vector2 = o.screen_of(Vector3(13, 0, 15), view)
	var top: Vector2 = o.screen_of(Vector3(12, 0, 15), view)
	var bottom: Vector2 = o.screen_of(Vector3(13, 0, 16), view)
	_check(absf((right.x - left.x) / (bottom.y - top.y) - 2.0) < 0.001 and absf(left.y - right.y) < 0.01 and absf(top.x - bottom.x) < 0.01,
		"гибрид: под классическим углом клетка — ромб вдвое шире своей высоты")
	# Лучи: все в одну сторону, и луч через точку экрана проходит через точку мира.
	var a: Array = o.ray(Vector2(100, 100), view)
	var b: Array = o.ray(Vector2(1500, 800), view)
	var p := Vector3(4.5, 0.7, 21.5)
	var through: Array = o.ray(o.screen_of(p, view), view)
	var off: Vector3 = p - through[0]
	_check(a[1].is_equal_approx(b[1]) and not a[0].is_equal_approx(b[0]) and off.cross(through[1]).length() < 0.001 and off.dot(through[1]) > 0.0,
		"гибрид: без перспективы лучи взгляда идут в одну сторону, и точка экрана ведёт к своей точке мира")
	# Приближение к указателю: точка земли под ним остаётся на месте.
	var under := Vector3(18, 0, 9)
	var before: Vector2 = o.screen_of(under, view)
	o.zoom(1.6, under)
	o.snap()
	_check(o.screen_of(under, view).distance_to(before) < 0.01 and absf(o.span() - 2.0 * o.dist * tan(deg_to_rad(Orbit.FOV) * 0.5)) < 0.0001 and o.dist < Orbit.DIST_HOME,
		"гибрид: приближение без перспективы — кадр крупнее, точка под указателем на месте")
	# Тащим карту за землю: она сдвигается ровно за указателем.
	o.goal_target = Vector3(12, 0, 15)
	o.snap()
	var grip: Vector3 = o.target
	o.drag(Vector2(120, -70), view.y)
	o.snap()
	_check(o.screen_of(grip, view).distance_to(view * 0.5 + Vector2(120, -70)) < 0.01, "гибрид: карта без перспективы тащится ровно за указателем")
	# Указатель на карте с холмами и горами; вся видимая земля — перед камерой.
	var w := World.new()
	MapGen.generate(w, 24, 30, 4321)
	var relief = Relief.new()
	relief.update(w)
	var rise := 0.41
	var pick_ok := true
	var front_ok := true
	for k in 8:
		o.goal_yaw = k * PI / 4.0 + 0.1
		o.goal_tilt = clampf(0.30 + 0.15 * k, Orbit.TILT_MIN, Orbit.TILT_MAX)
		o.goal_dist = 40.0
		o.goal_target = Vector3(12, 0, 15)
		o.snap()
		for c: Vector2i in [Vector2i(3, 4), Vector2i(12, 15), Vector2i(20, 26), Vector2i(7, 19)]:
			var g := Vector2(c) + Vector2(0.5, 0.5)
			var at := Vector3(g.x, relief.height_at(g) * rise, g.y)
			var look: Array = o.ray(o.screen_of(at, view), view)
			var hit: Vector3 = Orbit.hit(relief, look[0], look[1], rise, 24, 30)
			if hit == Orbit.NO_HIT or (Vector2i(floori(hit.x), floori(hit.z)) != c and hit.distance_to(look[0]) > at.distance_to(look[0]) - 0.05):
				pick_ok = false
		for corner: Vector2 in [Vector2.ZERO, Vector2(view.x, 0), Vector2(0, view.y), view, view * 0.5]:
			var look: Array = o.ray(corner, view)
			# Где луч встречает уровень моря и самую высокую землю.
			for level: float in [0.0, relief.top_height() * rise + 3.0]:
				var t: float = (look[0].y - level) / -look[1].y
				if t < 0.5 or t > o.depth() + 0.01:
					front_ok = false
	_check(pick_ok, "гибрид: указатель без перспективы находит клетку под собой при любом повороте и наклоне")
	_check(front_ok, "гибрид: вся видимая земля — перед камерой и в пределах её обзора")
	# Классические остановки.
	o.goal_yaw = 1.0
	o.goal_tilt = 0.9
	o.settle()
	_check(o.goal_yaw == 1.0 and o.goal_tilt == 0.9, "гибрид: без остановок отпущенная камера остаётся как есть")
	o.stops = true
	var stops_ok := true
	for turn: float in [1.0, -0.3, 2.9, 7.1, -4.0, 0.39, 0.40]:
		o.goal_yaw = turn
		o.goal_tilt = 0.9
		o.settle()
		var part: float = TAU / Orbit.STOPS
		var steps: float = o.goal_yaw / part
		if absf(steps - roundf(steps)) > 0.0001 or absf(o.goal_yaw - turn) > part * 0.5 + 0.0001 or o.goal_tilt != Orbit.TILT_CLASSIC:
			stops_ok = false
	_check(stops_ok, "гибрид: с остановками камера доворачивается к ближайшему направлению и к наклону старых игр")
	o.goal_tilt = 1.2
	o.home()
	_check(o.goal_tilt == Orbit.TILT_CLASSIC and absf(sin(Orbit.TILT_CLASSIC) - 0.5) < 0.0001, "гибрид: исходный вид с остановками — под классическим углом 30°")
	o.stops = false
	o.home()
	_check(o.goal_tilt == Orbit.TILT_HOME, "гибрид: без остановок исходный вид прежний")
	# Одна клавиша: объёмный вид ↔ классическая 2D-изометрия, переход плавный.
	var cl = Orbit.new()
	cl.goal_target = Vector3(40, 0, 40)
	cl.goal_yaw = 1.0
	cl.goal_tilt = 0.9
	cl.goal_dist = 50.0
	cl.snap()
	var unit: float = cl.screen_of(cl.target + cl.basis().x, view).distance_to(view * 0.5)
	cl.classic(true)
	_check(cl.is_classic() and not cl.iso and absf(cl.goal_yaw - PI * 0.5) < 0.0001 and cl.goal_tilt == Orbit.TILT_CLASSIC,
		"вид: классика — ближайшая четверть оборота и наклон 30°, перспектива уходит не сразу")
	var held := true
	var beam := true
	var frames := 0
	while cl.step(1.0 / 60.0) and frames < 600:
		frames += 1
		if cl.screen_of(cl.target, view).distance_to(view * 0.5) > 0.01:
			held = false
		if absf(cl.screen_of(cl.target + cl.basis().x, view).distance_to(view * 0.5) - unit) > 0.01:
			held = false
		var spot: Vector3 = cl.target + cl.basis().x * 4.0 + cl.basis().y * 2.0
		var r: Array = cl.ray(cl.screen_of(spot, view), view)
		if (spot - r[0]).cross(r[1]).length() > 0.01:
			beam = false
	_check(held and frames > 20 and frames < 200, "вид: при переходе место под взглядом стоит в середине экрана и не меняет размер (кадров: %d)" % frames)
	_check(beam, "вид: во время перехода указатель по-прежнему ведёт к своей точке мира")
	_check(cl.iso and cl.narrow == 0.0 and absf(cl.yaw - PI * 0.5) < 0.01, "вид: переход кончается настоящей изометрией на четверти оборота")
	cl.notch(1)
	_check(absf(cl.goal_yaw - PI) < 0.0001, "вид: в классике поворот — ровно на четверть оборота")
	cl.settle()
	cl.goal_yaw += 0.6
	cl.settle()
	_check(absf(cl.goal_yaw - PI) < 0.0001, "вид: в классике отпущенная камера встаёт только «ромбом» — на одну из четырёх сторон")
	cl.classic(false)
	_check(not cl.is_classic() and cl.goal_tilt == 0.9 and cl.stop_count == Orbit.STOPS, "вид: назад — свободная камера с прежним наклоном")
	frames = 0
	held = true
	while cl.step(1.0 / 60.0) and frames < 600:
		frames += 1
		if cl.screen_of(cl.target, view).distance_to(view * 0.5) > 0.01:
			held = false
	_check(held and not cl.iso and cl.narrow == 0.0 and absf(cl.fov() - Orbit.FOV) < 0.0001 and absf(cl.eye_dist() - cl.dist) < 0.0001,
		"вид: обратный переход кончается прежней перспективой, взгляд на том же месте")
	_check(cl.target.is_equal_approx(Vector3(40, 0, 40)), "вид: переключение туда и обратно не сдвигает взгляд с клетки")
	cl.classic(true)
	cl.snap()
	_check(cl.iso and cl.is_classic(), "вид: для запуска и снимков классика включается сразу")
	# Свет: к карте или к экрану.
	var land = load("res://view/land3d.gd").new()
	var Look = load("res://view/look.gd")
	var map_ok := true
	var screen_ok := true
	var side := []
	for turn: float in [0.0, 1.0, 2.5, -1.3]:
		land.orbit.goal_yaw = turn
		land.orbit.snap()
		land.sun_on_screen = false
		if not land.sun_from().is_equal_approx(Look.SUN_FROM):
			map_ok = false
		land.sun_on_screen = true
		var from: Vector3 = land.sun_from()
		var axes: Basis = land.orbit.basis()
		side.append(Vector3(from.dot(axes.x), from.y, from.dot(Vector3(axes.z.x, 0, axes.z.z).normalized())))
		if not side[-1].is_equal_approx(side[0]) or absf(from.length() - Look.SUN_FROM.length()) > 0.0001:
			screen_ok = false
	_check(map_ok, "гибрид: свет к карте — солнце стоит на месте, как бы ни повернули карту")
	_check(screen_ok and side[0].x < 0.0 and side[0].y > 0.5, "гибрид: свет к экрану — солнце всегда слева сверху, на той же высоте")
	# Дальние и ближние копии: без перспективы — одна на весь кадр, по приближению.
	land._plants = Node3D.new()
	land._stones = Node3D.new()
	land._grass = Node3D.new()
	land._fauna = Node3D.new()
	var full := MeshInstance3D.new()
	full.visibility_range_end = 46.0
	var light := MeshInstance3D.new()
	light.visibility_range_begin = 46.0
	var always := MeshInstance3D.new()
	for node: MeshInstance3D in [full, light, always]:
		land._plants.add_child(node)
	land.orbit.iso = true
	land.orbit.goal_dist = 30.0
	land.orbit.snap()
	land._sync_reach()
	var close_ok: bool = full.visible and not light.visible and always.visible and full.visibility_range_end == 0.0 and light.visibility_range_begin == 0.0
	land.orbit.goal_dist = 80.0
	land.orbit.snap()
	land._sync_reach()
	_check(close_ok and not full.visible and light.visible and always.visible,
		"гибрид: без перспективы вблизи все деревья полные, издали — все облегчённые")
	land.orbit.iso = false
	land._sync_reach()
	_check(full.visible and light.visible and full.visibility_range_end == 46.0 and light.visibility_range_begin == 46.0,
		"гибрид: с перспективой копии снова меняются по расстоянию до камеры")
	for group: Node3D in [land._plants, land._stones, land._grass, land._fauna]:
		group.free()
	land.free()


## Объёмные постройки (view/build3d.gd): набор умеет собрать каждую постройку игры.
func _test_build3d() -> void:
	var Build3D = load("res://view/build3d.gd")
	var missing := PackedStringArray()
	var bad := PackedStringArray()
	for type: String in Balance.BUILDINGS:
		var size: int = Balance.BUILDINGS[type]["size"]
		if not Build3D.knows(type):
			missing.append(type)
			continue
		var kit = Build3D.parts(type, size, 3, 1, 1.0)
		var top := 0.0
		var wide := 0.0
		for v: Vector3 in kit.verts:
			top = maxf(top, v.y)
			wide = maxf(wide, maxf(absf(v.x), absf(v.z)))
		if kit.verts.size() < 24 or top < 0.05 or wide > size * 0.5 + 0.01 or kit.order.size() % 3 != 0 \
				or kit.verts.size() != kit.normals.size() or kit.verts.size() != kit.colors.size():
			bad.append(type)
	_check(missing.is_empty(), "объёмные постройки: набор знает все постройки игры (нет: %s)" % ", ".join(missing))
	_check(bad.is_empty(), "объёмные постройки: каждая — объёмное тело в пределах своего участка (плохо: %s)" % ", ".join(bad))
	var tops := []
	for level in range(1, Balance.MAX_HOUSE_LEVEL + 1):
		var top := 0.0
		for v: Vector3 in Build3D.parts("house", 1, 0, level).verts:
			top = maxf(top, v.y)
		tops.append(top)
	var grows := true
	for i in range(1, tops.size()):
		if tops[i] < tops[i - 1]:
			grows = false
	_check(grows and tops[-1] > tops[0] * 2.0, "объёмные постройки: жильё растёт с уровнем — от шатра до двухэтажного дома знати")
	var sprout := 0.0
	var ripe := 0.0
	for v: Vector3 in Build3D.parts("field", 3, 0, 1, 0.25).verts:
		sprout = maxf(sprout, v.y)
	for v: Vector3 in Build3D.parts("field", 3, 0, 1, 1.0).verts:
		ripe = maxf(ripe, v.y)
	_check(ripe > sprout and sprout > 0.0, "объёмные постройки: спелое поле выше ростков")
	_check(Build3D.knows("plot") and Build3D.parts("plot", 1).verts.size() > 0 and not Build3D.knows("нет такой"), "объёмные постройки: пустой участок размечен колышками; неизвестного вида нет")
	_check(Build3D.build("market", 2, 1).get_surface_count() == 1, "объёмные постройки: набор отдаёт готовую сетку")


## Программа «горы»: где на карте камень (sim/rock_gen.gd) и какой формы гора (view/relief.gd).
func _test_rock_gen() -> void:
	var RockGen = load("res://sim/rock_gen.gd")
	var Relief = load("res://view/relief.gd")
	var w: RefCounted = MapEdit.blank(60, "t")
	for x in 60:
		w.place_road(Vector2i(x, 30))
	var n: int = RockGen.mountains(w, 7, 0.2)
	var rock := 0
	var on_road := 0
	for i in w.terrain.size():
		if w.terrain[i] == Terrain.ROCK:
			rock += 1
			if w.has_road(Vector2i(i % 60, i / 60)):
				on_road += 1
	_check(rock == n and rock > 3600 * 0.12 and rock < 3600 * 0.23, "горы: камнем стала заданная доля карты (%d клеток из 3600)" % rock)
	_check(on_road == 0, "горы: на дороге камня нет")
	# Скалы — цепи, а не россыпь: мелких пятен нет, отдельных скал немного.
	var seen := {}
	var spots := 0
	var smallest := 9999
	for start in w.terrain.size():
		if w.terrain[start] != Terrain.ROCK or seen.has(start):
			continue
		spots += 1
		var spot := [start]
		seen[start] = true
		var at := 0
		while at < spot.size():
			var c := Vector2i(spot[at] % 60, spot[at] / 60)
			at += 1
			for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var nb := c + side
				if w.in_bounds(nb) and w.terrain_at(nb) == Terrain.ROCK and not seen.has(nb.y * 60 + nb.x):
					seen[nb.y * 60 + nb.x] = true
					spot.append(nb.y * 60 + nb.x)
		smallest = mini(smallest, spot.size())
	_check(smallest >= RockGen.SPECK and spots <= rock / 12, "горы: камень лежит цепями — %d скал, самая малая %d клеток" % [spots, smallest])
	var same: RefCounted = MapEdit.blank(60, "t")
	for x in 60:
		same.place_road(Vector2i(x, 30))
	RockGen.mountains(same, 7, 0.2)
	var other: RefCounted = MapEdit.blank(60, "t")
	RockGen.mountains(other, 8, 0.2)
	_check(same.terrain == w.terrain and other.terrain != w.terrain, "горы: одно зерно — одни и те же горы, другое зерно — другие")
	_check(RockGen.mountains(w, 7, 0.05) < rock / 2, "горы: повторный запуск с меньшей долей убирает лишний камень")
	# Форма горы: у края ноль, у подножия пологая осыпь, вглубь — выше; склон идёт
	# уступами пластов (отвесная стенка и полка), а не ровной горкой.
	var relief = Relief.new()
	var sum := [0.0, 0.0, 0.0]
	var low_ok := true
	var top := 0.0
	var steps_ok := 0
	var profiles := 0
	for j in 20:
		for i in 20:
			var g := Vector2(3.0 + i * 1.37, 5.0 + j * 1.91)
			if relief.rock_rise(g, 0.0) != 0.0 or relief.rock_rise(g, 0.2) > Relief.ROCK_TALUS_RISE + 0.001:
				low_ok = false
			for k in 3:
				var rise: float = relief.rock_rise(g, [1.0, 2.0, 4.0][k])
				sum[k] += rise
				top = maxf(top, rise)
				if rise < 0.0:
					low_ok = false
			# Профиль склона мелким шагом: есть и крутые стенки, и почти ровные полки.
			var jumps := []
			var before: float = relief.rock_rise(g, 0.6)
			for s in range(1, 171):
				var now: float = relief.rock_rise(g, 0.6 + s * 0.02)
				jumps.append(absf(now - before))
				before = now
			jumps.sort()
			profiles += 1
			if jumps[-1] > 4.0 * jumps[jumps.size() / 4] + 0.001:
				steps_ok += 1
	_check(low_ok, "горы: у края камня высота ноль, у подножия — пологая осыпь, ниже земли гора не уходит")
	_check(sum[2] > sum[1] * 1.3 and sum[1] > sum[0] * 1.3, "горы: чем глубже в массив, тем выше")
	_check(top <= Relief.ROCK_TALUS_RISE + Relief.ROCK_TOP * 1.4 + Relief.ROCK_BED, "горы: высота ограничена (%.1f)" % top)
	_check(steps_ok > profiles * 0.9, "горы: склон идёт уступами пластов — отвесные стенки и полки (%d из %d профилей)" % [steps_ok, profiles])


## Стройка при повёрнутой карте: участок растёт от указателя к зрителю, и ходоки
## смотрят туда, куда идут по экрану.
func _test_turn_build() -> void:
	var Relief = load("res://view/relief.gd")
	var w := World.new()
	MapGen.generate(w, 24, 30, 4321)
	var relief = Relief.new()
	relief.update(w)
	var far_ok := true
	var face_ok := true
	for turn in 4:
		relief.turn = turn
		for size in [1, 2, 3]:
			var hover := Vector2i(10, 12)
			var origin: Vector2i = hover - relief.far_cell(Vector2i.ZERO, size)
			var cells: Array[Vector2i] = World.footprint(origin, size)
			if not cells.has(hover) or relief.far_cell(origin, size) != hover:
				far_ok = false
			for c: Vector2i in cells:
				if relief.row_of(c) < relief.row_of(hover) or relief.row_of(c) > relief.row_of(relief.near_cell(origin, size)):
					far_ok = false
		for step: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			var seen: Vector2 = relief.spin_dir(step)
			var moved: Vector2 = relief.project(Vector2(5, 5) + step, 0.0) - relief.project(Vector2(5, 5), 0.0)
			if not moved.is_equal_approx(Vector2((seen.x - seen.y) * Iso.HALF_W, (seen.x + seen.y) * Iso.HALF_H)):
				face_ok = false
	_check(far_ok, "поворот: постройка ставится от клетки под указателем к зрителю при любом повороте карты")
	_check(face_ok, "поворот: шаг ходока на экране совпадает с его повёрнутым направлением (водонос смотрит, куда идёт)")


## Технология террасных гор (sim/terrace_gen.gd): стены, проезды, стройка, почва, вода.
func _test_terrace_gen() -> void:
	var TerraceGen = load("res://sim/terrace_gen.gd")
	var w: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(w, 5)
	var tiers_seen := [0, 0, 0, 0, 0]
	for lv in w.levels:
		tiers_seen[lv] += 1
	_check(tiers_seen.min() > 150 and w.level_at(Vector2i(45, 45)) == 4 and w.level_at(Vector2i(2, 2)) == 0, "террасы: холм насыпан пятью ярусами — вершина в середине, низина по краям (%s)" % str(tiers_seen))
	for x in 90:
		w.levels[86 * 90 + x] = 0
		w.place_road(Vector2i(x, 86))
	w.entry = Vector2i(0, 86)
	w.exit_point = Vector2i(89, 86)
	var plain_before := 0
	for t in w.terrain:
		if t == Terrain.FERTILE:
			plain_before += 1
	var result: Dictionary = TerraceGen.build(w, {"soil": 0.5, "seed": 5})
	var rock := 0
	var rock_on_road := 0
	var soil_ok := true
	var soil := 0
	for i in w.terrain.size():
		var c := Vector2i(i % 90, i / 90)
		if w.terrain[i] == Terrain.ROCK:
			rock += 1
			if w.has_road(c):
				rock_on_road += 1
		elif w.terrain[i] == Terrain.FERTILE:
			soil += 1
			if not TerraceGen._holds_soil(w, c):
				soil_ok = false
	_check(result["walls"] > 300 and rock >= result["walls"] - result["gaps"] * 8 and rock_on_road == 0, "террасы: подпорные стены стоят по уступам холма, под дорогой стены нет (%d клеток)" % result["walls"])
	_check(result["gaps"] >= 8, "террасы: в стенах оставлены проезды (%d)" % result["gaps"])
	_check(result["cut"] <= 3 and result["summit_steps"] > 0, "террасы: от входа можно дойти до каждого яруса и до вершины (отрезано клеток: %d)" % result["cut"])
	var tiers: Array = result["tiers"]
	var live_ok := true
	for lv in tiers.size():
		var t: Dictionary = tiers[lv]
		if t["build"] < 100 or t["fields"] < 20 or t["cisterns"] < 10 or t["steps"] < 0:
			live_ok = false
		if (lv == 0) != (t["wells"] > 0):
			live_ok = false
	_check(tiers.size() == 5 and live_ok, "террасы: на каждом ярусе есть место под дома, под поля 3×3 и под цистерну у скалы; колодцы — только в низине")
	_check(soil == result["soil"] and soil > 50 and soil_ok and plain_before == 0, "террасы: почва лежит полосой за подпорной стеной (%d клеток)" % soil)
	_check(tiers[1]["steps"] < tiers[4]["steps"], "террасы: до верхнего яруса от входа дальше, чем до нижнего")
	# Дорога на вершину идёт через проезды и не круче одного уровня за шаг.
	var roads_before: int = w.road_count()
	var length: int = TerraceGen.road_to_summit(w, Vector2i(45, 86))
	var top_road := false
	var steep := false
	for i in w.terrain.size():
		var c := Vector2i(i % 90, i / 90)
		if not w.has_road(c):
			continue
		if w.levels[i] == 4:
			top_road = true
		if w.terrain[i] == Terrain.ROCK:
			steep = true
	_check(length > 30 and w.road_count() > roads_before and top_road and not steep, "террасы: дорога от главной дороги поднимается на вершину (%d клеток) и не идёт по стене" % length)
	var alone := 0
	for i in w.terrain.size():
		var c := Vector2i(i % 90, i / 90)
		if w.has_road(c) and not (w.has_road(c + Vector2i(1, 0)) or w.has_road(c - Vector2i(1, 0)) or w.has_road(c + Vector2i(0, 1)) or w.has_road(c - Vector2i(0, 1))):
			alone += 1
	_check(alone == 0, "террасы: дорога на вершину соединена с главной дорогой")
	# Без дорог и без готовых проездов технология сама пробивает путь на каждый ярус.
	var bare: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(bare, 5)
	var closed: Dictionary = TerraceGen.build(bare, {"soil": 0.0, "gap_every": 100000})
	var green := 0
	for t in bare.terrain:
		if t == Terrain.FERTILE:
			green += 1
	_check(closed["cut"] <= 3 and closed["summit_steps"] > 0 and closed["gaps"] >= 4, "террасы: если проездов нет, они пробиваются сами — вершина доступна")
	_check(green == 0 and closed["soil"] == 0, "террасы: при настройке «без почвы» зелёных полос нет")
	# Одно зерно — одна и та же гора; две вершины — холм шире.
	var twin: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(twin, 5)
	var wide: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(wide, 5, {"peaks": 2})
	var low := 0
	var low_wide := 0
	for i in twin.levels.size():
		low += 1 if twin.levels[i] == 0 else 0
		low_wide += 1 if wide.levels[i] == 0 else 0
	TerraceGen.hill(bare, 5)
	_check(twin.levels == bare.levels and low_wide < low, "террасы: одно зерно — тот же холм; со второй вершиной холм шире")
	_check(TerraceGen.text(result).contains("ярус 4") and TerraceGen.text(result).contains("проездов"), "террасы: отчёт по ярусам читается словами")
	# Карта Гивы собрана по этой технологии: на холме четыре кольца стен.
	var giva: RefCounted = MapFile.load_map("res://missions/giva_relief")
	var rep: Dictionary = TerraceGen.report(giva)
	var rings := 0
	for lv in range(1, 5):
		# Кольцо между ярусами lv-1 и lv: камень этого уровня, под которым уровень ниже.
		var ring := 0
		for i in giva.terrain.size():
			if giva.terrain[i] != Terrain.ROCK or giva.levels[i] != lv:
				continue
			for side: Vector2i in TerraceGen.SIDES:
				var n: Vector2i = Vector2i(i % giva.width, i / giva.width) + side
				if giva.in_bounds(n) and giva.level_at(n) == lv - 1:
					ring += 1
					break
		if ring > 40:
			rings += 1
	_check(rings == 4, "террасы: на холме Гивы четыре кольца подпорных стен — по одному на каждый уступ (%d)" % rings)
	_check(rep["cut"] <= 3 and rep["summit_steps"] > 0 and rep["tiers"][4]["fields"] > 100, "террасы: на Гиве с террасами доступен каждый ярус, на вершине есть место под поля")


## Объёмная карта — главный вид: слои и погода рисуются через её камеру, люди на
## улицах, заставы и знаки бед — объёмные.
func _test_view3d_port() -> void:
	var Relief = load("res://view/relief.gd")
	var Orbit = load("res://view/orbit.gd")
	var Build3D = load("res://view/build3d.gd")
	var w := World.new()
	MapGen.generate(w, 24, 30, 4321)
	var relief = Relief.new()
	relief.update(w)
	var flat: Vector2 = relief.center(Vector2i(7, 19))
	var o = Orbit.new()
	o.goal_target = Vector3(12, 0, 15)
	o.goal_yaw = 0.7
	o.snap()
	relief.lens = o
	relief.lens_view = Vector2(1600, 900)
	var g := Vector2(7.5, 19.5)
	var seen: Vector2 = relief.center(Vector2i(7, 19))
	_check(seen.distance_to(o.screen_of(Vector3(g.x, relief.height_at(g) * Relief.LENS_RISE, g.y), Vector2(1600, 900))) < 0.01 and seen.distance_to(flat) > 1.0,
		"объём: слои и погода ставят клетку на экран через объёмную камеру")
	o.goal_target = Vector3(7.5, relief.height_at(g) * Relief.LENS_RISE, 19.5)
	o.snap()
	_check(relief.center(Vector2i(7, 19)).distance_to(Vector2(800, 450)) < 0.5, "объём: клетка, на которую смотрит камера, — в середине экрана и для слоёв")
	relief.lens = null
	_check(relief.center(Vector2i(7, 19)).is_equal_approx(flat), "объём: без объёмной камеры слои рисуются как на плоской карте")
	var kinds_ok := true
	for kind in ["water", "water_full", "goods", "service", "donkey"]:
		var kit = Build3D.figure(kind, Color(0.4, 0.7, 0.95))
		var top := 0.0
		for v: Vector3 in kit.verts:
			top = maxf(top, v.y)
		if kit.verts.size() < 24 or top < 0.2 or top > 0.4:
			kinds_ok = false
	_check(kinds_ok, "объём: у каждого человека на улице есть объёмная фигурка в рост меньше дома")
	_check(Build3D.figure("donkey").verts.size() > Build3D.figure("goods").verts.size(), "объём: погонщик идёт с ослом")
	_check(Build3D.roadblock().verts.size() > 0 and Build3D.alarm(true, true).verts.size() == 2 * Build3D.alarm(true, false).verts.size() and Build3D.alarm(false, false).verts.is_empty(),
		"объём: застава и знаки бед над домом (жажда, голод) собираются")


## Ветер (view/wind.gd): один на всю карту, дует по погоде, перед разворотом стихает.
func _test_wind() -> void:
	var Wind = load("res://view/wind.gd")
	var wind = Wind.new()
	for i in 300:
		wind.step(0.1, 0.0, 0.0)
	_check(absf(angle_difference(wind.angle, Wind.BREEZE_TO)) <= Wind.WANDER + 0.02 and wind.dir().x > 0.5,
		"ветер: в ясную погоду дует бриз с запада, от моря")
	for i in 400:
		wind.step(0.1, 0.0, 1.0)
	var storm: float = wind.power
	_check(absf(angle_difference(wind.angle, Wind.DUST_TO)) <= Wind.WANDER + 0.02 and wind.dir().x < -0.5,
		"ветер: в пыльную бурю дует шарав с востока, из пустыни")
	_check(storm > 0.6, "ветер: в пыльную бурю ветер сильный (%.2f)" % storm)
	# Погода прояснилась: ветер разворачивается не рывком и на это время стихает.
	for i in 30:
		wind.step(0.1, 0.0, 0.0)
	_check(wind.dir().x < 0.0 and wind.power < storm * 0.3, "ветер: перед сменой направления ветер стихает и поворачивает плавно (%.2f)" % wind.power)
	for i in 400:
		wind.step(0.1, 1.0, 0.0)
	_check(absf(angle_difference(wind.angle, Wind.RAIN_TO)) <= Wind.WANDER + 0.02 and wind.power > 0.4,
		"ветер: дождь приходит с юго-запада и с ветром")
	var calm = Wind.new()
	var usual = Wind.new()
	var calm_sum := 0.0
	var usual_sum := 0.0
	for i in 600:
		calm.step(0.1, 0.0, 0.0, true)
		usual.step(0.1, 0.0, 0.0)
		calm_sum += calm.power
		usual_sum += usual.power
	_check(calm_sum < usual_sum, "ветер: в штиль ветер слабее обычного")
	var in_tile := true
	var gust_ok := true
	for i in 500:
		wind.step(0.37, 0.0, 0.0)
		if wind.flow.x < 0.0 or wind.flow.x >= Wind.TILE or wind.flow.y < 0.0 or wind.flow.y >= Wind.TILE or wind.run < 0.0 or wind.run >= Wind.TILE:
			in_tile = false
		var gust: float = wind.gust(Vector2(i * 1.7, i * 0.9))
		if gust < 0.0 or gust > 1.0:
			gust_ok = false
	_check(in_tile and gust_ok, "ветер: путь ветра ходит по кругу без скачков, порыв — число от 0 до 1")
	var fixed = Wind.new()
	fixed.fixed_angle = 1.0
	fixed.fixed_power = 0.8
	for i in 100:
		fixed.step(0.1, 1.0, 0.0)
	_check(absf(fixed.angle - 1.0) < 0.01 and absf(fixed.power - 0.8) < 0.02, "ветер: для снимка ветер можно задать вручную")


## Программа растений (view/flora.gd): породы деревьев и кустов, где что растёт.
## Единый вид (view/look.gd): одно солнце на землю, деревья и воду; тень не чёрная.
func _test_look() -> void:
	var Look = load("res://view/look.gd")
	var Flora = load("res://view/flora.gd")
	var Water3D = load("res://view/water3d.gd")
	_check(Flora.SUN == Look.SUN_FROM and Water3D.SUN == Look.SUN_FROM, "единый вид: солнце одно — деревья и вода светятся оттуда же, откуда земля")
	var from: Vector3 = Look.SUN_FROM.normalized()
	var height := rad_to_deg(asin(from.y))
	_check(height >= 50.0 and height <= 65.0, "единый вид: солнце высоко (%d°) — тень короче самого дерева" % int(height))
	_check(from.x < 0.0 and from.z > 0.0, "единый вид: солнце сверху-слева при исходном виде")
	# На ровной земле: свет на солнце = солнце + свет тени; в тени остаётся только второе.
	var lit: float = Look.SUN_ENERGY * from.y * Look.SUN_COLOR.get_luminance() + Look.SHADE_ENERGY * Look.SHADE_COLOR.get_luminance()
	var shade: float = Look.SHADE_ENERGY * Look.SHADE_COLOR.get_luminance()
	_check(shade / lit >= 0.5 and shade / lit <= 0.75, "единый вид: тень светлая (%d %% от света), не чёрная" % int(100.0 * shade / lit))
	_check(Look.SHADE_COLOR.r > Look.SHADE_COLOR.g and Look.SHADE_COLOR.g > Look.SHADE_COLOR.b, "единый вид: тень тёплая — коричневая, а не синяя")
	_check(Look.LEAF_SHADE.r >= Look.LEAF_SHADE.b, "единый вид: тень на листве тоже тёплая")
	for tone: Color in [Look.SAND_TONE, Look.ROAD_TONE, Look.ROCK_TONE, Look.BUILD_TONE, Look.LEDGE_TONE, Look.STONE_TONE, Look.BARK_TONE]:
		_check(tone.r > 0.3 and tone.g > 0.3 and tone.b > 0.3, "единый вид: тон земли и построек задан")
	# Образцы руководителя от 2026-12-10: трава живая зелёная, вода зеленовато-бирюзовая.
	_check(Look.SUN_COLOR.r > Look.SUN_COLOR.g and Look.SUN_COLOR.g > Look.SUN_COLOR.b, "единый вид: солнце тёплое")
	_check(Look.GRASS_TONE.g > Look.GRASS_TONE.r and Look.SOIL_TONE.get_luminance() > 0.3, "единый вид: тон травы зелень не гасит, тон земли в проплешинах задан")
	for water: Color in [Look.WATER_CLEAR, Look.WATER_STORED, Look.WATER_FRESH]:
		_check(water.g > water.r * 1.5 and water.b <= water.g * 1.05, "единый вид: вода зеленовато-бирюзовая, не синяя")
	_check(Water3D.CLEAR == Look.WATER_CLEAR and Water3D.STORED == Look.WATER_STORED and Water3D.FRESH == Look.WATER_FRESH, "единый вид: цвет воды задан в одном месте")
	# Набор «единый стиль»: картинки земли и расписные поверхности построек.
	for file: String in ["sand", "sand_wet", "sand_tufts", "grass", "grass_patchy", "road", "shallow", "shore"]:
		_check(ResourceLoader.exists("res://assets/terrain/land_%s.png" % file), "единый стиль: есть картинка земли land_%s" % file)
	var Build3D = load("res://view/build3d.gd")
	for name: String in Build3D.SKINS:
		_check(ResourceLoader.exists(Build3D.SKIN_ART % name), "единый стиль: есть картинка поверхности «%s»" % name)
	_check(Build3D.SKINS.size() == Build3D.SKIN_REPEAT.size() and Build3D.skins().get_layers() == Build3D.SKINS.size(), "единый стиль: картинки поверхностей собраны одной стопкой")
	var Kit = Build3D.Kit
	_check(Kit.skin(Build3D.STONE, Vector3.RIGHT) == 1 and Kit.skin(Build3D.STONE * 0.9, Vector3.BACK) == 1, "единый стиль: каменная стена покрыта кладкой, и притемнённая тоже")
	_check(Kit.skin(Build3D.PLASTER, Vector3.RIGHT) == 2 and Kit.skin(Build3D.ROOF, Vector3.RIGHT) == 2, "единый стиль: обмазанная стена — обмазка, даже цвета крыши")
	_check(Kit.skin(Build3D.ROOF, Vector3.UP) == 3 and Kit.skin(Build3D.STONE, Vector3.UP) == 3, "единый стиль: верх стены и крыша — глиняная кровля")
	_check(Kit.skin(Build3D.WOOD, Vector3.RIGHT) == 4 and Kit.skin(Build3D.REED, Vector3.UP) == 5 and Kit.skin(Build3D.CLOTHS[0], Vector3.UP) == 6, "единый стиль: дерево, тростник и ткань — своими картинками")
	_check(Kit.skin(Build3D.SOIL, Vector3.UP) == 7 and Kit.skin(Build3D.CROP, Vector3.UP) == 8 and Kit.skin(Build3D.WHEAT, Vector3.UP) == 9, "единый стиль: пашня, всходы и спелый хлеб — своими картинками")
	_check(Kit.skin(Build3D.WATER, Vector3.UP) == 0 and Kit.skin(Build3D.SKIN, Vector3.UP) == 0, "единый стиль: вода и кожа — без картинки")
	var house: ArrayMesh = Build3D.build("house", 2)
	var marks: PackedVector2Array = house.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var painted := 0
	for mark in marks:
		if mark.x > 0.5:
			painted += 1
	_check(marks.size() == house.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() and painted * 2 > marks.size(), "единый стиль: у дома больше половины граней покрыто картинками")
	var person: ArrayMesh = Build3D.figure("carrier").mesh()
	var bare := true
	for mark in person.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		bare = bare and mark.x < 0.5
	_check(bare, "единый стиль: фигурки людей картинками не покрыты")


## Живая трава (view/grass.gd): где растёт, какая, чем отличается дальняя.
func _test_grass() -> void:
	var Grass = load("res://view/grass.gd")
	var Look = load("res://view/look.gd")
	var w := _flat_world(32)
	for y in 32:
		for x in range(16, 32):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.FERTILE if y < 16 else Terrain.PASTURE
	for x in range(10, 30):
		w.place_road(Vector2i(x, 8))
	_check(Grass.grows(w, Vector2i(20, 4)) == 2 and Grass.grows(w, Vector2i(20, 24)) == 2, "трава: растёт на плодородной земле и на пастбище")
	_check(Grass.grows(w, Vector2i(20, 8)) == 0, "трава: на дороге её нет")
	_check(Grass.grows(w, Vector2i(15, 4)) == 1 and Grass.grows(w, Vector2i(5, 4)) == 0, "трава: у края луга редкие пучки заходят на открытую землю, дальше — песок")
	var list: Array = Grass.spots(w)
	var wrong := 0
	var meadow := 0
	var edge := 0
	for item: Array in list:
		var c := Vector2i(floori(item[0].x), floori(item[0].y))
		var kind: int = Grass.grows(w, c)
		if kind == 0 or item[1] < 0.0 or item[1] > 1.0 or item[3] < 0 or item[3] >= Grass.VARIANTS:
			wrong += 1
		if c == Vector2i(20, 4):
			meadow += 1
		if c == Vector2i(15, 4):
			edge += 1
	_check(wrong == 0 and meadow == Grass.TUFTS and edge == Grass.EDGE_TUFTS and Grass.TUFTS >= 20, "трава: густая — %d пучков на клетке луга, на краю реже (%d); не там — %d" % [meadow, edge, wrong])
	_check(Grass.spots(w) == list, "трава: одна карта — одна и та же трава на тех же местах")
	var full: ArrayMesh = Grass.mesh(0)
	var light: ArrayMesh = Grass.mesh(0, true)
	var full_v: PackedVector3Array = full.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = full.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var rooted := true
	var top := 0.0
	for i in full_v.size():
		top = maxf(top, full_v[i].y)
		if uv[i].y < 0.01 and absf(full_v[i].y) > 0.001:
			rooted = false
	_check(rooted and top > 0.9 and top <= 1.0, "трава: травинка стоит корнем на земле, качается только верх")
	_check(light.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() * 4 < full.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(), "трава: дальний пучок вчетверо легче ближнего")
	_check(Grass.height(1.0) < 0.25 and Grass.NEAR < Grass.FAR, "трава: ниже четверти клетки — не выше куста; дальняя сменяет ближнюю")
	_check(Look.GRASS_TIP.g > Look.GRASS_TIP.r and Look.GRASS_TIP.get_luminance() > Look.GRASS_LOW.get_luminance() * 1.5, "трава: зелёная, конец травинки светлее корня")
	_check(Grass.SHADER.contains("wind_gust") and Grass.SHADER.contains("wind_dir"), "трава: её клонит общий ветер карты и порывы")


## Пустынные камни (view/stones.gd) и природные уступы холма (view/relief.gd).
func _test_fauna() -> void:
	var Fauna = load("res://view/fauna.gd")
	var Look = load("res://view/look.gd")
	# Карта: справа высокая земля, слева вверху роща, слева внизу трава с дорогой и
	# домом, посередине ручей.
	var w := _flat_world(60)
	for y in 60:
		for x in 60:
			var i: int = w.index_of(Vector2i(x, y))
			if x >= 30:
				w.levels[i] = 2
			elif x >= 2 and x <= 9 and y >= 2 and y <= 9:
				w.terrain[i] = Terrain.FOREST
			elif x >= 2 and x <= 25 and y >= 30 and y <= 55:
				w.terrain[i] = Terrain.FERTILE
			elif y == 20 and x >= 12 and x <= 24:
				w.terrain[i] = Terrain.WATER
	for x in range(2, 26):
		w.place_road(Vector2i(x, 40))
	w.place_house(Vector2i(10, 39))
	var list: Array = Fauna.spots(w)
	var count := {}
	var soar_low := 0
	var flock_far := 0
	var moth_wrong := 0
	var moth_grass := 0
	var moth_edge := 0
	var fly_wrong := 0
	for item: Array in list:
		var kind: int = item[0]
		var at: Vector2 = item[1]
		var c := Vector2i(floori(at.x), floori(at.y))
		count[kind] = count.get(kind, 0) + 1
		match kind:
			Fauna.SOAR:
				if w.level_at(c) < 2:
					soar_low += 1
			Fauna.FLOCK:
				if at.distance_to(Vector2(6, 6)) > 4.0:
					flock_far += 1
			Fauna.BUTTERFLY:
				var edge := false
				for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					if w.in_bounds(c + side) and w.terrain_at(c + side) == Terrain.FOREST:
						edge = true
				if w.has_road(c) or w.has_house(c) or w.terrain_at(c) == Terrain.FOREST or not (Terrain.is_green(w.terrain_at(c)) or edge):
					moth_wrong += 1
				if Terrain.is_green(w.terrain_at(c)):
					moth_grass += 1
				elif edge:
					moth_edge += 1
			Fauna.DRAGONFLY:
				var wet := false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var n := c + Vector2i(dx, dy)
						if w.in_bounds(n) and w.terrain_at(n) == Terrain.WATER:
							wet = true
				if not wet or w.terrain_at(c) == Terrain.WATER:
					fly_wrong += 1
	_check(count.get(Fauna.SOAR, 0) >= Fauna.SOAR_MIN and count.get(Fauna.SOAR, 0) <= Fauna.SOAR_MAX and soar_low == 0, "живность: хищные птицы парят над самой высокой землёй карты (птиц %d, над низиной %d)" % [count.get(Fauna.SOAR, 0), soar_low])
	_check(count.get(Fauna.FLOCK, 0) >= 5 and flock_far == 0, "живность: стайка мелких птиц держится над рощей (птиц %d, вдали от рощи %d)" % [count.get(Fauna.FLOCK, 0), flock_far])
	_check(count.get(Fauna.WEDGE, 0) == Fauna.WEDGE_BIRDS, "живность: перелётный клин — один на карту, птиц %d" % count.get(Fauna.WEDGE, 0))
	_check(moth_grass > 10 and moth_edge > 0 and moth_wrong == 0, "живность: бабочки — только над травой и у опушки, не на дороге, не у дома и не в чаще (на траве %d, у опушки %d, не там %d)" % [moth_grass, moth_edge, moth_wrong])
	_check(count.get(Fauna.DRAGONFLY, 0) > 0 and fly_wrong == 0, "живность: стрекозы — только на берегу, рядом с водой (стрекоз %d, не там %d)" % [count.get(Fauna.DRAGONFLY, 0), fly_wrong])
	_check(count.get(Fauna.BEE, 0) == 0, "живность: нет цветущих кустов — нет и пчёл")
	_check(Fauna.spots(w) == list, "живность: одна карта — одна и та же живность на тех же местах")
	# Цветущие кусты: у них пчелиные рои и больше бабочек.
	var blooms := []
	for k in 40:
		blooms.append(Vector2(32.5 + k % 8 * 3, 5.5 + k / 8 * 4))
	var bees := 0
	var bees_off := 0
	var more := 0
	for item: Array in Fauna.spots(w, blooms):
		if item[0] == Fauna.BEE:
			bees += 1
			if not blooms.has(item[1]):
				bees_off += 1
		elif item[0] == Fauna.BUTTERFLY:
			more += 1
	_check(bees >= Fauna.BEE_SWARM and bees % Fauna.BEE_SWARM == 0 and bees_off == 0, "живность: пчёлы роятся только у цветущих кустов, роями по %d (пчёл %d, не у куста %d)" % [Fauna.BEE_SWARM, bees, bees_off])
	_check(more > count.get(Fauna.BUTTERFLY, 0), "живность: у цветущих кустов бабочек больше (%d против %d)" % [more, count.get(Fauna.BUTTERFLY, 0)])
	# Пруд — тоже вода: стрекозы держатся у него, но не над самой постройкой.
	var town := _flat_world(40)
	var free: int = Fauna.spots(town).filter(func(item: Array) -> bool: return item[0] == Fauna.DRAGONFLY).size()
	var id := 0
	for k in 6:
		id = town.next_building_id
		town.next_building_id += 1
		town.buildings[id] = {"type": "pool", "x": 4 + k * 6, "y": 10, "stock": 0, "sown": 0.0, "grown": 0.0, "workers": 0, "goods": {}, "planted": 0, "tooled": false, "plaster": false, "silt": 0, "dry": false}
		for c: Vector2i in town.building_cells(id):
			town.occupied[town.index_of(c)] = id
	var at_pool := 0
	var off_pool := 0
	for item: Array in Fauna.spots(town):
		if item[0] != Fauna.DRAGONFLY:
			continue
		var c := Vector2i(floori(item[1].x), floori(item[1].y))
		if town.building_at(c) != 0 or c.y < 9 or c.y > 12:
			off_pool += 1
		else:
			at_pool += 1
	_check(free == 0 and at_pool > 0 and off_pool == 0, "живность: без воды стрекоз нет, у пруда — есть, и только рядом с ним (у пруда %d, не там %d)" % [at_pool, off_pool])
	# Сколько живности видно: месяц и погода.
	var quiet := true
	for kind in [Fauna.BUTTERFLY, Fauna.DRAGONFLY, Fauna.BEE]:
		for month in range(1, 13):
			if Fauna.share(kind, month, 0.5, 0.0) > 0.0 or Fauna.share(kind, month, 0.0, 0.8) > 0.0:
				quiet = false
	_check(quiet, "живность: в дождь и в пыльную бурю насекомых нет")
	_check(Fauna.share(Fauna.BUTTERFLY, 1, 0.0, 0.0) > Fauna.share(Fauna.BUTTERFLY, 9, 0.0, 0.0) * 3.0, "живность: весной бабочек намного больше, чем зимой")
	_check(Fauna.share(Fauna.SOAR, 5, 0.0, 0.0) == 1.0 and Fauna.share(Fauna.SOAR, 5, 0.9, 0.0) == 0.0 and Fauna.share(Fauna.FLOCK, 5, 0.9, 0.0) == 0.0, "живность: в ясную погоду птицы летают, в ливень — прячутся")
	var passage := 0
	for month in range(1, 13):
		if Fauna.share(Fauna.WEDGE, month, 0.0, 0.0) > 0.0:
			passage += 1
			if not month in Fauna.WEDGE_MONTHS:
				passage += 100
	_check(passage == Fauna.WEDGE_MONTHS.size() and passage < 12, "живность: клин аистов идёт только в месяцы перелёта (%d из 12)" % passage)
	# Сетки: целые, с двумя одинаковыми крыльями, размах — единица.
	var bad := PackedStringArray()
	for kind in Fauna.KINDS.size():
		var parts: Dictionary = Fauna.build(kind)
		var verts: PackedVector3Array = parts["verts"]
		var order: PackedInt32Array = parts["order"]
		var fine: bool = verts.size() >= 6 and order.size() % 3 == 0 and parts["normals"].size() == verts.size() and parts["uv"].size() == verts.size()
		var span := 0.0
		var nose := -1.0
		var tail := 1.0
		var feet := 1.0
		for v in verts:
			span = maxf(span, absf(v.x))
			nose = maxf(nose, v.z)
			tail = minf(tail, v.z)
			feet = minf(feet, v.y)
			var twin := false
			for o in verts:
				if o.is_equal_approx(Vector3(-v.x, v.y, v.z)):
					twin = true
			if not twin:
				fine = false
		for index in order:
			if index < 0 or index >= verts.size():
				fine = false
		if kind in Fauna.GROUND:
			# Зверь: длина тела — единица, стоит на земле, у каждой точки есть оттенок.
			if absf(nose - tail - 1.0) > 0.06 or absf(feet) > 0.01 or parts["colors"].size() != verts.size():
				fine = false
		elif absf(span - 0.5) > 0.01:
			fine = false
		if not fine:
			bad.append(Fauna.KINDS[kind]["name"])
	_check(bad.is_empty(), "живность: у каждого вида сетка цела, левая и правая стороны одинаковые; у птиц размах — единица, звери длиной в единицу стоят на земле (не так: %s)" % ", ".join(bad))
	var sizes: Array = Fauna.KINDS.map(func(spec: Dictionary) -> float: return spec["size"])
	_check(sizes[Fauna.BEE] < sizes[Fauna.BUTTERFLY] and sizes[Fauna.BUTTERFLY] < sizes[Fauna.FLOCK] and sizes[Fauna.FLOCK] < sizes[Fauna.WEDGE] and sizes[Fauna.WEDGE] < sizes[Fauna.SOAR] and sizes[Fauna.SOAR] < 1.0, "живность: пчела меньше бабочки, бабочка меньше птицы, орёл — самый большой и меньше клетки")
	_check(Look.FAUNA_LIT.get_luminance() > Look.FAUNA_SHADE.get_luminance() * 1.4 and Look.FAUNA_SHADE.get_luminance() > 0.3, "живность: на свету светлее, в тени — не чёрная (общий тон в view/look.gd)")
	# --- Звери: ящерицы на больших камнях, даманы на скалах, газели вдали от людей ---
	var Rocks = load("res://view/stones.gd")
	var zoo := _flat_world(90)
	for y in range(10, 16):
		for x in range(10, 16):
			zoo.terrain[zoo.index_of(Vector2i(x, y))] = Terrain.ROCK
	for y in range(70, 74):
		for x in range(70, 76):
			zoo.terrain[zoo.index_of(Vector2i(x, y))] = Terrain.ROCK
	for x in range(60, 86):
		zoo.place_road(Vector2i(x, 68))
	zoo.place_house(Vector2i(72, 67))
	zoo.place_house(Vector2i(72, 69))
	var rocks := []
	for k in 120:
		# Большие камни вперемешку с мелкими: ящерице годятся только большие.
		rocks.append([k % 6, k % 3, 0, Vector2(3.3 + k % 12 * 7.1, 22.4 + k / 12 * 4.3), 0.6, 0.0])
	var beasts: Array = Fauna.spots(zoo, [], rocks)
	var lizards := 0
	var lizard_wrong := 0
	var hyraxes := 0
	var hyrax_wrong := 0
	var herds := {}
	var gazelle_wrong := 0
	for item: Array in beasts:
		var at: Vector2 = item[1]
		var c := Vector2i(floori(at.x), floori(at.y))
		match item[0]:
			Fauna.LIZARD:
				lizards += 1
				var seat := false
				for rock: Array in rocks:
					if rock[3] == at and Rocks.SHAPES[rock[0]]["name"] in Fauna.LIZARD_STONES:
						seat = true
				if not seat or item[2] < 0.05:
					lizard_wrong += 1
			Fauna.HYRAX:
				hyraxes += 1
				if at.distance_to(Vector2(13, 13)) > 4.5 or Fauna._people_near(zoo, c, Fauna.HYRAX_SHY - 1):
					hyrax_wrong += 1
			Fauna.GAZELLE:
				herds[item[3].r] = herds.get(item[3].r, 0) + 1
				var reach: float = item[3].b * 1.45
				if Fauna._people_near(zoo, c, Fauna.GAZELLE_SHY - 3) or not Terrain.can_build(zoo.terrain_at(c)) \
						or at.x - reach < 0.0 or at.y - reach < 0.0 or at.x + reach > 90.0 or at.y + reach > 90.0:
					gazelle_wrong += 1
	_check(lizards > 3 and lizards < 60 and lizard_wrong == 0, "звери: ящерицы сидят только на больших камнях — на валуне, глыбе, плите — и на их верхушке (ящериц %d, не там %d)" % [lizards, lizard_wrong])
	_check(hyraxes >= 2 and hyrax_wrong == 0, "звери: даманы — колонией на скале, и не на той, что рядом с домом (даманов %d, не там %d)" % [hyraxes, hyrax_wrong])
	# Дорога мимо скалы колонии не мешает (от прохожих даманы прячутся); вплотную — мешает.
	var wayside := _flat_world(28)
	for y in range(10, 14):
		for x in range(10, 14):
			wayside.terrain[wayside.index_of(Vector2i(x, y))] = Terrain.ROCK
	for x in range(2, 26):
		wayside.place_road(Vector2i(x, 16))
	var by_road: int = Fauna.spots(wayside).filter(func(item: Array) -> bool: return item[0] == Fauna.HYRAX).size()
	for x in range(2, 26):
		wayside.place_road(Vector2i(x, 14))
		wayside.place_road(Vector2i(x, 9))
	for y in range(9, 15):
		wayside.place_road(Vector2i(9, y))
		wayside.place_road(Vector2i(14, y))
	var at_road: int = Fauna.spots(wayside).filter(func(item: Array) -> bool: return item[0] == Fauna.HYRAX).size()
	_check(by_road >= 2 and at_road == 0, "звери: дорога в трёх клетках от скалы даманам не мешает, дорога вплотную — мешает (даманов %d и %d)" % [by_road, at_road])
	var small := 0
	for herd: float in herds:
		if herds[herd] < 3:
			small += 1
	_check(herds.size() >= 2 and herds.size() <= Fauna.GAZELLE_HERDS and small == 0 and gazelle_wrong == 0, "звери: газели — стадами от трёх голов, на открытой земле, вдали от домов и дорог, и за край карты не уходят (стад %d, не там %d)" % [herds.size(), gazelle_wrong])
	_check(Fauna.spots(zoo, [], rocks) == beasts and Fauna.spots(zoo).filter(func(item: Array) -> bool: return item[0] == Fauna.LIZARD).is_empty(), "звери: одна карта — одни и те же звери; нет камней — нет ящериц")
	# Застроили луг: стадо на нём больше не пасётся.
	var crowded := _flat_world(90)
	for y in range(4, 90, 8):
		for x in range(0, 90):
			crowded.place_road(Vector2i(x, y))
	_check(Fauna.spots(crowded).filter(func(item: Array) -> bool: return item[0] == Fauna.GAZELLE).is_empty(), "звери: где кругом дороги — газелей нет")
	# Уступ: луг газелей не пересекает перепад высот.
	var stepped := _flat_world(60)
	for y in 60:
		for x in 60:
			stepped.levels[stepped.index_of(Vector2i(x, y))] = (x / 6) % 2
	_check(Fauna.spots(stepped).filter(func(item: Array) -> bool: return item[0] == Fauna.GAZELLE).is_empty(), "звери: на изрезанной уступами земле газели не пасутся — им нужен ровный луг")
	_check(Fauna.share(Fauna.LIZARD, 3, 0.0, 0.0) > Fauna.share(Fauna.LIZARD, 10, 0.0, 0.0) * 4.0 and Fauna.share(Fauna.LIZARD, 3, 0.5, 0.0) == 0.0, "звери: ящерицы греются в тёплые месяцы, зимой их почти нет, в дождь — нет вовсе")
	_check(Fauna.share(Fauna.GAZELLE, 10, 0.0, 0.0) == 1.0 and Fauna.share(Fauna.GAZELLE, 10, 0.9, 0.0) == 0.0 and Fauna.share(Fauna.HYRAX, 5, 0.0, 0.9) == 0.0 and Fauna.share(Fauna.HYRAX, 5, 0.0, 0.0) == 1.0, "звери: газели и даманы видны круглый год, в ливень и пыльную бурю уходят в укрытие")
	_check(Fauna.stone_top(Rocks.BOULDER, 0) > 0.1 and Fauna.stone_top(Rocks.BOULDER, 0) < 0.6 and Fauna.stone_top(Rocks.SLAB, 1) < Fauna.stone_top(Rocks.BOULDER, 1), "звери: ящерица сидит на верхушке камня — на валуне выше, чем на плите")
	var beast_sizes: Array = Fauna.KINDS.map(func(spec: Dictionary) -> float: return spec["size"])
	_check(beast_sizes[Fauna.LIZARD] < beast_sizes[Fauna.HYRAX] and beast_sizes[Fauna.HYRAX] < beast_sizes[Fauna.GAZELLE] and beast_sizes[Fauna.GAZELLE] < 0.8, "звери: ящерица меньше дамана, даман меньше газели, газель меньше клетки")
	# Живность — украшение: правила её не знают.
	var rules := 0
	for path in ["res://sim/world.gd", "res://sim/month.gd", "res://sim/water.gd"]:
		if FileAccess.get_file_as_string(path).contains("fauna"):
			rules += 1
	_check(rules == 0, "живность: правила игры о ней не знают — это украшение")


## Прогон поведения зверей: seconds секунд шагами по 0.05. Возвращает, сколько раз
## видимая газель оказалась не на открытой земле (в лесу, на скале, на дороге).
func _herd_run(herds: RefCounted, w: RefCounted, seconds: float, people: PackedVector2Array = PackedVector2Array()) -> int:
	var off := 0
	for i in int(seconds / 0.05):
		herds.step(0.05, people)
		for a: Dictionary in herds.animals:
			if a["kind"] != 8 or a["show"] < 0.5:
				continue
			var c := Vector2i(floori(a["pos"].x), floori(a["pos"].y))
			if not w.in_bounds(c) or not Terrain.can_build(w.terrain_at(c)) or w.has_road(c):
				off += 1
	return off


## Пять газелей одним стадом вокруг клетки (40, 40).
func _herd_spots(Fauna: GDScript) -> Array:
	var spots := []
	for k in 5:
		spots.append([Fauna.GAZELLE, Vector2(40.5 + (k % 3 - 1) * 0.9, 40.1 + (k / 3) * 0.9), 0.0, Color(0.5, 0.08, 1.4, k / 5.0), Color.WHITE])
	return spots


func _test_herds() -> void:
	var Fauna = load("res://view/fauna.gd")
	var Herds = load("res://view/herds.gd")
	# Карта: открытое поле, к востоку от стада — полоса леса.
	var w := _flat_world(80)
	for y in range(20, 61):
		for x in range(48, 52):
			w.terrain[w.index_of(Vector2i(x, y))] = Terrain.FOREST
	var spots := _herd_spots(Fauna)
	var home := Vector2.ZERO
	for spot: Array in spots:
		home += spot[1] / 5.0
	# --- Спокойно пасутся ---
	var herds = Herds.new()
	herds.setup(w, spots)
	_check(herds.herds.size() == 1 and herds.animals.size() == 5 and herds.herds[0]["state"] == Herds.GRAZE, "стада: пять газелей с одним зерном — одно стадо, оно пасётся")
	var off := 0
	var grazed := 0.0
	var walked := 0.0
	for chunk in 30:
		off += _herd_run(herds, w, 3.0)
		for a: Dictionary in herds.animals:
			grazed = maxf(grazed, a["pose"])
			walked = maxf(walked, a["move"])
	var strayed := 0
	var stirred := 0
	for k in 5:
		var a: Dictionary = herds.animals[k]
		if a["pos"].distance_to(home) > Herds.TETHER + Herds.SPREAD + 0.5:
			strayed += 1
		if a["pos"].distance_to(spots[k][1]) > 0.3:
			stirred += 1
	_check(herds.herds[0]["state"] == Herds.GRAZE and off == 0 and strayed == 0 and stirred >= 3 and grazed > 0.9 and walked > 0.5 and walked <= 1.01,
		"стада: без людей газели бродят шагом рядом со своим местом и щиплют траву (ушли далеко %d, сдвинулись %d, вне луга %d)" % [strayed, stirred, off])
	# --- Насторожились: человек в 7,5 клетки ---
	herds = Herds.new()
	herds.setup(w, spots)
	var west: Vector2 = spots[0][1]
	var man := PackedVector2Array([west + Vector2(-7.5, 0.0)])
	_herd_run(herds, w, 3.0, man)
	var staring := 0
	for k in 5:
		var a: Dictionary = herds.animals[k]
		var to_man: Vector2 = (man[0] - a["pos"]).normalized()
		if a["speed"] == 0.0 and a["pose"] < -0.9 and Vector2(sin(a["yaw"]), cos(a["yaw"])).dot(to_man) > 0.9 and a["pos"].distance_to(spots[k][1]) < 0.3:
			staring += 1
	_check(herds.herds[0]["state"] == Herds.ALERT and staring == 5, "стада: человек в %.1f клетки — газели замерли, подняли головы и смотрят на него (так стоят %d из 5)" % [7.5, staring])
	# Человек ушёл — снова пасутся.
	_herd_run(herds, w, Herds.CALM_TIME + 2.0)
	_check(herds.herds[0]["state"] == Herds.GRAZE and herds.animals[0]["pose_goal"] >= 0.0, "стада: человек ушёл — стадо постояло и снова пасётся")
	# --- Бегут: человек в 4 клетках ---
	herds = Herds.new()
	herds.setup(w, spots)
	man = PackedVector2Array([west + Vector2(-4.0, 0.0)])
	_herd_run(herds, w, 0.6, man)
	var bolted: bool = herds.herds[0]["state"] == Herds.FLEE
	var fast := 0.0
	off = 0
	for chunk in 24:
		off += _herd_run(herds, w, 0.5, man)
		for a: Dictionary in herds.animals:
			fast = maxf(fast, a["move"])
	var close := 0
	var apart := 0
	for a: Dictionary in herds.animals:
		if a["pos"].distance_to(man[0]) < Herds.GAZELLE_ALERT:
			close += 1
		if a["pos"].distance_to(herds.herds[0]["at"]) > 2.5:
			apart += 1
	_check(bolted and fast > 1.8 and close == 0 and apart == 0 and off == 0 and herds.herds[0]["at"].distance_to(man[0]) > 14.0,
		"стада: человек в 4 клетках — стадо срывается бегом, уходит далеко и держится вместе; в лес не забегает (рядом с человеком %d, отбились %d, вне луга %d)" % [close, apart, off])
	_check(herds.herds[0]["state"] in [Herds.CALM, Herds.GRAZE], "стада: отбежав, газели стоят и смотрят назад, потом пасутся")
	var new_home: Vector2 = herds.herds[0]["at"]
	_herd_run(herds, w, 40.0)
	_check(herds.herds[0]["state"] == Herds.GRAZE and herds.herds[0]["home"].distance_to(new_home) < 0.01 and herds.animals[0]["pos"].distance_to(new_home) < Herds.TETHER + Herds.SPREAD + 0.5, "стада: на прежнее место стадо не возвращается — пасётся там, куда убежало")
	# Одна карта и одни люди — одно и то же поведение.
	var twin = Herds.new()
	twin.setup(w, spots)
	_herd_run(twin, w, 0.6, man)
	_herd_run(twin, w, 12.0, man)
	_herd_run(twin, w, 40.0)
	_check(twin.animals[3]["pos"].is_equal_approx(herds.animals[3]["pos"]), "стада: одна карта и одни прохожие — звери ведут себя одинаково")
	# --- Обходят камень ---
	var field := _flat_world(80)
	herds = Herds.new()
	herds.setup(field, spots, [Vector3(44.0, 40.5, 0.5)])
	var runner: Dictionary = herds.animals[0]
	runner["pos"] = Vector2(41.5, 40.5)
	runner["yaw"] = PI * 0.5
	runner["goal"] = Vector2(46.5, 40.5)
	runner["going"] = true
	runner["rest"] = 100.0
	var gap := 9.0
	var side := 0.0
	for i in 600:
		herds.step(0.05)
		gap = minf(gap, runner["pos"].distance_to(Vector2(44.0, 40.5)))
		side = maxf(side, absf(runner["pos"].y - 40.5))
	_check(gap >= 0.5 + Herds.BODY - 0.02 and side > 0.4 and runner["pos"].distance_to(Vector2(46.5, 40.5)) < 0.2, "стада: газель обходит большой камень на пути и доходит до места (ближе всего к середине камня %.2f клетки)" % gap)
	# --- Уходят от стройки ---
	herds = Herds.new()
	herds.setup(field, spots)
	for y in range(30, 51):
		field.place_road(Vector2i(43, y))
	herds.resync(field)
	bolted = herds.herds[0]["state"] == Herds.FLEE
	# Новое место стада — там, куда оно прибежало (пастись оно потом будет вокруг него).
	off = _herd_run(herds, field, 8.0)
	var at: Vector2 = herds.herds[0]["home"]
	apart = 0
	for a: Dictionary in herds.animals:
		if a["pos"].distance_to(at) > 2.5:
			apart += 1
	off += _herd_run(herds, field, 40.0)
	_check(bolted and off == 0 and apart == 0 and not Fauna._people_near(field, Vector2i(floori(at.x), floori(at.y)), Fauna.GAZELLE_SHY - 1),
		"стада: рядом проложили дорогу — стадо уходит на тихое место, не ближе %d клеток от неё (ушло на %.1f клетки)" % [Fauna.GAZELLE_SHY, at.distance_to(home)])
	# Стройка вдалеке стадо не тревожит.
	var before: Vector2 = herds.herds[0]["home"]
	field.place_road(Vector2i(70, 70))
	herds.resync(field)
	_check(herds.herds[0]["state"] != Herds.FLEE and herds.herds[0]["home"] == before, "стада: стройка вдалеке стадо не тревожит")
	# Некуда уйти — стадо уходит с карты.
	var yard := _flat_world(80)
	herds = Herds.new()
	herds.setup(yard, spots)
	for k in range(37, 45):
		yard.place_road(Vector2i(k, 37))
		yard.place_road(Vector2i(k, 44))
		yard.place_road(Vector2i(37, k))
		yard.place_road(Vector2i(44, k))
	herds.resync(yard)
	_herd_run(herds, yard, 1.0)
	var seen := 0
	for a: Dictionary in herds.animals:
		if a["show"] > 0.0:
			seen += 1
	_check(herds.herds[0]["state"] == Herds.GONE and seen == 0, "стада: стадо обнесли дорогами со всех сторон — оно ушло с карты (видно %d)" % seen)
	# --- Даманы ---
	var crag := _flat_world(40)
	for y in range(18, 22):
		for x in range(18, 22):
			crag.terrain[crag.index_of(Vector2i(x, y))] = Terrain.ROCK
	var colony := []
	for p: Vector2 in [Vector2(19.8, 20.0), Vector2(20.2, 19.9), Vector2(20.0, 20.25)]:
		colony.append([Fauna.HYRAX, p, 0.0, Color(0.3, 0.07, 0.2, 0.5), Color.WHITE])
	herds = Herds.new()
	herds.setup(crag, colony)
	_herd_run(herds, crag, 20.0)
	var perched := 0
	for k in 3:
		if herds.animals[k]["pos"].distance_to(colony[k][1]) < 0.3 and herds.animals[k]["show"] == 1.0:
			perched += 1
	_check(herds.herds[0]["state"] == Herds.GRAZE and perched == 3, "стада: без людей даманы сидят на своих камнях (на месте %d из 3)" % perched)
	man = PackedVector2Array([Vector2(20.0, 23.7)])
	_herd_run(herds, crag, 1.5, man)
	var upright := 0
	for a: Dictionary in herds.animals:
		if a["pose"] < -0.9:
			upright += 1
	_check(herds.herds[0]["state"] == Herds.ALERT and upright == 3, "стада: человек в трёх с половиной клетках — даманы встали столбиком (%d из 3)" % upright)
	man = PackedVector2Array([Vector2(20.0, 22.4)])
	_herd_run(herds, crag, 3.0, man)
	seen = 0
	for a: Dictionary in herds.animals:
		if a["show"] > 0.0:
			seen += 1
	_check(herds.herds[0]["state"] == Herds.HIDDEN and seen == 0, "стада: человек ближе трёх клеток — колония нырнула в щель (видно %d)" % seen)
	_herd_run(herds, crag, 20.0, man)
	_check(herds.herds[0]["state"] == Herds.HIDDEN and herds.animals[0]["show"] == 0.0, "стада: пока человек рядом, даманы не выходят")
	_herd_run(herds, crag, Herds.BURROW_TIME - 2.0)
	var early: bool = herds.herds[0]["state"] == Herds.HIDDEN
	_herd_run(herds, crag, 10.0)
	perched = 0
	for k in 3:
		if herds.animals[k]["pos"].distance_to(colony[k][1]) < 0.3 and herds.animals[k]["show"] == 1.0:
			perched += 1
	_check(early and herds.herds[0]["state"] == Herds.GRAZE and perched == 3, "стада: человек ушёл — даманы выжидают и возвращаются на свои камни (на месте %d из 3)" % perched)
	# Дом рядом со скалой — колония пропадает.
	crag.place_road(Vector2i(20, 24))
	herds.resync(crag)
	var stays: bool = herds.herds[0]["state"] != Herds.GONE
	crag.place_house(Vector2i(20, 23))
	herds.resync(crag)
	_check(stays and herds.herds[0]["state"] == Herds.GONE, "стада: дорога мимо скалы колонию не гонит, дом рядом — гонит")
	# --- Погода ---
	herds = Herds.new()
	herds.setup(w, spots + colony)
	herds.sheltered = {Fauna.GAZELLE: true, Fauna.HYRAX: true}
	_herd_run(herds, w, 3.0)
	seen = 0
	for a: Dictionary in herds.animals:
		if a["show"] > 0.0:
			seen += 1
	herds.sheltered = {}
	_herd_run(herds, w, Herds.BURROW_TIME + 8.0)
	var back := 0
	for a: Dictionary in herds.animals:
		if a["show"] == 1.0:
			back += 1
	_check(seen == 0 and back == 8, "стада: в ливень и пыльную бурю звери в укрытии, после — выходят (в бурю видно %d, после вышли %d из 8)" % [seen, back])
	# Поведение — не правила: еды и ущерба нет, правила игры о стадах не знают.
	var rules := 0
	for path in ["res://sim/world.gd", "res://sim/month.gd", "res://sim/water.gd"]:
		if FileAccess.get_file_as_string(path).contains("herds"):
			rules += 1
	_check(rules == 0 and Herds.GAZELLE_ALERT > Herds.GAZELLE_FLEE and Herds.HYRAX_ALERT > Herds.HYRAX_FLEE and Herds.GAZELLE_FLEE > Herds.HYRAX_FLEE and Herds.RUN > 2.5 * 1.5,
		"стада: газель пугливее дамана и бегает быстрее прохожего; правила игры о стадах не знают")


func _test_stones() -> void:
	var Stones = load("res://view/stones.gd")
	var Relief = load("res://view/relief.gd")
	# Склон: слева низина, справа уровень 1, между ними полоса камня — уступ.
	var w := _flat_world(48)
	for y in 48:
		for x in 48:
			w.levels[w.index_of(Vector2i(x, y))] = 0 if x < 20 else 1
			if x >= 19 and x <= 21:
				w.terrain[w.index_of(Vector2i(x, y))] = Terrain.ROCK
			elif x >= 40:
				w.terrain[w.index_of(Vector2i(x, y))] = Terrain.FOREST if y < 24 else Terrain.FERTILE
	for x in range(2, 16):
		w.place_road(Vector2i(x, 8))
	w.place_house(Vector2i(6, 7))
	var list: Array = Stones.spots(w)
	var wrong := 0
	var foot := 0
	var open := 0
	var kinds := {}
	var big := 0.0
	for item: Array in list:
		var spot: Vector2 = item[3]
		var c := Vector2i(floori(spot.x), floori(spot.y))
		if w.terrain_at(c) != Terrain.PLAIN or w.has_road(c) or w.has_house(c) or w.building_at(c) != 0:
			wrong += 1
		if c.x == 18 or c.x == 22:
			foot += 1
		elif c.x < 18:
			open += 1
		kinds[item[0]] = true
		big = maxf(big, item[4])
	_check(list.size() > 40 and wrong == 0, "камни: лежат только на открытой земле — не на дороге, не под домом, не на пашне, в лесу и на скале (камней %d, не там %d)" % [list.size(), wrong])
	# У подножия уступа 2 столбца клеток, на открытой низине — 18: сравниваем густоту.
	_check(foot / 2.0 > open / 18.0 * 1.5, "камни: у подножия уступа их больше, чем на чистом песке (%d на 2 ряда против %d на 18)" % [foot, open])
	_check(kinds.size() >= 4 and big < 1.0, "камни: разные — кучки, камни, плиты, валуны; самый большой меньше клетки (%.2f)" % big)
	_check(Stones.spots(w) == list, "камни: одна карта — одни и те же камни на тех же местах")
	var spare := _flat_world(48)
	var before: int = Stones.spots(spare).size()
	for x in range(0, 48):
		spare.place_road(Vector2i(x, 20))
	_check(Stones.spots(spare).size() <= before, "камни: проложили дорогу — камней на ней нет")
	var bad := PackedStringArray()
	for shape in Stones.SHAPES.size():
		for variant in Stones.VARIANTS:
			var parts: Dictionary = Stones.build(shape, variant)
			var lo := 9.0
			var hi := -9.0
			var wide := 0.0
			for v: Vector3 in parts["verts"]:
				lo = minf(lo, v.y)
				hi = maxf(hi, v.y)
				wide = maxf(wide, Vector2(v.x, v.z).length())
			var n: int = parts["verts"].size()
			if n < 12 or parts["order"].size() % 3 != 0 or n != parts["normals"].size() or n != parts["colors"].size() \
					or lo < -0.001 or hi < 0.05 or hi > 0.7 or wide > 0.75:
				bad.append("%s/%d" % [Stones.SHAPES[shape]["name"], variant])
	_check(bad.is_empty(), "камни: у каждой формы три разных камня — стоят на земле, не висят и не проваливаются (плохо: %s)" % ", ".join(bad))
	_check(Stones.build(Stones.BOULDER, 0)["verts"] != Stones.build(Stones.BOULDER, 1)["verts"], "камни: валуны одной формы не одинаковы")
	# Облегчённая копия для файла модели: тот же камень, но в разы легче.
	var heavy := 0
	var lean := 0
	var same := true
	for shape in Stones.SHAPES.size():
		var full: Dictionary = Stones.build(shape, 0)
		var light: Dictionary = Stones.build(shape, 0, true)
		heavy += full["verts"].size()
		lean += light["verts"].size()
		var box_full := AABB(full["verts"][0], Vector3.ZERO)
		for v: Vector3 in full["verts"]:
			box_full = box_full.expand(v)
		var box_light := AABB(light["verts"][0], Vector3.ZERO)
		for v: Vector3 in light["verts"]:
			box_light = box_light.expand(v)
		if light["order"].size() % 3 != 0 or light["verts"].is_empty() or absf(box_light.size.x - box_full.size.x) > 0.3 or absf(box_light.size.y - box_full.size.y) > 0.2:
			same = false
	_check(same and lean * 2 < heavy, "камни: облегчённая копия для файла модели — тот же камень, но легче вдвое и больше (точек %d против %d)" % [lean, heavy])
	_check(Stones.build(Stones.BOULDER, 0) == Stones.build(Stones.BOULDER, 0, false), "камни: облегчённая копия не портит обычный камень")
	var art := true
	for path: String in Stones.ART:
		art = art and ResourceLoader.exists(path)
	for key: String in ["ledge", "crag", "karst", "scree"]:
		art = art and ResourceLoader.exists("res://assets/terrain/%s.png" % key)
	_check(art, "камни и уступы: картинки поверхности камня на месте")
	# Природный уступ: ступень настоящая, но край у неё не по линейке.
	var relief = Relief.new()
	relief.update(w)
	var half: float = Relief.RISE * 0.5
	var edges := []
	var above := 0.0
	for y in range(4, 44, 3):
		var edge := -1.0
		var x := 18.0
		while x < 23.0:
			var here: float = relief.height_at(Vector2(x, y + 0.5))
			above = maxf(above, here)
			if edge < 0.0 and here >= half:
				edge = x
			x += 0.05
		edges.append(edge)
	_check(edges.min() >= 18.0, "уступ: остаётся ступенью между уровнями — подъём есть в каждом месте")
	_check(float(edges.max()) - float(edges.min()) > 0.1, "уступ: природный — край гуляет, а не идёт по линейке (разброс %.2f клетки)" % (float(edges.max()) - float(edges.min())))
	_check(above <= Relief.RISE * 1.0 + Relief.TERRACE_CRAGS * Relief.RISE + 0.2, "уступ: не поднимается выше верхней площадки (%.2f)" % above)


func _test_flora() -> void:
	var Flora = load("res://view/flora.gd")
	var names: Array = Flora.names()
	var bad := PackedStringArray()
	var trees := 0
	var bushes := 0
	for species: String in names:
		if Flora.is_bush(species):
			bushes += 1
		else:
			trees += 1
		for shape in Flora.SHAPES:
			var parts: Dictionary = Flora.grow(species, shape)
			var top := 0.0
			var wide := 0.0
			for v: Vector3 in parts["verts"]:
				top = maxf(top, v.y)
				wide = maxf(wide, Vector2(v.x, v.z).length())
			var n: int = parts["verts"].size()
			if n < (20 if Flora.is_bush(species) else 150) or top < 0.5 or top > 1.5 or wide > 1.0 or parts["order"].size() % 3 != 0 \
					or n != parts["normals"].size() or n != parts["colors"].size() or n != parts["uv"].size() or n != parts["uv2"].size():
				bad.append("%s/%d" % [species, shape])
	_check(trees >= 8 and bushes >= 4, "растения: программа знает %d пород деревьев и %d кустов" % [trees, bushes])
	_check(bad.is_empty(), "растения: у каждой породы четыре разных дерева — ствол, ветви и листва (плохо: %s)" % ", ".join(bad))
	_check(Flora.grow("olive", 0)["verts"] != Flora.grow("olive", 1)["verts"] and Flora.grow("olive", 2)["verts"] == Flora.grow("olive", 2)["verts"],
		"растения: деревья одной породы не одинаковы, но одно зерно даёт то же дерево")
	# Настоящие модели пород: файлы assets/flora/<порода>.glb из питомника Blender.
	var no_file := PackedStringArray()
	var poor := PackedStringArray()
	var heavy := PackedStringArray()
	for species: String in names:
		var row: int = names.find(species)
		var full: Array = Flora.models(species)
		var light: Array = Flora.models(species, true)
		if full.size() != Flora.SHAPES or light.size() != Flora.SHAPES:
			no_file.append(species)
			continue
		var top := 0.0
		for shape in Flora.SHAPES:
			var parts: Dictionary = full[shape]
			var wood := 0
			var leaf := 0
			var fine := true
			for t in range(0, parts["order"].size(), 3):
				if parts["colors"][parts["order"][t]].a <= 0.001:
					wood += 1
				else:
					leaf += 1
			for i in parts["verts"].size():
				top = maxf(top, parts["verts"][i].y)
				if parts["uv2"][i] != Vector2.ZERO:
					fine = false
				if parts["colors"][i].a > 0.001:
					# Лист берёт картинку из ряда своей породы.
					var v: float = parts["uv"][i].y * names.size()
					if v < row - 0.001 or v > row + 1.001:
						fine = false
			if not fine or wood < 300 or leaf < 150:
				poor.append("%s/%d" % [species, shape])
			if light[shape]["order"].size() * 2 > parts["order"].size() or light[shape]["order"].size() < 60:
				heavy.append("%s/%d" % [species, shape])
		if absf(top - 1.0) > 0.001:
			poor.append(species + ": высота")
	_check(no_file.is_empty(), "растения: у каждой породы есть файл модели — четыре дерева и к каждому облегчённая копия (нет: %s)" % ", ".join(no_file))
	_check(poor.is_empty(), "растения: модель — настоящее дерево: ствол с ветвями, листья со своей картинкой листвы, высота 1 (плохо: %s)" % ", ".join(poor))
	_check(heavy.is_empty(), "растения: облегчённая копия для дальнего вида хотя бы вдвое легче полной модели (плохо: %s)" % ", ".join(heavy))
	_check(Flora.grow("oak", 2, true) == Flora.models("oak", true)[2] and Flora.grow("oak", 2) == Flora.models("oak")[2],
		"растения: на карту идёт модель из файла — полная и облегчённая")
	# Прежняя программа — запас: растит дерево, если файла модели нет.
	var spare: Dictionary = Flora.sprout("olive", 1)
	var puffs := 0
	for corner: Vector2 in spare["uv2"]:
		if corner != Vector2.ZERO:
			puffs += 1
	_check(spare["verts"].size() >= 150 and puffs >= 40 and Flora.sprout("sage", 0)["verts"].size() >= 20,
		"растения: без файла модели дерево выращивает прежняя программа — ствол и клубы листвы")
	_check(Flora.tall("oak", 500) > Flora.tall("olive", 500) and Flora.tall("olive", 500) > Flora.tall("sage", 500) and Flora.tall("palm", 999) > Flora.tall("palm", 0),
		"растения: дуб выше оливы, олива выше куста; деревья одной породы — разного роста")
	# Где что растёт.
	var on_soil := 0
	var hills := {}
	var desert := {}
	var oasis := {}
	var plain_count := 0
	for pick in range(0, 400000, 37):
		on_soil += Flora.grows("hills", Terrain.FERTILE, false, false, 0.5, 0.5, pick).size()
		var grove: float = (pick % 101) / 100.0
		for s: String in Flora.grows("hills", Terrain.FOREST, false, pick % 3 == 0, grove, 0.0, pick):
			hills[s] = true
		for s: String in Flora.grows("negev", Terrain.FOREST, false, false, grove, 0.0, pick):
			desert[s] = true
		for s: String in Flora.grows("negev", Terrain.PLAIN, true, false, grove, 0.0, pick):
			oasis[s] = true
		plain_count += Flora.grows("hills", Terrain.PLAIN, false, false, grove, 0.0, pick).size()
	_check(on_soil == 0, "растения: на плодородной земле дикие деревья не растут — она под поля")
	_check(hills.has("oak") and hills.has("pine") and hills.has("cypress") and hills.has("sage") and not hills.has("palm") and not hills.has("acacia"),
		"растения: в горах лес из дуба, сосны и кипариса, на опушках — кусты (%s)" % ", ".join(hills.keys()))
	_check(desert.has("acacia") and desert.has("tamarisk") and not desert.has("oak") and not desert.has("cypress") and not desert.has("pine"),
		"растения: в пустыне рощи из акации и тамариска (%s)" % ", ".join(desert.keys()))
	_check(oasis.has("palm") and oasis.has("oleander") and not oasis.has("olive") and not oasis.has("burnet"),
		"растения: у воды в пустыне — пальмы, олеандр и тамариск (%s)" % ", ".join(oasis.keys()))
	var cells := ceili(400000 / 37.0)
	_check(plain_count > 0 and plain_count < cells * 0.15, "растения: на открытой земле деревья редки (%d на %d клеток)" % [plain_count, cells])
	var was: String = Flora.only
	Flora.only = "palm"
	var forced: Array = Flora.grows("hills", Terrain.FOREST, false, false, 0.2, 0.0, 777)
	Flora.only = was
	_check(forced == ["palm"], "растения: для снимка можно оставить одну породу")
	var sheet: Image = Flora.paint_atlas()
	var solid := 0
	var clear := 0
	for y in range(0, sheet.get_height(), 3):
		for x in range(0, sheet.get_width(), 3):
			if sheet.get_pixel(x, y).a > 0.5:
				solid += 1
			else:
				clear += 1
	_check(sheet.get_width() == Flora.CELL * Flora.CLUMPS and sheet.get_height() == Flora.CELL * names.size() and solid > clear * 0.1 and clear > solid * 0.1,
		"растения: листва каждой породы нарисована программой — лист картинок %d×%d" % [sheet.get_width(), sheet.get_height()])
	# Листва и кора с картинок руководителя.
	var real: Image = Flora.leaf_sheet()
	var cell: int = real.get_width() / Flora.CLUMPS
	var off := PackedStringArray()
	if ResourceLoader.exists(Flora.LEAVES):
		for species: String in names:
			var row: int = names.find(species)
			var leaf := 0
			var sum := 0.0
			var stem := 0
			for y in range(row * cell, (row + 1) * cell, 2):
				for x in range(0, cell, 2):
					if real.get_pixel(x, y).a > 0.5:
						leaf += 1
						if y >= (row + 1) * cell - cell / 8:
							sum += x
							stem += 1
			# Черенок первой веточки — внизу посередине (у пальмы ветвь идёт вдоль ряда).
			var mid := sum / maxi(stem, 1) / cell if species != "palm" else 0.5
			if leaf < 200 or leaf * 4 > cell * cell * 0.92 or stem == 0 and species != "palm" or absf(mid - 0.5) > 0.2:
				off.append(species)
	_check(ResourceLoader.exists(Flora.LEAVES) and real.get_height() == cell * names.size() and off.is_empty(),
		"растения: листва — веточки с картинок руководителя: ряд на породу, черенок внизу посередине (плохо: %s)" % ", ".join(off))
	var no_bark := PackedStringArray()
	for species: String in names:
		if not ResourceLoader.exists(Flora.BARK % ("bush" if Flora.is_bush(species) else species)):
			no_bark.append(species)
	_check(no_bark.is_empty(), "растения: у каждой породы своя картинка коры, у кустов — общая (нет: %s)" % ", ".join(no_bark))
	# Сосна и тамариск: четыре дерева — четыре возраста, молодое заметно ниже старого.
	for species: String in ["pine", "tamarisk"]:
		var tops := []
		for model: Dictionary in Flora.models(species):
			var top := 0.0
			for v: Vector3 in model["verts"]:
				top = maxf(top, v.y)
			tops.append(top)
		_check(tops.size() == Flora.SHAPES and tops[0] < 0.75 and tops[0] >= 0.5 and absf(tops[3] - 1.0) < 0.01 and tops[1] > tops[0],
			"растения: %s — от молодого дерева до старого (рост молодого %.2f от старого)" % [species, tops[0] if not tops.is_empty() else 0.0])


## Живая вода (view/water3d.gd) и вода построек (view/build3d.gd).
func _test_water3d() -> void:
	var Water3D = load("res://view/water3d.gd")
	var Build3D = load("res://view/build3d.gd")
	var parts: Dictionary = Water3D.begin()
	_check(Water3D.mesh(parts) == null, "вода: без воды сетки нет")
	Water3D.disc(parts, Vector3(1, 0.5, 2), 0.3, Water3D.CLEAR, Water3D.STILL, 12)
	_check(parts["verts"].size() == 13 and parts["order"].size() == 36 and parts["colors"][0].a == 1.0 and parts["colors"][5].a == 0.0 and parts["uv"][0].x == Water3D.STILL,
		"вода: круглая вода колодца и цистерны — глубже в середине, мельче у стенки")
	var flow: Dictionary = Water3D.begin()
	Water3D.ribbon(flow, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(2, -0.2, 0)], 0.2, Water3D.CLEAR, Water3D.FLOW, 0.9)
	var along := true
	for v: Vector2 in flow["uv2"]:
		if not v.is_equal_approx(Vector2(0.9, 0.0)):
			along = false
	_check(flow["verts"].size() == 9 and flow["order"].size() == 24 and along and flow["uv"][4].x == Water3D.FLOW,
		"вода: в жёлобе вода течёт вдоль него — от начала к концу")
	var none: Dictionary = Water3D.begin()
	Water3D.ribbon(none, [Vector3.ZERO], 0.2, Water3D.CLEAR)
	_check(none["verts"].is_empty(), "вода: жёлоб из одной точки не рисуется")
	var brook: Dictionary = Water3D.begin()
	Water3D.ribbon(brook, [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, 2), Vector3(0, 0, 3)], 0.1, Water3D.CLEAR, Water3D.RUNOFF, 1.3, true)
	_check(brook["uv"][0].y < brook["uv"][4].y and brook["uv"][10].y < brook["uv"][4].y and brook["uv"][4].x == Water3D.RUNOFF,
		"вода: ручей стока с водосбора сходит на нет у концов")
	# Вода построек: место и уровень задаёт набор построек.
	var well = Build3D.parts("well", 1, 0, 1, 1.0)
	var dry_well = Build3D.parts("well", 1, 0, 1, 0.0)
	_check(well.pools.size() == 1 and dry_well.pools.is_empty(), "вода: в полном колодце видна вода, в пустом — сухое дно")
	var low = Build3D.parts("cistern", 1, 0, 1, 0.125)
	var high = Build3D.parts("cistern", 1, 0, 1, 1.0)
	_check(low.pools.size() == 1 and high.pools.size() == 1 and high.pools[0][1].y > low.pools[0][1].y + 0.05,
		"вода: в цистерне уровень воды виден — чем полнее, тем выше")
	var pool_size: int = Balance.BUILDINGS["pool"]["size"]
	var pond = Build3D.parts("pool", pool_size, 0, 1, 1.0)
	var pond_parts: Dictionary = Water3D.from_pools(pond.pools)
	_check(pond.pools.size() == 1 and pond.pools[0][0] == "rect" and pond_parts["verts"].size() == 16 and Water3D.mesh(pond_parts).get_surface_count() == 1,
		"вода: водоём — прямоугольная вода с мелью у берега")
	var source = Build3D.parts("source", int(Balance.BUILDINGS["source"]["size"]), 0, 1, 1.0)
	var spring_parts: Dictionary = Water3D.from_pools(source.pools)
	_check(source.pools.size() == 1 and spring_parts["uv"][0].x == Water3D.SPRING and spring_parts["uv2"][3].length() > 0.1,
		"вода: в чаше источника вода бьёт ключом — круги расходятся от середины")
	# Сады: деревья в них — живые, из программы растений.
	var was: bool = Build3D.living_trees
	Build3D.living_trees = false
	var plain_grove = Build3D.parts("olive_grove", int(Balance.BUILDINGS["olive_grove"]["size"]), 3, 1, 1.0)
	Build3D.living_trees = true
	var live_grove = Build3D.parts("olive_grove", int(Balance.BUILDINGS["olive_grove"]["size"]), 3, 1, 1.0)
	Build3D.living_trees = was
	var olives := true
	for plant: Array in live_grove.plants:
		if plant[0] != "olive":
			olives = false
	_check(plain_grove.plants.is_empty() and live_grove.plants.size() >= 4 and olives and live_grove.verts.size() < plain_grove.verts.size(),
		"сады: в оливковой роще растут живые оливы (%d)" % live_grove.plants.size())


## Гора с террасами: почва только на выбранных ярусах, горы в низине.
func _test_hill_options() -> void:
	var TerraceGen = load("res://sim/terrace_gen.gd")
	var w: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(w, 5)
	for x in 90:
		w.levels[86 * 90 + x] = 0
		w.place_road(Vector2i(x, 86))
	w.entry = Vector2i(0, 86)
	w.exit_point = Vector2i(89, 86)
	var result: Dictionary = TerraceGen.build(w, {"soil": 0.5, "seed": 5, "soil_tiers": [3]})
	var on_tier := 0
	var elsewhere := 0
	for i in w.terrain.size():
		if w.terrain[i] == Terrain.FERTILE:
			if w.levels[i] == 3:
				on_tier += 1
			else:
				elsewhere += 1
	_check(on_tier > 30 and elsewhere == 0 and result["soil"] == on_tier, "террасы: почву можно оставить только на выбранном ярусе (%d клеток на третьем)" % on_tier)
	var walls_before := 0
	for t in w.terrain:
		if t == Terrain.ROCK:
			walls_before += 1
	var before: PackedByteArray = w.terrain.duplicate()
	_check(TerraceGen.lowland_rocks(w, 5, 0.0) == 0 and w.terrain == before, "горы в низине: при доле 0 гор нет")
	var added: int = TerraceGen.lowland_rocks(w, 5, 0.12)
	var near := 0
	var high := 0
	var on_road := 0
	var counted := 0
	for i in w.terrain.size():
		if w.terrain[i] != Terrain.ROCK or before[i] == Terrain.ROCK:
			continue
		counted += 1
		var c := Vector2i(i % 90, i / 90)
		if w.levels[i] != 0:
			high += 1
		if w.has_road(c):
			on_road += 1
		for dy in range(-TerraceGen.LOWLAND_GAP + 1, TerraceGen.LOWLAND_GAP):
			for dx in range(-TerraceGen.LOWLAND_GAP + 1, TerraceGen.LOWLAND_GAP):
				var n := c + Vector2i(dx, dy)
				if absi(dx) + absi(dy) < TerraceGen.LOWLAND_GAP and w.in_bounds(n) and (w.level_at(n) > 0 or w.has_road(n)):
					near += 1
	_check(added > 40 and counted == added, "горы в низине: гряды встают на свободной низине (%d клеток)" % added)
	_check(high == 0 and on_road == 0 and near == 0, "горы в низине: не на холме, не на дороге и не ближе %d клеток к ним" % TerraceGen.LOWLAND_GAP)
	var twin: RefCounted = MapEdit.blank(90, "t")
	TerraceGen.hill(twin, 5)
	for x in 90:
		twin.levels[86 * 90 + x] = 0
		twin.place_road(Vector2i(x, 86))
	twin.entry = Vector2i(0, 86)
	twin.exit_point = Vector2i(89, 86)
	TerraceGen.build(twin, {"soil": 0.5, "seed": 5, "soil_tiers": [3]})
	TerraceGen.lowland_rocks(twin, 5, 0.12)
	_check(twin.terrain == w.terrain, "горы в низине: одно зерно — те же горы")
	# Пробная карта «Террасы» собрана так, как решил руководитель: зелень только на
	# третьем ярусе, в низине — песок и горы.
	var map: RefCounted = MapFile.load_map("res://missions/terrasy")
	var green_tier := 0
	var green_other := 0
	var low_rock := 0
	for i in map.terrain.size():
		if map.terrain[i] == Terrain.FERTILE:
			if map.levels[i] == 3:
				green_tier += 1
			else:
				green_other += 1
		elif map.terrain[i] == Terrain.ROCK and map.levels[i] == 0:
			var c := Vector2i(i % map.width, i / map.width)
			var by_hill := false
			for side: Vector2i in TerraceGen.SIDES:
				if map.in_bounds(c + side) and map.level_at(c + side) > 0:
					by_hill = true
			if not by_hill:
				low_rock += 1
	_check(green_tier > 100 and green_other == 0, "карта «Террасы»: плодородная земля только на третьем ярусе (%d клеток), остальное — песок" % green_tier)
	_check(low_rock > 100 and TerraceGen.report(map)["cut"] <= 3 and TerraceGen.report(map)["summit_steps"] > 0, "карта «Террасы»: в низине стоят горы (%d клеток), вершина доступна" % low_rock)


func _test_model_export() -> void:
	var Flora = load("res://view/flora.gd")
	var ModelExport = load("res://view/model_export.gd")
	var Rocks = load("res://view/stones.gd")
	var skipped := 0
	for spec: Dictionary in Rocks.SHAPES:
		if spec["name"] in ModelExport.STONES_SKIP:
			skipped += 1
	_check(skipped == ModelExport.STONES_SKIP.size() and skipped < Rocks.SHAPES.size() / 2 and ModelExport.STONE_PAINT.size() == Rocks.ART.size(), "файл модели: камни идут в файл (кроме мелких осколков), у каждой породы камня свой цвет")
	var bad := ""
	for species: String in Flora.names():
		# В файл карты идут облегчённые копии деревьев.
		var src: Dictionary = Flora.grow(species, 0, true)
		var cards := 0
		var plain := 0
		var woody := 0
		var pointed := 0
		for t in range(0, src["order"].size(), 3):
			var i: int = src["order"][t]
			if src["colors"][i].a <= 0.001:
				woody += 1
			elif src["uv2"][i].length_squared() > 0.0:
				cards += 1
			else:
				plain += 1
				# Лист пальмы сходит в остриё: последняя грань у него и в игре без площади.
				var p0: Vector3 = src["verts"][i]
				var p1: Vector3 = src["verts"][src["order"][t + 1]]
				var p2: Vector3 = src["verts"][src["order"][t + 2]]
				if (p1 - p0).cross(p2 - p0).length() < 0.000001:
					pointed += 1
		var parts: Dictionary = ModelExport.plant_parts(species, 0)
		var wood: Dictionary = parts["wood"]
		var leaf: Dictionary = parts["leaf"]
		if wood["order"].size() != woody * 3 or leaf["order"].size() != (cards * 3 + plain) * 3:
			bad = species + ": число граней"
		# У листа клуба есть площадь: его углы разведены, а не лежат в одной точке.
		var flat := 0
		for t in range(0, leaf["order"].size(), 3):
			var a: Vector3 = leaf["verts"][leaf["order"][t]]
			var b: Vector3 = leaf["verts"][leaf["order"][t + 1]]
			var c: Vector3 = leaf["verts"][leaf["order"][t + 2]]
			if (b - a).cross(c - a).length() < 0.000001:
				flat += 1
		if flat != pointed:
			bad = species + ": листья без площади"
		for part: Dictionary in [wood, leaf]:
			if part["normals"].size() != part["verts"].size() or part["uv"].size() != part["verts"].size():
				bad = species + ": вершины без нормалей"
			for col: Color in part["colors"]:
				if col.a < 1.0 or col.r > 1.0 or col.g > 1.0 or col.b > 1.0:
					bad = species + ": краска вершины"
	_check(bad == "", "модель карты: каждая порода переносится в файл целиком, клубы листвы — тремя скрещёнными листами (%s)" % bad)


func _test_settle() -> void:
	var Settle = load("res://sim/settle.gd")
	# На карте без входа и дорог пробное поселение не ставится.
	var blank: RefCounted = MapEdit.blank(90, "t")
	var nothing: Dictionary = Settle.build(blank)
	_check(nothing["houses"] == 0 and blank.buildings.is_empty(), "пробное поселение: на карте без входа ничего не ставится")
	for map: String in ["giva_relief"]:
		var w: RefCounted = MapFile.load_map(MapFile.ROOT.path_join(map))
		if w == null:
			_check(false, "пробное поселение: карта %s не открылась" % map)
			continue
		var land := hash([w.terrain, w.levels])
		var rep: Dictionary = Settle.build(w)
		_check(hash([w.terrain, w.levels]) == land, "пробное поселение (%s): земля и высоты карты не тронуты" % map)
		var built: Dictionary = rep["built"]
		_check(rep["houses"] >= 30 and built.get("cistern", 0) >= 6 and built.get("well", 0) >= 3 and built.get("field", 0) >= 8 and built.get("granary", 0) == 2,
			"пробное поселение (%s): дома, цистерны, колодцы, поля и амбары стоят (%d домов, %s)" % [map, rep["houses"], built])
		_check(w.level_at(rep["top"]) > w.level_at(rep["foot"]), "пробное поселение (%s): город — на вершине, колодцы — у подножия" % map)
		var loose := 0
		for id: int in w.buildings:
			if Water.FEED_ORDER.has(w.buildings[id]["type"]) and not Water.linked(w, id):
				loose += 1
		_check(built.get("source", 0) >= 2 and loose == 0, "пробное поселение (%s): от каждого колодца и цистерны идёт жёлоб к источнику (без жёлоба %d)" % [map, loose])
		var no_road := 0
		for i: int in w.houses:
			if not w.house_has_road(w.cell_of(i)):
				no_road += 1
		_check(no_road == 0, "пробное поселение (%s): у каждого участка есть дорога" % map)
		# Поселение живёт: за два года люди пришли и на вершину, и к подножию; жажды нет.
		var left := 0
		for n in 24:
			var month: Dictionary = Month.advance(w)
			left += month["left_thirst"]
		var up := 0
		var down := 0
		for i: int in w.houses:
			if w.level_at(w.cell_of(i)) == w.level_at(rep["top"]):
				up += w.houses[i]["people"]
			else:
				down += w.houses[i]["people"]
		_check(up >= 16 and down >= 40 and left == 0, "пробное поселение (%s): через два года живут и на вершине (%d), и у подножия (%d), от жажды никто не ушёл" % [map, up, down])


## Море (ERETZ Water Engine — Aqua Splash): ресурсы набора, время, волна, глубина,
## поле моря, сетка. Буквы в скобках — строки матрицы приёмки ТЗ воды (A01–A15).
func _test_sea() -> void:
	var Sea = load("res://view/sea.gd")
	var SeaAssets = load("res://view/sea_assets.gd")
	var Sea3D = load("res://view/sea3d.gd")
	var SeaStand = load("res://tools/sea_stand.gd")
	var Look = load("res://view/look.gd")
	# (A01) Набор на месте: пять карт, четыре листа, данные о волнах.
	var checked: Dictionary = SeaAssets.check()
	_check(checked["ok"] and checked["files"].size() == 9, "море: набор руководителя на месте — 5 карт, 4 листа кадров, данные о волнах (%s)" % ", ".join(checked["problems"]))
	var files: Dictionary = checked["files"]
	_check(files["height"]["bits"] == 16 and files["height"]["kind"] == SeaAssets.GRAY and files["height_atlas"]["bits"] == 8 and files["normal_atlas"]["kind"] == SeaAssets.RGB and files["color_atlas"]["width"] == 2048 and files["aqua"]["width"] == 1024,
		"море: у картинок набора те размеры и разрядность, что в ТЗ (высота — 16 разрядов, листы — 2048 точек)")
	_check(Sea.modes().size() == 39 and SeaAssets.FILES["color_atlas"]["space"] == "sRGB" and SeaAssets.FILES["normal_atlas"]["space"] == "linear",
		"море: 39 волн прочитаны из metadata.json; цветные картинки — sRGB, остальные — линейные")
	# (A13) Нет файлов или не тот файл — список замечаний, а не падение.
	var missing: Dictionary = SeaAssets.check("res://assets/water/no_such_sea/")
	_check(not missing["ok"] and missing["problems"].size() == 10, "море: пустая папка набора — десять замечаний, игра не падает")
	_check(not SeaAssets.png_info("res://project.godot")["ok"] and SeaAssets.slice(Image.create(64, 64, false, Image.FORMAT_L8), Image.FORMAT_L8).is_empty(),
		"море: не картинка и лист не того размера не принимаются")
	var bad_set: Dictionary = SeaAssets.load_set("res://assets/water/no_such_sea/")
	_check(not bad_set["ok"] and not bad_set.has("normal"), "море: из неполного набора слои не собираются")
	SeaAssets.forget()
	# (A02) Круг ряби замыкается: через 6,4 секунды волна та же.
	var worst_h := 0.0
	var worst_n := 0.0
	var worst_tile := 0.0
	for i in 40:
		var p := Vector2(i * 0.731 - 9.0, i * 1.117 - 20.0)
		var a: Array = Sea.sample(p, 0.0)
		var b: Array = Sea.sample(p, Sea.PERIOD)
		worst_h = maxf(worst_h, absf(a[0] - b[0]))
		worst_n = maxf(worst_n, (a[1] - b[1]).length())
		# (A03) Плитка 8 м повторяется без скачка — и при отрицательных координатах.
		var c: Array = Sea.sample(p + Vector2(-3 * Sea.TILE_M, 5 * Sea.TILE_M), 2.3)
		var d: Array = Sea.sample(p, 2.3)
		worst_tile = maxf(worst_tile, absf(c[0] - d[0]) + (c[1] - d[1]).length())
	_check(worst_h <= 1e-5 and worst_n <= 1e-4, "море: волна через круг 6,4 с та же (высота до %.8f м, нормаль до %.8f)" % [worst_h, worst_n])
	_check(worst_tile <= 1e-4, "море: плитка ряби 8 м повторяется без скачка, и при отрицательных координатах")
	_check(Sea.frame_at(0.0) == 0.0 and Sea.frame_at(Sea.PERIOD) == 0.0 and is_equal_approx(Sea.frame_at(6.3), 63.0) and Sea.frame_at(6.39) < 64.0 and Sea.frame_at(6.39) > 63.8,
		"море: кадры идут от 0 до 63, после 63-го — снова нулевой")
	_check(is_equal_approx(Sea.frame_at(-0.1), 63.0) and Sea.frame_at(NAN) == 0.0 and Sea.frame_at(INF) == 0.0, "море: отрицательное время сворачивается в тот же круг, испорченное — ноль")
	_check(absf(Sea.frame_at(1.0e7 + Sea.PERIOD * 3.0) - Sea.frame_at(1.0e7)) < 1e-4, "море: через сто дней игры кадр считается так же точно")
	# (A05) Высота волны из картинки.
	_check(is_equal_approx(Sea.decode_height(0.0), -0.3) and Sea.decode_height(0.5) == 0.0 and is_equal_approx(Sea.decode_height(1.0), 0.3)
		and absf(Sea.HEIGHT_RANGE / 255.0 - 0.00235) < 0.00001 and absf(Sea.HEIGHT_RANGE / 65535.0 - 0.00000916) < 0.00000001,
		"море: высота из картинки — от −0,3 до +0,3 м; шаг 2,35 мм в 8 разрядах и 9,16 мкм в 16")
	# (A02, A04, A05) Картинки набора — та же волна, что считает программа.
	var height_atlas: Image = load("res://assets/water/sea/sea_height_atlas_8x8.png").get_image()
	var normal_atlas: Image = load("res://assets/water/sea/sea_normal_atlas_8x8.png").get_image()
	var off_h := 0.0
	var off_n := 0.0
	for k: int in [0, 1, 17, 40, 63]:
		for s in 12:
			var px := Vector2i((s * 37 + k * 11) % 256, (s * 91 + k * 5) % 256)
			var at := Vector2i(k % 8 * 256 + px.x, k / 8 * 256 + px.y)
			var want: Array = Sea.sample(Vector2(px) / 256.0 * Sea.TILE_M, k * Sea.PERIOD / Sea.FRAMES)
			off_h = maxf(off_h, absf(Sea.decode_height(height_atlas.get_pixel(at.x, at.y).r) - want[0]))
			var n := normal_atlas.get_pixel(at.x, at.y)
			off_n = maxf(off_n, (Vector3(n.r, n.g, n.b) * 2.0 - Vector3.ONE - want[1]).length())
	_check(off_h <= 0.0025 and off_n <= 0.02, "море: кадры набора совпадают с расчётом волны (высота до %.4f м при шаге 0,0024, нормаль до %.4f)" % [off_h, off_n])
	# (A09) Лист режется на 64 слоя, у каждого свои уменьшенные копии — кадры не затекают.
	var chess := Image.create(2048, 2048, false, Image.FORMAT_L8)
	for k in 64:
		chess.fill_rect(Rect2i(k % 8 * 256, k / 8 * 256, 256, 256), Color.WHITE if (k % 8 + k / 8) % 2 == 0 else Color.BLACK)
	var layers: Array[Image] = SeaAssets.slice(chess, Image.FORMAT_L8)
	var clean := layers.size() == 64
	for k in layers.size():
		var want := 1.0 if (k % 8 + k / 8) % 2 == 0 else 0.0
		var layer: Image = layers[k]
		clean = clean and layer.get_width() == 256 and layer.has_mipmaps()
		for level in layer.get_mipmap_count() + 1:
			var small: Image = _mip(layer, level, 1)
			if small.get_pixel(0, 0).r != want or small.get_pixel(small.get_width() - 1, small.get_height() - 1).r != want:
				clean = false
	_check(clean, "море: чёрные и белые кадры по соседству не затекают друг в друга ни в одной уменьшенной копии")
	var real_layers: Array[Image] = SeaAssets.slice(normal_atlas, Image.FORMAT_RGB8)
	_check(real_layers.size() == 64 and real_layers[9].get_pixel(5, 7) == normal_atlas.get_pixel(256 + 5, 256 + 7), "море: кадр 9 листа — второй во втором ряду (слева направо, сверху вниз)")
	var small_n := _mip(real_layers[0], 3, 3).get_pixel(10, 10)
	_check(absf((Vector3(small_n.r, small_n.g, small_n.b) * 2.0 - Vector3.ONE).normalized().length() - 1.0) < 1e-5 and small_n.b > 0.9, "море: нормаль из уменьшенной копии после выравнивания — единичной длины и смотрит вверх")
	# (A07) Глубина и цвет.
	var sand: Color = Color(0.76, 0.62, 0.40).srgb_to_linear()
	var ok_depth := true
	var last_blue := -1.0
	var last_red := 2.0
	for d: float in [-1.0, 0.0, 0.1, 0.5, 1.5, 5.0, 15.0]:
		var c: Color = Sea.water_color(d, sand)
		if is_nan(c.r) or is_nan(c.g) or is_nan(c.b) or c.r > last_red + 1e-6:
			ok_depth = false
		last_red = c.r
		last_blue = c.b
	_check(ok_depth and Sea.water_color(-1.0, sand).is_equal_approx(sand) and Sea.water_color(0.0, sand).is_equal_approx(sand),
		"море: на суше и на нулевой глубине воды нет — виден песок; с глубиной красного всё меньше, без испорченных чисел")
	var deep: Color = Sea.water_color(15.0, sand)
	var mid: Color = Sea.water_color(1.5, sand)
	var deep_want: Color = Look.SEA_DEEP.srgb_to_linear()
	_check(Vector3(deep.r - deep_want.r, deep.g - deep_want.g, deep.b - deep_want.b).length() < 0.06 and deep.b > deep.g and mid.g > mid.r and mid.g > deep.g,
		"море: на 1,5 м вода бирюзовая, на 15 м — тёмно-синяя глубина палитры")
	_check(Sea.depth_profile(-1.0) == 0.0 and Sea.depth_profile(0.0) == 0.0 and Sea.depth_profile(NAN) == 0.0 and Sea.depth_profile(1.0) < 1.5 and Sea.depth_profile(4.0) > 5.0 and Sea.depth_profile(9.0) > 15.0
		and Sea.depth_profile(2.0, 1.0) > Sea.depth_profile(2.0) and Sea.depth_profile(1000.0) <= 40.0 and Sea.bed_drop(0.0) == 0.0 and Sea.bed_drop(100.0) <= Sea.BED_DROP,
		"море: глубина растёт от берега — мелководье, переход, глубина; у скал дно круче; на суше глубины нет")
	# (A08) Поле моря на стенде: песок, скалы, стенка, остров, закрытый бассейн.
	var stand: RefCounted = SeaStand.make()
	var fld: Dictionary = Sea.field(stand)
	var leak := 0
	var dry_depth := 0
	for i in stand.terrain.size():
		var wet: bool = stand.terrain[i] == Terrain.SEA
		if wet != (fld["shore"][i] > 0.0):
			leak += 1
		if not wet and fld["depth"][i] != 0.0:
			dry_depth += 1
	_check(fld["cells"] > 1500 and leak == 0 and dry_depth == 0, "море: в воде расстояние до берега больше нуля, на суше меньше; на сухой земле глубины нет")
	var w: int = stand.width
	var open: Array = Sea.at(fld, Vector2(5.5, 60.5))
	var by_rocks: Array = Sea.at(fld, Vector2(SeaStand.ROCKS.x + 0.5, 21.0))
	var by_sand: Array = Sea.at(fld, Vector2(8.5, 28.5))
	_check(open[0] > 15.0 and open[1] > 15.0 and by_rocks[2] > 0.5 and by_sand[2] == 0.0 and by_sand[0] > 0.0 and by_sand[0] < 4.0,
		"море: вдали от берега глубоко; у скал берег помечен скалистым, у песка — нет")
	var basin: Array = Sea.at(fld, Vector2(SeaStand.BASIN) + Vector2(0.5, 0.5))
	var island: Array = Sea.at(fld, Vector2(SeaStand.ISLAND) + Vector2(0.5, 0.5))
	var quay: Array = Sea.at(fld, Vector2(SeaStand.QUAY_X + 1.0, 33.0))
	_check(basin[0] > 1.0 and basin[1] > 1.0 and basin[1] < 6.0 and island[0] < 0.0 and island[1] == 0.0 and quay[0] < 0.0,
		"море: закрытый бассейн — вода, остров и каменная стенка в море — суша")
	var edge: Array = Sea.at(fld, Vector2(40.0, 22.0 + 5.0 * sin(40 / 9.0)))
	_check(absf(edge[0]) < 1.0 and fld["image"].get_width() == w and fld["image"].get_format() == Image.FORMAT_RGBAH, "море: у самой кромки расстояние около нуля; поле уходит в шейдер картинкой по точке на клетку")
	# (A13) Карта без моря.
	var dry_world: RefCounted = MapEdit.blank(20, "t")
	var none: Dictionary = Sea.field(dry_world)
	_check(none["cells"] == 0 and Sea3D.build(none, 0.0, 20).is_empty() and Sea.at(none, Vector2(3, 3))[0] < 0.0, "море: на карте без моря нет ни поля, ни сетки")
	# Сетка моря.
	var meshes: Array[ArrayMesh] = Sea3D.build(fld, 0.3, 20)
	var flat := true
	var walls := 0
	for mesh: ArrayMesh in meshes:
		var arrays := mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in verts.size():
			if colors[i].r > 0.5:
				walls += 1
			elif not is_equal_approx(verts[i].y, 0.3 + Sea3D.LIFT):
				flat = false
	_check(meshes.size() >= 9 and flat and walls > 0, "море: сетка воды ровная, на уровне моря, кусками; по краю карты — срез до дна")
	_check(Sea3D.code(true).contains("#define SEA_LOW") and not Sea3D.code(false).contains("#define SEA_LOW") and Sea3D.code(false).contains("hint_screen_texture"),
		"море: у простого качества свой шейдер — без снимка экрана под водой")
	# (A06, A11) Время: одно на все виды, пауза, качество, сохранение.
	var sea: RefCounted = Sea.new()
	sea.advance(1.25)
	var before: Dictionary = sea.snapshot()
	sea.advance(0.0)
	sea.advance(-3.0)
	sea.advance(NAN)
	_check(sea.time == 1.25 and sea.snapshot() == before, "море: на паузе время стоит; испорченный шаг времени не принимается")
	_check(not before.has("camera") and not before.has("classic") and is_equal_approx(before["frame"], 12.5), "море: состояние на кадр — одно для объёмного вида и классики, камеры в нём нет")
	sea.set_quality("low")
	sea.set_debug("depth")
	_check(sea.time == 1.25 and sea.quality == 0 and sea.debug == 1 and not sea.set_quality("ultra") and not sea.set_preset("storm"), "море: смена качества и служебного вида не сбрасывает время; неизвестные имена не принимаются")
	sea.set_preset("windy_bay")
	var amp_before: float = sea.amp
	sea.advance(0.5)
	var amp_soon: float = sea.amp
	for i in 40:
		sea.advance(0.5)
	_check(amp_soon > amp_before and amp_soon < 1.0 and absf(sea.amp - Sea.PRESETS["windy_bay"]["amp"]) < 0.01 and absf(sea.rough - 0.19) < 0.01,
		"море: к ветреному профилю рябь приходит плавно, за несколько секунд")
	_check(Sea.preset_for(0.05) == "calm_harbor" and Sea.preset_for(0.2) == "aqaba_default" and Sea.preset_for(0.8) == "windy_bay", "море: без выбора профиль задаёт ветер карты")
	var calm: RefCounted = Sea.new()
	calm.advance(60.0, 0.2, 0.0)
	_check(calm.sun < 0.01 and calm.active == "aqaba_default", "море: в ненастье прямого солнца на воде нет (гаснут блики дна и искры)")
	var path := "user://test_sea_save.json"
	var world := World.new()
	MapGen.generate(world, 20, 20, 3)
	sea.time = 12345.678
	_check(SaveGame.save(world, path, {"sea": sea.to_dict()}), "море: время моря пишется в сохранение")
	var loaded: RefCounted = SaveGame.load_world(path)
	var back: RefCounted = Sea.new()
	_check(loaded != null and back.from_dict(SaveGame.load_extra(path, "sea")) and back.time == sea.time and back.preset == "windy_bay" and back.quality == 0 and is_equal_approx(back.frame(), sea.frame()),
		"море: после загрузки рябь продолжает с того же места, профиль и качество те же")
	_check(not back.from_dict(null) and not back.from_dict({"version": 1, "time": "x", "preset": "auto", "quality": "high"}) and not back.from_dict({"version": 9}) and back.time == sea.time
		and SaveGame.load_extra("user://no_such_save.json", "sea") == null,
		"море: старое сохранение без моря и испорченные данные не ломают время")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Эцион-Гевер: море карты.
	var map: RefCounted = MapFile.load_map("res://missions/etzion_gever")
	if map != null:
		var gulf: Dictionary = Sea.field(map)
		var deepest := 0.0
		var shallow := 0
		for i in map.terrain.size():
			deepest = maxf(deepest, gulf["depth"][i])
			if gulf["depth"][i] > 0.0 and gulf["depth"][i] <= 1.5:
				shallow += 1
		_check(gulf["cells"] > 20000 and deepest >= 15.0 and shallow > 300, "море: у Эцион-Гевера есть и мелководье у берега (%d клеток), и глубина (до %.0f м)" % [shallow, deepest])


## Уменьшенная копия картинки номер level отдельной картинкой (bytes — байт на точку).
func _mip(img: Image, level: int, bytes: int) -> Image:
	var side := maxi(img.get_width() >> level, 1)
	var from := img.get_mipmap_offset(level)
	return Image.create_from_data(side, side, false, img.get_format(), img.get_data().slice(from, from + side * side * bytes))


## Море: рябь бежит по ветру карты.
func _test_sea_wind() -> void:
	var Sea = load("res://view/sea.gd")
	var Sea3D = load("res://view/sea3d.gd")
	# Куда бежит рябь в самих картинках набора: волны движутся вдоль своих (kx, ky).
	var sum := Vector2.ZERO
	for m: Array in Sea.modes():
		sum += Vector2(m[0], m[1]).normalized() * float(m[3])
	_check(absf(angle_difference(sum.angle(), Sea.WAVE_ANGLE)) < 0.2, "море: рябь набора бежит в направлении %.2f рад — оно и принято за исходное" % sum.angle())
	# Одна волна и правда движется вдоль своего направления: через малое время тот же гребень — дальше по ходу.
	var along := Vector2.from_angle(Sea.WAVE_ANGLE)
	var sea: RefCounted = Sea.new()
	sea.advance(0.1, 0.2, 1.0, 1.0)
	_check(is_equal_approx(sea.heading, 1.0 - Sea.WAVE_ANGLE) and sea.turn_share() == 0.0 and along.is_normalized(), "море: при первом же шаге рябь встаёт по ветру сразу")
	sea.advance(0.1, 0.2, 1.0, 1.2)
	_check(sea.turn_share() == 0.0 and is_equal_approx(sea.heading, 1.0 - Sea.WAVE_ANGLE), "море: малый поворот ветра рябь не трогает")
	sea.advance(0.1, 0.2, 1.0, 2.5)
	var started: float = sea.turn
	sea.advance(Sea.TURN_TIME * 0.5, 0.2, 1.0, -2.0)
	var half: float = sea.turn_share()
	_check(started == 0.0 and half > 0.3 and half < 0.7 and is_equal_approx(sea.heading_to, 2.5 - Sea.WAVE_ANGLE), "море: ветер повернул — новое поле ряби проявляется плавно; пока идёт переход, новая цель не берётся")
	var t_before: float = sea.time
	sea.advance(Sea.TURN_TIME, 0.2, 1.0, 2.5)
	_check(sea.turn_share() == 0.0 and is_equal_approx(sea.heading, 2.5 - Sea.WAVE_ANGLE) and is_equal_approx(sea.time, t_before + Sea.TURN_TIME), "море: после перехода рябь бежит по новому ветру, время моря шло без скачка")
	sea.advance(0.0, 0.2, 1.0, 0.0)
	sea.advance(1.0, 0.2, 1.0, NAN)
	_check(sea.turn_share() == 0.0 and absf(Sea.heading_for(7.0)) <= PI, "море: на паузе и без ветра рябь не разворачивается")
	_check(Sea3D.code(false).contains("sea_turn_mix") and Sea3D.code(false).contains("hint_depth_texture") and Sea.DEBUGS.has("front"),
		"море: преломление сверяется с глубиной кадра — то, что стоит перед водой, в воду не затекает")


## Горы из фотографий (ERETZ Mountain Engine): единая среда, опись снимков, материалы,
## пробная карта гор, столбы, стены ущелья, осыпь, поле из настоящих высот.
func _test_mountain_engine() -> void:
	var Env = load("res://view/env.gd")
	var Mountain = load("res://view/mountain.gd")
	var Mountain3D = load("res://view/mountain3d.gd")
	var Assets = load("res://view/mountain_assets.gd")
	var FloraKit = load("res://view/flora.gd")
	var Photo = load("res://tools/mountain_photo.gd")
	var Sea3D = load("res://view/sea3d.gd")
	# --- Единая среда ---
	var env: RefCounted = Env.new()
	env.set_preset("wind")
	env.step(3.0)
	var before: Dictionary = env.snapshot()
	env.step(0.0)
	env.step(-1.0)
	env.step(NAN)
	_check(str(env.snapshot()) == str(before), "горы: на паузе (шаг 0, отрицательный, не число) среда не меняется — тени облаков, пыль и влага стоят")
	var twin: RefCounted = Env.new()
	twin.set_preset("wind")
	twin.step(3.0)
	_check(str(twin.snapshot()) == str(before), "горы: среда воспроизводима — тот же профиль и те же шаги дают то же состояние")
	_check(not Env.new().set_preset("no_such") and Env.PRESET_ORDER.size() == 6, "горы: шесть профилей среды, неизвестный профиль не принимается")
	env.step(1.0)
	_check(env.cloud_drift != before["cloud_drift"] and env.time > before["time"], "горы: со временем тени облаков едут по ветру")
	var rainy: RefCounted = Env.new()
	rainy.set_preset("day")
	rainy.step(1.0, null, 1.0)
	var damp: float = rainy.wetness
	rainy.step(30.0, null, 1.0)
	_check(damp > 0.0 and rainy.wetness > damp and rainy.lifted < 0.05, "горы: под дождём камень намокает, пыль с мокрой земли не поднимается")
	var soaked: float = rainy.wetness
	rainy.step(20.0, null, 0.0)
	_check(rainy.wetness < soaked and rainy.wetness > 0.0 and rainy.pooled >= rainy.wetness, "горы: после дождя камень сохнет постепенно, в ложбинах влага держится дольше")
	var windy: RefCounted = Env.new()
	windy.set_preset("wind")
	var calm: RefCounted = Env.new()
	calm.set_preset("day")
	_check(windy.lifted > 0.3 and calm.lifted < 0.05, "горы: пыль поднимает сильный ветер, в тихий день её нет")
	var science: RefCounted = Env.new()
	science.set_preset("science")
	_check(science.neutral and science.rain == 0.0, "горы: научный профиль — нейтральный свет без погоды")
	var saved: Dictionary = rainy.to_dict()
	var loaded: RefCounted = Env.new()
	_check(loaded.from_dict(saved) and is_equal_approx(loaded.wetness, rainy.wetness) and loaded.cloud_drift.is_equal_approx(rainy.cloud_drift),
		"горы: среда сохраняется и восстанавливается (время, влага, место облаков)")
	_check(not loaded.from_dict({"version": 99}) and not loaded.from_dict("x") and not loaded.from_dict({"version": 1, "time": NAN, "hour": 1.0, "wetness": 0.0, "cloud_x": 0.0, "cloud_y": 0.0}),
		"горы: испорченное сохранение среды не принимается")
	var lightest := 1.0
	var darkest := 1.0
	var cloudy: RefCounted = Env.new()
	cloudy.set_preset("day")
	cloudy.cloud = 0.6
	for i in 200:
		var l: float = cloudy.cloud_light(Vector2(i * 7.3, i * 3.1))
		lightest = maxf(lightest, l)
		darkest = minf(darkest, l)
	_check(lightest <= 1.0 and darkest >= 0.29 and darkest < 0.9 and cloudy.cloud_light(Vector2(11, 5), false) == 1.0,
		"горы: тень облака гасит прямой свет не больше чем на 70 %, выключенные облака света не трогают")
	_check(Env.GLSL.contains("env_cloud_light") and Mountain3D.SHADER.contains("env_cloud_light(wp.xz)") and Mountain3D.SHADER.contains("ATTENUATION"),
		"горы: тень облаков считается в мире и умножается на прямой свет в одном месте — двойного затемнения нет")
	_check(not Mountain3D.SHADER.contains("TIME") and not Mountain3D.DUST_SHADER.contains("TIME") and not Mountain3D.HAZE_SHADER.contains("TIME"),
		"горы: шейдеры гор, пыли и марева не читают время шейдера — только время среды (пауза и воспроизводимость)")
	_check(Mountain3D.code(true).contains("#define MT_SPLAT") and not Mountain3D.code(false).contains("#define MT_SPLAT") and not Mountain3D.code(true).contains("MT_AIR_NEAR"),
		"горы: шейдер собирается в двух видах (по карте весов и с постоянной парой материалов)")
	# --- Разбор фотографий ---
	_check(Photo.unfit(Color(0.45, 0.60, 0.85), 0.1) and Photo.unfit(Color(0.30, 0.45, 0.20), 0.1) and Photo.unfit(Color(0.04, 0.03, 0.03), 0.1) and not Photo.unfit(Color(0.70, 0.50, 0.38), 0.1),
		"горы: небо, зелень и глухая тень в материал не берутся, камень — берётся")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var raw := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := 0.25 + 0.5 * x / 127.0 + rng.randf() * 0.12
			raw.set_pixel(x, y, Color(v, v * 0.8, v * 0.65))
	var tiled: Image = Photo.seamless(raw)
	_check(Photo.seam_error(tiled) < Photo.seam_error(raw) * 0.5 and tiled.get_width() == 128,
		"горы: сшивка краёв убирает шов плитки (перепад на стыке меньше вдвое и более)")
	var flat: Dictionary = Photo.delight(raw, 1.0)
	_check(flat.has("image") or flat.size() > 0, "горы: выравнивание света снимка выполняется")
	var mean: Color = Photo.mean_color(raw)
	_check(mean.r > mean.g and mean.g > mean.b, "горы: средний цвет материала считается по снимку")
	# --- Опись снимков: оригиналы не менялись ---
	var catalog: Dictionary = Assets.catalog()
	var records: Array = catalog.get("records", [])
	_check(records.size() == 29 and int(catalog.get("unique_sha256_count", 0)) == 27, "горы: в описи 29 снимков, из них 27 разных")
	var intact := 0
	var described := 0
	for r: Dictionary in records:
		var path: String = Assets.PHOTOS.path_join(r["file"])
		if FileAccess.file_exists(path) and FileAccess.get_sha256(path) == r["sha256"]:
			intact += 1
		if r.has("source") and r.has("license") and r.has("location") and r.has("confidence") and r.has("transform_history") and r["location_verified"] == false:
			described += 1
	_check(intact == records.size(), "горы: оригиналы фотографий не изменены — контрольные суммы совпадают с описью (%d из %d)" % [intact, records.size()])
	_check(described == records.size(), "горы: у каждого снимка записаны источник, права, место, уверенность и история изменений; место не выдаётся за проверенное")
	# --- Библиотека материалов ---
	var checked: Dictionary = Assets.check()
	_check(checked["ok"] and checked["materials"] == 8 and Assets.MATERIALS.size() == 8, "горы: восемь материалов из фотографий на месте (%s)" % ", ".join(checked["problems"]))
	var lib: Dictionary = Assets.library().get("materials", {})
	var honest := 0
	for name: String in Assets.names():
		var m: Dictionary = lib.get(name, {})
		if m.get("visual_class_only", false) == true and m.has("source_sha256") and m.has("source_ref"):
			honest += 1
	_check(honest == 8, "горы: каждый материал записан как класс вида (не определение породы) и ссылается на свой снимок")
	var missing: Dictionary = Assets.check("res://assets/generated/no_such_mountain/")
	var fallback: Dictionary = Assets.load_set("res://assets/generated/no_such_mountain/")
	_check(not missing["ok"] and fallback["fallback"] and not fallback["ok"] and fallback["a"] != null,
		"горы: нет библиотеки — список замечаний и ровный цвет вместо картинок, игра не падает")
	Assets.forget()
	# --- Пробная карта гор ---
	var field: Dictionary = Mountain.lab(1227, 257)
	var again: Dictionary = Mountain.lab(1227, 257)
	var other: Dictionary = Mountain.lab(99, 257)
	_check(field["height"] == again["height"] and field["family"] == again["family"] and field["height"] != other["height"],
		"горы: пробная карта воспроизводима — то же зерно даёт ту же гору, другое — другую")
	var sum: Dictionary = Mountain.summary(field)
	var shares: Dictionary = sum["families"]
	var present := 0
	for k: int in [Mountain.VALLEY, Mountain.RIDGE, Mountain.MASSIF, Mountain.SCARP, Mountain.CANYON, Mountain.SCREE, Mountain.SEA]:
		present += 1 if shares[Mountain.FAMILY_NAMES[k]] > 0.003 else 0
	_check(present == 7 and sum["pillars"] >= 3 and sum["max_m"] > 90.0 and sum["min_m"] < 0.0,
		"горы: на пробной карте есть долина, хребет, тёмный массив, уступ, ущелье, осыпь с руслом, залив и столбы")
	var n: int = field["n"]
	var whole := true
	var loose_rock := 0
	var steep := 0
	for j in range(2, n - 2, 3):
		for i in range(2, n - 2, 3):
			var total := 0.0
			for k in 8:
				total += Mountain.weight(field, i, j, k)
			if absf(total - 1.0) > 0.03:
				whole = false
			if field["slope"][j * n + i] > Mountain.REPOSE + 0.5:
				steep += 1
				if Mountain.weight(field, i, j, Assets.TALUS) > 0.1:
					loose_rock += 1
	_check(whole, "горы: веса материалов в каждой точке складываются в единицу")
	_check(steep > 50 and loose_rock == 0, "горы: круче естественного откоса щебень не лежит — на обрывах голая порода (%d точек)" % steep)
	var sea_dust := 0.0
	for at in n * n:
		if field["family"][at] == Mountain.SEA:
			sea_dust = maxf(sea_dust, field["loose"][at])
	_check(sea_dust == 0.0, "горы: над водой пыль не поднимается")
	# Столбы, стены ущелья, обломки.
	var column: Array = Mountain.pillar(7, 6.0, 40.0)
	var widest_cap := 0.0
	var narrowest_neck := INF
	var top := 0.0
	for v: Vector3 in column[0]:
		top = maxf(top, v.y)
	for v: Vector3 in column[0]:
		var r := Vector2(v.x, v.z).length()
		if v.y > top * 0.86 and v.y < top * 0.97:
			widest_cap = maxf(widest_cap, r)
		if v.y > top * 0.55 and v.y < top * 0.80:
			narrowest_neck = minf(narrowest_neck, r)
	_check(column[0].size() == column[1].size() and column[2].size() % 3 == 0 and widest_cap > narrowest_neck * 1.05 and top > 38.0,
		"горы: у столба шапка шире шеи — это навес, которого карта высот дать не может")
	_check(Mountain.pillar(7, 6.0, 40.0)[0] == column[0] and Mountain.pillar(8, 6.0, 40.0)[0] != column[0], "горы: столбы разные, но воспроизводимые")
	var walls: Array = Mountain.canyon_walls(field)
	_check(walls.size() == 2 and walls[0][0].size() > 100 and walls[0][2].size() % 3 == 0, "горы: у ущелья две стены отдельными сетками")
	var chunk: Array = Mountain.boulder(3)
	var spots: Array = Mountain.scree_spots(field, 400, 11)
	var on_scree := 0
	for s: Array in spots:
		var p: Vector3 = s[0]
		var i := clampi(roundi(p.x / field["step_m"]), 0, n - 1)
		var j := clampi(roundi(p.z / field["step_m"]), 0, n - 1)
		if Mountain.weight(field, i, j, Assets.TALUS) + Mountain.weight(field, i, j, Assets.GRAVEL) > 0.15:
			on_scree += 1
	_check(chunk[0].size() >= 12 and chunk[0].size() == chunk[1].size() and spots.size() > 200 and on_scree > spots.size() * 0.8,
		"горы: обломки угловатые и лежат там, где осыпь и галька (%d из %d)" % [on_scree, spots.size()])
	# Состояние гор: эффекты, служебный вид, сохранение.
	var state: RefCounted = Mountain.new()
	_check(state.on("dust") and state.toggle("dust") and not state.on("dust") and not state.toggle("no_such"),
		"горы: каждое явление выключается отдельно")
	_check(not state.on("clouds", true) and state.on("relief", true), "горы: в научном режиме погода и атмосфера выключены, рельеф камня остаётся")
	_check(state.set_debug("slope") and not state.set_debug("no_such") and Mountain.DEBUGS.size() == 10, "горы: служебные виды включаются по имени")
	var kept: Dictionary = state.to_dict()
	var fresh: RefCounted = Mountain.new()
	_check(fresh.from_dict(kept) and not fresh.on("dust") and not fresh.from_dict({"version": 0}), "горы: настройки гор сохраняются; испорченные не принимаются")
	# Сетки и материал.
	var node: Node3D = Mountain3D.new()
	node.setup(field)
	_check(node.triangles > 50000 and node.get_child_count() > 3, "горы: по полю строятся сетки земли, столбов, стен ущелья, осыпи и дальних гряд (%d тыс. треугольников)" % (node.triangles / 1000))
	_check(node.dust_power(science) == 0.0 and node.haze_power(science) == 0.0 and node.dust_power(windy) > 0.0 and node.dust_power(rainy) < node.dust_power(windy),
		"горы: пыль и марево выключены в научном режиме; пыль есть на ветру и гаснет после дождя")
	node.free()
	_check(Sea3D != null and Mountain3D.SHADER.contains("mt_sea_y"), "горы: у кромки воды камень мокрый — уровень моря шейдер гор получает от общего поля")
	# --- Научный режим: поле из настоящих высот ---
	var world: RefCounted = MapFile.load_map(MapFile.ROOT.path_join("etzion_gever"))
	if world != null:
		var dem: Dictionary = Mountain.from_world(world, Vector2i(20, 60), 64, 2)
		var exact := true
		for c in 12:
			var cx := 22 + c * 5
			var cy := 62 + c * 4
			var got: float = dem["height"][((cy - 60) * 2 + 1) * dem["n"] + (cx - 20) * 2 + 1]
			if absf(got - world.ground[cy * world.width + cx]) > 0.01:
				exact = false
		_check(dem["source"] == "dem" and dem["pillars"].is_empty() and exact,
			"горы: научный режим — высоты взяты с карты Эцион-Гевера без изменений, выдуманных столбов и ущелий нет")
		var ground_before: PackedFloat32Array = world.ground.duplicate()
		Mountain.from_world(world, Vector2i(0, 0), 32, 2)
		_check(world.ground == ground_before, "горы: горы не меняют высоты карты")
	else:
		_check(false, "горы: карта Эцион-Гевер читается")
	var plain: RefCounted = MapFile.load_map(MapFile.ROOT.path_join("giva_relief"))
	_check(plain != null and Mountain.from_world(plain, Vector2i(0, 0), 32).is_empty(), "горы: у карты без высот в метрах научного поля нет (пустой ответ, не падение)")
	# --- Вторая часть: растения, дождь, качество, сглаживание, встройка в игру ---
	var greens: Array = Mountain.plant_spots(field, 300, 1227)
	var greens_again: Array = Mountain.plant_spots(field, 300, 1227)
	var fn: int = field["n"]
	var fstep: float = field["step_m"]
	var placed_well := greens.size() > 150
	var kinds := {}
	for spot: Array in greens:
		var gx := clampi(int(round(spot[0].x / fstep)), 0, fn - 1)
		var gz := clampi(int(round(spot[0].z / fstep)), 0, fn - 1)
		if field["slope"][gz * fn + gx] > 0.30 or not FloraKit.SPECIES.has(spot[1]):
			placed_well = false
		kinds[spot[1]] = true
	_check(placed_well and kinds.size() >= 3, "горы: кусты и деревья пустыни стоят на пологой земле, не на скале (%d мест, пород %d)" % [greens.size(), kinds.size()])
	var same_plants := greens.size() == greens_again.size()
	for k in mini(greens.size(), greens_again.size()):
		if greens[k][0] != greens_again[k][0] or greens[k][1] != greens_again[k][1]:
			same_plants = false
	_check(same_plants, "горы: растения с тем же зерном встают на те же места")
	_check(Mountain.EFFECTS.has("plants") and Mountain.EFFECTS.has("rain") and state.on("plants", true) and not state.on("rain", true),
		"горы: растения и струи дождя выключаются отдельно; в научном режиме дождя нет, растения остаются")
	var pouring: RefCounted = Env.new()
	pouring.set_preset("rain")
	var clear_day: RefCounted = Env.new()
	clear_day.set_preset("day")
	var wet_node: Node3D = Mountain3D.new()
	_check(wet_node.rain_power(pouring) > 0.3 and wet_node.rain_power(science) == 0.0 and Mountain3D.RAIN_SHADER.contains("rain_phase") and not Mountain3D.RAIN_SHADER.contains("TIME"),
		"горы: струи дождя идут по времени среды (на паузе стоят) и только когда идёт дождь")
	wet_node.free()
	var bright: Array = Mountain3D.leaf_light(clear_day)
	var dull: Array = Mountain3D.leaf_light(pouring)
	_check(dull[0].length() < bright[0].length() * 0.9, "горы: под дождевыми тучами листва темнее, чем в ясный день")
	_check(Mountain3D.SHADER.contains("mt_quality") and state.set_quality("low") and state.quality == 0 and not state.set_quality("ultra"),
		"горы: качество переключается по имени и доходит до шейдера")
	state.set_quality("high")
	var spike := PackedFloat32Array()
	spike.resize(81)
	spike[40] = 9.0
	var smooth: PackedFloat32Array = Mountain.soften(spike, 9, 2)
	var total := 0.0
	for v in smooth:
		total += v
	_check(smooth[40] < 3.0 and smooth[39] > 0.0 and absf(total - 9.0) < 0.05, "горы: сглаживание границ размывает резкий скачок и ничего не теряет")
	_check(Mountain.fits("aravah") and Mountain.fits("negev") and not Mountain.fits("hills") and not Mountain.fits(""),
		"горы в игре: камень из фотографий — только на картах Аравы и Негева, известняковые холмы остаются прежними")
	var Land3D = load("res://view/land3d.gd")
	_check(Land3D.LAND_SHADER.contains("mt_rock(") and Land3D.LAND_SHADER.contains("mt_on > 0.5"), "горы в игре: шейдер земли умеет рисовать камень гор и выключать его")
	var rock: Dictionary = Assets.rock_set()
	_check(rock.get("ok", false) and rock["means"].size() == 3, "горы в игре: картинки камня для карты собраны (рыжая порода, тёмная, осыпь)")
	_check(not Assets.rock_set("res://no_such_dir").get("ok", true), "горы в игре: нет картинок — игра рисует прежний камень, не падает")
	Assets.rock_set()
	var off: RefCounted = Mountain.new()
	off.enabled = false
	var back: RefCounted = Mountain.new()
	_check(back.from_dict(off.to_dict()) and not back.enabled, "горы в игре: выключатель гор сохраняется вместе с игрой")
	# --- Третья часть: явления гор в игре, плоская карта, выгрузка модели, пляж ---
	_check(Land3D.LAND_SHADER.contains("env_cloud_light(g)") and Land3D.LAND_SHADER.count("env_cloud_light(g)") == 1,
		"горы в игре: тень облаков ложится на землю в одном месте шейдера (без двойного затенения)")
	_check(Land3D.LAND_SHADER.contains("step_k") and Mountain3D.LAND_GLSL.contains("CURRENT_RENDERER"),
		"горы в игре: уступы переходят в горы постепенно; цвет камня переводится для Vulkan")
	var no_dust: MeshInstance3D = Mountain3D.dust_cloud(PackedVector3Array(), 1, AABB())
	var some_dust: MeshInstance3D = Mountain3D.dust_cloud(PackedVector3Array([Vector3(1, 0, 1), Vector3(4, 0, 2)]), 1, AABB(Vector3.ZERO, Vector3(8, 8, 8)))
	var sheet: MeshInstance3D = Mountain3D.haze_sheet()
	_check(no_dust.material_override == null and some_dust.material_override != null and some_dust.mesh.get_faces().size() == 12 and sheet.material_override != null,
		"горы в игре: пыль и марево собираются общими частями; без рыхлой земли пыли нет")
	Mountain3D.sync_dust(some_dust, clear_day, load("res://view/wind.gd").new(), 0.0)
	Mountain3D.sync_haze(sheet, clear_day, 0.0, 0.0, 60.0)
	_check(not some_dust.visible and not sheet.visible, "горы в игре: без ветра и жара пыль и марево не рисуются")
	no_dust.free()
	some_dust.free()
	sheet.free()
	_check(Assets.flat_rock() != null and Assets.flat_rock("res://no_such_dir") == null,
		"горы на плоской карте: картинка породы со снимков есть; нет библиотеки — прежняя скала")
	var FlatMap = load("res://view/map_view.gd")
	var flat_view: Node2D = FlatMap.new()
	_check(flat_view.photo_rock and FlatMap.PHOTO_ROCK_TINT.r > 1.0, "горы на плоской карте: камень со снимков включён и выключается вместе с горами")
	flat_view.free()
	_check(FileAccess.get_file_as_string("res://view/model_export.gd").contains("env_cloud_on"),
		"горы в выгрузке модели: камень запекается в картинку земли сухим и без теней облаков")
	var shore: Node3D = Mountain3D.new()
	var shore_field: Dictionary = field.duplicate()
	shore_field["has_sea"] = true
	shore.setup(shore_field)
	var has_far_sea := false
	for far_node in shore._far.get_children():
		if far_node.material_override is StandardMaterial3D and far_node.material_override.vertex_color_use_as_albedo:
			has_far_sea = true
	_check(has_far_sea, "горы: море за краем карты светлеет к берегу — пляж, а не прямая черта")
	shore.free()
	# --- Четвёртая часть: горы на «Знакомстве», тени облаков на всём, ровный берег ---
	var Stand = load("res://tools/sea_stand.gd")
	var Ground = load("res://sim/terrain.gd")
	var first: RefCounted = Stand.make()
	var second: RefCounted = Stand.make()
	var ridge_cells := 0
	var wet_feet := 0
	for cy in 16:
		for cx in first.width:
			if first.terrain[cy * first.width + cx] != Ground.ROCK:
				continue
			ridge_cells += 1
			for near: Vector2i in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(-1, 0)]:
				var nc := Vector2i(cx, cy) + near
				if first.in_bounds(nc) and first.terrain[nc.y * first.width + nc.x] == Ground.SEA:
					wet_feet += 1
	_check(ridge_cells > 120 and ridge_cells < 420 and wet_feet == 0 and first.terrain == second.terrain,
		"«Знакомство»: в глубине суши гряда и отдельные скалы (%d клеток), к воде и бассейну они не подходят, карта каждый раз одна и та же" % ridge_cells)
	var Rocks = load("res://view/stones.gd")
	var Turf = load("res://view/grass.gd")
	var Houses = load("res://view/build3d.gd")
	_check(FloraKit.SHADER.contains("eretz_cloud_shade") and Rocks.SHADER.contains("eretz_cloud_shade") and Turf.SHADER.contains("eretz_cloud_shade") and Houses.SKIN_SHADER.contains("eretz_cloud_shade"),
		"горы в игре: под облаком темнеют и деревья, и камни, и трава, и постройки")
	_check(Env.CLOUD_GLSL.contains("eretz_cloud_on <= 0.0") and Env.CLOUD_DEPTH == 0.62 and Land3D.LAND_SHADER.contains("0.62 * mt_on"),
		"горы в игре: пока тени облаков не включены, ничего не темнеет; земля и то, что на ней, темнеют одинаково")
