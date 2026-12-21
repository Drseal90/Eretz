extends RefCounted
## 3D-модели девяти домов из простых объёмов — по картинкам и описаниям из
## art-prompts/houses-iron-age.md. Размеры в метрах, зритель смотрит со стороны +Z.
## Крыша и верх ближних стен помечены как "roof": окно дома снимает их, когда дом
## открывают, и становится видно, что внутри. Когда появится настоящая модель
## (assets/houses/<вид>.glb), окно дома возьмёт её вместо этой.

const STONE := Color(0.68, 0.61, 0.50)
const PLASTER := Color(0.92, 0.88, 0.80)
const BRICK := Color(0.80, 0.66, 0.48)
const ASHLAR := Color(0.90, 0.83, 0.66)
const CLAY_ROOF := Color(0.62, 0.52, 0.40)
const WOOD := Color(0.45, 0.31, 0.19)
const DARK := Color(0.20, 0.16, 0.13)
const GROUND := Color(0.74, 0.66, 0.50)
const FLOOR := Color(0.62, 0.52, 0.40)
const PAVING := Color(0.80, 0.76, 0.68)
const POTTERY := Color(0.74, 0.43, 0.26)
const GOAT_HAIR := Color(0.16, 0.14, 0.13)
const LEAVES := Color(0.45, 0.53, 0.32)
const RUG := Color(0.62, 0.22, 0.18)
const GOAT := Color(0.88, 0.84, 0.76)
const WATER := Color(0.30, 0.58, 0.72)

const ROOF := "roof"

static var _materials := {}


## Модель дома: узел, у которого крыша и верх ближних стен помечены ROOF.
static func build(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = kind
	match kind:
		"tent": _tent(root)
		"hut": _hut(root)
		"two_room": _two_room(root)
		"three_room": _three_room(root)
		"four_room": _four_room(root)
		"two_storey": _two_storey(root)
		"artisan": _artisan(root)
		"noble": _noble(root)
		"palace": _palace(root)
		_: _hut(root)
	return root


## Части, которые снимаются, когда дом открывают.
static func roof_parts(model: Node3D) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for node in model.find_children("*", "Node3D", true, false):
		if node.has_meta(ROOF):
			parts.append(node)
	return parts


# --- Дома ---

static func _tent(r: Node3D) -> void:
	_ground(r, 9.0, 7.0)
	# Чёрные полотнища на шестах: крыша, задняя и боковые стенки; переднее поднято.
	for x in [-2.6, 0.0, 2.6]:
		for z in [-1.8, 0.0, 1.8]:
			_cyl(r, 0.06, 1.9 if z == 0.0 else 1.5, Vector3(x, 0, z), WOOD)
	_box(r, Vector3(5.8, 0.08, 1.9), Vector3(0, 1.75, -0.9), GOAT_HAIR, -8.0)
	_box(r, Vector3(5.8, 0.08, 1.9), Vector3(0, 1.75, 0.9), GOAT_HAIR, 8.0)
	_box(r, Vector3(5.8, 1.6, 0.06), Vector3(0, 0.8, -1.9), GOAT_HAIR)
	_box(r, Vector3(0.06, 1.6, 3.8), Vector3(-2.9, 0.8, 0), GOAT_HAIR)
	_box(r, Vector3(5.8, 1.5, 0.06), Vector3(0, 0.75, 1.9), GOAT_HAIR, 0.0, true)
	# Внутри: ковёр, подушки, кувшины, мешки.
	_box(r, Vector3(3.6, 0.03, 2.4), Vector3(0.2, 0.02, -0.2), RUG)
	_box(r, Vector3(1.2, 0.25, 0.5), Vector3(-1.4, 0.15, -1.4), Color(0.70, 0.30, 0.22))
	_jar(r, Vector3(1.6, 0, -1.3), 0.5)
	_jar(r, Vector3(2.1, 0, -1.1), 0.4)
	_sack(r, Vector3(1.9, 0, 0.6))
	_sack(r, Vector3(-2.2, 0, 0.9))
	# Растяжки, очаг, загон с козами, олива.
	for x in [-3.6, 3.6]:
		_box(r, Vector3(0.03, 0.03, 2.2), Vector3(x * 0.88, 0.9, 0.8), WOOD, 0.0, false, Vector3(35, 0, 0))
	_fire_ring(r, Vector3(-0.6, 0, 2.7))
	_pen(r, Vector3(2.8, 0, 2.6), 1.4)
	_goat(r, Vector3(2.6, 0, 2.4), 30.0)
	_goat(r, Vector3(3.2, 0, 2.9), -60.0)
	_tree(r, Vector3(-3.6, 0, -2.6), 1.2)


static func _hut(r: Node3D) -> void:
	_ground(r, 7.5, 7.0)
	_box(r, Vector3(4.6, 0.04, 3.6), Vector3(0, 0.02, -0.3), FLOOR)
	_walls(r, Rect2(-2.3, -2.1, 4.6, 3.6), 0.0, 2.1, STONE, 0.4, 0.9)
	_flat_roof(r, Rect2(-2.5, -2.3, 5.0, 4.0), 2.1, true)
	_box(r, Vector3(0.9, 1.6, 0.08), Vector3(0.6, 0.8, 1.52), WOOD)
	# Внутри: циновка, очаг, кувшины.
	_box(r, Vector3(1.6, 0.03, 1.0), Vector3(-1.0, 0.05, -1.0), Color(0.78, 0.62, 0.36))
	_fire_ring(r, Vector3(0.9, 0, -0.9), 0.4)
	_jar(r, Vector3(-1.6, 0, 0.6), 0.6)
	# Снаружи: печь-табун, ступа, кувшины, вязанка хвороста.
	_oven(r, Vector3(-1.8, 0, 2.4))
	_cyl(r, 0.3, 0.5, Vector3(-0.6, 0, 2.6), STONE)
	_jar(r, Vector3(2.0, 0, 2.2), 0.8)
	_jar(r, Vector3(2.6, 0, 1.8), 0.6)
	_box(r, Vector3(1.2, 0.3, 0.4), Vector3(-2.9, 0.15, 1.6), WOOD, 0.0, false, Vector3(0, 70, 0))
	_tree(r, Vector3(2.8, 0, -2.6), 1.0)


static func _two_room(r: Node3D) -> void:
	_ground(r, 10.0, 9.0)
	_box(r, Vector3(7.6, 0.04, 3.6), Vector3(0.2, 0.02, -2.0), FLOOR)
	_two_tone_walls(r, Rect2(-3.6, -3.8, 7.6, 3.6), 2.6)
	_wall(r, Vector2(0.2, -3.8), Vector2(0.2, -0.2), 2.6, PLASTER)
	_flat_roof(r, Rect2(-3.8, -4.0, 8.0, 4.0), 2.6, true)
	_box(r, Vector3(0.9, 1.7, 0.08), Vector3(1.6, 0.85, -0.18), WOOD)
	# Двор с низкой каменной оградой.
	_box(r, Vector3(7.6, 0.03, 3.4), Vector3(0.2, 0.02, 1.7), Color(0.70, 0.62, 0.48))
	_low_wall(r, Vector3(-3.6, 0, -0.2), Vector3(-3.6, 0, 3.4))
	_low_wall(r, Vector3(-3.6, 0, 3.4), Vector3(1.0, 0, 3.4))
	_low_wall(r, Vector3(2.2, 0, 3.4), Vector3(4.0, 0, 3.4))
	_low_wall(r, Vector3(4.0, 0, 3.4), Vector3(4.0, 0, -0.2))
	_box(r, Vector3(1.1, 1.0, 0.08), Vector3(1.6, 0.5, 3.4), WOOD)
	_oven(r, Vector3(-2.4, 0, 1.4))
	_quern(r, Vector3(2.6, 0, 1.6))
	_jar(r, Vector3(-0.4, 0, 0.5), 0.8)
	_box(r, Vector3(1.4, 0.35, 0.5), Vector3(3.2, 0.2, 0.6), WOOD, 0.0, false, Vector3(0, 80, 0))
	# Внутри: постели, кувшины, станок.
	_box(r, Vector3(1.6, 0.25, 0.9), Vector3(-2.4, 0.15, -3.0), RUG)
	_jar(r, Vector3(2.8, 0, -3.2), 0.8)
	_jar(r, Vector3(3.3, 0, -2.8), 0.7)
	_tree(r, Vector3(-4.2, 0, -3.6), 1.3)


static func _three_room(r: Node3D) -> void:
	_ground(r, 11.0, 11.0)
	_box(r, Vector3(8.0, 0.04, 9.0), Vector3(0, 0.02, 0), FLOOR)
	_two_tone_walls(r, Rect2(-4.0, -4.5, 8.0, 9.0), 2.6)
	# Поперечная комната в глубине, продольная стена и ряд столбов.
	_wall(r, Vector2(-4.0, -1.5), Vector2(-0.6, -1.5), 2.6, PLASTER)
	_wall(r, Vector2(0.6, -1.5), Vector2(4.0, -1.5), 2.6, PLASTER)
	_box(r, Vector3(0.3, 2.6, 6.0), Vector3(-1.3, 1.3, 1.5), PLASTER)
	_pillars(r, Vector3(1.4, 0, -1.2), Vector3(1.4, 0, 4.2), 4, 2.6)
	_flat_roof(r, Rect2(-4.2, -4.7, 8.4, 9.4), 2.6, true)
	_box(r, Vector3(1.0, 1.7, 0.08), Vector3(0.0, 0.85, 4.56), WOOD)
	# Двор с печью и зернотёркой, стойло с козами, кладовая.
	_oven(r, Vector3(0.0, 0, 1.0))
	_quern(r, Vector3(-0.3, 0, 3.0))
	_trough(r, Vector3(2.7, 0, 0.0))
	_goat(r, Vector3(2.6, 0, 1.4), 90.0)
	_goat(r, Vector3(2.9, 0, 2.8), 70.0)
	_box(r, Vector3(1.6, 0.25, 0.9), Vector3(-2.6, 0.15, 0.5), RUG)
	for i in 4:
		_jar(r, Vector3(-3.2 + i * 0.7, 0, -3.6), 0.8)
	_tree(r, Vector3(-5.0, 0, -4.4), 1.4)


static func _four_room(r: Node3D) -> void:
	_ground(r, 13.0, 15.0)
	_box(r, Vector3(10.0, 0.04, 12.0), Vector3(0, 0.02, 0), FLOOR)
	_box(r, Vector3(3.0, 0.03, 8.4), Vector3(0, 0.03, 1.8), Color(0.70, 0.62, 0.48))
	_two_tone_walls(r, Rect2(-5.0, -6.0, 10.0, 12.0), 2.8, 1.0)
	_wall(r, Vector2(-5.0, -2.4), Vector2(-0.7, -2.4), 2.8, PLASTER)
	_wall(r, Vector2(0.7, -2.4), Vector2(5.0, -2.4), 2.8, PLASTER)
	_pillars(r, Vector3(-1.6, 0, -1.8), Vector3(-1.6, 0, 5.2), 5, 2.8)
	_pillars(r, Vector3(1.6, 0, -1.8), Vector3(1.6, 0, 5.2), 5, 2.8)
	_flat_roof(r, Rect2(-5.2, -6.2, 10.4, 12.4), 2.8, true)
	_box(r, Vector3(1.2, 1.9, 0.08), Vector3(0.0, 0.95, 6.06), WOOD)
	# На крыше сушатся финики и лён.
	_box(r, Vector3(1.0, 0.1, 1.0), Vector3(-2.5, 3.2, -3.5), Color(0.55, 0.25, 0.15), 0.0, true)
	_box(r, Vector3(1.8, 0.1, 0.8), Vector3(2.0, 3.2, -4.0), Color(0.80, 0.72, 0.45), 0.0, true)
	# Двор: печь, пифосы, ткацкий станок. Справа стойло с ослом и козами.
	_oven(r, Vector3(0.0, 0, 3.0))
	_loom(r, Vector3(0.0, 0, -0.8))
	for i in 3:
		_jar(r, Vector3(-3.6, 0, -0.5 + i * 1.6), 1.0)
	_trough(r, Vector3(3.8, 0, 1.0))
	_donkey(r, Vector3(3.2, 0, 3.4))
	_goat(r, Vector3(3.4, 0, -0.6), 90.0)
	_box(r, Vector3(2.0, 0.3, 1.0), Vector3(-2.8, 0.15, -4.6), RUG)
	_box(r, Vector3(2.0, 0.3, 1.0), Vector3(2.8, 0.15, -4.6), RUG)
	_tree(r, Vector3(-6.0, 0, -5.8), 1.6)


static func _two_storey(r: Node3D) -> void:
	_ground(r, 14.0, 16.0)
	_box(r, Vector3(10.0, 0.04, 12.0), Vector3(0, 0.02, 0), FLOOR)
	# Первый этаж — крупный бут: стойла и кладовые.
	_walls(r, Rect2(-5.0, -6.0, 10.0, 12.0), 0.0, 2.8, STONE, 0.5, 1.2)
	_wall(r, Vector2(-5.0, -2.0), Vector2(-0.7, -2.0), 2.8, STONE)
	_wall(r, Vector2(0.7, -2.0), Vector2(5.0, -2.0), 2.8, STONE)
	_pillars(r, Vector3(-1.6, 0, -1.6), Vector3(-1.6, 0, 5.0), 4, 2.8)
	_pillars(r, Vector3(1.6, 0, -1.6), Vector3(1.6, 0, 5.0), 4, 2.8)
	# Второй этаж над задней частью и боковыми комнатами — жилой, под побелкой.
	_box(r, Vector3(10.0, 0.2, 4.0), Vector3(0, 2.9, -4.0), WOOD)
	_box(r, Vector3(3.4, 0.2, 8.0), Vector3(-3.3, 2.9, 2.0), WOOD)
	_box(r, Vector3(3.4, 0.2, 8.0), Vector3(3.3, 2.9, 2.0), WOOD)
	_walls(r, Rect2(-5.0, -6.0, 10.0, 12.0), 3.0, 5.6, PLASTER, 0.4, 3.0)
	_flat_roof(r, Rect2(-5.2, -6.2, 10.4, 12.4), 5.6, true)
	# Наружная каменная лестница вдоль правой стены.
	_stairs(r, Vector3(5.8, 0, 5.0), Vector3(0, 0, -1), 14, 0.4, 0.4, STONE)
	# Внутри: кувшины, корова, жёрнов-плита, постели и станок наверху.
	for i in 5:
		_jar(r, Vector3(-4.1, 0, -5.2 + i * 0.7), 0.9)
	_trough(r, Vector3(3.6, 0, 1.0))
	_goat(r, Vector3(3.6, 0, 2.6), 90.0)
	_donkey(r, Vector3(-3.4, 0, 2.6))
	_quern(r, Vector3(0.0, 0, 1.0))
	_box(r, Vector3(2.2, 0.3, 1.0), Vector3(-2.6, 3.15, -4.8), RUG)
	_loom(r, Vector3(2.6, 3.0, -4.6))
	# Рядом: давильня в скале, цистерна с каменной крышкой, олива.
	_box(r, Vector3(2.0, 0.6, 1.6), Vector3(-5.6, 0.3, 6.6), STONE)
	_box(r, Vector3(1.4, 0.05, 1.0), Vector3(-5.6, 0.62, 6.6), Color(0.45, 0.15, 0.25))
	_cyl(r, 0.8, 0.4, Vector3(2.6, 0, 7.2), STONE)
	_tree(r, Vector3(-6.2, 0, 2.0), 1.7)


static func _artisan(r: Node3D) -> void:
	_ground(r, 10.0, 11.0)
	_box(r, Vector3(6.0, 0.04, 8.0), Vector3(0, 0.02, 0), FLOOR)
	# Первый этаж — мастерская гончара с широким проёмом спереди.
	_walls(r, Rect2(-3.0, -4.0, 6.0, 8.0), 0.0, 2.8, STONE, 0.45, 0.0, false, 3.0)
	_box(r, Vector3(6.0, 0.3, 8.0), Vector3(0, 2.95, 0), WOOD)
	# Второй этаж — сырцовый кирпич под побелкой, маленькие окна.
	_walls(r, Rect2(-3.0, -4.0, 6.0, 8.0), 3.1, 5.6, PLASTER, 0.35, 3.1)
	for x in [-1.4, 1.4]:
		_box(r, Vector3(0.5, 0.4, 0.06), Vector3(x, 5.0, 4.02), DARK, 0.0, true)
	_flat_roof(r, Rect2(-3.2, -4.2, 6.4, 8.4), 5.6, true)
	# Навес из веток на крыше и сохнущие горшки.
	for p in [Vector2(-2.4, -3.4), Vector2(0.0, -3.4), Vector2(-2.4, -1.2), Vector2(0.0, -1.2)]:
		_cyl(r, 0.06, 1.6, Vector3(p.x, 6.0, p.y), WOOD, true)
	_box(r, Vector3(2.8, 0.12, 2.6), Vector3(-1.2, 7.6, -2.3), Color(0.55, 0.50, 0.32), 0.0, true)
	for i in 3:
		_jar(r, Vector3(1.0 + i * 0.6, 6.0, -2.6), 0.5, true)
	# Деревянная лестница вдоль боковой стены.
	_stairs(r, Vector3(3.6, 0, 3.4), Vector3(0, 0, -1), 14, 0.42, 0.45, WOOD)
	# Мастерская: гончарный круг, полки с горшками, кувшины у входа.
	_cyl(r, 0.45, 0.6, Vector3(0.0, 0, 1.2), WOOD)
	_cyl(r, 0.35, 0.08, Vector3(0.0, 0.6, 1.2), Color(0.55, 0.40, 0.30))
	_box(r, Vector3(4.6, 0.08, 0.6), Vector3(0, 1.2, -3.4), WOOD)
	_box(r, Vector3(4.6, 0.08, 0.6), Vector3(0, 1.9, -3.4), WOOD)
	for i in 6:
		_jar(r, Vector3(-2.0 + i * 0.8, 1.24, -3.4), 0.4)
	_jar(r, Vector3(-3.6, 0, 4.4), 0.9)
	_jar(r, Vector3(-3.0, 0, 4.8), 0.7)
	_tree(r, Vector3(-4.4, 0, 0.0), 1.4)


static func _noble(r: Node3D) -> void:
	_ground(r, 22.0, 24.0)
	# Каменная ограда вокруг усадьбы.
	_low_wall(r, Vector3(-10, 0, -11), Vector3(10, 0, -11))
	_low_wall(r, Vector3(-10, 0, -11), Vector3(-10, 0, 11))
	_low_wall(r, Vector3(10, 0, -11), Vector3(10, 0, 11))
	_low_wall(r, Vector3(-10, 0, 11), Vector3(-1.5, 0, 11))
	_low_wall(r, Vector3(1.5, 0, 11), Vector3(10, 0, 11))
	_box(r, Vector3(3.0, 2.2, 0.8), Vector3(0, 1.1, 11.0), ASHLAR)
	_box(r, Vector3(1.6, 1.8, 0.1), Vector3(0, 0.9, 11.45), Color(0.50, 0.30, 0.16))
	# Дом: четыре комнаты, два этажа, углы из тёсаного камня, мощёный двор.
	_box(r, Vector3(15.0, 0.05, 18.0), Vector3(0, 0.03, -1.0), PAVING)
	_walls(r, Rect2(-7.5, -10.0, 15.0, 18.0), 0.0, 3.0, PLASTER, 0.6, 1.4)
	_wall(r, Vector2(-7.5, -4.0), Vector2(-1.0, -4.0), 3.0, PLASTER)
	_wall(r, Vector2(1.0, -4.0), Vector2(7.5, -4.0), 3.0, PLASTER)
	_pillars(r, Vector3(-2.6, 0, -3.4), Vector3(-2.6, 0, 6.6), 5, 3.0, ASHLAR)
	_pillars(r, Vector3(2.6, 0, -3.4), Vector3(2.6, 0, 6.6), 5, 3.0, ASHLAR)
	_box(r, Vector3(15.0, 0.25, 6.0), Vector3(0, 3.1, -7.0), WOOD)
	_walls(r, Rect2(-7.5, -10.0, 15.0, 6.0), 3.2, 6.0, PLASTER, 0.5, 3.2)
	_flat_roof(r, Rect2(-7.7, -10.2, 15.4, 6.4), 6.0, true)
	for c in [Vector2(-7.5, -10.0), Vector2(7.5, -10.0), Vector2(-7.5, 8.0), Vector2(7.5, 8.0)]:
		_box(r, Vector3(0.9, 3.1 if c.y > 0 else 6.1, 0.9), Vector3(c.x, 1.55 if c.y > 0 else 3.05, c.y), ASHLAR)
	_box(r, Vector3(2.4, 3.0, 0.9), Vector3(0, 1.5, 8.0), ASHLAR)
	_box(r, Vector3(1.4, 2.2, 0.1), Vector3(0, 1.1, 8.5), Color(0.50, 0.30, 0.16))
	# Летняя комната-алия на крыше под деревянным навесом.
	_box(r, Vector3(4.0, 2.2, 3.0), Vector3(-3.0, 7.1, -8.2), PLASTER, 0.0, true)
	for p in [Vector2(1.0, -9.0), Vector2(4.6, -9.0), Vector2(1.0, -6.0), Vector2(4.6, -6.0)]:
		_cyl(r, 0.08, 2.0, Vector3(p.x, 6.2, p.y), WOOD, true)
	_box(r, Vector3(4.2, 0.12, 3.6), Vector3(2.8, 8.2, -7.5), Color(0.55, 0.50, 0.32), 0.0, true)
	# Во дворе и вокруг: колодец-цистерна, станок, кувшины, оливы, виноград на шпалере.
	_cyl(r, 0.7, 0.5, Vector3(0, 0, 2.0), STONE)
	_loom(r, Vector3(4.8, 0, 3.0))
	for i in 3:
		_jar(r, Vector3(-5.6, 0, -2.0 + i * 1.6), 1.0)
	_box(r, Vector3(2.6, 0.3, 1.2), Vector3(-4.0, 3.4, -8.6), RUG)
	_trellis(r, Vector3(-7.0, 0, 9.8))
	_tree(r, Vector3(-9.0, 0, 2.0), 1.8)
	_tree(r, Vector3(9.0, 0, 6.0), 1.6)
	_tree(r, Vector3(8.6, 0, -8.0), 1.7)


static func _palace(r: Node3D) -> void:
	_ground(r, 54.0, 44.0)
	# Каменная платформа и лестница к ней.
	_box(r, Vector3(46.0, 1.6, 36.0), Vector3(0, 0.8, -1.0), ASHLAR)
	_stairs(r, Vector3(-6.0, 0, 19.0), Vector3(0, 0, -1), 6, 0.27, 0.5, ASHLAR, 6.0)
	_box(r, Vector3(30.0, 0.06, 18.0), Vector3(0, 1.63, -1.0), PAVING)
	# Корпуса вокруг большого двора: ашлярная кладка, плоские крыши с парапетом.
	_wing(r, Rect2(-22.0, -18.0, 44.0, 8.0), 7.0)
	_wing(r, Rect2(-22.0, -10.0, 7.0, 18.0), 6.0)
	_wing(r, Rect2(15.0, -10.0, 7.0, 18.0), 6.0)
	_wing(r, Rect2(-22.0, 8.0, 18.0, 8.0), 5.0)
	_wing(r, Rect2(4.0, 8.0, 18.0, 8.0), 5.0)
	# Ворота с пилястрами и протоэолийскими капителями (два завитка-волюты).
	for x in [-3.6, 3.6]:
		_box(r, Vector3(1.2, 5.0, 1.2), Vector3(x, 4.1, 16.2), ASHLAR)
		_box(r, Vector3(1.8, 0.6, 1.3), Vector3(x, 6.9, 16.2), ASHLAR)
		for dx in [-0.5, 0.5]:
			var v := _cyl(r, 0.35, 0.3, Vector3(x + dx, 6.6, 16.75), ASHLAR)
			v.rotation_degrees = Vector3(90, 0, 0)
	_box(r, Vector3(8.4, 1.0, 1.4), Vector3(0, 7.7, 16.2), ASHLAR)
	_box(r, Vector3(3.2, 4.0, 0.2), Vector3(0, 3.6, 16.0), Color(0.50, 0.30, 0.16))
	# Деревянные балки из кедра торчат из стен.
	for i in 12:
		_box(r, Vector3(0.25, 0.25, 0.8), Vector3(-20.0 + i * 3.6, 7.6, -9.9), WOOD, 0.0, true)
	# Двор: оливы. Рядом бассейн и кладовые с кувшинами, кипарисы.
	_tree(r, Vector3(-6.0, 1.6, -4.0), 2.2)
	_tree(r, Vector3(6.0, 1.6, 2.0), 2.0)
	_box(r, Vector3(10.0, 0.5, 5.0), Vector3(14.0, 1.85, 12.0), ASHLAR)
	_box(r, Vector3(9.0, 0.1, 4.0), Vector3(14.0, 2.12, 12.0), WATER)
	for i in 5:
		_jar(r, Vector3(-19.0 + i * 1.2, 1.6, 12.0), 1.0, true)
	for x in [-25.0, 25.0]:
		for z in [-14.0, 0.0, 14.0]:
			_cypress(r, Vector3(x, 0, z))


# --- Части ---

static func _ground(r: Node3D, w: float, d: float) -> void:
	_box(r, Vector3(w, 0.2, d), Vector3(0, -0.1, 0), GROUND)


## Четыре стены прямоугольника rect (x, z, ширина, глубина) от высоты y0 до y1.
## Ближние стены (спереди и справа) выше высоты cut помечаются как крыша: открытый дом
## показывает их срезанными. cut = 0 — не срезать. door — ширина проёма в передней стене.
static func _walls(r: Node3D, rect: Rect2, y0: float, y1: float, color: Color, thick: float,
		cut: float, outer := true, door := 0.0) -> void:
	var x0 := rect.position.x
	var z0 := rect.position.y
	var x1 := rect.end.x
	var z1 := rect.end.y
	var mx := (x0 + x1) * 0.5
	var mz := (z0 + z1) * 0.5
	# Дальние стены целиком.
	_box(r, Vector3(rect.size.x + thick, y1 - y0, thick), Vector3(mx, (y0 + y1) * 0.5, z0), color)
	_box(r, Vector3(thick, y1 - y0, rect.size.y), Vector3(x0, (y0 + y1) * 0.5, mz), color)
	if not outer:
		return
	# Ближние стены: низ остаётся, верх снимается.
	var split := clampf(cut, y0, y1) if cut > 0.0 else y1
	for part in [[y0, split, false], [split, y1, true]]:
		var a: float = part[0]
		var b: float = part[1]
		if b - a <= 0.01:
			continue
		var roof: bool = part[2]
		if door > 0.0 and a < 2.6:
			var side := (rect.size.x - door) * 0.5
			_box(r, Vector3(side, b - a, thick), Vector3(x0 + side * 0.5, (a + b) * 0.5, z1), color, 0.0, roof)
			_box(r, Vector3(side, b - a, thick), Vector3(x1 - side * 0.5, (a + b) * 0.5, z1), color, 0.0, roof)
		else:
			_box(r, Vector3(rect.size.x + thick, b - a, thick), Vector3(mx, (a + b) * 0.5, z1), color, 0.0, roof)
		_box(r, Vector3(thick, b - a, rect.size.y), Vector3(x1, (a + b) * 0.5, mz), color, 0.0, roof)


## Одна внутренняя стена от точки a до точки b (по плану x, z), высотой h.
static func _wall(r: Node3D, a: Vector2, b: Vector2, h: float, color: Color, thick := 0.3) -> void:
	var mid := (a + b) * 0.5
	var size := Vector3(absf(b.x - a.x) + thick, h, absf(b.y - a.y) + thick)
	_box(r, size, Vector3(mid.x, h * 0.5, mid.y), color)


## Стены с каменным цоколем и побелённым кирпичом выше.
static func _two_tone_walls(r: Node3D, rect: Rect2, h: float, cut := 0.9) -> void:
	_walls(r, rect, 0.0, 1.0, STONE, 0.5, 0.0)
	_walls(r, rect, 1.0, h, PLASTER, 0.45, cut)


## Плоская глиняная крыша на балках, с парапетом; вся снимается.
static func _flat_roof(r: Node3D, rect: Rect2, y: float, parapet: bool) -> void:
	var mid := rect.get_center()
	_box(r, Vector3(rect.size.x, 0.25, rect.size.y), Vector3(mid.x, y + 0.12, mid.y), CLAY_ROOF, 0.0, true)
	var n := int(rect.size.x / 1.0)
	for i in n:
		_box(r, Vector3(0.14, 0.14, 0.5), Vector3(rect.position.x + 0.5 + i * rect.size.x / n, y + 0.05, rect.end.y + 0.1), WOOD, 0.0, true)
	if parapet:
		var x0 := rect.position.x
		var z0 := rect.position.y
		for side in [
			[Vector3(rect.size.x, 0.5, 0.2), Vector3(mid.x, y + 0.5, z0)],
			[Vector3(rect.size.x, 0.5, 0.2), Vector3(mid.x, y + 0.5, rect.end.y)],
			[Vector3(0.2, 0.5, rect.size.y), Vector3(x0, y + 0.5, mid.y)],
			[Vector3(0.2, 0.5, rect.size.y), Vector3(rect.end.x, y + 0.5, mid.y)],
		]:
			_box(r, side[0], side[1], PLASTER, 0.0, true)


## Корпус дворца: ашлярные стены, внутренность, крыша с парапетом и окна.
static func _wing(r: Node3D, rect: Rect2, h: float) -> void:
	var mid := rect.get_center()
	_box(r, Vector3(rect.size.x, 0.05, rect.size.y), Vector3(mid.x, 1.65, mid.y), FLOOR)
	_walls(r, rect, 1.6, 1.6 + h, ASHLAR, 0.6, 3.0)
	_walls(r, Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4)), 1.6, 1.6 + h * 0.6, PLASTER, 0.3, 0.0, false)
	_flat_roof(r, rect, 1.6 + h, true)
	var n := int(rect.size.x / 3.0)
	for i in n:
		_box(r, Vector3(1.0, 0.8, 0.1), Vector3(rect.position.x + 1.5 + i * 3.0, 1.6 + h - 1.6, rect.end.y + 0.32), DARK, 0.0, true)


static func _pillars(r: Node3D, from: Vector3, to: Vector3, n: int, h: float, color := STONE) -> void:
	for i in n:
		var p := from.lerp(to, float(i) / maxi(1, n - 1))
		for k in 4:
			_box(r, Vector3(0.45, h / 4.0 - 0.04, 0.45), p + Vector3(0, h / 8.0 + k * h / 4.0, 0), color.darkened(0.05 * (k % 2)))


static func _low_wall(r: Node3D, a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var size := Vector3(absf(b.x - a.x) + 0.5, 0.9, absf(b.z - a.z) + 0.5)
	_box(r, size, mid + Vector3(0, 0.45, 0), STONE)


static func _stairs(r: Node3D, start: Vector3, dir: Vector3, steps: int, rise: float, run: float,
		color: Color, width := 1.0) -> void:
	for i in steps:
		var h := rise * (i + 1)
		var p := start + dir * run * i
		var size := Vector3(width, h, run) if dir.x == 0.0 else Vector3(run, h, width)
		_box(r, size, p + Vector3(0, h * 0.5, 0), color)


static func _oven(r: Node3D, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.6
	mesh.height = 1.2
	mesh.is_hemisphere = true
	node.mesh = mesh
	node.position = at
	node.material_override = _material(Color(0.72, 0.50, 0.34))
	r.add_child(node)
	_box(r, Vector3(0.3, 0.3, 0.05), at + Vector3(0, 0.2, 0.56), DARK)


static func _quern(r: Node3D, at: Vector3) -> void:
	# Плоская зернотёрка: плита и ручной камень (не круглая мельница).
	_box(r, Vector3(0.9, 0.25, 0.5), at + Vector3(0, 0.12, 0), Color(0.45, 0.43, 0.40))
	_box(r, Vector3(0.35, 0.12, 0.2), at + Vector3(0.1, 0.3, 0), Color(0.55, 0.53, 0.50))


static func _fire_ring(r: Node3D, at: Vector3, radius := 0.6) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		_box(r, Vector3(0.22, 0.18, 0.22), at + Vector3(cos(a), 0, sin(a)) * radius + Vector3(0, 0.09, 0), Color(0.50, 0.48, 0.44))
	_box(r, Vector3(radius, 0.1, 0.12), at + Vector3(0, 0.08, 0), WOOD, 0.0, false, Vector3(0, 35, 0))


static func _pen(r: Node3D, at: Vector3, radius: float) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		_cyl(r, 0.05, 0.9, at + Vector3(cos(a), 0, sin(a)) * radius, WOOD)


static func _trough(r: Node3D, at: Vector3) -> void:
	_box(r, Vector3(0.5, 0.45, 1.4), at + Vector3(0, 0.22, 0), STONE)


static func _loom(r: Node3D, at: Vector3) -> void:
	_box(r, Vector3(0.08, 1.8, 0.08), at + Vector3(-0.6, 0.9, 0), WOOD)
	_box(r, Vector3(0.08, 1.8, 0.08), at + Vector3(0.6, 0.9, 0), WOOD)
	_box(r, Vector3(1.4, 0.08, 0.08), at + Vector3(0, 1.8, 0), WOOD)
	_box(r, Vector3(1.1, 1.3, 0.02), at + Vector3(0, 1.05, 0), Color(0.88, 0.84, 0.72))


static func _trellis(r: Node3D, at: Vector3) -> void:
	for dx in [0.0, 3.0]:
		for dz in [0.0, -1.6]:
			_cyl(r, 0.06, 1.9, at + Vector3(dx, 0, dz), WOOD)
	_box(r, Vector3(3.4, 0.3, 2.0), at + Vector3(1.5, 2.0, -0.8), LEAVES)
	for i in 4:
		_box(r, Vector3(0.2, 0.35, 0.2), at + Vector3(0.3 + i * 0.8, 1.7, -0.4), Color(0.40, 0.16, 0.35))


static func _jar(r: Node3D, at: Vector3, h: float, roof := false) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = h * 0.18
	mesh.bottom_radius = h * 0.22
	mesh.height = h
	node.mesh = mesh
	node.position = at + Vector3(0, h * 0.5, 0)
	node.material_override = _material(POTTERY)
	r.add_child(node)
	var belly := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = h * 0.3
	sphere.height = h * 0.6
	belly.mesh = sphere
	belly.position = at + Vector3(0, h * 0.42, 0)
	belly.material_override = _material(POTTERY)
	r.add_child(belly)
	if roof:
		node.set_meta(ROOF, true)
		belly.set_meta(ROOF, true)


static func _sack(r: Node3D, at: Vector3) -> void:
	_box(r, Vector3(0.5, 0.6, 0.45), at + Vector3(0, 0.3, 0), Color(0.82, 0.74, 0.58))


static func _goat(r: Node3D, at: Vector3, turn: float) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation_degrees = Vector3(0, turn, 0)
	r.add_child(g)
	_box(g, Vector3(0.8, 0.4, 0.35), Vector3(0, 0.6, 0), GOAT)
	_box(g, Vector3(0.25, 0.3, 0.22), Vector3(0.5, 0.85, 0), GOAT.darkened(0.1))
	for p in [Vector2(-0.3, -0.12), Vector2(-0.3, 0.12), Vector2(0.3, -0.12), Vector2(0.3, 0.12)]:
		_box(g, Vector3(0.08, 0.42, 0.08), Vector3(p.x, 0.21, p.y), GOAT.darkened(0.3))


static func _donkey(r: Node3D, at: Vector3) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation_degrees = Vector3(0, 90, 0)
	r.add_child(g)
	var c := Color(0.55, 0.50, 0.46)
	_box(g, Vector3(1.3, 0.6, 0.5), Vector3(0, 1.0, 0), c)
	_box(g, Vector3(0.5, 0.35, 0.3), Vector3(0.85, 1.4, 0), c.darkened(0.1))
	_box(g, Vector3(0.08, 0.35, 0.08), Vector3(0.9, 1.7, 0.08), c.darkened(0.2))
	for p in [Vector2(-0.5, -0.18), Vector2(-0.5, 0.18), Vector2(0.5, -0.18), Vector2(0.5, 0.18)]:
		_box(g, Vector3(0.12, 0.75, 0.12), Vector3(p.x, 0.37, p.y), c.darkened(0.3))


## Олива: кривой ствол и серо-зелёная крона.
static func _tree(r: Node3D, at: Vector3, s: float) -> void:
	_cyl(r, 0.18 * s, 1.4 * s, at, Color(0.40, 0.33, 0.25))
	for o in [Vector3(0, 1.9, 0), Vector3(0.5, 1.6, 0.3), Vector3(-0.5, 1.7, -0.2)]:
		var node := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.8 * s
		mesh.height = 1.2 * s
		node.mesh = mesh
		node.position = at + o * s
		node.material_override = _material(LEAVES)
		r.add_child(node)


static func _cypress(r: Node3D, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.05
	mesh.bottom_radius = 0.9
	mesh.height = 7.0
	node.mesh = mesh
	node.position = at + Vector3(0, 3.5, 0)
	node.material_override = _material(Color(0.25, 0.38, 0.24))
	r.add_child(node)


# --- Простые объёмы ---

static func _box(r: Node3D, size: Vector3, at: Vector3, color: Color, tilt := 0.0, roof := false,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.rotation_degrees = rot + Vector3(tilt, 0, 0)
	node.material_override = _material(color)
	if roof:
		node.set_meta(ROOF, true)
	r.add_child(node)
	return node


## Столбик высотой h, стоящий на точке at.
static func _cyl(r: Node3D, radius: float, h: float, at: Vector3, color: Color, roof := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = h
	node.mesh = mesh
	node.position = at + Vector3(0, h * 0.5, 0)
	node.material_override = _material(color)
	if roof:
		node.set_meta(ROOF, true)
	r.add_child(node)
	return node


static func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.95
		_materials[key] = m
	return _materials[key]
