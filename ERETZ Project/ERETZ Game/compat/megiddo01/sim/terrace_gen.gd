extends RefCounted
## Технология террасных гор: превращает холм карты (уровни высоты 0–4) в гору с
## сельскохозяйственными террасами, как их строили в Иудейских горах, и сразу
## проверяет, что на такой горе можно жить.
##
## 1. Подпорные стены — по каждому уступу холма (границе уровней) кольцом, а не только
##    там, где был камень. Стена — клетки камня: на ней не строят.
## 2. Проезды — в каждой стене не реже чем через GAP_EVERY клеток есть разрыв-подъём,
##    и под каждой дорогой стены нет. После этого от входа на карту можно дойти до
##    каждой площадки; где нельзя — пробивается ещё один проезд.
## 3. Стройка — площадка между стенами ровная (один уровень); слишком мелкий
##    обрезок площадки становится скальной полкой. Считается, сколько на каждом
##    ярусе места под дома и под поля 3×3.
## 4. Земледелие — за стеной копится почва: полоса у внешнего края площадки
##    становится плодородной землёй (доля задаётся настройкой soil).
## 5. Вода — стена из камня рядом с каждой площадкой, значит цистерна, выбитая у
##    стены, держит воду без обмазки; колодцы — только в низине (уровень 0).
##    Считается, сколько на каждом ярусе мест под такую цистерну и под колодец.

const Terrain = preload("res://sim/terrain.gd")
const RockGen = preload("res://sim/rock_gen.gd")
const Balance = preload("res://data/balance.gd")

## Проезд в стене — не реже, чем через столько клеток вдоль стены.
const GAP_EVERY := 14
## Ширина проезда вдоль стены, клеток.
const GAP_WIDE := 2
## Обрезок площадки меньше стольких клеток — не терраса, а скальная полка.
const MIN_TREAD := 6
## Ширина полосы почвы за стеной, клеток.
const SOIL_WIDE := 2
## Горы в низине не подходят к подножию холма и к дорогам ближе стольких клеток.
const LOWLAND_GAP := 4
## Сторона поля, под которое считаются места.
const FIELD := 3
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const AROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]


## Строит террасы на карте. Настройки: from_level — с какого уровня уступы обносятся
## стеной (по умолчанию 0 — все), soil — доля внешнего края площадок с почвой (0…1),
## gap_every — шаг проездов, seed — зерно для пятен почвы, soil_tiers — на каких
## ярусах (уровнях) лежит почва (пустой список — на всех).
## Возвращает отчёт (см. report).
static func build(world: RefCounted, options: Dictionary = {}) -> Dictionary:
	var w: int = world.width
	var h: int = world.height
	var from_level := int(options.get("from_level", 0))
	var gap_every := maxi(int(options.get("gap_every", GAP_EVERY)), GAP_WIDE + 2)
	var wall := PackedByteArray()
	wall.resize(w * h)
	for i in w * h:
		var c := Vector2i(i % w, i / w)
		# Walls do not cut ready fertile land: the green valleys stay whole.
		if not _free(world, c) or Terrain.is_green(world.terrain[i]):
			continue
		var lv: int = world.levels[i]
		for side: Vector2i in SIDES:
			var n := c + side
			if world.in_bounds(n) and world.levels[n.y * w + n.x] != lv and mini(lv, world.levels[n.y * w + n.x]) >= from_level:
				wall[i] = 1
	var gaps := _open_gaps(world, wall, gap_every)
	var walls := 0
	for i in w * h:
		if wall[i] == 1:
			world.terrain[i] = Terrain.ROCK
			walls += 1
	_fill_scraps(world)
	gaps += _connect(world, wall)
	var soil := _spread_soil(world, float(options.get("soil", 0.5)), int(options.get("seed", 1)), options.get("soil_tiers", []))
	var result := report(world)
	result["walls"] = walls
	result["gaps"] = gaps
	result["soil"] = soil
	world.changed.emit()
	return result


## Можно ли занять клетку стеной: не дорога, не вход и выход, не постройка, не вода.
static func _free(world: RefCounted, c: Vector2i) -> bool:
	return not world.has_road(c) and c != world.entry and c != world.exit_point \
		and world.building_at(c) == 0 and not world.has_house(c) \
		and world.terrain_at(c) not in [Terrain.WATER, Terrain.SEA, Terrain.SPRING]


## Проезды: идём вдоль каждой стены от дороги (или от её начала) и через каждые
## gap_every клеток оставляем разрыв шириной GAP_WIDE. Возвращает число проездов.
static func _open_gaps(world: RefCounted, wall: PackedByteArray, gap_every: int) -> int:
	var w: int = world.width
	var h: int = world.height
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	var queue := PackedInt32Array()
	# Под дорогой стены нет — отсчёт идёт от дорог.
	for i in w * h:
		if wall[i] == 0:
			continue
		for side: Vector2i in SIDES:
			var n := Vector2i(i % w, i / w) + side
			if world.in_bounds(n) and world.has_road(n) and dist[i] < 0:
				dist[i] = 0
				queue.append(i)
	var head := 0
	var start := 0
	var gaps := 0
	while true:
		while head < queue.size():
			var i := queue[head]
			head += 1
			for step: Vector2i in AROUND:
				var n := Vector2i(i % w, i / w) + step
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
					continue
				var ni := n.y * w + n.x
				if wall[ni] == 1 and dist[ni] < 0:
					dist[ni] = dist[i] + 1
					queue.append(ni)
		# Стена, к которой не подходит дорога: первый проезд — в её начале.
		while start < w * h and (wall[start] == 0 or dist[start] >= 0):
			start += 1
		if start >= w * h:
			break
		dist[start] = gap_every
		queue.append(start)
	var opened := {}
	for i in w * h:
		if wall[i] == 1 and dist[i] >= gap_every and dist[i] % gap_every < GAP_WIDE:
			wall[i] = 0
			opened[i] = true
	# Проезд — группа соседних открытых клеток.
	for first: int in opened.keys():
		if not opened[first]:
			continue
		gaps += 1
		var group := PackedInt32Array([first])
		opened[first] = false
		var at := 0
		while at < group.size():
			var i := group[at]
			at += 1
			for step: Vector2i in AROUND:
				var n := Vector2i(i % w, i / w) + step
				var ni := n.y * w + n.x
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and opened.get(ni, false):
					opened[ni] = false
					group.append(ni)
	return gaps


## Мелкие обрезки площадок (меньше MIN_TREAD клеток, без дороги) становятся камнем.
static func _fill_scraps(world: RefCounted) -> void:
	var w: int = world.width
	var h: int = world.height
	var seen := PackedByteArray()
	seen.resize(w * h)
	for first in w * h:
		if seen[first] == 1 or world.terrain[first] == Terrain.ROCK:
			continue
		var spot := PackedInt32Array([first])
		seen[first] = 1
		var keep := false
		var at := 0
		while at < spot.size():
			var i := spot[at]
			at += 1
			var c := Vector2i(i % w, i / w)
			if not _free(world, c):
				keep = true
			for side: Vector2i in SIDES:
				var n := c + side
				if not world.in_bounds(n):
					continue
				var ni := n.y * w + n.x
				if seen[ni] == 0 and world.terrain[ni] != Terrain.ROCK and world.levels[ni] == world.levels[i]:
					seen[ni] = 1
					spot.append(ni)
		if spot.size() < MIN_TREAD and not keep:
			for i in spot:
				world.terrain[i] = Terrain.ROCK


## Шаги пешком от клетки from до каждой клетки карты (-1 — не дойти). Ходить можно
## там, где можно вести дорогу, и подниматься не больше чем на один уровень за шаг.
static func walk(world: RefCounted, from: Vector2i) -> PackedInt32Array:
	var w: int = world.width
	var steps := PackedInt32Array()
	steps.resize(w * world.height)
	steps.fill(-1)
	if not world.in_bounds(from) or not Terrain.can_road(world.terrain_at(from)):
		return steps
	var queue := PackedInt32Array([from.y * w + from.x])
	steps[queue[0]] = 0
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		for side: Vector2i in SIDES:
			var n := Vector2i(i % w, i / w) + side
			if not world.in_bounds(n):
				continue
			var ni := n.y * w + n.x
			if steps[ni] >= 0 or not Terrain.can_road(world.terrain[ni]) or absi(int(world.levels[ni]) - int(world.levels[i])) > 1:
				continue
			steps[ni] = steps[i] + 1
			queue.append(ni)
	return steps


## Откуда считать доступность: вход на карту, а если его нет — первая клетка низины.
static func start_cell(world: RefCounted) -> Vector2i:
	if world.in_bounds(world.entry):
		return world.entry
	var best := Vector2i(-1, -1)
	for i in world.terrain.size():
		var c := Vector2i(i % world.width, i / world.width)
		if Terrain.can_road(world.terrain[i]) and (best.x < 0 or world.levels[i] < world.level_at(best)):
			best = c
	return best


## Транспортная доступность: пока от входа нельзя дойти до какой-то площадки,
## пробивает в построенной стене проезд к ней. Возвращает число новых проездов.
static func _connect(world: RefCounted, wall: PackedByteArray) -> int:
	var w: int = world.width
	var h: int = world.height
	var added := 0
	var from := start_cell(world)
	for attempt in 80:
		var steps := walk(world, from)
		# Ищем от пройденных клеток сквозь стену ближайшую непройденную площадку.
		var came := PackedInt32Array()
		came.resize(w * h)
		came.fill(-1)
		var queue := PackedInt32Array()
		for i in w * h:
			if steps[i] >= 0:
				came[i] = i
				queue.append(i)
		var head := 0
		var goal := -1
		while head < queue.size() and goal < 0:
			var i := queue[head]
			head += 1
			for side: Vector2i in SIDES:
				var n := Vector2i(i % w, i / w) + side
				if not world.in_bounds(n):
					continue
				var ni := n.y * w + n.x
				if came[ni] >= 0 or absi(int(world.levels[ni]) - int(world.levels[i])) > 1:
					continue
				if wall[ni] == 1 and world.terrain[ni] == Terrain.ROCK:
					came[ni] = i
					queue.append(ni)
				elif steps[i] < 0 and Terrain.can_road(world.terrain[ni]):
					# Из стены вышли на площадку, до которой не дойти.
					came[ni] = i
					goal = ni
					break
		if goal < 0:
			break
		var at := came[goal]
		while steps[at] < 0:
			world.terrain[at] = Terrain.PLAIN
			wall[at] = 0
			at = came[at]
		added += 1
	return added


## Почва за стеной: равнина на площадке не дальше SOIL_WIDE клеток от верха стены,
## которая эту площадку держит, становится плодородной. share — какая доля края.
static func _spread_soil(world: RefCounted, share: float, seed_value: int, tiers: Array = []) -> int:
	if share <= 0.0:
		return 0
	var w: int = world.width
	var spots := FastNoiseLite.new()
	spots.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	spots.seed = seed_value
	spots.frequency = 0.06
	var count := 0
	for i in world.terrain.size():
		var c := Vector2i(i % w, i / w)
		if world.terrain[i] != Terrain.PLAIN or not _free(world, c):
			continue
		if not tiers.is_empty() and not tiers.has(float(world.levels[i])) and not tiers.has(int(world.levels[i])):
			continue
		if spots.get_noise_2d(c.x, c.y) * 0.5 + 0.5 > share:
			continue
		if _holds_soil(world, c):
			world.terrain[i] = Terrain.FERTILE
			count += 1
	return count


## Держит ли почву этой клетки стена: рядом есть камень того же уровня, под которым
## обрыв на уровень ниже (верх подпорной стены).
static func _holds_soil(world: RefCounted, c: Vector2i) -> bool:
	var lv: int = world.level_at(c)
	for dy in range(-SOIL_WIDE, SOIL_WIDE + 1):
		for dx in range(-SOIL_WIDE, SOIL_WIDE + 1):
			var n := c + Vector2i(dx, dy)
			if not world.in_bounds(n) or world.terrain_at(n) != Terrain.ROCK or world.level_at(n) != lv:
				continue
			for side: Vector2i in SIDES:
				var below: Vector2i = n + side
				if world.in_bounds(below) and world.level_at(below) == lv - 1:
					return true
	return false


## Отчёт о горе по ярусам (уровням высоты): tiers — список по уровням, у каждого
## build (клеток под застройку, до которых можно дойти), fields (мест под поле 3×3),
## soil (клеток плодородной земли), cisterns (клеток, где цистерна встанет у скалы и
## будет держать воду), wells (клеток, где можно копать колодец), steps (шагов пешком
## от входа до ближайшей клетки яруса; -1 — не дойти). cut — клеток под застройку,
## до которых от входа не дойти; summit_steps — шагов от входа до верхнего яруса.
static func report(world: RefCounted) -> Dictionary:
	var w: int = world.width
	var h: int = world.height
	var steps := walk(world, start_cell(world))
	var tiers := []
	var top := 0
	for i in w * h:
		top = maxi(top, world.levels[i])
	for lv in top + 1:
		tiers.append({"build": 0, "fields": 0, "soil": 0, "cisterns": 0, "wells": 0, "steps": -1})
	var cut := 0
	var hold: int = Balance.ROCK_HOLD_REACH
	for i in w * h:
		var c := Vector2i(i % w, i / w)
		var t: int = world.terrain[i]
		if not Terrain.can_build(t) or not _free(world, c):
			continue
		var tier: Dictionary = tiers[world.levels[i]]
		if steps[i] < 0:
			cut += 1
			continue
		tier["build"] += 1
		if tier["steps"] < 0 or steps[i] < tier["steps"]:
			tier["steps"] = steps[i]
		if Terrain.is_green(t):
			tier["soil"] += 1
		if world.levels[i] <= Balance.WELL_MAX_LEVEL:
			tier["wells"] += 1
		var by_rock := false
		for dy in range(-hold, hold + 1):
			for dx in range(-hold, hold + 1):
				var n := c + Vector2i(dx, dy)
				if world.in_bounds(n) and world.terrain_at(n) == Terrain.ROCK:
					by_rock = true
		if by_rock:
			tier["cisterns"] += 1
		# Место под поле: квадрат FIELD×FIELD от этой клетки весь на одном уровне.
		var fits := c.x + FIELD <= w and c.y + FIELD <= h
		if fits:
			for dy in FIELD:
				for dx in FIELD:
					var n := c + Vector2i(dx, dy)
					var ni := n.y * w + n.x
					if world.levels[ni] != world.levels[i] or not Terrain.can_build(world.terrain[ni]) or not _free(world, n) or steps[ni] < 0:
						fits = false
		if fits:
			tier["fields"] += 1
	return {"tiers": tiers, "cut": cut, "summit_steps": tiers[top]["steps"]}


## Отчёт простыми словами — по строке на ярус.
static func text(result: Dictionary) -> String:
	var lines := PackedStringArray(["Террасы по ярусам (уровням высоты):"])
	var tiers: Array = result["tiers"]
	for lv in tiers.size():
		var t: Dictionary = tiers[lv]
		lines.append("  ярус %d: под застройку %d клеток, мест под поле 3×3 — %d, плодородной земли %d, мест под цистерну у скалы %d, под колодец %d, от входа %s" % [
			lv, t["build"], t["fields"], t["soil"], t["cisterns"], t["wells"],
			"не дойти" if t["steps"] < 0 else "%d шагов" % t["steps"]])
	lines.append("  отрезано от входа: %d клеток; до верхнего яруса %s" % [result["cut"], "не дойти" if result["summit_steps"] < 0 else "%d шагов" % result["summit_steps"]])
	if result.has("walls"):
		lines.append("  построено: стен %d клеток, проездов %d, почвы за стенами %d клеток" % [result["walls"], result["gaps"], result["soil"]])
	return "\n".join(lines)


## Насыпает на карту холм (или несколько) ступенями: вершина-площадка и ярусы вокруг
## неё, каждый шириной tread клеток — чтобы на ярусе помещались дома и поля. Края
## ярусов неровные, как у настоящего холма. Настройки: peaks — число вершин (1–3),
## tread — ширина яруса, top — уровень вершины (1…4), summit — радиус вершины.
static func hill(world: RefCounted, seed_value: int, options: Dictionary = {}) -> void:
	var w: int = world.width
	var h: int = world.height
	var peaks := clampi(int(options.get("peaks", 1)), 1, 3)
	var tread := maxf(float(options.get("tread", 7.0)), 4.0)
	var top := clampi(int(options.get("top", 4)), 1, 4)
	var summit := maxf(float(options.get("summit", tread * 1.4)), 3.0)
	var bend := FastNoiseLite.new()
	bend.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bend.seed = seed_value
	bend.frequency = 0.03
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tops: Array[Vector3] = []
	for k in peaks:
		# Первая вершина — у середины карты, остальные ниже и в стороне.
		var away := Vector2.ZERO if k == 0 else Vector2.from_angle(rng.randf() * TAU) * (summit + tread * top) * 0.9
		tops.append(Vector3(w * 0.5 + away.x, h * 0.5 + away.y, top - k))
	for y in h:
		for x in w:
			var best := 0
			for p: Vector3 in tops:
				var d := Vector2(x + 0.5 - p.x, y + 0.5 - p.y).length() * (1.0 + 0.26 * bend.get_noise_2d(x + p.x * 7.0, y - p.y * 5.0))
				var lv := int(p.z) if d < summit else int(p.z) - ceili((d - summit) / tread)
				best = maxi(best, lv)
			world.levels[y * w + x] = clampi(best, 0, top)


## Ведёт дорогу от клетки from к ближайшей клетке верхнего яруса — через проезды в
## стенах. Возвращает длину дороги в клетках (0 — пути нет).
static func road_to_summit(world: RefCounted, from: Vector2i) -> int:
	var w: int = world.width
	var top := 0
	for lv in world.levels:
		top = maxi(top, lv)
	var steps := walk(world, from)
	var goal := -1
	for i in steps.size():
		if world.levels[i] == top and steps[i] >= 0 and (goal < 0 or steps[i] < steps[goal]):
			goal = i
	if goal < 0:
		return 0
	# Идём назад от цели: каждый раз в соседнюю клетку, которая на шаг ближе к началу.
	var length := 0
	var at := goal
	while true:
		world.place_road(Vector2i(at % w, at / w))
		length += 1
		if steps[at] == 0:
			break
		for side: Vector2i in SIDES:
			var n := Vector2i(at % w, at / w) + side
			if world.in_bounds(n) and steps[n.y * w + n.x] == steps[at] - 1 and absi(int(world.levels[n.y * w + n.x]) - int(world.levels[at])) <= 1:
				at = n.y * w + n.x
				break
	return length


## Горы в низине вокруг холма: камнем становится доля share свободной низины — там,
## где «горнее» всего по программе гор (sim/rock_gen.gd). Горы не подходят к подножию
## холма ближе LOWLAND_GAP клеток, не встают на дороги и не оставляют внутри себя
## котловин, куда не дойти. Возвращает число клеток.
static func lowland_rocks(world: RefCounted, seed_value: int, share: float) -> int:
	var w: int = world.width
	var h: int = world.height
	# Расстояние до холма и до дороги — волной от них.
	var far := PackedInt32Array()
	far.resize(w * h)
	far.fill(-1)
	var queue := PackedInt32Array()
	for i in w * h:
		var c := Vector2i(i % w, i / w)
		if world.levels[i] > 0 or world.terrain[i] != Terrain.PLAIN or not _free(world, c):
			far[i] = 0
			queue.append(i)
	var at := 0
	while at < queue.size():
		var i := queue[at]
		at += 1
		var c := Vector2i(i % w, i / w)
		for side: Vector2i in SIDES:
			var n := c + side
			if world.in_bounds(n) and far[n.y * w + n.x] < 0:
				far[n.y * w + n.x] = far[i] + 1
				queue.append(n.y * w + n.x)
	var field := RockGen.mountain_field(w, h, seed_value + 77)
	var open := []
	for i in w * h:
		if far[i] >= LOWLAND_GAP:
			open.append(field[i])
	if open.is_empty() or share <= 0.0:
		return 0
	open.sort()
	var level: float = open[clampi(int(open.size() * (1.0 - share)), 0, open.size() - 1)]
	var rock := PackedByteArray()
	rock.resize(w * h)
	for i in w * h:
		rock[i] = 1 if far[i] >= LOWLAND_GAP and field[i] >= level else 0
	RockGen._drop_specks(rock, w, h)
	var count := 0
	for i in w * h:
		if rock[i] == 1 and far[i] > 0:
			world.terrain[i] = Terrain.ROCK
			count += 1
	# Котловины внутри гор, куда от входа не дойти, тоже становятся камнем.
	var steps := walk(world, start_cell(world))
	if steps.has(0):
		for i in w * h:
			if far[i] > 0 and steps[i] < 0 and world.terrain[i] == Terrain.PLAIN:
				world.terrain[i] = Terrain.ROCK
				count += 1
	world.changed.emit()
	return count
