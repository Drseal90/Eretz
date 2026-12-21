extends RefCounted
## Пробный стенд моря (ключ запуска --sea-stand): выдуманный берег для проверки воды.
## Это не историческая карта и в папку карт не попадает. На стенде 64 × 64 клетки есть
## всё, что просит ТЗ воды: изогнутый песчаный берег, скалы у воды, прямая каменная
## стенка, уходящая в море (вместо причала — причалов в игре пока нет), остров,
## закрытый бассейн среди суши и открытая глубокая вода.

const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")

const SIZE := 64
const BASIN := Vector2i(12, 9)
const ISLAND := Vector2i(44, 44)
const QUAY_X := 20
const ROCKS := Vector2i(47, 19)
## Горная гряда в глубине суши: ось (ломаная, в клетках) и половина ширины. Гряда
## тянется вдоль северного края и к востоку подходит ближе к берегу.
const RIDGE := [Vector2(24.0, -0.5), Vector2(33.0, 3.5), Vector2(43.0, 5.5), Vector2(52.0, 4.0), Vector2(60.0, 7.5), Vector2(66.0, 7.0)]
const RIDGE_HALF := 4.0
## Отдельные скалы у подножия гряды и на равнине: середина и размах в клетках.
const CRAGS := [[Vector2(36.5, 10.5), 1.7], [Vector2(55.0, 12.5), 2.1], [Vector2(27.0, 8.0), 1.3], [Vector2(4.5, 3.0), 2.6], [Vector2(40.5, 14.0), 1.0]]


const River=preload("res://view/east_river.gd")
static func make(expanded:=false, enlarge:=true) -> RefCounted:
	if expanded and enlarge: return preload("res://tools/valley58.gd").expand(legacy(true,true))
	return legacy(expanded,enlarge)
static func legacy(expanded,enlarge):
	var size=76 if expanded else SIZE
	var world := World.new()
	world.setup(size,size)
	world.map_name = "more_stend"
	world.climate = "aravah"
	# Края гор и скал неровные: их ведёт плавный шум, а не клетки.
	var rough := FastNoiseLite.new()
	rough.seed = 4127
	rough.frequency = 0.16
	rough.fractal_octaves = 2
	for y in size:
		for x in size:
			var c := Vector2i(x, y)
			var coast := 22.0 + 5.0 * sin(x / 9.0)
			var t := Terrain.PLAIN
			if y > coast:
				t = Terrain.SEA
			elif y > coast - 2.0:
				t = Terrain.SAND
			# Гряда и отдельные скалы — только на суше, не ближе двух клеток к воде и не у
			# бассейна.
			var p := Vector2(x + 0.5, y + 0.5)
			var wobble := rough.get_noise_2d(p.x, p.y)
			if y < coast - 3.0 and Vector2(c - BASIN).length() > 6.0:
				var to_axis := INF
				var along := 0.0
				for k in RIDGE.size() - 1:
					var a: Vector2 = RIDGE[k]
					var b: Vector2 = RIDGE[k + 1]
					var u := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
					var d := p.distance_to(a.lerp(b, u))
					if d < to_axis:
						to_axis = d
						along = (k + u) / (RIDGE.size() - 1)
				# Гряда шире в середине, к концам сходит на нет; местами в ней седловины.
				var half := RIDGE_HALF * (0.45 + 0.55 * sin(along * PI)) * (1.0 + 0.45 * wobble)
				if to_axis < half:
					t = Terrain.ROCK
				for crag: Array in CRAGS:
					if p.distance_to(crag[0]) < crag[1] * (1.0 + 0.6 * wobble):
						t = Terrain.ROCK
			# Скалы у воды.
			if Vector2(c - ROCKS).length() < 4.2 and y <= coast + 1.5:
				t = Terrain.ROCK
			# Прямая каменная стенка в море.
			if (x == QUAY_X or x == QUAY_X + 1) and y > coast - 1.0 and y < 35:
				t = Terrain.ROCK
			# Остров с каменной серединой.
			var from_island := Vector2(c - ISLAND).length()
			if from_island < 4.5:
				t = Terrain.ROCK if from_island < 2.0 else Terrain.SAND
			# Закрытый бассейн среди суши.
			if Vector2(c - BASIN).length() < 3.2:
				t = Terrain.SEA
			if expanded:
				if Vector2(c-BASIN).length()<3.2: t=Terrain.WATER
				if x>=61 and y<29 and t!=Terrain.SEA:
					var margin=River.shore(p)
					if margin>0.: t=Terrain.WATER
					elif margin>-.9: t=Terrain.PLAIN
			world.terrain[y * size + x] = t
	if expanded and enlarge: preload("res://tools/mainland.gd").grow(world)
	return world
