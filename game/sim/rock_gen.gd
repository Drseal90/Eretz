extends RefCounted
## Программа, которая расставляет на карте горы естественного вида: не пятнами
## наугад, а горными цепями — длинный извилистый хребет, отроги по сторонам, отдельные
## скалы-останцы у подножия (образец формы — скальные массивы Anno 1503).
## Она решает, ГДЕ камень; форму самих гор (осыпь, пласты, гребни, промоины) по этим
## клеткам строит view/relief.gd.

const Terrain = preload("res://sim/terrain.gd")

## Скала меньше стольких клеток — не гора, а мусор на карте: убирается.
const SPECK := 6
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## Насколько точка карты «горная» (0…1) для зерна seed_value: высоко на гребнях
## горных цепей, низко в долинах.
static func mountain_field(width: int, height: int, seed_value: int) -> PackedFloat32Array:
	# Цепи: где вообще стоят горы (крупные плавные пятна, вытянутые по диагонали).
	var ranges := FastNoiseLite.new()
	ranges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ranges.seed = seed_value
	ranges.frequency = 0.016
	ranges.fractal_type = FastNoiseLite.FRACTAL_FBM
	ranges.fractal_octaves = 2
	# Хребты: узкие извилистые линии — гребни и отроги.
	var ridges := FastNoiseLite.new()
	ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ridges.seed = seed_value + 101
	ridges.frequency = 0.035
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 3
	# Останцы: отдельные скалы у подножия.
	var stacks := FastNoiseLite.new()
	stacks.noise_type = FastNoiseLite.TYPE_CELLULAR
	stacks.seed = seed_value + 202
	stacks.frequency = 0.09
	var field := PackedFloat32Array()
	field.resize(width * height)
	for y in height:
		for x in width:
			# Вытягиваем цепи вдоль диагонали карты — как настоящие горные гряды.
			var along := (x + y) * 0.55
			var across := (x - y) * 1.25
			var chain := ranges.get_noise_2d(along, across) * 0.5 + 0.5
			var ridge := ridges.get_noise_2d(x, y) * 0.5 + 0.5
			var stack := clampf(-stacks.get_noise_2d(x, y), 0.0, 1.0)
			field[y * width + x] = chain * 0.55 + ridge * chain * 0.75 + stack * stack * 0.18
	return field


## Ставит горы на карту: камнем становится доля share клеток — самые «горные».
## Дороги, вход и выход, постройки и вода остаются как были. Возвращает, сколько
## клеток стало камнем.
static func mountains(world: RefCounted, seed_value: int, share: float = 0.16) -> int:
	var w: int = world.width
	var h: int = world.height
	var field := mountain_field(w, h, seed_value)
	var sorted := Array(field)
	sorted.sort()
	var level: float = sorted[clampi(int(sorted.size() * (1.0 - share)), 0, sorted.size() - 1)]
	var rock := PackedByteArray()
	rock.resize(w * h)
	for i in w * h:
		var c := Vector2i(i % w, i / w)
		var free: bool = not world.has_road(c) and c != world.entry and c != world.exit_point \
			and world.building_at(c) == 0 and not world.has_house(c) \
			and world.terrain[i] not in [Terrain.WATER, Terrain.SEA, Terrain.SPRING]
		rock[i] = 1 if free and field[i] >= level else 0
	_drop_specks(rock, w, h)
	var count := 0
	for i in w * h:
		if rock[i] == 1:
			world.terrain[i] = Terrain.ROCK
			count += 1
		elif world.terrain[i] == Terrain.ROCK:
			world.terrain[i] = Terrain.PLAIN
	world.changed.emit()
	return count


## Убирает скалы мельче SPECK клеток и засыпает дырки в одну клетку.
static func _drop_specks(rock: PackedByteArray, w: int, h: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start in w * h:
		if rock[start] == 0 or seen[start] == 1:
			continue
		var spot := PackedInt32Array([start])
		seen[start] = 1
		var at := 0
		while at < spot.size():
			var c := Vector2i(spot[at] % w, spot[at] / w)
			at += 1
			for side: Vector2i in SIDES:
				var n := c + side
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
					continue
				var ni := n.y * w + n.x
				if rock[ni] == 1 and seen[ni] == 0:
					seen[ni] = 1
					spot.append(ni)
		if spot.size() < SPECK:
			for i in spot:
				rock[i] = 0
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if rock[i] == 0 and rock[i - 1] + rock[i + 1] + rock[i - w] + rock[i + w] == 4:
				rock[i] = 1
