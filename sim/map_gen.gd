extends RefCounted
## Пробная карта для этапов 0–3: холм, вади, пашня у воды, лес и скалы.
## Настоящие карты миссий придут из рисунков на этапе 4 (ТЗ E4).
## Одинаковое зерно всегда даёт одинаковую карту.

const Terrain = preload("res://sim/terrain.gd")


static func generate(world: RefCounted, w: int, h: int, seed_value: int) -> void:
	world.setup(w, h)
	world.seed_value = seed_value

	var relief := FastNoiseLite.new()
	relief.seed = seed_value
	relief.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	relief.frequency = 0.035
	var cover := FastNoiseLite.new()
	cover.seed = seed_value + 101
	cover.noise_type = FastNoiseLite.TYPE_SIMPLEX
	cover.frequency = 0.08

	# Рельеф: волнистая местность и один большой холм.
	var hill := Vector2(w * 0.62, h * 0.40)
	for y in h:
		for x in w:
			var d := Vector2(x, y).distance_to(hill) / (w * 0.28)
			var e := relief.get_noise_2d(x, y) * 0.9 + maxf(0.0, 1.0 - d) * 1.6
			world.levels[y * w + x] = clampi(floori(e * 2.0 + 0.6), 0, 3)

	# Вади: извилистое сухое русло в низине, берега пологие.
	var phase := float(posmod(seed_value, 7))
	var wadi_x := PackedInt32Array()
	for y in h:
		var cx := int(w * 0.25 + sin(y * 0.13 + phase) * 5.0)
		wadi_x.append(cx)
		for x in range(cx - 2, cx + 4):
			if x < 0 or x >= w:
				continue
			var i := y * w + x
			if x == cx or x == cx + 1:
				world.terrain[i] = Terrain.WADI
				world.levels[i] = 0
			else:
				world.levels[i] = mini(world.levels[i], 1)

	# Покров.
	for y in h:
		for x in w:
			var i := y * w + x
			if world.terrain[i] == Terrain.WADI:
				continue
			var lv: int = world.levels[i]
			var c := cover.get_noise_2d(x, y)
			var near_wadi := absi(x - wadi_x[y]) <= 5
			var t := Terrain.PLAIN
			if lv >= 3:
				t = Terrain.ROCK if c > -0.2 else Terrain.SCRUB
			elif lv == 0:
				t = Terrain.FERTILE if (near_wadi or c > 0.15) else Terrain.PLAIN
			elif c > 0.3:
				t = Terrain.FOREST
			elif c < -0.4:
				t = Terrain.SCRUB
			elif c < 0.0:
				t = Terrain.PASTURE
			world.terrain[i] = t

	# Родник у подножия холма, со стороны вади.
	var sy := int(hill.y)
	for x in range(int(hill.x), 0, -1):
		var i := sy * w + x
		if world.levels[i] <= 1 and world.terrain[i] != Terrain.WADI:
			world.terrain[i] = Terrain.SPRING
			break
