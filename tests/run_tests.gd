extends SceneTree
## Автоматические проверки правил. Запуск:
##   Godot_Console.exe --headless --path . --script res://tests/run_tests.gd
## Код выхода 0 — всё прошло, 1 — есть провалы.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const MapGen = preload("res://sim/map_gen.gd")
const SaveGame = preload("res://sim/save_game.gd")
const Iso = preload("res://view/iso.gd")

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
	_check(w.house_has_road(Vector2i(5, 5)), "дорога в 2 клетках — участок заселён")
	_check(w.settled_count() == 1, "счётчик заселённых")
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
	d["houses"] = [0]
	_check(World.from_dict(d) == null, "участок на дороге — отвергается")
	d = good.duplicate()
	d["houses"] = [16]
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
