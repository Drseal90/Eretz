extends SceneTree
## Программа «горы»: делает карту с горными цепями естественного вида. Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/make_rocks.gd -- --mission=<имя>
## Необязательно: --size=<сторона карты, по умолчанию 100>, --seed=<зерно, по умолчанию 7>,
## --share=<доля камня в процентах, по умолчанию 18>.
## Пишет карту в missions/<имя> (её видно в игре по кнопке «Карты»). Если карта с
## таким именем уже есть, горы ставятся на неё: земля, дороги и постройки остаются.
## Где камень — решает sim/rock_gen.gd; форму гор строит view/relief.gd.

const RockGen = preload("res://sim/rock_gen.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapTop = preload("res://view/map_top.gd")
const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")


func _init() -> void:
	var mission := ""
	var size := 100
	var seed_value := 7
	var share := 18
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mission="):
			mission = arg.trim_prefix("--mission=")
		elif arg.begins_with("--size="):
			size = clampi(int(arg.trim_prefix("--size=")), 20, Balance.MAP_MAX_SIZE)
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--share="):
			share = clampi(int(arg.trim_prefix("--share=")), 1, 60)
	if not MapFile.is_valid_name(mission):
		print("ОШИБКА: укажите имя карты латиницей: --mission=<имя>")
		quit(1)
		return
	var dir := MapFile.ROOT.path_join(mission)
	var world := MapFile.load_map(dir)
	var fresh := world == null
	if fresh:
		world = MapEdit.blank(size, mission)
	var count := RockGen.mountains(world, seed_value, share / 100.0)
	if fresh:
		_dress(world, seed_value)
	if not MapFile.save(world, dir):
		print("ОШИБКА: не удалось записать карту в %s" % dir)
		quit(1)
		return
	MapTop.image(world, 6, true).save_png(dir.path_join("preview.png"))
	print("Горы готовы: карта %s, %d×%d клеток, камня %d клеток (%d%%), зерно %d" % [mission, world.width, world.height, count, roundi(100.0 * count / (world.width * world.height)), seed_value])
	quit(0)


## Новая карта: зелёные долины вдали от гор, лес у подножий и дорога через перевал.
func _dress(world: RefCounted, seed_value: int) -> void:
	var w: int = world.width
	var h: int = world.height
	var field := RockGen.mountain_field(w, h, seed_value)
	var spots := FastNoiseLite.new()
	spots.seed = seed_value + 303
	spots.frequency = 0.07
	for i in w * h:
		if world.terrain[i] != Terrain.PLAIN:
			continue
		var v := spots.get_noise_2d(i % w, i / w)
		if field[i] < 0.34 and v > 0.05:
			world.terrain[i] = Terrain.FERTILE
		elif field[i] > 0.48 and v < -0.12:
			world.terrain[i] = Terrain.FOREST
	# Дорога с запада на восток по самым «негорным» клеткам (поиск в ширину).
	var from := Vector2i(0, h / 2)
	var came := {}
	var queue: Array[Vector2i] = []
	for y in h:
		var c := Vector2i(0, (h / 2 + y) % h)
		if world.terrain[c.y * w] != Terrain.ROCK:
			from = c
			break
	queue.append(from)
	came[from] = from
	var goal := Vector2i(-1, -1)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c.x == w - 1:
			goal = c
			break
		for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]:
			var n := c + side
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or came.has(n) or world.terrain[n.y * w + n.x] == Terrain.ROCK:
				continue
			came[n] = c
			queue.append(n)
	if goal.x < 0:
		return
	var c := goal
	while true:
		if world.terrain[c.y * w + c.x] != Terrain.PLAIN:
			world.terrain[c.y * w + c.x] = Terrain.PLAIN
		world.place_road(c)
		if c == from:
			break
		c = came[c]
	world.entry = from
	world.exit_point = goal
