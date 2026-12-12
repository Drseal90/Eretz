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


static func make() -> RefCounted:
	var world := World.new()
	world.setup(SIZE, SIZE)
	world.map_name = "more_stend"
	world.climate = "aravah"
	for y in SIZE:
		for x in SIZE:
			var c := Vector2i(x, y)
			var coast := 22.0 + 5.0 * sin(x / 9.0)
			var t := Terrain.PLAIN
			if y > coast:
				t = Terrain.SEA
			elif y > coast - 2.0:
				t = Terrain.SAND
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
			world.terrain[y * SIZE + x] = t
	return world
