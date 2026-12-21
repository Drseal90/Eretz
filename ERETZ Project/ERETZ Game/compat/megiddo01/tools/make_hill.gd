extends SceneTree
## Программа «гора с террасами»: делает карту с холмом, на котором можно жить —
## ярусы-террасы с подпорными стенами, проезды, дорога на вершину, почва за стенами,
## вода. Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/make_hill.gd -- --mission=<имя>
## Необязательно: --size=<сторона карты, 100>, --seed=<зерно, 5>, --peaks=<вершин, 1>,
## --tread=<ширина яруса в клетках, 7>, --soil=<доля края ярусов с почвой в %, 50>,
## --springs=<родников у подножия, 1>, --soil-tiers=<на каких ярусах почва, через
## запятую; без настройки — на всех>, --valley=<пашня в низине: 1 — есть, 0 — нет>,
## --rocks=<доля низины под горами в %, 0>.
## Пишет карту в missions/<имя> и печатает отчёт по ярусам: сколько места под дома и
## поля, где встанут цистерны и колодцы, сколько шагов от входа.
## Правила технологии — в sim/terrace_gen.gd.

const TerraceGen = preload("res://sim/terrace_gen.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapCheck = preload("res://sim/map_check.gd")
const MapTop = preload("res://view/map_top.gd")
const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")


func _init() -> void:
	var mission := ""
	var size := 100
	var seed_value := 5
	var peaks := 1
	var tread := 7
	var soil := 50
	var springs := 1
	var soil_tiers := []
	var valley := true
	var rocks := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mission="):
			mission = arg.trim_prefix("--mission=")
		elif arg.begins_with("--size="):
			size = clampi(int(arg.trim_prefix("--size=")), 40, Balance.MAP_MAX_SIZE)
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--peaks="):
			peaks = int(arg.trim_prefix("--peaks="))
		elif arg.begins_with("--tread="):
			tread = int(arg.trim_prefix("--tread="))
		elif arg.begins_with("--soil="):
			soil = clampi(int(arg.trim_prefix("--soil=")), 0, 100)
		elif arg.begins_with("--springs="):
			springs = clampi(int(arg.trim_prefix("--springs=")), 0, 6)
		elif arg.begins_with("--soil-tiers="):
			for part in arg.trim_prefix("--soil-tiers=").split(",", false):
				soil_tiers.append(int(part))
		elif arg.begins_with("--valley="):
			valley = int(arg.trim_prefix("--valley=")) != 0
		elif arg.begins_with("--rocks="):
			rocks = clampi(int(arg.trim_prefix("--rocks=")), 0, 60)
	if not MapFile.is_valid_name(mission):
		print("ОШИБКА: укажите имя карты латиницей: --mission=<имя>")
		quit(1)
		return
	var world: RefCounted = MapEdit.blank(size, mission)
	world.climate = "hills"
	TerraceGen.hill(world, seed_value, {"peaks": peaks, "tread": tread})
	# Главная дорога идёт низиной вдоль южного края карты: вход слева, выход справа.
	var row := size - 4
	for x in size:
		world.levels[row * size + x] = 0
		world.place_road(Vector2i(x, row))
	world.entry = Vector2i(0, row)
	world.exit_point = Vector2i(size - 1, row)
	var result := TerraceGen.build(world, {"soil": soil / 100.0, "seed": seed_value, "soil_tiers": soil_tiers})
	var length := TerraceGen.road_to_summit(world, Vector2i(size / 2, row))
	if rocks > 0:
		print("Горы в низине: %d клеток" % TerraceGen.lowland_rocks(world, seed_value, rocks / 100.0))
	_dress(world, seed_value, springs, valley)
	var dir := MapFile.ROOT.path_join(mission)
	if not MapFile.save(world, dir):
		print("ОШИБКА: не удалось записать карту в %s" % dir)
		quit(1)
		return
	MapTop.image(world, 6, true).save_png(dir.path_join("preview.png"))
	var final := TerraceGen.report(world)
	for key in ["walls", "gaps", "soil"]:
		final[key] = result[key]
	print("Гора с террасами готова: карта %s, %d×%d клеток, зерно %d; дорога на вершину — %d клеток" % [mission, size, size, seed_value, length])
	print(TerraceGen.text(final))
	var problems := MapCheck.check(world)
	print("Проверка карты: " + ("замечаний нет" if problems.is_empty() else "%d замечаний" % problems.size()))
	for problem in problems:
		print("  - " + str(problem))
	quit(0)


## Низина вокруг холма: пашня в долине, роща и родники у подножия.
func _dress(world: RefCounted, seed_value: int, springs: int, valley: bool) -> void:
	var w: int = world.width
	var spots := FastNoiseLite.new()
	spots.seed = seed_value + 303
	spots.frequency = 0.05
	var foot: Array[Vector2i] = []
	for i in world.terrain.size():
		var c := Vector2i(i % w, i / w)
		if world.terrain[i] != Terrain.PLAIN or world.has_road(c) or world.levels[i] != 0:
			continue
		var v := spots.get_noise_2d(c.x, c.y)
		if v > 0.18:
			if valley:
				world.terrain[i] = Terrain.FERTILE
		elif v < -0.34:
			world.terrain[i] = Terrain.FOREST
		# Подножие: клетка низины рядом с первой стеной.
		for side: Vector2i in TerraceGen.SIDES:
			var n: Vector2i = c + side
			if world.in_bounds(n) and world.terrain_at(n) == Terrain.ROCK:
				foot.append(c)
				break
	# Родники бьют у подножия, поодаль друг от друга.
	for k in mini(springs, foot.size()):
		var c: Vector2i = foot[(k * 2 + 1) * foot.size() / (springs * 2)]
		world.terrain[c.y * w + c.x] = Terrain.SPRING
