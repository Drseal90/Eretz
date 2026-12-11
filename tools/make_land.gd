extends SceneTree
## Общая программа «карта по настоящим высотам»: одна на все города. У каждой карты в
## её папке лежат высоты участка (missions/<имя>/source/dem.json, спутниковая модель
## SRTM 30 м) и настройки (missions/<имя>/source/land.json): уровни, места из
## источников широтой и долготой, дороги, родники, старые посадки. Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/make_land.gd -- --mission=<имя>
## Необязательно: --seed=<зерно> --soil=<почва террас в %> --fill=1 (не углублять долины).
## Пишет карту в missions/<имя> (вместе с настоящими высотами meters.png), вид сверху
## preview.png и макет местности source/maket.png. Приёмы — tools/dem_map.gd, террасы
## строит sim/terrace_gen.gd. Что значит каждая настройка — в конце этого файла.

const DemMap = preload("res://tools/dem_map.gd")
const TerraceGen = preload("res://sim/terrace_gen.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapCheck = preload("res://sim/map_check.gd")
const MapTop = preload("res://view/map_top.gd")
const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")

## Высоты участка и общие приёмы сборки.
var dem: RefCounted = DemMap.new()
## Название места -> клетка карты.
var cells := {}
var size := 140


func _init() -> void:
	var mission := ""
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mission="):
			mission = arg.trim_prefix("--mission=")
		elif arg.begins_with("--") and arg.contains("="):
			args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var dir := MapFile.ROOT.path_join(mission)
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("source/land.json"))) \
			if MapFile.is_valid_name(mission) and FileAccess.file_exists(dir.path_join("source/land.json")) else null
	if typeof(cfg) != TYPE_DICTIONARY:
		print("ОШИБКА: нет настроек карты %s/source/land.json (ключ --mission=<имя>)" % dir)
		quit(1)
		return
	size = int(cfg.get("size", 140))
	dem.size = size
	if not dem.read(dir.path_join("source/dem.json")):
		print("ОШИБКА: нет файла высот %s/source/dem.json" % dir)
		quit(1)
		return
	var seed_value := int(args.get("seed", cfg.get("seed", 7)))
	var soil := clampi(int(args.get("soil", cfg.get("soil", 50))), 0, 100)
	dem.smooth(int(cfg.get("smooth", 0)))
	if args.get("fill", "0") != "1":
		for flat: Dictionary in cfg.get("level", []):
			dem.flatten(Vector2(flat["at"][0], flat["at"][1]), float(flat["east_west"]), float(flat["north_south"]), float(flat.get("to", 0.0)), float(flat.get("edge", 60.0)))
		for hill: Dictionary in cfg.get("lift", []):
			dem.lift(Vector2(hill["at"][0], hill["at"][1]), float(hill["east_west"]), float(hill["north_south"]), float(hill["height"]), float(hill.get("edge", 60.0)))
		for basin: Dictionary in cfg.get("dig", []):
			dem.dig(Vector2(basin["at"][0], basin["at"][1]), float(basin["east_west"]), float(basin["north_south"]), float(basin.get("to", -2.0)))
		for valley: Dictionary in cfg.get("carve", []):
			var line := []
			for p: Array in valley["line"]:
				line.append(Vector3(p[0], p[1], p[2]))
			dem.carve(line, float(valley.get("width", 3.0)))
	# Ложе ручья врезано в землю всегда: это не поправка к спутнику, а само русло.
	for stream: Dictionary in cfg.get("streams", []):
		var bed := []
		for p: Array in stream["line"]:
			bed.append(Vector3(p[0], p[1], float(stream.get("depth", 2.0))))
		dem.carve(bed, float(stream.get("width", 1.5)))
	var world: RefCounted = MapEdit.blank(size, mission)
	world.climate = cfg.get("climate", "hills")
	var sea_cells: int = dem.put_sea(world, cfg["sea"]) if cfg.has("sea") else 0
	dem.set_levels(world, cfg["bands"])
	_ground(world, cfg.get("ground", {}), seed_value)
	_patches(world, cfg.get("patches", []), seed_value)
	var bed_cells := _streams(world, cfg.get("streams", []))
	var places: Array = cfg.get("places", [])
	for place: Dictionary in places:
		var c: Vector2i = dem.cell(Vector2(place["at"][0], place["at"][1]))
		cells[place["name"]] = dem.top_near(c, int(place["top"])) if place.has("top") else c
	var road := _roads(world, cfg.get("roads", []))
	for item: Dictionary in cfg.get("clear", []):
		_clear(world, cells[item["place"]], int(item.get("radius2", 18)))
	# На плоском берегу уступов нет: с настройкой "terraces": false стены террас не ставятся.
	var result := {"walls": 0, "gaps": 0, "soil": 0}
	if cfg.get("terraces", true):
		result = TerraceGen.build(world, {"soil": soil / 100.0, "seed": seed_value})
	for name: String in cfg.get("springs", []):
		cells[name] = dem.put_spring(world, cells[name])
	for name: String in cfg.get("exact_springs", []):
		cells[name] = dem.put_spring(world, cells[name], 1)
	for name: String in cfg.get("pools", []):
		cells[name] = dem.put_pool(world, cells[name])
	var pond_cells := _flow(world, cfg.get("streams", []))
	for pond: Dictionary in cfg.get("ponds", []):
		pond_cells += _pond(world, cells[pond["place"]], float(pond.get("radius", 2.0)))
	for name: String in cfg.get("outcrops", []):
		_outcrop(world, cells[name])
	var landmarks := _objects(world, cfg.get("objects", []))
	var wall := _walls(world, cfg.get("walls", []))
	var old := _old(world, cfg.get("old", {}), seed_value)
	# Настоящие высоты идут в карту: по ним объёмный вид рисует землю (view/relief.gd).
	world.ground = dem.meters.duplicate()
	world.cell_size = dem.cell_meters()
	if not MapFile.save(world, dir):
		print("ОШИБКА: не удалось записать карту в %s" % dir)
		quit(1)
		return
	MapTop.image(world, 6, true).save_png(dir.path_join("preview.png"))
	var marks := []
	for place: Dictionary in places:
		if place.has("mark"):
			marks.append([cells[place["name"]], Color(str(place["mark"]))])
	dem.maket(world, marks).save_png(dir.path_join("source/maket.png"))
	var range_m: Vector2 = dem.low_high()
	print("%s: карта %s готова, %d×%d клеток, клетка %.1f м; высоты от %d до %d м" % [cfg.get("title", mission), mission, size, size, dem.cell_meters(), int(range_m.x), int(range_m.y)])
	for place: Dictionary in places:
		var c: Vector2i = cells[place["name"]]
		if c.x >= 0:
			print("  %s — клетка %s (%d м, уровень %d)" % [place.get("label", place["name"]), c, int(dem.at(c)), world.level_at(c)])
	print("Вход — %s, выход — %s; дороги — %d клеток; старых посадок — %d; памятных построек — %d; городская стена — %d клеток, ворот — %d" % [world.entry, world.exit_point, road, old, landmarks, wall.x, wall.y])
	var counts := {}
	for t in world.terrain:
		counts[t] = int(counts.get(t, 0)) + 1
	print("Земля: равнина %d, зелёная %d, скала %d, лес %d, вода %d, родник %d, русло %d (проложено %d)" % [counts.get(Terrain.PLAIN, 0), counts.get(Terrain.FERTILE, 0), counts.get(Terrain.ROCK, 0), counts.get(Terrain.FOREST, 0), counts.get(Terrain.WATER, 0), counts.get(Terrain.SPRING, 0), counts.get(Terrain.WADI, 0), bed_cells])
	if cfg.has("sea"):
		print("Море %d клеток, песок %d" % [sea_cells, counts.get(Terrain.SAND, 0)])
	var by_level := [0, 0, 0, 0, 0]
	for lv in world.levels:
		by_level[lv] += 1
	print("Клеток по уровням 0–4: %s" % str(by_level))
	var final := TerraceGen.report(world)
	for key in ["walls", "gaps", "soil"]:
		final[key] = result[key]
	print(TerraceGen.text(final))
	var problems := MapCheck.check(world)
	print("Проверка карты: " + ("замечаний нет" if problems.is_empty() else "%d замечаний" % problems.size()))
	for problem in problems:
		print("  - " + str(problem))
	quit(0)


## Покров: нижний уровень — возделанная земля; самые крутые склоны и гребни — голый
## известняк; на верхних склонах пятнами — редколесье.
func _ground(world: RefCounted, cfg: Dictionary, seed_value: int) -> void:
	var steep_limit := float(cfg.get("steep", 5.5))
	var crag_limit := float(cfg.get("crags", 0.25))
	var woods_from := int(cfg.get("woods_from", 2))
	var woods_base := float(cfg.get("woods_base", 0.3))
	var woods_level := float(cfg.get("woods_per_level", 0.06))
	var woods := FastNoiseLite.new()
	woods.seed = seed_value + 11
	woods.frequency = 0.045
	var crags := FastNoiseLite.new()
	crags.seed = seed_value + 23
	crags.frequency = 0.08
	for y in size:
		for x in size:
			var i := y * size + x
			var lv: int = world.levels[i]
			var steep: float = dem.slope(x, y)
			if world.terrain[i] == Terrain.SEA:
				continue
			if lv == 0:
				# В пустыне низина — не пашня: "low": "plain" оставляет её голой землёй.
				if str(cfg.get("low", "fertile")) == "fertile":
					world.terrain[i] = Terrain.FERTILE
			elif steep > steep_limit or (lv == 4 and crags.get_noise_2d(x, y) > crag_limit):
				world.terrain[i] = Terrain.ROCK
			elif lv >= woods_from and woods.get_noise_2d(x, y) > woods_base - woods_level * lv:
				world.terrain[i] = Terrain.FOREST


## Полосы и пятна земли по источникам (оазис у колодцев, пальмовая роща, солончак,
## скальный выход): ломаная широтой и долготой, полуширина width клеток; share — какая
## доля клеток полосы меняется (пятнами), по умолчанию вся. shore — вместо ломаной:
## полоса вдоль берега моря, от from до to клеток от воды. Море, воду и родники не трогает.
func _patches(world: RefCounted, patches: Array, seed_value: int) -> void:
	var kinds := {"fertile": Terrain.FERTILE, "forest": Terrain.FOREST, "sand": Terrain.SAND, "rock": Terrain.ROCK, "plain": Terrain.PLAIN}
	var from_sea: PackedFloat32Array = dem.sea_distance(world)
	for n in patches.size():
		var patch: Dictionary = patches[n]
		var kind: int = kinds[str(patch["type"])]
		var share := float(patch.get("share", 1.0))
		var width := float(patch.get("width", 2.0))
		var spots := FastNoiseLite.new()
		spots.seed = seed_value + 101 + n * 7
		spots.frequency = float(patch.get("grain", 0.12))
		var line: Array[Vector2] = []
		for p: Array in patch.get("line", []):
			line.append(dem.spot(Vector2(p[0], p[1])))
		for y in size:
			for x in size:
				var i := y * size + x
				if world.terrain[i] in [Terrain.SEA, Terrain.WATER, Terrain.SPRING]:
					continue
				var inside := false
				if patch.has("shore"):
					inside = from_sea[i] >= float(patch["shore"][0]) and from_sea[i] <= float(patch["shore"][1])
					if inside and patch.has("line"):
						inside = _near_line(Vector2(x + 0.5, y + 0.5), line) <= width
				elif not line.is_empty():
					inside = _near_line(Vector2(x + 0.5, y + 0.5), line) <= width
				if inside and (share >= 1.0 or spots.get_noise_2d(x, y) * 0.5 + 0.5 < share):
					world.terrain[i] = kind


## Расстояние от точки до ломаной, в клетках.
func _near_line(p: Vector2, line: Array[Vector2]) -> float:
	if line.size() == 1:
		return p.distance_to(line[0])
	var best := 99999.0
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best


## Ручьи и сухие русла: ломаная широтой и долготой, клетка за клеткой без разрывов.
## Клетки русла — земля «сухое русло» (строить нельзя, дорога переходит вброд).
## Возвращает число клеток русла.
func _streams(world: RefCounted, streams: Array) -> int:
	var total := 0
	for stream: Dictionary in streams:
		for c: Vector2i in _stream_cells(stream["line"]):
			var i := c.y * size + c.x
			if world.terrain[i] == Terrain.SEA:
				continue
			if world.terrain[i] != Terrain.WADI:
				world.terrain[i] = Terrain.WADI
				total += 1
	return total


## Клетки ломаной русла по порядку, сосед за соседом (без шагов наискосок).
func _stream_cells(line: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in line.size() - 1:
		var c: Vector2i = dem.cell(Vector2(line[k][0], line[k][1]))
		var to: Vector2i = dem.cell(Vector2(line[k + 1][0], line[k + 1][1]))
		var whole := to - c
		while true:
			out.append(c)
			if c == to:
				break
			var left := to - c
			if left.x != 0 and absi(left.x) * absi(whole.y) >= absi(left.y) * absi(whole.x):
				c.x += signi(left.x)
			else:
				c.y += signi(left.y)
	return out


## Живая вода: русла с настройкой "water" после прокладки дорог заливаются открытой
## водой. Клетка, где русло пересекает дорога, остаётся бродом (сухое русло с дорогой).
## Возвращает число клеток воды.
func _flow(world: RefCounted, streams: Array) -> int:
	var total := 0
	for stream: Dictionary in streams:
		if not stream.get("water", false):
			continue
		for c: Vector2i in _stream_cells(stream["line"]):
			var i := c.y * size + c.x
			if world.terrain[i] == Terrain.WADI and not world.has_road(c):
				world.terrain[i] = Terrain.WATER
				total += 1
	return total


## Круглая вода (заглушка живой воды ручья): открытая вода в круге вокруг места.
## Дороги, родники и постройки не трогает. Возвращает число клеток воды.
func _pond(world: RefCounted, at: Vector2i, radius: float) -> int:
	var r := int(ceil(radius))
	var total := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := at + Vector2i(dx, dy)
			if not world.in_bounds(c) or dx * dx + dy * dy > radius * radius + 0.5:
				continue
			if world.has_road(c) or world.terrain_at(c) == Terrain.SPRING or not world.is_free(c):
				continue
			world.terrain[c.y * size + c.x] = Terrain.WATER
			total += 1
	return total


## Дороги: каждая — цепочка мест. Первая — главная: её начало — вход переселенцев,
## конец — выход. Особые имена: "@south" и "@north" — самая низкая проходимая клетка
## южного и северного края; "@main" (только первым) — ближайшая к следующему месту
## клетка главной дороги.
func _roads(world: RefCounted, roads: Array) -> int:
	var main: Array[Vector2i] = []
	var total := 0
	for chain: Array in roads:
		var points: Array[Vector2i] = []
		for k in chain.size():
			var name: String = chain[k]
			if name == "@south":
				points.append(dem.lowest_on_row(world, size - 1))
			elif name == "@north":
				points.append(dem.lowest_on_row(world, 0))
			elif name == "@main":
				var goal: Vector2i = cells[chain[k + 1]]
				var from := main[0]
				var near := 99999
				for c in main:
					var d := absi(c.x - goal.x) + absi(c.y - goal.y)
					if d < near:
						near = d
						from = c
				points.append(from)
			else:
				points.append(cells[name])
		var first := main.is_empty()
		for k in points.size() - 1:
			for c in dem.path(world, points[k], points[k + 1]):
				if world.place_road(c) == "":
					total += 1
					if first:
						main.append(c)
		if first and not points.is_empty():
			world.set_entry(points[0])
			world.set_exit(points[points.size() - 1])
	return total


## Открытая площадка: в круге вокруг места на его уровне лес и скала уходят.
func _clear(world: RefCounted, at: Vector2i, radius2: int) -> void:
	var r := int(ceil(sqrt(float(radius2))))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := at + Vector2i(dx, dy)
			if world.in_bounds(c) and dx * dx + dy * dy <= radius2 and world.level_at(c) == world.level_at(at) \
					and world.terrain_at(c) in [Terrain.FOREST, Terrain.ROCK]:
				world.terrain[c.y * size + c.x] = Terrain.PLAIN


## Скальный выход с деревьями вокруг (пещера в поле): скала — выше места по склону,
## деревья — кольцом. Дорога к месту остаётся свободной.
func _outcrop(world: RefCounted, at: Vector2i) -> void:
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var c := at + Vector2i(dx, dy)
			if not world.in_bounds(c) or world.has_road(c) or world.terrain_at(c) in [Terrain.WATER, Terrain.SPRING]:
				continue
			var d := dx * dx + dy * dy
			if d <= 3 and dy < 0:
				world.terrain[c.y * size + c.x] = Terrain.ROCK
			elif d >= 5 and d <= 16 and (dx * 3 + dy * 5 + 40) % 3 != 0:
				world.terrain[c.y * size + c.x] = Terrain.FOREST


## Памятные постройки карты (Balance.LANDMARKS): каждая встаёт на ближайшее к своему
## месту свободное ровное место. dx, dy — сдвиг от места в клетках; level — на каком
## уровне высоты должна стоять (необязательно).
func _objects(world: RefCounted, objects: Array) -> int:
	var placed := 0
	for item: Dictionary in objects:
		var want: Vector2i = cells[item["place"]] + Vector2i(int(item.get("dx", 0)), int(item.get("dy", 0)))
		var best := Vector2i(-1, -1)
		var best_d := 99999
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				var c := want + Vector2i(dx, dy)
				if dx * dx + dy * dy >= best_d or not world.in_bounds(c):
					continue
				if item.has("level") and world.level_at(c) != int(item["level"]):
					continue
				if world.check_building(item["type"], c) == "":
					best = c
					best_d = dx * dx + dy * dy
		if best.x >= 0 and world.place_building(item["type"], best) == "":
			placed += 1
			cells[item["type"]] = best
			print("  %s — клетка %s" % [item["type"], best])
	return placed


## Древняя городская стена: ломаная по клеткам карты (cells), closed — замкнуть. Стена
## идёт клетка за клеткой без разрывов; где её пересекает дорога — ворота (звена нет);
## камень уступа под стеной становится ровной землёй. Возвращает (звеньев, ворот).
func _walls(world: RefCounted, walls: Array) -> Vector2i:
	var placed := 0
	var gates := 0
	for wall: Dictionary in walls:
		if wall.has("shore_of"):
			placed += _shore_wall(world, cells[wall["shore_of"]], int(wall.get("reach", 20)), str(wall.get("type", "city_wall")))
			continue
		var points: Array = wall["cells"].duplicate()
		if wall.get("closed", false):
			points.append(points[0])
		var was_gate := false
		for i in points.size() - 1:
			var c := Vector2i(int(points[i][0]), int(points[i][1]))
			var to := Vector2i(int(points[i + 1][0]), int(points[i + 1][1]))
			var whole := to - c
			while c != to:
				if world.has_road(c):
					if not was_gate:
						gates += 1
					was_gate = true
				else:
					was_gate = false
					var t: int = world.terrain_at(c)
					if t == Terrain.ROCK or t == Terrain.FOREST:
						world.terrain[world.index_of(c)] = Terrain.PLAIN
					if world.place_building(str(wall.get("type", "city_wall")), c) == "":
						placed += 1
				var left := to - c
				if left.x != 0 and absi(left.x) * absi(whole.y) >= absi(left.y) * absi(whole.x):
					c.x += signi(left.x)
				else:
					c.y += signi(left.y)
	return Vector2i(placed, gates)


## Стена по урезу воды вокруг островка: звено на каждой клетке суши, что касается моря,
## не дальше reach клеток от места. Вход в гавань (море) остаётся открытым.
func _shore_wall(world: RefCounted, around: Vector2i, reach: int, type: String) -> int:
	var edge: Array[Vector2i] = []
	# Только сам островок: суша, до которой можно дойти от места, не замочив ног.
	var seen := {around: true}
	var queue: Array[Vector2i] = [around]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		var wet := false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if not world.in_bounds(n) or absi(n.x - around.x) > reach or absi(n.y - around.y) > reach:
				continue
			if world.terrain_at(n) == Terrain.SEA:
				wet = true
			elif not seen.has(n):
				seen[n] = true
				queue.append(n)
		if wet:
			edge.append(c)
	var placed := 0
	for c in edge:
		var t: int = world.terrain_at(c)
		if t != Terrain.PLAIN:
			world.terrain[world.index_of(c)] = Terrain.PLAIN
		if world.place_building(type, c) == "":
			placed += 1
	return placed

## Старые посадки (плодоносят сразу): по очереди, каждая — случайное свободное место
## не дальше reach клеток от своего места; keep_off — не ближе стольких клеток к самому
## месту, apart — не ближе к другой посадке, min_level — не ниже этого уровня.
func _old(world: RefCounted, cfg: Dictionary, seed_value: int) -> int:
	var items: Array = cfg.get("items", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed := 0
	var spots: Array[Vector2i] = []
	for attempt in int(cfg.get("attempts", 4000)):
		if placed >= items.size():
			break
		var item: Dictionary = items[placed]
		var around: Vector2i = cells[item["around"]]
		var reach := int(item.get("reach", 30))
		var c := around + Vector2i(rng.randi_range(-reach, reach), rng.randi_range(-reach, reach))
		if not world.in_bounds(c) or world.level_at(c) < int(item.get("min_level", 0)):
			continue
		var keep_off := int(item.get("keep_off", 0))
		if absi(c.x - around.x) < keep_off and absi(c.y - around.y) < keep_off:
			continue
		var far := true
		for s in spots:
			if absi(s.x - c.x) + absi(s.y - c.y) < int(item.get("apart", 10)):
				far = false
		if far and world.place_old(item["type"], c) == "":
			spots.append(c)
			placed += 1
	return placed


# Настройки land.json:
#   title — название для отчёта; size — сторона карты в клетках; climate — климат карты;
#   seed — зерно случайностей; soil — сколько почвы за стенами террас, %;
#   bands — четыре границы уровней высоты, метры над морем;
#   smooth — сколько раз дополнительно сгладить высоты (нынешняя застройка на спутнике);
#   sea — море: below (всё, что не выше стольких метров и соединено с краем карты, —
#     море), shore (самая малая высота суши у воды, м), advance (древний берег: на
#     сколько метров море заходит дальше нынешнего), rise (настоящий уклон берега,
#     метров на километр: выше него суша у воды не поднимается), at и reach (поправки
#     advance и rise действуют только у этого места, не дальше reach метров);
#   terraces — false: стен террас не ставить (плоский берег, пустыня);
#   patches — полосы и пятна земли: type (fertile, forest, sand, rock, plain), line —
#     точки [широта, долгота], width (полуширина в клетках), share (доля клеток,
#     пятнами), grain (мелкость пятен), shore [от, до] — полоса вдоль берега моря;
#   ground — покров: low ("plain" — низина остаётся голой землёй, а не пашней), steep (склон круче стольких метров на клетку — скала), crags
#     (сколько голых гребней на верхнем уровне), woods_from, woods_base,
#     woods_per_level (с какого уровня и как густо растёт лес);
#   carve — древнее дно долин: width (полуширина в клетках) и line — точки
#     [широта, долгота, на сколько метров углубить];
#   level — выровнять овал до высоты to (размеры как у lift): убрать расплывшийся на
#     спутнике островок перед тем, как насыпать его по обмерам;
#   lift — площадка холма по обмерам раскопок: at [широта, долгота], east_west и
#     north_south (поперечники овала, м), height (подъём, м), edge (ширина склона, м);
#   streams — ручьи и сухие русла: line — точки [широта, долгота], depth (на сколько
#     метров врезано ложе), width (его полуширина в клетках), water (true — живая
#     вода: русло залито, где его пересекает дорога — брод);
#   places — места из источников: name, label (для отчёта), at [широта, долгота],
#     top (взять самую высокую клетку не дальше стольких клеток), mark (цвет метки
#     на макете);
#   roads — дороги цепочками мест (см. _roads); clear — открытые площадки;
#   ponds — круглая вода: place (место) и radius (радиус в клетках);
#   springs, pools — места родников и водоёмов; exact_springs — родники точно по
#     плану (не дальше клетки от места); outcrops — скальные выходы с деревьями;
#   objects — памятные постройки; old — старые посадки;
#   dig — выкопать прямоугольник до высоты to (бассейн гавани, вход в неё): at, east_west,
#     north_south в метрах; делается после lift, до моря — море само зайдёт в бассейн;
#   walls — древние городские стены: type, cells (ломаная по клеткам карты), closed.
#     либо shore_of (имя места) и reach — стена по урезу воды вокруг островка;
