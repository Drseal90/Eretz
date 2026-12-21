extends SceneTree
## Инструмент «рисунок → карта» (ТЗ E4). Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/draw_to_map.gd -- --mission=giva
## Читает missions/<имя>/source/draw.json: {"plan": файл плана, "height": файл высот,
## "size": сторона карты в клетках, "flip_plan", "flip_height": отразить слева направо}.
## Вместо рисунков может быть готовая карта, снятая с 3D-модели местности:
## {"model": папка внутри source с terrain.png, height.png и objects.json} — тогда
## карта берётся оттуда (с дорогами, входом и выходом) и приводится к принятому виду
## теми же настройками no_water, two_grounds, green_zones.
## Пишет в папку миссии terrain.png, height.png, objects.json и preview.png
## (вид сверху с сеткой), печатает итоги и результат проверки карты.

const MapDraw = preload("res://sim/map_draw.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapCheck = preload("res://sim/map_check.gd")
const TerraceGen = preload("res://sim/terrace_gen.gd")
const MapTop = preload("res://view/map_top.gd")
const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")


func _init() -> void:
	var mission := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mission="):
			mission = arg.trim_prefix("--mission=")
	quit(_run(mission))


func _run(mission: String) -> int:
	var dir := MapFile.ROOT.path_join(mission)
	var json := JSON.new()
	if mission == "" or json.parse(FileAccess.get_file_as_string(dir.path_join("source/draw.json"))) != OK or typeof(json.data) != TYPE_DICTIONARY:
		print("ОШИБКА: нет файла %s/source/draw.json или он испорчен" % dir)
		return 1
	var cfg: Dictionary = json.data
	var world: RefCounted
	if cfg.has("model"):
		world = MapFile.load_map(dir.path_join("source").path_join(cfg["model"]))
		if world == null:
			print("ОШИБКА: не читается карта модели в %s/source/%s" % [dir, cfg["model"]])
			return 1
		MapDraw.simplify(world, cfg)
	else:
		var plan := Image.new()
		var heights := Image.new()
		if plan.load(dir.path_join("source").path_join(cfg.get("plan", ""))) != OK or heights.load(dir.path_join("source").path_join(cfg.get("height", ""))) != OK:
			print("ОШИБКА: не читаются рисунки плана или высот")
			return 1
		world = MapDraw.convert(plan, heights, int(cfg.get("size", 0)), cfg)
		if world == null:
			print("ОШИБКА: рисунки не годятся (размер карты, размер рисунков)")
			return 1
	world.map_name = mission
	var climate: String = str(cfg.get("climate", ""))
	if climate != "" and not Balance.WATER_CLIMATES.has(climate):
		print("ОШИБКА: в draw.json неизвестный климат «%s»; годятся: %s" % [climate, ", ".join(Balance.WATER_CLIMATES.keys())])
		return 1
	world.climate = climate
	if not MapFile.save(world, dir):
		print("ОШИБКА: не удалось записать файлы карты в %s" % dir)
		return 1
	MapTop.image(world, 8, true).save_png(dir.path_join("preview.png"))

	var counts := {}
	var wadi_levels := [0, 0, 0, 0, 0]
	var levels := [0, 0, 0, 0, 0]
	for i in world.terrain.size():
		counts[world.terrain[i]] = counts.get(world.terrain[i], 0) + 1
		levels[world.levels[i]] += 1
		if world.terrain[i] == Terrain.WADI:
			wadi_levels[world.levels[i]] += 1
	print("Карта %s: %d×%d клеток" % [mission, world.width, world.height])
	for t in Terrain.COUNT:
		if counts.has(t):
			print("  %s: %d" % [TranslationServer.translate(Terrain.name_key(t)), counts[t]])
	print("  клеток по уровням 0–4: %s; вади по уровням: %s" % [levels, wadi_levels])
	print("  дорога: %d клеток; вход %s, выход %s" % [world.road_count(), world.entry, world.exit_point])
	if cfg.has("farm_terraces"):
		print(TerraceGen.text(TerraceGen.report(world)))
	var problems := MapCheck.check(world)
	if problems.is_empty():
		print("Проверка карты: замечаний нет")
	for p in problems:
		var text: String = TranslationServer.translate(p[0])
		print("Проверка карты: " + (text % p.slice(1) if p.size() > 1 else text))
	return 0
