extends Node2D
## Рисует карту: рельеф, покров, дороги и жильё.
## Земля плавная: правила знают целые уровни клеток, а на экране холмы покатые
## (view/relief.gd); покровы переходят друг в друга неровной живой кромкой, а не по
## границам клеток; горы — та же земля, поднятая над каменными клетками.
## Текстуры и картинки — из assets (готовит tools/prepare_art.gd); постройки без
## своей картинки пока заглушки из простых фигур (ТЗ F2).
## Перерисовывается только когда мир изменился; сетка земли пересобирается только
## когда изменились покров, высоты или дороги.

const Terrain = preload("res://sim/terrain.gd")
const Iso = preload("res://view/iso.gd")
const Relief = preload("res://view/relief.gd")
const Mountain = preload("res://view/mountain.gd")
const MountainAssets = preload("res://view/mountain_assets.gd")
const Balance = preload("res://data/balance.gd")

const ROAD_COLOR := Color(0.80, 0.72, 0.55)
## Дорога темнее песка вокруг — иначе на песке её не видно.
const ROAD_TINT := Color(0.74, 0.62, 0.50)
const GRID_COLOR := Color(0, 0, 0, 0.16)

## Графика местности. «Вид» клетки — её покров; у текстуры дороги свой номер.
const ART_GROUND := "res://assets/terrain/"
const ART_OBJECTS := "res://assets/objects/"
const ROAD_KIND := Terrain.COUNT
## Отвесные стены гор — своя текстура слоистого утёса, свой номер.
const CLIFF_KIND := Terrain.COUNT + 1
## Кладка подпорной стены террасы: тёсаные блоки вместо природной скалы.
const WALL_KIND := Terrain.COUNT + 2
## Пучки сухой травы на песке (как на макете экрана): только украшение, на правила
## не влияет — плодородная земля по-прежнему та, что сплошь зелёная.
const TUFT_KIND := Terrain.COUNT + 3
const TUFT_TINT := Color(0.98, 0.92, 0.50)
## Сколько травы в самом густом пятне и как часто встречаются пятна (0…1).
const TUFT_FULL := 0.52
const TUFT_FROM := 0.50
## Одиночные дикие маслины на пустой равнине: на скольких клетках из тысячи.
const LONE_OLIVES := 26
## Цвет камня стены террасы — светлый известняк.
const WALL_TINT := Color(1.0, 0.96, 0.86)
## Земли две (решения руководителя 2026-12-06): песок и зелёная трава. Трава — только
## плодородная земля, где ставят фермы и пасут скот; всё прочее — песок (под лесом
## потемнее). Камень — это горы: каменные клетки сами поднимаются над землёй
## (view/relief.gd) и одеты текстурой скалы. Пашня — только там, где игрок разбил поле.
const GROUND_FILES := {
	Terrain.PLAIN: "sand", Terrain.FERTILE: "grass", Terrain.PASTURE: "grass",
	Terrain.ROCK: "rock", Terrain.FOREST: "sand", Terrain.SCRUB: "sand",
	Terrain.SAND: "sand", Terrain.WATER: "water", Terrain.WADI: "sand",
	Terrain.SPRING: "sand", Terrain.SEA: "water", ROAD_KIND: "road",
}
const SEA_TINT := Color(0.62, 0.72, 1.0)
const GRASS_TINT := Color(0.72, 0.88, 0.60)
const KIND_TINT := {
	TUFT_KIND: TUFT_TINT, Terrain.FERTILE: GRASS_TINT, Terrain.PASTURE: GRASS_TINT, Terrain.FOREST: Color(0.74, 0.76, 0.58),
	Terrain.WADI: Color(0.94, 0.92, 0.88), Terrain.SEA: SEA_TINT,
}
## Кто на кого «наползает» на границе покровов: больший номер ложится поверх меньшего.
## Камень — поверх всей суши: у подножия горы осыпь заходит на песок и траву.
const BLEND_RANK := {
	Terrain.PLAIN: 0, Terrain.SPRING: 0, Terrain.SCRUB: 0, TUFT_KIND: 0, Terrain.FERTILE: 1,
	Terrain.PASTURE: 1, Terrain.FOREST: 2, Terrain.SAND: 3, Terrain.WADI: 4,
	Terrain.ROCK: 5, Terrain.WATER: 6, Terrain.SEA: 6,
}
## Порядок, в котором кромки кладутся на землю: от нижних к верхним.
const BLEND_ORDER := [
	TUFT_KIND, Terrain.FERTILE, Terrain.PASTURE, Terrain.FOREST, Terrain.SAND, Terrain.WADI,
	Terrain.ROCK, CLIFF_KIND, WALL_KIND, Terrain.WATER, Terrain.SEA,
]
const OBJECT_FILES := ["oak", "olive", "spring"]
## Свет на горах: откуда светит солнце (слева, чуть спереди и сверху — левые склоны
## светлые, правые в тени), сколько света в тени
## и сколько добавляет солнце. Ровная земля при этом выходит такой же, как вокруг.
const SUN := Vector3(-0.349, 0.599, 0.719)
const ROCK_SHADE := 0.30
const ROCK_SUN := 0.75
## Стена горы: с какой крутизны (уровней на клетку) склон одет слоистым утёсом и на
## каком отрезке утёс набирает полную силу.
const WALL_FROM := 1.5
const WALL_SPAN := 1.6
## Сколько уровней высоты в одной клетке длины — чтобы свет считался по настоящему наклону.
const LEVELS_PER_CELL := 2.45
## На какой высоте над землёй (в уровнях) свет горы полностью сменяет свет земли вокруг.
const ROCK_LIGHT_FROM := 0.5
## Камень у подножия теплее и темнее, к вершинам светлее и серее.
const ROCK_FOOT := Color(0.90, 0.80, 0.66)
const ROCK_PEAK := Color(1.0, 0.99, 0.97)
## Камень без высоты (осыпь у подножия) лежит редкими пятнами, а не сплошь; полную
## силу набирает на этой высоте над землёй (в уровнях).
const SCREE := 0.36
const ROCK_FULL_FROM := 0.3
const OBJECT_VARIANTS := 4
## Породы деревьев для леса: берутся те, чьи картинки есть. Число — ширина кроны
## относительно дуба.
const TREE_KINDS := {"oak": 1.0, "pine": 0.8, "cypress": 0.45, "terebinth": 0.9}
## Картинки построек, снятые с моделей Blender (tools/blender): имя файла — вид постройки.
## Украшения равнины, если их картинки есть (промпты — design/PROMPTS.md): пучки
## сухой травы, полевые цветы; кипарис встаёт рядом с одиночной маслиной.
const DECOR_FILES := ["tuft", "flowers"]
const ART_BUILDINGS := "res://assets/buildings/"
## Одна текстура земли ложится на квадрат TEX_CELLS×TEX_CELLS клеток.
const TEX_CELLS := 8.0
## Своя земля всегда видна в середине клетки: чужой покров там не сильнее этого.
const BLEND_MID := 0.30
## Скала на склоне: с какой крутизны (уровней на клетку) начинает проступать и на
## каком отрезке набирает полную силу.
const STEEP_FROM := 0.45
const STEEP_SPAN := 0.9
## Свет слева: склон к свету светлее, от света — темнее (то же солнце, что у гор).
const LIGHT_DIR := Vector2(0.5, -0.86)
const LIGHT_POWER := 0.45
## Темнее этого земля в тени не бывает.
const LIGHT_FLOOR := 0.64
const CLIFF_TEX_W := 192.0
const CLIFF_TEX_H := 64.0
## Метки для шейдера, прибавляются к первой координате текстуры: «это земля» и
## «это кромка покрова поверх земли».
const GROUND_FLAG := 1000.0
const EDGE_FLAG := 2000.0
const CORNERS := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Середины сторон клетки — в том же порядке, что SIDES.
const EDGE_MID := [Vector2(0.5, 0), Vector2(1, 0.5), Vector2(0.5, 1), Vector2(0, 0.5)]
## Дорога: полуширина сплошной середины и полуширина вместе с рваным краем (в клетках).
const ROAD_CORE := 0.22
const ROAD_HALF := 0.50
const DISC_STEPS := 10
const RIBBON := [0, 4, 5, 0, 5, 1, 1, 5, 6, 1, 6, 2, 2, 6, 7, 2, 7, 3]
const FAN := [4, 0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0]
const QUAD := [0, 1, 2, 0, 2, 3]

## Шейдер карты: обычные картинки рисует как есть, а у кромок покрова делает край
## рваным по шуму — так граница травы и камня выглядит живой, а не линейкой.
const GROUND_SHADER := "
shader_type canvas_item;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// Сила и сторона ветра (её задаёт view/weather_view.gd): деревья качаются.
uniform float wind = 0.3;
varying float v_edge;
varying vec4 v_color;

void vertex() {
	v_edge = floor(UV.x / 1000.0 + 0.5);
	UV.x -= 1000.0 * v_edge;
	v_color = COLOR;
	// Деревья помечены прозрачностью 0.98: верх картинки качается, корни стоят.
	if (COLOR.a > 0.975 && COLOR.a < 0.985) {
		float top = 1.0 - UV.y;
		float gust = sin(TIME * 1.6 + VERTEX.x * 0.013 + VERTEX.y * 0.009) + 0.5 * sin(TIME * 3.7 + VERTEX.x * 0.031);
		VERTEX.x += (gust * 2.2 + 3.0) * wind * top;
		v_color.a = 1.0;
	}
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 c = tex * v_color;
	if (v_edge > 0.5) {
		// Земля: крупные пятна посветлее и потемнее, чтобы не было «обоев».
		float m = texture(noise_tex, UV * 0.31 + vec2(0.5, 0.2)).r;
		c.rgb *= mix(vec3(0.84, 0.86, 0.80), vec3(1.12, 1.08, 1.0), m);
	}
	if (v_edge > 1.5) {
		float n = texture(noise_tex, UV * 2.0).r * 0.75 + texture(noise_tex, UV * 7.0 + vec2(0.37, 0.11)).r * 0.25;
		c.a = tex.a * smoothstep(0.0, 0.14, v_color.a * 2.0 - n - 0.42);
	}
	COLOR = c;
}
"

var world: RefCounted
## Плавные высоты для картинки; ими же пользуются указатель, слои и ходоки.
var relief := Relief.new()
## Подписи построек, собранные за одну перерисовку: [точка, текст].
var _labels := []
## Текстуры земли по виду клетки, текстура обрыва и картинки объектов по имени.
var _ground := {}
var _cliff: Texture2D
## Горы из фотографий (ERETZ Mountain Engine) на плоской карте: на картах Аравы и
## Негева каменные клетки одеты породой со снимков, на прочих — прежней скалой.
var photo_rock := true:
	set(value):
		photo_rock = value
		queue_redraw()
## Прежняя картинка скалы и какая сейчас надета (true — со снимков).
var _rock_plain: Texture2D
var _rock_is_photo := false
## Тон породы со снимков на плоской карте: снимок темнее прежней светлой скалы.
const PHOTO_ROCK_TINT := Color(1.18, 1.14, 1.10)
var _objects := {}
var _trees := []
var _building_art := {}
## Готовая сетка земли по рядам (от дальнего к ближнему): в ряду — команды
## [текстура, номера вершин, точки, цвета, координаты текстуры]. Одна команда на
## текстуру — иначе большая карта тормозит.
var _rows := []
var _rows_key := 0
## Какими были покров, высоты и дороги при прошлой сборке: по разнице видно,
## какие ряды пересобрать (строить дорогу или красить карту — без рывков).
var _old_terrain := PackedByteArray()
var _old_levels := PackedByteArray()
var _old_roads := PackedByteArray()
var _old_width := 0
var _old_turn := 0
## Сколько рядов пересобрано при последней сверке (для проверок).
var rebuilt_rows := 0
## Насколько каменная клетка, которая сейчас собирается, — стена террасы (0…1).
var _pale := 0.0
var _disc_order := []
var show_grid := false:
	set(value):
		show_grid = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for i in DISC_STEPS:
		var j := (i + 1) % DISC_STEPS
		_disc_order.append_array([0, 1 + i, 1 + j, 1 + i, 1 + DISC_STEPS + i, 1 + DISC_STEPS + j, 1 + i, 1 + DISC_STEPS + j, 1 + j])
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 1020
	noise.frequency = 0.022
	noise.fractal_octaves = 3
	var shader := Shader.new()
	shader.code = GROUND_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var noise_img := noise.get_seamless_image(256, 256)
	noise_img.generate_mipmaps()
	mat.set_shader_parameter("noise_tex", ImageTexture.create_from_image(noise_img))
	material = mat
	var loaded := {}
	for kind in GROUND_FILES:
		var file: String = GROUND_FILES[kind]
		if not loaded.has(file):
			loaded[file] = _load_art(ART_GROUND + file + ".png")
		if loaded[file] != null:
			_ground[kind] = loaded[file]
	_cliff = _load_art(ART_GROUND + "cliff.png")
	if _cliff != null:
		_ground[CLIFF_KIND] = _cliff
	if _ground.has(Terrain.FERTILE):
		_ground[TUFT_KIND] = _ground[Terrain.FERTILE]
	var wall_tex := _load_art(ART_GROUND + "wall.png")
	if wall_tex != null:
		_ground[WALL_KIND] = wall_tex
	for file in OBJECT_FILES:
		var list := []
		for i in OBJECT_VARIANTS:
			var tex := _load_art("%s%s_%d.png" % [ART_OBJECTS, file, i])
			if tex != null:
				list.append(tex)
		_objects[file] = list
	for kind in TREE_KINDS:
		if not _objects.has(kind):
			var list := []
			for i in OBJECT_VARIANTS:
				var tex := _load_art("%s%s_%d.png" % [ART_OBJECTS, kind, i])
				if tex != null:
					list.append(tex)
			_objects[kind] = list
		if not _objects[kind].is_empty():
			_trees.append(kind)
	for file in DECOR_FILES:
		var list := []
		for i in 8:
			var tex := _load_art("%s%s_%d.png" % [ART_OBJECTS, file, i])
			if tex != null:
				list.append(tex)
		_objects[file] = list
	for type in Balance.BUILDINGS:
		var tex := _load_art(ART_BUILDINGS + type + ".png")
		if tex != null:
			_building_art[type] = tex
		# Варианты: «_empty» — хранилище без воды, «_work» — постройка за работой.
		for state in ["_empty", "_work"]:
			var other := _load_art(ART_BUILDINGS + type + state + ".png")
			if other != null:
				_building_art[type + state] = other


## Картинка из проекта с уменьшенными копиями — чтобы не рябила при отдалении.
## Если файла нет, вернёт null: тогда клетка рисуется прежней цветной заглушкой.
func _load_art(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var source: Texture2D = load(path)
	var img := source.get_image()
	if img == null:
		return source
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(queue_redraw):
		world.changed.disconnect(queue_redraw)
	world = new_world
	world.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var w: int = world.width
	var h: int = world.height
	relief.update(world)
	_pick_rock()
	_sync_ground()
	# От дальних клеток к ближним, чтобы ближние перекрывали дальние.
	# В каждом ряду сначала земля, потом то, что на ней стоит.
	var item := get_canvas_item()
	for s in range(w + h - 1):
		for cmd in _rows[s]:
			RenderingServer.canvas_item_add_triangle_array(item, cmd[1], cmd[2], cmd[3], cmd[4], PackedInt32Array(), PackedFloat32Array(), cmd[0])
		for c: Vector2i in _row_cells(s):
			_draw_cell_things(c)
	# Вход и выход переселенцев: флажки с подписью.
	for pair in [[world.entry, "MARK_ENTRY", Color(0.35, 0.90, 0.40)], [world.exit_point, "MARK_EXIT", Color(0.95, 0.45, 0.30)]]:
		var gate: Vector2i = pair[0]
		if not world.in_bounds(gate):
			continue
		var foot := relief.center(gate)
		draw_line(foot, foot + Vector2(0, -40), Color(0.15, 0.12, 0.10), 3.0)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -40), foot + Vector2(22, -33), foot + Vector2(0, -26)]), pair[2])
		_labels.append([foot + Vector2(0, -46), tr(pair[1])])
	# Подписи построек — поверх всего, чтобы их не закрывали ближние клетки.
	var font := ThemeDB.fallback_font
	for entry in _labels:
		var size: Vector2 = font.get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var at: Vector2 = entry[0] - Vector2(size.x * 0.5, 0)
		draw_string_outline(font, at, entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.8))
		draw_string(font, at, entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1))
	_labels.clear()


## Какой камень надеть на горы: со снимков (карты Аравы и Негева, горы включены,
## картинки на месте) или прежний. Сменился — земля пересобирается целиком.
func _pick_rock() -> void:
	if _rock_plain == null and _ground.has(Terrain.ROCK) and not _rock_is_photo:
		_rock_plain = _ground[Terrain.ROCK]
	var photo: Texture2D = MountainAssets.flat_rock() if photo_rock and Mountain.fits(world.climate) else null
	var want := photo != null
	if want == _rock_is_photo:
		return
	_rock_is_photo = want
	if want:
		_ground[Terrain.ROCK] = photo
	elif _rock_plain != null:
		_ground[Terrain.ROCK] = _rock_plain
	else:
		_ground.erase(Terrain.ROCK)
	_rows.clear()
	_rows_key = 0


## Приводит сетку земли в соответствие с миром: пересобирает только те ряды, рядом
## с которыми что-то изменилось (или все — если карта другая).
func _sync_ground() -> void:
	var w: int = world.width
	var h: int = world.height
	var key := hash([w, h, world.terrain, world.levels, world.roads, relief.turn])
	var rows := w + h - 1
	rebuilt_rows = 0
	if key == _rows_key and _rows.size() == rows:
		return
	_rows_key = key
	var todo := {}
	if _rows.size() != rows or _old_width != w or _old_terrain.size() != w * h or _old_turn != relief.turn:
		_rows.resize(rows)
		for s in rows:
			todo[s] = true
	else:
		# Высота клетки сказывается на склонах и свете дальше, чем покров или дорога.
		var far: int = 2 * (Relief.CLIFF_REACH + Relief.SMOOTH_PASSES + 2)
		# Камень меняет высоты гор вокруг — на всю глубину, на которую гора растёт.
		var far_rock: int = 2 * (Relief.ROCK_REACH + 2)
		for i in w * h:
			var reach := 0
			if world.levels[i] != _old_levels[i]:
				reach = far
			elif world.terrain[i] != _old_terrain[i]:
				reach = far_rock if world.terrain[i] == Terrain.ROCK or _old_terrain[i] == Terrain.ROCK else 2
			elif world.roads[i] != _old_roads[i]:
				reach = 2
			if reach > 0:
				var s: int = relief.row_of(Vector2i(i % w, i / w))
				for near in range(maxi(0, s - reach), mini(rows - 1, s + reach) + 1):
					todo[near] = true
	_old_terrain = world.terrain.duplicate()
	_old_levels = world.levels.duplicate()
	_old_roads = world.roads.duplicate()
	_old_width = w
	_old_turn = relief.turn
	rebuilt_rows = todo.size()
	for s in todo:
		var base := {}
		var edges := {}
		var roads := {}
		for c: Vector2i in _row_cells(s):
			_build_cell(c, base, edges, roads)
		var cmds := []
		for tex in base:
			cmds.append(_command(tex, base[tex]))
		for kind in BLEND_ORDER:
			if edges.has(kind):
				cmds.append(_command(_ground[kind], edges[kind]))
		for tex in roads:
			cmds.append(_command(tex, roads[tex]))
		_rows[s] = cmds


func _command(tex: Texture2D, buf: Array) -> Array:
	return [tex.get_rid() if tex != null else RID(), buf[3], buf[0], buf[1], buf[2]]


## Кладёт фигуру в пачку своей текстуры (ключ null — просто цвет).
func _put(batch: Dictionary, key: Variant, pts: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, order: Array) -> void:
	if not batch.has(key):
		batch[key] = [PackedVector2Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	var buf: Array = batch[key]
	var first: int = buf[0].size()
	buf[0].append_array(pts)
	buf[1].append_array(colors)
	buf[2].append_array(uvs)
	for k in order:
		buf[3].append(first + k)


## Точка экрана для точки карты (в клетках) на высоте lv.
func _screen(g: Vector2, lv: float) -> Vector2:
	return relief.project(g, lv)


## Клетки одного ряда глубины при нынешнем повороте карты: ряды идут от дальнего
## к ближнему, чтобы ближние клетки перекрывали дальние.
func _row_cells(s: int) -> Array:
	var w: int = world.width
	var h: int = world.height
	var view_w := h if relief.turn % 2 == 1 else w
	var view_h := w if relief.turn % 2 == 1 else h
	var out := []
	for x in range(maxi(0, s - (view_h - 1)), mini(view_w - 1, s) + 1):
		out.append(relief.unspin_cell(Vector2i(x, s - x), w, h))
	return out


## Освещённость угла сетки: склон к свету светлее, от света темнее, плюс плавные
## пятна, чтобы повтор текстуры не бросался в глаза. Общая для соседних клеток.
func _light(x: int, y: int) -> float:
	var fx := x / 6.0
	var fy := y / 6.0
	var ix := floori(fx)
	var iy := floori(fy)
	var tx := fx - ix
	var ty := fy - iy
	var spot: float = lerp(lerp(_lattice(ix, iy), _lattice(ix + 1, iy), tx), lerp(_lattice(ix, iy + 1), _lattice(ix + 1, iy + 1), tx), ty)
	var lit: float = relief.spin_dir(relief.slope(x, y)).dot(LIGHT_DIR) * LIGHT_POWER
	return clampf(0.84 + (spot - 0.5) * 0.14 + lit, LIGHT_FLOOR, 1.0)


## Сколько сухой травы в углу сетки (0 — голый песок).
func _tuft(x: int, y: int) -> float:
	var spot := _soft(Vector2i(x, y), 2.0, 21) * 0.6 + _soft(Vector2i(x, y), 6.0, 33) * 0.4
	return clampf((spot - TUFT_FROM) * 5.0, 0.0, 1.0) * TUFT_FULL


func _lattice(ix: int, iy: int) -> float:
	return float(((ix * 73856093) ^ (iy * 19349663)) & 0xff) / 255.0


## Земля одной клетки: четыре угла на своих высотах и середина. Покровы лежат
## слоями от «нижнего» к «верхнему». Сила слоя в углу — доля клеток вокруг этого
## угла, занятых этим покровом или тем, что выше; угол общий для четырёх клеток,
## поэтому кромка идёт плавно через границы клеток, а «лесенка» скругляется.
func _build_cell(c: Vector2i, base: Dictionary, edges: Dictionary, roads: Dictionary) -> void:
	var w: int = world.width
	var h: int = world.height
	var kind: int = world.terrain[c.y * w + c.x]
	var rank: int = BLEND_RANK[kind]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var edge_uvs := PackedVector2Array()
	var lights := []
	var steep := []
	var heights := []
	var mid_h := 0.0
	var mid_light := 0.0
	# Порядковые номера покровов вокруг каждого из четырёх углов (по четыре на угол)
	# и какой покров стоит за каждым номером.
	var around := PackedInt32Array()
	var present := {rank: kind}
	for k in 4:
		var gx: int = c.x + int(CORNERS[k].x)
		var gy: int = c.y + int(CORNERS[k].y)
		var hh := relief.corner(gx, gy)
		var light := _light(gx, gy)
		heights.append(hh)
		mid_h += hh * 0.25
		mid_light += light * 0.25
		lights.append(light)
		steep.append(relief.rock_slope(gx, gy).length())
		pts.append(_screen(Vector2(gx, gy), hh))
		uvs.append(Vector2(gx, gy) / TEX_CELLS + Vector2(GROUND_FLAG, 0))
		edge_uvs.append(Vector2(gx, gy) / TEX_CELLS + Vector2(EDGE_FLAG, 0))
		for dy in 2:
			for dx in 2:
				var nk: int = world.terrain[clampi(gy - 1 + dy, 0, h - 1) * w + clampi(gx - 1 + dx, 0, w - 1)]
				var n_rank: int = BLEND_RANK[nk]
				around.append(n_rank)
				if not present.has(n_rank):
					present[n_rank] = nk
	var mid := Vector2(c) + Vector2(0.5, 0.5)
	pts.append(_screen(mid, mid_h))
	uvs.append(mid / TEX_CELLS + Vector2(GROUND_FLAG, 0))
	edge_uvs.append(mid / TEX_CELLS + Vector2(EDGE_FLAG, 0))
	lights.append(mid_light)

	var ranks := present.keys()
	ranks.sort()
	var base_kind: int = present[ranks[0]]
	var tex: Texture2D = _ground.get(base_kind)
	var tint: Color = KIND_TINT.get(base_kind, Color.WHITE)
	if tex == null:
		tint = Terrain.color(base_kind)
	var colors := PackedColorArray()
	for k in 5:
		colors.append(Color(tint.r * lights[k], tint.g * lights[k], tint.b * lights[k]))
	var rocky := relief.is_rock(c)
	if rocky:
		# Под горой — ровное «дно» на высоте земли: закрывает волосяные щели на стыке
		# мелкой сетки горы с соседними клетками.
		var floor_pts := PackedVector2Array()
		for k in 4:
			var corner: Vector2 = Vector2(c) + CORNERS[k]
			floor_pts.append(_screen(corner, relief.base_at(corner)))
		floor_pts.append(_screen(mid, relief.base_at(mid)))
		_put(base, tex, floor_pts, colors, uvs, FAN)
	else:
		_put(base, tex, pts, colors, uvs, FAN)

	# Слои поверх основы: вид -> сила в четырёх углах и в середине.
	var layers := {}
	for j in range(1, ranks.size()):
		var layer_rank: int = ranks[j]
		var weights := [0.0, 0.0, 0.0, 0.0, 0.0]
		var sum := 0.0
		for k in 4:
			for m in 4:
				if around[k * 4 + m] >= layer_rank:
					weights[k] += 0.25
			sum += weights[k]
		# В середине клетки всегда её собственный покров.
		weights[4] = 1.0 if layer_rank <= rank else minf(sum * 0.25, BLEND_MID)
		layers[present[layer_rank]] = weights
	# Осыпь у подножия горы: камень заходит на соседние клетки там, где гора круто
	# уходит вверх.
	if base_kind != Terrain.ROCK:
		var rock := [0.0, 0.0, 0.0, 0.0, 0.0]
		var total := 0.0
		for k in 4:
			rock[k] = clampf((steep[k] - STEEP_FROM) / STEEP_SPAN, 0.0, 1.0)
			total += rock[k]
		if total > 0.02:
			rock[4] = total * 0.25
			if layers.has(Terrain.ROCK):
				for k in 5:
					rock[k] = maxf(rock[k], layers[Terrain.ROCK][k])
			layers[Terrain.ROCK] = rock
	# Пучки сухой травы на песке: пятна идут через клетки плавно, под настоящей
	# травой и камнем их не видно.
	if _ground.has(TUFT_KIND) and BLEND_RANK[base_kind] == 0:
		var tuft := [0.0, 0.0, 0.0, 0.0, 0.0]
		var tuft_sum := 0.0
		for k in 4:
			tuft[k] = _tuft(c.x + int(CORNERS[k].x), c.y + int(CORNERS[k].y))
			tuft_sum += tuft[k]
		if tuft_sum > 0.02:
			tuft[4] = tuft_sum * 0.25
			layers[TUFT_KIND] = tuft
	# Камень на ровном месте — редкая осыпь: гора не обведена серой каймой.
	if not rocky and layers.has(Terrain.ROCK):
		for k in 5:
			layers[Terrain.ROCK][k] *= SCREE
	if rocky:
		_build_mountain(c, base, edges, base_kind, layers, lights)
	else:
		for layer_kind in layers:
			if not _ground.has(layer_kind):
				continue
			var n_tint: Color = KIND_TINT.get(layer_kind, Color.WHITE)
			var n_colors := PackedColorArray()
			for k in 5:
				n_colors.append(Color(n_tint.r * lights[k], n_tint.g * lights[k], n_tint.b * lights[k], layers[layer_kind][k]))
			_put(edges, layer_kind, pts, n_colors, edge_uvs, FAN)

	if world.roads[c.y * w + c.x] != 0:
		_build_road(c, roads, lights)

	# Край карты: тёмная каменная кромка вниз, чтобы земля не «висела».
	if _cliff != null and (c.x == 0 or c.y == 0 or c.x == w - 1 or c.y == h - 1):
		# Ближние к зрителю края карты зависят от поворота.
		var view_w := h if relief.turn % 2 == 1 else w
		var view_h := w if relief.turn % 2 == 1 else h
		for k in 4:
			var side: Vector2 = relief.spin(Vector2(c) + EDGE_MID[k])
			var k2 := (k + 1) % 4
			if is_equal_approx(side.y, view_h):
				_build_skirt(base, pts[k], pts[k2], heights[k], heights[k2], Color(0.74, 0.70, 0.62))
			elif is_equal_approx(side.x, view_w):
				_build_skirt(base, pts[k], pts[k2], heights[k], heights[k2], Color(0.50, 0.47, 0.45))


## Гора: каменная клетка рисуется мелкой сеткой, у каждого узла своя высота и свой
## свет. Покровы лежат теми же слоями, что и на обычной клетке, поэтому камень
## переходит в землю соседей той же рваной кромкой, а гора вырастает из земли.
func _build_mountain(c: Vector2i, base: Dictionary, edges: Dictionary, base_kind: int, layers: Dictionary, lights: Array) -> void:
	var sub: int = Relief.ROCK_SUB
	var n := sub + 1
	_pale = relief.hill_at(Vector2(c) + Vector2(0.5, 0.5))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var edge_uvs := PackedVector2Array()
	var shade := PackedFloat32Array()
	var rise := PackedFloat32Array()
	var wall := PackedFloat32Array()
	var wall_uvs := PackedVector2Array()
	var fans := []
	for j in n:
		for i in n:
			var t := Vector2(float(i) / sub, float(j) / sub)
			var g := Vector2(c) + t
			var up: float = relief.rock_node(c, i, j)
			var tall: float = relief.base_at(g) + up
			pts.append(_screen(g, tall))
			# Текстура не растягивается на крутых стенах: сдвигается вместе с высотой.
			var uv := (g - Vector2(up, up) * 0.5) / TEX_CELLS
			uvs.append(uv + Vector2(GROUND_FLAG, 0))
			edge_uvs.append(uv + Vector2(EDGE_FLAG, 0))
			var fan := _fan_share(t)
			fans.append(fan)
			var around_light := 0.0
			for k in 5:
				around_light += fan[k] * lights[k]
			var tilt: Vector2 = relief.slope_at(g, 1.0 / sub)
			shade.append(lerpf(around_light, _sun_light(tilt), clampf(up / ROCK_LIGHT_FROM, 0.0, 1.0)))
			rise.append(up)
			# Утёс: слои камня идут по высоте, как у настоящего известняка.
			wall.append(clampf((tilt.length() - WALL_FROM) / WALL_SPAN, 0.0, 1.0))
			wall_uvs.append(Vector2(pts[pts.size() - 1].x / CLIFF_TEX_W + EDGE_FLAG, -tall * Iso.LEVEL_H / CLIFF_TEX_H))
	# Треугольники — от дальних к ближним; квадратик режется по той диагонали, где
	# перепад высот меньше (гребни и рёбра выходят чище).
	var order := []
	for far in range(0, 2 * sub - 1):
		for vi in range(maxi(0, far - (sub - 1)), mini(sub - 1, far) + 1):
			var q: Vector2i = relief.unspin_cell(Vector2i(vi, far - vi), sub, sub)
			var a := q.y * n + q.x
			var tris := [a, a + 1, a + n + 1, a, a + n + 1, a + n]
			if absf(rise[a] - rise[a + n + 1]) > absf(rise[a + 1] - rise[a + n]):
				tris = [a, a + 1, a + n, a + 1, a + n + 1, a + n]
			# Грань, отвёрнутая от зрителя (дальняя стенка уступа), не рисуется: её всё
			# равно закрывает ближний склон, а слои покровов легли бы поверх него.
			for t in [0, 3]:
				var p: Vector2 = pts[tris[t]]
				if (pts[tris[t + 1]] - p).cross(pts[tris[t + 2]] - p) > 0.0:
					order.append_array([tris[t], tris[t + 1], tris[t + 2]])
	var tex: Texture2D = _ground.get(base_kind)
	if tex != null:
		_put(base, tex, pts, _mountain_colors(base_kind, shade, rise, fans, []), uvs, order)
	for layer_kind in layers:
		# Вода выше камня по порядку слоёв: её кромку рисует сама водная клетка.
		if not _ground.has(layer_kind) or BLEND_RANK[layer_kind] > BLEND_RANK[Terrain.ROCK]:
			continue
		_put(edges, layer_kind, pts, _mountain_colors(layer_kind, shade, rise, fans, layers[layer_kind]), edge_uvs, order)
	# Стенка: у горы — слоистый утёс, у террасы на склоне холма — каменная кладка.
	var wall_kind: int = WALL_KIND if _pale > 0.5 and _ground.has(WALL_KIND) else CLIFF_KIND
	if _ground.has(wall_kind):
		var colors := _mountain_colors(Terrain.ROCK, shade, rise, fans, layers.get(Terrain.ROCK, []))
		for v in colors.size():
			colors[v].a *= wall[v]
			if _rock_is_photo:
				# Слоистый утёс под цвет породы со снимков: бурый, не светлый.
				colors[v] = Color(colors[v].r * 0.70, colors[v].g * 0.54, colors[v].b * 0.48, colors[v].a)
		_put(edges, wall_kind, pts, colors, wall_uvs, order)


## Цвета узлов горы для одного слоя покрова. weights — сила слоя в четырёх углах
## клетки и в середине (пусто — слой сплошной).
func _mountain_colors(kind: int, shade: PackedFloat32Array, rise: PackedFloat32Array, fans: Array, weights: Array) -> PackedColorArray:
	var tint: Color = KIND_TINT.get(kind, Color.WHITE)
	var colors := PackedColorArray()
	for v in shade.size():
		var t := tint
		if kind == Terrain.ROCK:
			t = ROCK_FOOT.lerp(ROCK_PEAK, clampf(rise[v] / Relief.ROCK_TOP, 0.0, 1.0)).lerp(WALL_TINT, _pale)
			if _rock_is_photo:
				t = PHOTO_ROCK_TINT
		var alpha := 1.0
		if not weights.is_empty():
			alpha = 0.0
			for k in 5:
				alpha += fans[v][k] * weights[k]
			if kind == Terrain.ROCK:
				# Поднявшаяся гора — сплошной камень; у самой земли — редкая осыпь.
				alpha = lerpf(alpha * SCREE, 1.0, clampf(rise[v] / ROCK_FULL_FROM, 0.0, 1.0))
		var light := minf(shade[v], 1.0)
		colors.append(Color(t.r * light, t.g * light, t.b * light, alpha))
	return colors


## Доли четырёх углов клетки и её середины в точке t (0…1 по обеим осям) — так же,
## как их смешивает обычная клетка из четырёх треугольников.
func _fan_share(t: Vector2) -> Array:
	var out := [0.0, 0.0, 0.0, 0.0, 0.0]
	if t.y <= t.x and t.y <= 1.0 - t.x:
		out[4] = 2.0 * t.y
		out[0] = 1.0 - t.x - t.y
		out[1] = t.x - t.y
	elif t.x >= t.y and t.x >= 1.0 - t.y:
		out[4] = 2.0 * (1.0 - t.x)
		out[1] = t.x - t.y
		out[2] = t.x + t.y - 1.0
	elif t.y >= t.x and t.y >= 1.0 - t.x:
		out[4] = 2.0 * (1.0 - t.y)
		out[2] = t.x + t.y - 1.0
		out[3] = t.y - t.x
	else:
		out[4] = 2.0 * t.x
		out[3] = t.y - t.x
		out[0] = 1.0 - t.x - t.y
	return out


## Освещённость склона горы по его наклону: грань к солнцу светлая, от солнца — в тени.
func _sun_light(map_tilt: Vector2) -> float:
	# Солнце стоит на месте относительно экрана, а не карты.
	var tilt: Vector2 = relief.spin_dir(map_tilt)
	var normal := Vector3(-tilt.x / LEVELS_PER_CELL, -tilt.y / LEVELS_PER_CELL, 1.0).normalized()
	return ROCK_SHADE + ROCK_SUN * maxf(normal.dot(SUN), 0.0)


## Дорога клетки — лента поверх земли: от середины стороны, где сосед-дорога, к
## середине другой такой стороны (поворот срезается наискось, поэтому дорога по
## диагонали идёт ровно, а не лесенкой). Перекрёстки и тупики сходятся в середине.
func _build_road(c: Vector2i, batch: Dictionary, lights: Array) -> void:
	var w: int = world.width
	var h: int = world.height
	var mid := Vector2(c) + Vector2(0.5, 0.5)
	var links := []
	for side in 4:
		var n: Vector2i = c + SIDES[side]
		if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and world.roads[n.y * w + n.x] != 0:
			links.append(Vector2(c) + EDGE_MID[side])
	var spots := links.duplicate()
	if links.size() == 2:
		_put_ribbon(batch, c, links[0], links[1], lights)
	else:
		spots.append(mid)
		for link in links:
			_put_ribbon(batch, c, link, mid, lights)
	# Широкая дорога (площадь): угол, вокруг которого все четыре клетки — дорога.
	for corner in CORNERS:
		var gx: int = c.x + int(corner.x)
		var gy: int = c.y + int(corner.y)
		if gx < 1 or gy < 1 or gx >= w or gy >= h:
			continue
		if world.roads[(gy - 1) * w + gx - 1] != 0 and world.roads[(gy - 1) * w + gx] != 0 and world.roads[gy * w + gx - 1] != 0 and world.roads[gy * w + gx] != 0:
			spots.append(Vector2(gx, gy))
	# Круглые «заплатки» в стыках, чтобы ленты соседних клеток сходились без щелей.
	for spot in spots:
		var pts := PackedVector2Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		_road_point(c, spot, 1.0, lights, pts, colors, uvs)
		for ring in [ROAD_CORE, ROAD_HALF]:
			for i in DISC_STEPS:
				var turn := TAU * i / DISC_STEPS
				_road_point(c, spot + Vector2(cos(turn), sin(turn)) * ring, 1.0 if ring == ROAD_CORE else 0.0, lights, pts, colors, uvs)
		_put(batch, _ground.get(ROAD_KIND), pts, colors, uvs, _disc_order)


func _put_ribbon(batch: Dictionary, c: Vector2i, a: Vector2, b: Vector2, lights: Array) -> void:
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for end in [a, b]:
		_road_point(c, end - side * ROAD_HALF, 0.0, lights, pts, colors, uvs)
		_road_point(c, end - side * ROAD_CORE, 1.0, lights, pts, colors, uvs)
		_road_point(c, end + side * ROAD_CORE, 1.0, lights, pts, colors, uvs)
		_road_point(c, end + side * ROAD_HALF, 0.0, lights, pts, colors, uvs)
	_put(batch, _ground.get(ROAD_KIND), pts, colors, uvs, RIBBON)


## Одна вершина дороги: лежит на земле, свет — как у земли клетки в этом месте.
func _road_point(c: Vector2i, g: Vector2, alpha: float, lights: Array, pts: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array) -> void:
	var tx := clampf(g.x - c.x, 0.0, 1.0)
	var ty := clampf(g.y - c.y, 0.0, 1.0)
	var light: float = lerp(lerp(lights[0], lights[1], tx), lerp(lights[3], lights[2], tx), ty)
	var tint := ROAD_TINT if _ground.has(ROAD_KIND) else ROAD_COLOR
	pts.append(relief.ground(g))
	colors.append(Color(tint.r * light, tint.g * light, tint.b * light, alpha))
	uvs.append(g / TEX_CELLS + Vector2(EDGE_FLAG, 0))


func _build_skirt(base: Dictionary, a: Vector2, b: Vector2, ha: float, hb: float, tint: Color) -> void:
	var drop_a := Vector2(0, (ha + 1.0) * Iso.LEVEL_H)
	var drop_b := Vector2(0, (hb + 1.0) * Iso.LEVEL_H)
	var dark := tint * 0.55
	_put(base, _cliff, PackedVector2Array([a, b, b + drop_b, a + drop_a]), PackedColorArray([tint, tint, dark, dark]), PackedVector2Array([
		Vector2(a.x / CLIFF_TEX_W, 0.0), Vector2(b.x / CLIFF_TEX_W, 0.0),
		Vector2(b.x / CLIFF_TEX_W, drop_b.y / CLIFF_TEX_H), Vector2(a.x / CLIFF_TEX_W, drop_a.y / CLIFF_TEX_H),
	]), QUAD)


## Четыре угла клетки на экране (дальний, правый, ближний, левый) — по рельефу.
func _cell_quad(c: Vector2i) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 4:
		# При повороте дальним становится другой угол клетки.
		var corner: Vector2 = CORNERS[(k + 4 - relief.turn) % 4]
		var gx: int = c.x + int(corner.x)
		var gy: int = c.y + int(corner.y)
		pts.append(_screen(Vector2(gx, gy), relief.corner(gx, gy)))
	return pts


## Лес: порода зависит от места (растут рощами), размер и оттенок — от клетки;
## на опушке деревья ниже и чаще прогалины.
func _draw_forest(c: Vector2i, center: Vector2, pick: int) -> void:
	if _trees.is_empty():
		_draw_tree(center + Vector2(-9, 2), 1.0)
		_draw_tree(center + Vector2(9, -2), 0.85)
		return
	var edge := false
	for side in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n: Vector2i = c + side
		if world.in_bounds(n) and world.terrain_at(n) != Terrain.FOREST:
			edge = true
	var jitter := Vector2((pick >> 8) % 13 - 6, (pick >> 12) % 7 - 3)
	if pick % 100 < (18 if edge else 5):
		return
	var grove := _soft(c, 9.0, 5)
	var age := _soft(c, 6.0, 11)
	var kind: String = _trees[int(grove * _trees.size() * 0.999)]
	if (pick >> 3) % 10 < 2:
		kind = _trees[(pick >> 6) % _trees.size()]
	var width := (56.0 + age * 30.0 + (pick >> 16) % 10) * (0.78 if edge else 1.0)
	var v := 0.80 + ((pick >> 20) % 21) / 100.0
	var tint := Color(v * (0.94 + ((pick >> 24) % 13) / 100.0), v, v * (0.82 + ((pick >> 27) % 19) / 100.0))
	# Подлесок: молодое деревце позади.
	if (pick >> 5) % 10 < 3:
		var young := center + Vector2(-15 if (pick >> 9) % 2 == 0 else 15, -7)
		_draw_object(kind, pick >> 7, young, width * 0.55 * TREE_KINDS[kind], 0.90, tint.darkened(0.08))
	# Дикая маслина среди дубов — изредка.
	if (pick >> 13) % 100 < 9 and _objects.has("olive") and not _objects["olive"].is_empty():
		_draw_object("olive", pick, center + jitter, width * 0.72, 0.90, tint)
		return
	_draw_object(kind, pick, center + jitter, width * TREE_KINDS[kind], 0.90, tint)


## Плавные пятна по карте: число 0…1, общее для соседних клеток.
func _soft(c: Vector2i, cell: float, salt: int) -> float:
	var fx := c.x / cell
	var fy := c.y / cell
	var ix := floori(fx)
	var iy := floori(fy)
	var tx := fx - ix
	var ty := fy - iy
	return lerp(lerp(_lattice(ix + salt, iy - salt), _lattice(ix + 1 + salt, iy - salt), tx), lerp(_lattice(ix + salt, iy + 1 - salt), _lattice(ix + 1 + salt, iy + 1 - salt), tx), ty)


## То, что стоит на самой клетке: застава, жильё, постройка, деревья и камни.
func _draw_cell_things(c: Vector2i) -> void:
	var t: int = world.terrain_at(c)
	var quad := _cell_quad(c)
	var top := quad[0]
	var right := quad[1]
	var bottom := quad[2]
	var left := quad[3]
	var center := relief.center(c)
	if show_grid:
		draw_polyline(PackedVector2Array([top, right, bottom, left, top]), GRID_COLOR, 1.0)
	if world.has_road(c):
		if world.has_roadblock(c):
			_draw_roadblock(center)
		return
	if world.has_house(c):
		var hs: Dictionary = world.houses[world.index_of(c)]
		if hs["people"] == 0:
			_draw_plot(top, right, bottom, left)
		else:
			_draw_house(center, hs["level"])
		if hs["people"] > 0 and (hs["thirst"] > 0 or hs["hunger"] > 0):
			_draw_alarm(center + Vector2(0, -52), hs["thirst"] > 0, hs["hunger"] > 0)
		return
	var id: int = world.building_at(c)
	if id != 0:
		_draw_building_cell(id, c, quad)
		return
	var seed_value := _cell_hash(c)
	match t:
		Terrain.FOREST:
			_draw_forest(c, center, seed_value)
		Terrain.PLAIN:
			# Одиночная дикая маслина — украшение пустой равнины (строить не мешает).
			if _tuft(c.x, c.y) > 0.15 and (seed_value >> 3) % 100 < 40:
				_draw_object("tuft", seed_value >> 6, center + Vector2((seed_value >> 10) % 21 - 10, (seed_value >> 15) % 9 - 4), 24.0 + (seed_value >> 18) % 9, 0.85)
			if (seed_value >> 9) % 1000 < 45:
				_draw_object("flowers", seed_value >> 2, center + Vector2((seed_value >> 14) % 25 - 12, (seed_value >> 19) % 9 - 4), 18.0 + (seed_value >> 22) % 7, 0.85)
			if seed_value % 1000 >= LONE_OLIVES and seed_value % 1000 < LONE_OLIVES + 9 and _objects.has("cypress"):
				_draw_object("cypress", seed_value >> 4, center + Vector2((seed_value >> 8) % 13 - 6, 4), 26.0 + (seed_value >> 12) % 8, 0.94)
			if seed_value % 1000 < LONE_OLIVES:
				var v := 0.84 + ((seed_value >> 20) % 15) / 100.0
				_draw_object("olive", seed_value >> 4, center + Vector2((seed_value >> 8) % 13 - 6, 4), 44.0 + (seed_value >> 12) % 18, 0.90, Color(v, v, v * 0.92))
		Terrain.SPRING:
			if not _draw_object("spring", seed_value, center + Vector2(0, 6), 58.0, 0.92):
				draw_circle(center, 9.0, Color(0.45, 0.43, 0.38))
				draw_circle(center, 6.5, Color(0.32, 0.58, 0.78))


## Картинка объекта шириной width, «стоящая» в точке foot. Вариант и зеркальность
## выбираются по числу pick. Возвращает false, если картинок нет.
func _draw_object(file: String, pick: int, foot: Vector2, width: float, foot_share: float, tint: Color = Color.WHITE) -> bool:
	var list: Array = _objects.get(file, [])
	if list.is_empty():
		return false
	var tex: Texture2D = list[pick % list.size()]
	var height := width * tex.get_height() / tex.get_width()
	var rect := Rect2(foot.x - width * 0.5, foot.y - height * foot_share, width, height)
	if (pick >> 5) % 2 == 1:
		rect = Rect2(rect.position.x + width, rect.position.y, -width, height)
	# Деревья помечаются для шейдера: он качает их на ветру.
	if file != "spring":
		tint.a = 0.98
	draw_texture_rect(tex, rect, false, tint)
	return true


func _draw_tree(base: Vector2, scale_factor: float) -> void:
	draw_rect(Rect2(base + Vector2(-1.5, -4) * scale_factor, Vector2(3, 6) * scale_factor), Color(0.36, 0.26, 0.18))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-8, -3) * scale_factor, base + Vector2(0, -24) * scale_factor, base + Vector2(8, -3) * scale_factor
	]), Color(0.22, 0.38, 0.20))


## Застава на дороге: два столба и красная перекладина.
func _draw_roadblock(center: Vector2) -> void:
	var post := Color(0.36, 0.26, 0.18)
	for dx in [-13.0, 13.0]:
		draw_line(center + Vector2(dx, 4), center + Vector2(dx, -18), post, 3.0)
	draw_line(center + Vector2(-15, -13), center + Vector2(15, -13), Color(0.82, 0.22, 0.18), 4.0)
	draw_line(center + Vector2(-15, -6), center + Vector2(15, -6), Color(0.92, 0.88, 0.80), 2.0)


## Шатёр — жильё первого уровня.
func _draw_tent(center: Vector2) -> void:
	var apex := center + Vector2(0, -24)
	var l := center + Vector2(-17, 3)
	var r := center + Vector2(17, 3)
	var f := center + Vector2(0, 11)
	draw_colored_polygon(PackedVector2Array([l, apex, f]), Color(0.86, 0.78, 0.62))
	draw_colored_polygon(PackedVector2Array([f, apex, r]), Color(0.68, 0.60, 0.46))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-9, 6), center + Vector2(-5, -6), center + Vector2(-2, 9)
	]), Color(0.25, 0.20, 0.16))


## Дом по уровню: шатёр, хижина, дом с двором, четырёхкомнатный, двухэтажный, дом знати.
## Чем выше уровень, тем крупнее, выше и светлее заглушка.
func _draw_house(center: Vector2, level: int) -> void:
	var top := center + Vector2(0, -Iso.HALF_H)
	var door := Color(0.25, 0.20, 0.16)
	match level:
		1:
			_draw_tent(center)
		2:
			_draw_box(top, 0.62, 18.0, Color(0.80, 0.66, 0.48))
			draw_rect(Rect2(center + Vector2(-9, -8), Vector2(5, 11)), door)
		3:
			# Дом с двором: низкая ограда и дом в глубине.
			_draw_box(top, 0.92, 5.0, Color(0.70, 0.60, 0.46))
			_draw_box(top + Vector2(0, -4), 0.60, 20.0, Color(0.84, 0.72, 0.54))
			draw_rect(Rect2(center + Vector2(-8, -12), Vector2(5, 11)), door)
		4:
			_draw_box(top, 0.86, 24.0, Color(0.88, 0.78, 0.60))
			draw_rect(Rect2(center + Vector2(-13, -10), Vector2(5, 12)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))
		5:
			_draw_box(top, 0.86, 22.0, Color(0.88, 0.78, 0.60))
			_draw_box(top + Vector2(0, -22), 0.74, 18.0, Color(0.92, 0.84, 0.68))
			draw_rect(Rect2(center + Vector2(-13, -10), Vector2(5, 12)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))
		_:
			_draw_box(top, 0.92, 24.0, Color(0.93, 0.89, 0.80))
			_draw_box(top + Vector2(0, -24), 0.78, 20.0, Color(0.96, 0.93, 0.86))
			_draw_box(top + Vector2(0, -44), 0.30, 8.0, Color(0.62, 0.30, 0.50))
			draw_rect(Rect2(center + Vector2(-14, -10), Vector2(6, 13)), door)
			draw_circle(center + Vector2(13, 6), 3.0, Color(0.30, 0.55, 0.80))


## Знак беды над домом: синяя капля — нет воды, бурый кружок — нет хлеба.
func _draw_alarm(at: Vector2, thirst: bool, hunger: bool) -> void:
	if thirst:
		draw_circle(at + Vector2(-6 if hunger else 0, 0), 5.0, Color(0.20, 0.45, 0.95))
	if hunger:
		draw_circle(at + Vector2(6 if thirst else 0, 0), 5.0, Color(0.85, 0.35, 0.15))


## Клетка постройки: земля под ней, а на ближней к зрителю клетке — сама постройка.
func _draw_building_cell(id: int, c: Vector2i, diamond: PackedVector2Array) -> void:
	var b: Dictionary = world.buildings[id]
	var type: String = b["type"]
	var size: int = Balance.BUILDINGS[type]["size"]
	var origin := Vector2i(b["x"], b["y"])
	# Постройка стоит на высоте середины своего участка.
	var mid: Vector2 = relief.project(Vector2(origin) + Vector2(size, size) * 0.5, relief.height_at(Vector2(origin) + Vector2(size, size) * 0.5))
	var top := mid - Vector2(0, Iso.HALF_H * size)
	var art: Texture2D = _building_art.get(type)
	if art != null:
		# Пустое хранилище и постройка за работой — со своей картинкой, если она есть.
		if Balance.RAIN_STORES.has(type) and b["stock"] == 0:
			art = _building_art.get(type + "_empty", art)
		elif b["workers"] > 0:
			art = _building_art.get(type + "_work", art)
	# У постройки с картинкой земля остаётся как есть, заглушки не рисуются.
	match type if art == null else "":
		"field":
			var color := Color(0.55, 0.42, 0.28)
			if b["stock"] > 0:
				color = Color(0.86, 0.74, 0.36)
			elif b["sown"] > 0.0:
				color = Color(0.42, 0.66, 0.28) if world.month != Balance.HARVEST_MONTH else Color(0.90, 0.78, 0.30)
			draw_colored_polygon(_inset(diamond, 0.92), color)
			for k in 3:
				var a := diamond[3].lerp(diamond[0], (k + 0.5) / 3.0)
				draw_line(a, a + (diamond[2] - diamond[3]), color.darkened(0.18), 1.0)
		"lentil_field":
			var color := Color(0.50, 0.38, 0.30)
			if b["stock"] > 0:
				color = Color(0.72, 0.50, 0.30)
			elif b["sown"] > 0.0:
				color = Color(0.50, 0.62, 0.36)
			draw_colored_polygon(_inset(diamond, 0.92), color)
			for k in 4:
				var a := diamond[0].lerp(diamond[1], (k + 0.5) / 4.0)
				draw_line(a, a + (diamond[3] - diamond[0]), color.darkened(0.2), 1.0)
		"fig_orchard", "olive_grove", "vineyard":
			var cell_mid := (diamond[0] + diamond[2]) * 0.5
			var young: bool = world.years_to_bear(id) > 0
			var fruit: bool = b["stock"] > 0
			draw_colored_polygon(_inset(diamond, 0.92), Color(0.58, 0.56, 0.38))
			if type == "vineyard":
				# Ряды лоз на кольях.
				for k in 3:
					var a := diamond[3].lerp(diamond[0], (k + 0.5) / 3.0)
					var e: Vector2 = a + (diamond[2] - diamond[3])
					draw_line(a, e, Color(0.30, 0.50, 0.24) if not young else Color(0.52, 0.60, 0.36), 3.0 if not young else 1.5)
					if fruit:
						draw_circle(a.lerp(e, 0.5), 2.0, Color(0.45, 0.20, 0.50))
			else:
				var leaf := Color(0.45, 0.55, 0.40) if type == "olive_grove" else Color(0.30, 0.52, 0.26)
				var r := 4.0 if young else 9.0
				if type == "olive_grove" and _draw_object("olive", _cell_hash(c), cell_mid + Vector2(0, 2), 24.0 if young else 50.0, 0.92):
					r = 6.0 if young else 16.0
				else:
					draw_line(cell_mid, cell_mid + Vector2(0, -r), Color(0.36, 0.26, 0.18), 2.0)
					draw_circle(cell_mid + Vector2(0, -r - 3), r, leaf)
				if fruit:
					draw_circle(cell_mid + Vector2(-3, -r - 2), 1.8, Color(0.25, 0.25, 0.20) if type == "olive_grove" else Color(0.55, 0.25, 0.45))
					draw_circle(cell_mid + Vector2(3, -r - 5), 1.8, Color(0.25, 0.25, 0.20) if type == "olive_grove" else Color(0.55, 0.25, 0.45))
		"pasture":
			var cell_mid := (diamond[0] + diamond[2]) * 0.5
			draw_colored_polygon(_inset(diamond, 0.94), Color(0.66, 0.74, 0.44))
			# Овцы — по одной на клетку, в шахматном порядке.
			if (c.x + c.y) % 2 == 0:
				draw_circle(cell_mid + Vector2(0, -3), 4.5, Color(0.95, 0.94, 0.90))
				draw_circle(cell_mid + Vector2(5, -5), 2.2, Color(0.25, 0.22, 0.20))
		"clay_pit":
			draw_colored_polygon(diamond, Color(0.66, 0.50, 0.38))
		"pool":
			draw_colored_polygon(diamond, Color(0.62, 0.60, 0.56))
		"garden":
			draw_colored_polygon(_inset(diamond, 0.92), Color(0.40, 0.62, 0.30))
		_:
			draw_colored_polygon(diamond, Color(0.66, 0.60, 0.48))
	if c != relief.near_cell(origin, size):
		return
	if art != null:
		var side := (size + 1) * Iso.HALF_W * 2.0
		draw_texture_rect(art, Rect2(mid.x - side * 0.5, mid.y - side * 0.5, side, side), false)
	match type if art == null else "":
		"flood_store":
			# Подземное хранилище паводка: каменная крышка с устьем и отводной жёлоб от русла.
			_draw_box(top, size * 0.78, 8.0, Color(0.70, 0.64, 0.52))
			draw_circle(mid + Vector2(0, 6), 8.0, Color(0.10, 0.14, 0.18))
		"cistern":
			draw_circle(mid, 9.0, Color(0.62, 0.58, 0.50))
			draw_circle(mid, 5.0, Color(0.10, 0.14, 0.18))
		"well":
			draw_circle(mid, 10.0, Color(0.50, 0.48, 0.44))
			draw_circle(mid, 6.5, Color(0.16, 0.30, 0.46))
			draw_line(mid + Vector2(-11, 0), mid + Vector2(-11, -18), Color(0.36, 0.26, 0.18), 2.0)
			draw_line(mid + Vector2(11, 0), mid + Vector2(11, -18), Color(0.36, 0.26, 0.18), 2.0)
			draw_line(mid + Vector2(-11, -18), mid + Vector2(11, -18), Color(0.36, 0.26, 0.18), 2.0)
		"pool":
			var full: float = float(b["stock"]) / Balance.POOL_CAPACITY
			var basin := _inset(_footprint_diamond(top, size), 0.82)
			draw_colored_polygon(basin, Color(0.34, 0.30, 0.26))
			if full > 0.0:
				draw_colored_polygon(_inset(basin, 0.25 + 0.75 * full), Color(0.30, 0.56, 0.78))
		"granary":
			_draw_box(top, size * 0.80, 30.0, Color(0.78, 0.70, 0.52))
			draw_circle(mid + Vector2(0, 14), 9.0, Color(0.88, 0.78, 0.44))
		"quern":
			_draw_box(top, 0.70, 14.0, Color(0.60, 0.58, 0.55))
			draw_circle(mid + Vector2(0, -14), 5.0, Color(0.40, 0.38, 0.36))
		"bakery":
			_draw_box(top, 0.70, 20.0, Color(0.74, 0.46, 0.32))
			draw_circle(mid + Vector2(6, -30), 4.0, Color(0.9, 0.9, 0.9, 0.7))
			draw_circle(mid + Vector2(10, -38), 3.0, Color(0.9, 0.9, 0.9, 0.5))
		"market":
			# Площадь с тремя навесами.
			_draw_box(top, size * 0.92, 3.0, Color(0.72, 0.66, 0.54))
			for offset in [Vector2(-20, 0), Vector2(20, 0), Vector2(0, 14)]:
				_draw_box(top + offset + Vector2(0, Iso.HALF_H * 0.5), 0.5, 14.0, Color(0.95, 0.75, 0.20))
		"altar":
			_draw_box(top, 0.60, 14.0, Color(0.86, 0.84, 0.78))
			for dx in [-11.0, 11.0]:
				draw_colored_polygon(PackedVector2Array([mid + Vector2(dx - 3, -14), mid + Vector2(dx, -22), mid + Vector2(dx + 3, -14)]), Color(0.95, 0.94, 0.90))
		"court":
			# Ворота: две башни и проём между ними.
			_draw_box(top, size * 0.92, 4.0, Color(0.66, 0.60, 0.50))
			_draw_box(top + Vector2(-24, Iso.HALF_H * 0.75), 0.6, 34.0, Color(0.70, 0.52, 0.72))
			_draw_box(top + Vector2(24, Iso.HALF_H * 0.75), 0.6, 34.0, Color(0.70, 0.52, 0.72))
		"scribe_house":
			_draw_box(top, 0.66, 20.0, Color(0.52, 0.70, 0.88))
		"healer_house":
			_draw_box(top, 0.66, 20.0, Color(0.56, 0.84, 0.60))
		"guard_post":
			_draw_box(top, 0.46, 40.0, Color(0.74, 0.40, 0.36))
		"quarry":
			# Каменоломня: уступы серого камня.
			var cut := _inset(_footprint_diamond(top, size), 0.78)
			draw_colored_polygon(cut, Color(0.66, 0.64, 0.60))
			draw_colored_polygon(_inset(cut, 0.62), Color(0.52, 0.50, 0.47))
			_draw_box(top + Vector2(-14, Iso.HALF_H * 1.1), 0.34, 10.0, Color(0.80, 0.78, 0.74))
		"woodcutter":
			_draw_box(top, 0.56, 14.0, Color(0.56, 0.42, 0.28))
			for dy in [0.0, 5.0, 10.0]:
				draw_line(mid + Vector2(-16, 8 + dy), mid + Vector2(-2, 14 + dy), Color(0.72, 0.56, 0.36), 3.0)
		"brickyard":
			# Кирпичный двор: площадка с рядами кирпича на просушке.
			_draw_box(top, size * 0.86, 3.0, Color(0.74, 0.62, 0.46))
			for k in range(-2, 3):
				draw_line(mid + Vector2(-18 + k * 6, k * 5 - 4), mid + Vector2(10 + k * 6, k * 5 + 10), Color(0.72, 0.42, 0.28), 3.0)
		"smithy":
			_draw_box(top, 0.66, 18.0, Color(0.36, 0.34, 0.34))
			draw_circle(mid + Vector2(0, -6), 4.0, Color(1.0, 0.55, 0.15))
		"caravan_yard":
			# Караванный двор: обнесённая стеной площадь с навесами.
			_draw_box(top, size * 0.94, 6.0, Color(0.80, 0.72, 0.56))
			_draw_box(top + Vector2(0, 5), size * 0.80, 2.0, Color(0.70, 0.63, 0.50))
			for offset in [Vector2(-30, 14), Vector2(30, 14), Vector2(0, 30)]:
				_draw_box(top + offset + Vector2(0, Iso.HALF_H * 0.5), 0.6, 12.0, Color(0.62, 0.36, 0.30))
		"tax_house":
			# Дом сборщика: невысокий дом с весами-монетой над входом.
			_draw_box(top, 0.66, 18.0, Color(0.80, 0.62, 0.34))
			draw_circle(mid + Vector2(0, -22), 5.0, Color(0.96, 0.82, 0.30))
			draw_circle(mid + Vector2(0, -22), 2.5, Color(0.70, 0.52, 0.16))
		"garden":
			_draw_tree(mid + Vector2(-10, 4), 0.8)
			_draw_tree(mid + Vector2(9, 0), 0.9)
			draw_circle(mid + Vector2(0, 8), 2.5, Color(0.90, 0.40, 0.50))
		"warehouse":
			# Длинный склад с кувшинами у стены.
			_draw_box(top, size * 0.84, 22.0, Color(0.74, 0.66, 0.52))
			for dx in [-14.0, 0.0, 14.0]:
				draw_circle(mid + Vector2(dx, 18), 4.0, Color(0.70, 0.42, 0.28))
		"clay_pit":
			var pit := _inset(_footprint_diamond(top, size), 0.70)
			draw_colored_polygon(pit, Color(0.46, 0.32, 0.24))
			draw_colored_polygon(_inset(pit, 0.55), Color(0.36, 0.24, 0.18))
		"pottery":
			_draw_box(top, 0.66, 16.0, Color(0.78, 0.52, 0.36))
			draw_circle(mid + Vector2(-9, 4), 3.5, Color(0.70, 0.40, 0.26))
			draw_circle(mid + Vector2(9, 4), 3.5, Color(0.70, 0.40, 0.26))
		"oil_press":
			_draw_box(top, 0.66, 14.0, Color(0.62, 0.64, 0.46))
			draw_circle(mid + Vector2(0, -14), 6.0, Color(0.52, 0.50, 0.46))
			draw_circle(mid + Vector2(0, -14), 2.5, Color(0.80, 0.74, 0.30))
		"winery":
			_draw_box(top, size * 0.80, 16.0, Color(0.60, 0.42, 0.50))
			draw_circle(mid + Vector2(0, 14), 8.0, Color(0.40, 0.16, 0.36))
		"spinnery":
			_draw_box(top, 0.66, 18.0, Color(0.86, 0.84, 0.76))
			draw_circle(mid + Vector2(0, -18), 4.0, Color(0.96, 0.95, 0.92))
		"weaver":
			_draw_box(top, 0.66, 18.0, Color(0.56, 0.50, 0.74))
			for dx in [-6.0, 0.0, 6.0]:
				draw_line(mid + Vector2(dx, -30), mid + Vector2(dx, -18), Color(0.90, 0.86, 0.60), 1.5)
	if type == "garden":
		return
	if not (type in ["field", "pool", "lentil_field", "fig_orchard", "olive_grove", "vineyard", "pasture"]):
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0 and b["workers"] == 0:
			draw_circle(mid + Vector2(0, -44), 5.0, Color(0.95, 0.80, 0.20))
	_labels.append([mid + Vector2(0, Iso.HALF_H * size + 4), tr("TOOL_" + type.to_upper())])


## Ромб квадрата size×size клеток, top — его дальний угол.
func _footprint_diamond(top: Vector2, size: float) -> PackedVector2Array:
	return PackedVector2Array([
		top, top + Vector2(Iso.HALF_W, Iso.HALF_H) * size,
		top + Vector2(0, Iso.HALF_H * 2) * size, top + Vector2(-Iso.HALF_W, Iso.HALF_H) * size,
	])


func _inset(pts: PackedVector2Array, factor: float) -> PackedVector2Array:
	var mid := (pts[0] + pts[2]) * 0.5
	var result := PackedVector2Array()
	for p in pts:
		result.append(mid + (p - mid) * factor)
	return result


## Простой объём-заглушка: коробка на ромбе со стороной size клеток (может быть дробной),
## выровненная по центру квадрата, дальний угол которого — top.
func _draw_box(top: Vector2, size: float, box_height: float, color: Color) -> void:
	var cells := ceilf(size)
	var base := _inset(_footprint_diamond(top, cells), size / cells)
	var up := Vector2(0, -box_height)
	draw_colored_polygon(PackedVector2Array([base[3], base[2], base[2] + up, base[3] + up]), color.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], base[1] + up, base[2] + up]), color.darkened(0.32))
	draw_colored_polygon(PackedVector2Array([base[0] + up, base[1] + up, base[2] + up, base[3] + up]), color)


## Размеченный участок, на котором пока никто не поселился.
func _draw_plot(top: Vector2, right: Vector2, bottom: Vector2, left: Vector2) -> void:
	var mid := (top + bottom) * 0.5
	var pts := PackedVector2Array()
	for p in [top, right, bottom, left, top]:
		pts.append(mid + (p - mid) * 0.78)
	draw_polyline(pts, Color(0.95, 0.93, 0.85, 0.9), 1.5)
	for i in 4:
		draw_line(pts[i], pts[i] + Vector2(0, -7), Color(0.40, 0.30, 0.20), 2.0)


func _cell_noise(c: Vector2i) -> float:
	return float(((c.x * 73856093) ^ (c.y * 19349663)) & 0xff) / 255.0


func _cell_hash(c: Vector2i) -> int:
	return absi((c.x * 73856093) ^ (c.y * 19349663) ^ ((c.x + c.y) * 83492791))
