extends RefCounted
## Объёмные постройки для объёмной карты, собранные программой из простых тел
## (коробка, цилиндр, купол, навес) в стиле макета экрана: белёные дома с плоской
## крышей и парапетом, тёплый камень, цветные навесы. Постройка стоит серединой
## участка в начале координат; участок size×size клеток; одна клетка = 1.
##
## Это первая заготовка каждого вида — её потом можно заменить моделью из Blender.
const Env = preload("res://view/env.gd")

const PLASTER := Color(0.94, 0.90, 0.82)
const CREAM := Color(0.87, 0.80, 0.68)
const MUD := Color(0.72, 0.59, 0.43)
const STONE := Color(0.76, 0.71, 0.62)
const DARK_STONE := Color(0.52, 0.49, 0.44)
const WOOD := Color(0.44, 0.31, 0.19)
const ROOF := Color(0.80, 0.73, 0.60)
const REED := Color(0.66, 0.56, 0.34)
const DOOR := Color(0.24, 0.16, 0.10)
const SOIL := Color(0.50, 0.38, 0.26)
const CROP := Color(0.40, 0.56, 0.22)
const WHEAT := Color(0.84, 0.70, 0.30)
const LEAF := Color(0.33, 0.45, 0.22)
const OLIVE_LEAF := Color(0.45, 0.52, 0.36)
const WATER := Color(0.22, 0.46, 0.60)
const MUD_WATER := Color(0.50, 0.43, 0.32)
const CLAY := Color(0.70, 0.40, 0.26)
const SOOT := Color(0.22, 0.20, 0.19)
const WOOL := Color(0.93, 0.91, 0.86)
const CLOTHS := [Color(0.72, 0.22, 0.16), Color(0.20, 0.36, 0.58), Color(0.86, 0.62, 0.18), Color(0.36, 0.50, 0.30), Color(0.55, 0.26, 0.48)]
## Насколько темнее низ стен: намёк на тень у земли.
const FOOT_SHADE := 0.80
## Фундамент уходит под землю — на склоне постройка не «висит».
const FOUNDATION := 0.9
const HOUSE_LEVELS := 6


## The 3D map turns this on: trees inside buildings are grown by view/flora.gd.
static var living_trees := false


## Расписные поверхности построек (набор «единый стиль», картинки руководителя от
## 2026-12-10): какая краска какой картинкой покрыта. Номер картинки — место в SKINS + 1,
## 0 — без картинки. Второе число — сколько раз картинка ложится на клетку.
const SKINS := ["masonry", "limewash", "roof", "planks", "reed", "wool", "ploughed", "barley", "wheat"]
const SKIN_REPEAT := [0.9, 0.6, 0.5, 1.6, 1.5, 1.3, 0.5, 0.6, 0.6]
const SKIN_ART := "res://assets/buildings/skins/%s.png"
const SKIN_SIZE := 512
static var _skin_art: Texture2DArray


## Картинки поверхностей одной стопкой. Каждая приведена к среднему серому: цвет
## постройке даёт её краска, картинка — только рисунок (камни, швы, волокна).
static func skins() -> Texture2DArray:
	if _skin_art != null:
		return _skin_art
	var layers: Array[Image] = []
	for name: String in SKINS:
		var img: Image = null
		var path := SKIN_ART % name
		if ResourceLoader.exists(path):
			img = (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGB8)
			img.resize(SKIN_SIZE, SKIN_SIZE, Image.INTERPOLATE_LANCZOS)
			var one := img.duplicate() as Image
			one.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			var mean := one.get_pixel(0, 0)
			var data := img.get_data()
			var gain := [0.5 / maxf(mean.r, 0.02), 0.5 / maxf(mean.g, 0.02), 0.5 / maxf(mean.b, 0.02)]
			for i in data.size():
				data[i] = clampi(int(data[i] * gain[i % 3]), 0, 255)
			img.set_data(SKIN_SIZE, SKIN_SIZE, false, Image.FORMAT_RGB8, data)
		else:
			img = Image.create(SKIN_SIZE, SKIN_SIZE, false, Image.FORMAT_RGB8)
			img.fill(Color(0.5, 0.5, 0.5))
		img.generate_mipmaps()
		layers.append(img)
	_skin_art = Texture2DArray.new()
	_skin_art.create_from_images(layers)
	return _skin_art


const SKIN_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
" + Env.CLOUD_GLSL + "
uniform sampler2DArray art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone = vec3(0.68, 0.67, 0.64);
uniform float strength = 1.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 col = COLOR.rgb * tone;
	if (UV.x > 0.5) {
		// Картинка ложится по трём сторонам света — развёртка телам не нужна.
		vec3 w = pow(abs(normalize(wn)), vec3(4.0));
		w /= w.x + w.y + w.z;
		float layer = UV.x - 1.0;
		vec3 paint = texture(art, vec3(wp.z * UV.y, -wp.y * UV.y, layer)).rgb * w.x
			+ texture(art, vec3(wp.xz * UV.y, layer)).rgb * w.y
			+ texture(art, vec3(wp.x * UV.y, -wp.y * UV.y, layer)).rgb * w.z;
		col *= mix(vec3(1.0), paint * 2.0, strength);
	}
	// Под облаком постройка темнеет вместе с землёй вокруг.
	ALBEDO = col * eretz_cloud_shade(wp.xz, 0.62);
	ROUGHNESS = 1.0;
}
"


## Общий материал построек: краска вершин, тон из view/look.gd и расписные картинки.
static func material(tone: Color) -> ShaderMaterial:
	Env.share()
	var shader := Shader.new()
	shader.code = SKIN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("art", skins())
	mat.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	return mat


## Набор тел одной постройки: копит вершины, потом отдаёт готовую сетку.
class Kit:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var skin_uv := PackedVector2Array()
	var order := PackedInt32Array()
	## Покрывать ли грани расписными картинками (у фигурок людей и знаков — нет).
	var painted := true

	static var _skin_of := {}

	## Какой картинкой покрыта грань этого цвета: ближайшая из известных красок (краска
	## бывает притемнена). Крыша на стене — обмазка, стена сверху — кровля.
	static func skin(col: Color, n: Vector3) -> int:
		var found: int = _skin_of.get(col, -1)
		if found < 0:
			var table := [[STONE, 1], [DARK_STONE, 1], [PLASTER, 2], [CREAM, 2], [MUD, 2], [ROOF, 3], [WOOD, 4], [DOOR, 4], [REED, 5], [SOIL, 7], [CROP, 8], [WHEAT, 9]]
			for cloth: Color in CLOTHS:
				table.append([cloth, 6])
			found = 0
			var best := 0.05
			for row: Array in table:
				for dim: float in [1.0, 0.9, 0.8, 0.75]:
					var paint: Color = row[0] * dim
					var far := Vector3(col.r - paint.r, col.g - paint.g, col.b - paint.b).length() + (1.0 - dim) * 0.1
					if far < best:
						best = far
						found = row[1]
			_skin_of[col] = found
		if found == 3 and n.y < 0.5:
			return 2
		if (found == 1 or found == 2) and n.y > 0.7:
			return 3
		return found

	## Четырёхугольник с нормалью n наружу.
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, low := 0.0) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:
			var keep := b
			b = d
			d = keep
		var at := verts.size()
		var kind := skin(col, n) if painted else 0
		var mark := Vector2(kind, SKIN_REPEAT[kind - 1] if kind > 0 else 1.0)
		for p: Vector3 in [a, b, c, d]:
			verts.append(p)
			normals.append(n)
			skin_uv.append(mark)
			colors.append(col * (FOOT_SHADE if p.y <= low + 0.001 else 1.0) if low > -90.0 else col)
		order.append_array([at, at + 1, at + 2, at, at + 2, at + 3])

	## Коробка: c — середина низа, s — размеры, turn — поворот вокруг вертикали.
	func box(c: Vector3, s: Vector3, col: Color, turn := 0.0, shade := true) -> void:
		var b := Basis(Vector3.UP, turn)
		var axes := [b.x * s.x * 0.5, Vector3.UP * s.y * 0.5, b.z * s.z * 0.5]
		var mid := c + Vector3.UP * s.y * 0.5
		for k in 3:
			var u: Vector3 = axes[(k + 1) % 3]
			var v: Vector3 = axes[(k + 2) % 3]
			for sg in [-1.0, 1.0]:
				var f: Vector3 = mid + axes[k] * sg
				quad(f - u - v, f + u - v, f + u + v, f - u + v, (axes[k] * sg).normalized(), col, c.y if shade and s.y > 0.12 and k != 1 else -100.0)

	## Цилиндр или усечённый конус: c — середина низа.
	func tube(c: Vector3, r: float, h: float, col: Color, r_top := -1.0, sides := 12, shade := true) -> void:
		if r_top < 0.0:
			r_top = r
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n := (d0 + d1).normalized()
			quad(c + d0 * r, c + d1 * r, c + d1 * r_top + Vector3.UP * h, c + d0 * r_top + Vector3.UP * h, (n + Vector3.UP * (r - r_top) / maxf(h, 0.01)).normalized(), col, c.y if shade else -100.0)
			if r_top > 0.001:
				var top := c + Vector3.UP * h
				quad(top, top + d0 * r_top, top + d1 * r_top, top, Vector3.UP, col, -100.0)

	## Шар или купол (half — только верхняя половина): c — середина.
	func ball(c: Vector3, r: float, col: Color, half := false, squash := 1.0, sides := 10) -> void:
		var bands := 3 if half else 5
		for j in bands:
			var from := 0.0 if half else -PI * 0.5
			var p0 := from + (PI * 0.5 - from) * j / bands
			var p1 := from + (PI * 0.5 - from) * (j + 1) / bands
			for i in sides:
				var a0 := TAU * i / sides
				var a1 := TAU * (i + 1) / sides
				var pts := []
				for pa: Array in [[a0, p0], [a1, p0], [a1, p1], [a0, p1]]:
					pts.append(Vector3(cos(pa[0]) * cos(pa[1]), sin(pa[1]) * squash, sin(pa[0]) * cos(pa[1])) * r)
				var n: Vector3 = (pts[0] + pts[1] + pts[2] + pts[3]).normalized()
				# Низ шара темнее, верх светлее — объём без лишних вершин.
				quad(c + pts[0], c + pts[1], c + pts[2], c + pts[3], n, col * (0.80 + 0.20 * (float(j) + 1.0) / bands), -100.0)

	## Двускатный навес или шатёр: c — середина низа, конёк вдоль x.
	func tent(c: Vector3, s: Vector3, col: Color, turn := 0.0) -> void:
		var b := Basis(Vector3.UP, turn)
		var x := b.x * s.x * 0.5
		var z := b.z * s.z * 0.5
		var up := Vector3.UP * s.y
		for sg in [-1.0, 1.0]:
			quad(c - x + z * sg, c + x + z * sg, c + x + up, c - x + up, (z.normalized() * sg * s.y + Vector3.UP * s.z * 0.5).normalized(), col, c.y)
			quad(c + x * sg - z, c + x * sg + z, c + x * sg + up, c + x * sg + up, x.normalized() * sg, col * 0.9, c.y)

	## Тонкое полотно (навес, ткань), видно с обеих сторон.
	func sheet(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		var n := (b - a).cross(c - a).normalized()
		if n.y < 0.0:
			n = -n
		quad(a, b, c, d, n, col, -100.0)
		quad(a, b, c, d, -n, col * 0.75, -100.0)

	## Вода постройки: [вид ("disc", "rect", "spring"), место, размер, цвет] — её
	## рисует view/water3d.gd.
	var pools := []
	## Living trees of the building: [species, place, height, seed] - grown by view/flora.gd.
	var plants := []

	func pool(kind: String, at: Vector3, half: Vector2, tint: Color) -> void:
		pools.append([kind, at, half, tint])

	## Каменная чаша: стенка от земли до высоты top, внутри — колодец до дна floor.
	func basin(c: Vector3, r_out: float, r_in: float, top: float, floor_y: float, col: Color, inner: Color, sides := 12) -> void:
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n := (d0 + d1).normalized()
			var up := Vector3.UP * top
			var low := Vector3.UP * floor_y
			quad(c + d0 * r_out - Vector3.UP * 0.3, c + d1 * r_out - Vector3.UP * 0.3, c + d1 * r_out + up, c + d0 * r_out + up, n, col, c.y)
			quad(c + d0 * r_in + up, c + d1 * r_in + up, c + d1 * r_out + up, c + d0 * r_out + up, Vector3.UP, col, -100.0)
			quad(c + d0 * r_in + low, c + d1 * r_in + low, c + d1 * r_in + up, c + d0 * r_in + up, -n, inner * 0.8, -100.0)
			quad(c + low, c + d0 * r_in + low, c + d1 * r_in + low, c + low, Vector3.UP, inner, -100.0)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = skin_uv
		arrays[Mesh.ARRAY_INDEX] = order
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m


## Умеет ли набор собрать постройку этого вида.
static func knows(type: String) -> bool:
	return type in ["house", "plot"] or RECIPES.has(type)


## Сетка постройки. type — вид из data/balance.gd, "house" (жильё, level 1…6) или
## "plot" (пустой участок); size — сторона участка; pick — число для разнообразия;
## grow — 0…1: насколько выросло посеянное или сколько воды в хранилище.
static func build(type: String, size: int, pick: int = 0, level: int = 1, grow: float = 1.0) -> ArrayMesh:
	return parts(type, size, pick, level, grow).mesh()


static func parts(type: String, size: int, pick: int = 0, level: int = 1, grow: float = 1.0) -> Kit:
	var k := Kit.new()
	var s := float(size)
	match type:
		"plot": _plot(k)
		"house": _house(k, level, pick)
		_:
			match RECIPES.get(type, ""):
				"crop": _crop(k, s, type, grow, pick)
				"orchard": _orchard(k, s, type, pick)
				"pasture": _pasture(k, s, pick)
				"garden": _garden(k, pick)
				"shop": _shop(k, type, pick)
				"works": _works(k, s, type, pick)
				"store": _store(k, s, type, pick)
				"water": _water(k, s, type, grow)
				"civic": _civic(k, s, type, pick)
				"landmark": _landmark(k, type)
	return k


## Какой заготовкой собирается каждый вид постройки.
const RECIPES := {
	"field": "crop", "lentil_field": "crop",
	"fig_orchard": "orchard", "olive_grove": "orchard", "vineyard": "orchard",
	"pasture": "pasture", "garden": "garden",
	"pottery": "shop", "oil_press": "shop", "spinnery": "shop", "weaver": "shop", "smithy": "shop",
	"quern": "shop", "bakery": "shop", "woodcutter": "shop", "scribe_house": "shop",
	"healer_house": "shop", "tax_house": "shop", "guard_post": "shop",
	"clay_pit": "works", "quarry": "works", "brickyard": "works", "winery": "works", "lime_kiln": "works",
	"warehouse": "store", "granary": "store", "caravan_yard": "store", "market": "store",
	"well": "water", "pool": "water", "cistern": "water", "flood_store": "water", "source": "water",
	"altar": "civic", "court": "civic",
	"zion_fort": "landmark", "spring_tower": "landmark", "city_wall": "landmark",
}


## Белёный дом: коробка на каменном фундаменте, плоская крыша с парапетом, дверь, окна.
static func _block(k: Kit, c: Vector3, s: Vector3, wall: Color, turn := 0.0, door := true) -> void:
	var b := Basis(Vector3.UP, turn)
	k.box(c - Vector3.UP * FOUNDATION, Vector3(s.x + 0.04, FOUNDATION + 0.05, s.z + 0.04), STONE, turn, false)
	k.box(c, s, wall, turn)
	# Крыша чуть ниже верха стен — получается парапет.
	k.box(c + Vector3.UP * (s.y - 0.05), Vector3(s.x - 0.08, 0.012, s.z - 0.08), ROOF, turn, false)
	if door:
		k.box(c + b.z * (s.z * 0.5 + 0.004) + b.x * s.x * 0.12, Vector3(0.10, minf(0.20, s.y * 0.6), 0.012), DOOR, turn, false)
	for side in [-1.0, 1.0]:
		k.box(c + b.x * (s.x * 0.5 + 0.004) + b.z * s.z * 0.22 * side + Vector3.UP * s.y * 0.52, Vector3(0.012, 0.07, 0.06), DOOR, turn, false)


static func _plot(k: Kit) -> void:
	# Пустой участок: колышки по углам и верёвка-граница.
	for x in [-0.4, 0.4]:
		for z in [-0.4, 0.4]:
			k.box(Vector3(x, 0, z), Vector3(0.04, 0.16, 0.04), WOOD)
	for z in [-0.4, 0.4]:
		k.box(Vector3(0, 0.11, z), Vector3(0.8, 0.012, 0.012), REED, 0.0, false)
		k.box(Vector3(z, 0.11, 0), Vector3(0.012, 0.012, 0.8), REED, 0.0, false)


static func _house(k: Kit, level: int, pick: int) -> void:
	var turn := 0.0 if pick % 2 == 0 else PI * 0.5
	var cloth: Color = CLOTHS[pick % CLOTHS.size()]
	match clampi(level, 1, HOUSE_LEVELS):
		1:
			# Шатёр кочевника из тёмной козьей шерсти.
			k.tent(Vector3.ZERO, Vector3(0.66, 0.34, 0.56), Color(0.36, 0.28, 0.22), turn)
			k.box(Vector3(0.30, 0, 0.30), Vector3(0.10, 0.03, 0.10), DARK_STONE)
		2:
			# Хижина из сырцового кирпича под тростниковой крышей.
			k.box(Vector3(0, -FOUNDATION, 0), Vector3(0.60, FOUNDATION + 0.04, 0.52), STONE, turn, false)
			k.box(Vector3.ZERO, Vector3(0.56, 0.32, 0.48), MUD, turn)
			k.box(Vector3(0, 0.32, 0), Vector3(0.64, 0.04, 0.56), REED, turn, false)
			k.box(Basis(Vector3.UP, turn) * Vector3(0.1, 0, 0.244), Vector3(0.10, 0.18, 0.012), DOOR, turn, false)
		3:
			_block(k, Vector3.ZERO, Vector3(0.66, 0.40, 0.58), CREAM, turn)
		4:
			# Дом с двориком за низкой стеной.
			var b := Basis(Vector3.UP, turn)
			_block(k, b * Vector3(-0.10, 0, -0.08), Vector3(0.58, 0.42, 0.54), PLASTER, turn)
			k.box(b * Vector3(0.36, 0, 0.10), Vector3(0.04, 0.16, 0.56), CREAM, turn)
			k.box(b * Vector3(0.10, 0, 0.38), Vector3(0.52, 0.16, 0.04), CREAM, turn)
		5:
			# Двухэтажный дом: верхняя комната на половине крыши и навес.
			var b := Basis(Vector3.UP, turn)
			_block(k, Vector3.ZERO, Vector3(0.76, 0.42, 0.64), PLASTER, turn)
			_block(k, b * Vector3(-0.17, 0.42, -0.06), Vector3(0.40, 0.30, 0.48), PLASTER, turn, false)
			var a := b * Vector3(0.05, 0.66, -0.26)
			k.sheet(a, a + b.x * 0.30, a + b.x * 0.30 + b.z * 0.50 - Vector3.UP * 0.06, a + b.z * 0.50 - Vector3.UP * 0.06, cloth)
			for z in [-0.24, 0.22]:
				k.box(b * Vector3(0.33, 0.37, z), Vector3(0.02, 0.24, 0.02), WOOD, turn, false)
		_:
			# Дом знати: два этажа, двор со стеной, лестница, дерево во дворе.
			var b := Basis(Vector3.UP, turn)
			_block(k, b * Vector3(-0.12, 0, -0.10), Vector3(0.66, 0.46, 0.66), PLASTER, turn)
			_block(k, b * Vector3(-0.12, 0.46, -0.22), Vector3(0.66, 0.32, 0.40), PLASTER, turn, false)
			k.box(b * Vector3(0.42, 0, 0.0), Vector3(0.04, 0.22, 0.90), PLASTER, turn)
			k.box(b * Vector3(0.0, 0, 0.44), Vector3(0.88, 0.22, 0.04), PLASTER, turn)
			for i in 4:
				k.box(b * Vector3(0.27, 0, -0.34 + i * 0.08), Vector3(0.10, 0.10 * (i + 1), 0.08), CREAM, turn, false)
			k.tube(b * Vector3(0.28, 0, 0.30), 0.02, 0.2, WOOD, 0.015, 6)
			k.ball(b * Vector3(0.28, 0.27, 0.30), 0.13, OLIVE_LEAF, false, 0.8, 8)
			var a := b * Vector3(-0.40, 0.80, 0.0)
			k.sheet(a, a + b.x * 0.56, a + b.x * 0.56 + b.z * 0.24 - Vector3.UP * 0.05, a + b.z * 0.24 - Vector3.UP * 0.05, cloth)


static func _crop(k: Kit, s: float, type: String, grow: float, pick: int) -> void:
	# Пашня: тёмная земля и ряды; ростки зелёные, спелый хлеб золотой.
	k.box(Vector3(0, -0.2, 0), Vector3(s - 0.08, 0.215, s - 0.08), SOIL, 0.0, false)
	var rows := int(s * 5.0)
	var ripe := CROP.lerp(WHEAT if type == "field" else Color(0.50, 0.58, 0.26), smoothstep(0.55, 1.0, grow))
	for i in rows:
		var x := -s * 0.5 + 0.14 + (s - 0.28) * i / (rows - 1)
		if grow <= 0.02:
			k.box(Vector3(x, 0.015, 0), Vector3(0.05, 0.012, s - 0.2), SOIL * 0.85, 0.0, false)
		else:
			k.box(Vector3(x, 0.015, 0), Vector3(0.09, 0.03 + 0.11 * grow + 0.01 * ((i + pick) % 3), s - 0.2), ripe * (0.92 + 0.05 * ((i * 7 + pick) % 4)), 0.0, false)


static func _tree(k: Kit, at: Vector3, r: float, leaf: Color, pick: int, species := "olive") -> void:
	if living_trees:
		k.plants.append([species, at, r * 3.1, pick])
		return
	k.tube(at, r * 0.16, r * 1.0, WOOD, r * 0.11, 6)
	k.ball(at + Vector3(0, r * 1.45, 0), r, leaf * (0.92 + 0.04 * (pick % 5)), false, 0.78, 8)
	k.ball(at + Vector3(r * 0.5, r * 1.25, r * 0.3), r * 0.62, leaf * 0.95, false, 0.8, 7)


static func _orchard(k: Kit, s: float, type: String, pick: int) -> void:
	k.box(Vector3(0, -0.2, 0), Vector3(s - 0.06, 0.21, s - 0.06), Color(0.66, 0.55, 0.38), 0.0, false)
	# Низкая каменная ограда с проходом.
	for side in [-1.0, 1.0]:
		k.box(Vector3(0, 0, side * (s * 0.5 - 0.06)), Vector3(s - 0.5 if side > 0 else s - 0.08, 0.10, 0.06), STONE)
		k.box(Vector3(side * (s * 0.5 - 0.06), 0, 0), Vector3(0.06, 0.10, s - 0.08), STONE)
	if type == "vineyard":
		var rows := int(s * 2.5)
		for i in rows:
			var x := -s * 0.5 + 0.3 + (s - 0.6) * i / (rows - 1)
			k.box(Vector3(x, 0.08, 0), Vector3(0.12, 0.13, s - 0.5), LEAF * (0.95 + 0.05 * (i % 3)), 0.0, false)
			for z in [-s * 0.5 + 0.28, 0.0, s * 0.5 - 0.28]:
				k.box(Vector3(x, 0, z), Vector3(0.025, 0.24, 0.025), WOOD, 0.0, false)
		return
	var n := int(s)
	for j in n:
		for i in n:
			var jitter := Vector3(((pick >> (i + j)) % 5 - 2) * 0.04, 0, ((pick >> (i * 2 + j)) % 5 - 2) * 0.04)
			var at := Vector3((i + 0.5) * s / n - s * 0.5, 0, (j + 0.5) * s / n - s * 0.5) * 0.86 + jitter
			_tree(k, at, 0.24 if type == "olive_grove" else 0.20, OLIVE_LEAF if type == "olive_grove" else LEAF, pick + i * 3 + j, "olive" if type == "olive_grove" else "fig")


static func _pasture(k: Kit, s: float, pick: int) -> void:
	# Загон: жерди на столбиках и овцы.
	var posts := int(s * 2.0)
	for side in [-1.0, 1.0]:
		for i in posts + 1:
			var t := -s * 0.5 + 0.1 + (s - 0.2) * i / posts
			k.box(Vector3(t, 0, side * (s * 0.5 - 0.1)), Vector3(0.035, 0.17, 0.035), WOOD)
			k.box(Vector3(side * (s * 0.5 - 0.1), 0, t), Vector3(0.035, 0.17, 0.035), WOOD)
		k.box(Vector3(0, 0.12, side * (s * 0.5 - 0.1)), Vector3(s - 0.2, 0.02, 0.02), WOOD, 0.0, false)
		k.box(Vector3(side * (s * 0.5 - 0.1), 0.12, 0), Vector3(0.02, 0.02, s - 0.2), WOOD, 0.0, false)
	for i in 6:
		var at := Vector3(((pick >> i) % 9 - 4) * s * 0.09, 0.05, ((pick >> (i + 4)) % 9 - 4) * s * 0.09)
		k.ball(at + Vector3(0, 0.05, 0), 0.085, WOOL if i % 5 != 0 else Color(0.35, 0.30, 0.27), false, 0.75, 7)
		k.box(at + Vector3(0.09, 0.03, 0), Vector3(0.05, 0.05, 0.045), Color(0.30, 0.26, 0.23), 0.0, false)
	k.box(Vector3(s * 0.28, 0, -s * 0.3), Vector3(0.5, 0.07, 0.16), DARK_STONE)


static func _garden(k: Kit, pick: int) -> void:
	for side in [-1.0, 1.0]:
		k.box(Vector3(0, 0, side * 0.44), Vector3(0.92, 0.08, 0.05), STONE)
		k.box(Vector3(side * 0.44, 0, 0), Vector3(0.05, 0.08, 0.92), STONE)
	_tree(k, Vector3(-0.12, 0, -0.10), 0.20, LEAF, pick, "pomegranate")
	k.ball(Vector3(0.22, 0.06, 0.20), 0.11, Color(0.42, 0.55, 0.26), true, 1.0, 8)
	k.ball(Vector3(-0.24, 0.05, 0.26), 0.08, Color(0.62, 0.36, 0.52), true, 1.0, 7)
	k.ball(Vector3(0.26, 0.05, -0.24), 0.08, Color(0.86, 0.72, 0.24), true, 1.0, 7)


## Мастерская или служба на одной клетке: дом и примета ремесла рядом.
static func _shop(k: Kit, type: String, pick: int) -> void:
	var wall := PLASTER if type in ["scribe_house", "healer_house", "tax_house"] else CREAM
	match type:
		"guard_post":
			# Сторожевая башня с зубцами.
			k.box(Vector3(0, -FOUNDATION, 0), Vector3(0.50, FOUNDATION + 0.04, 0.50), DARK_STONE, 0.0, false)
			k.box(Vector3.ZERO, Vector3(0.46, 0.95, 0.46), STONE)
			k.box(Vector3(0, 0.95, 0), Vector3(0.54, 0.05, 0.54), STONE, 0.0, false)
			for x in [-0.22, 0.0, 0.22]:
				for z in [-0.22, 0.0, 0.22]:
					if x != 0.0 or z != 0.0:
						k.box(Vector3(x, 1.0, z), Vector3(0.10, 0.09, 0.10), STONE, 0.0, false)
			k.box(Vector3(0.08, 0, 0.234), Vector3(0.10, 0.20, 0.012), DOOR, 0.0, false)
			return
		"woodcutter":
			_block(k, Vector3(-0.12, 0, -0.12), Vector3(0.50, 0.34, 0.46), MUD)
			for i in 3:
				k.box(Vector3(0.14, 0.0 if i < 2 else 0.07, 0.30 + (i % 2) * 0.08 + (0.04 if i == 2 else 0.0)), Vector3(0.50, 0.07, 0.07), WOOD * (0.9 + 0.1 * i), 0.0, false)
			return
	_block(k, Vector3(-0.10, 0, -0.10), Vector3(0.58, 0.38, 0.54), wall)
	match type:
		"bakery":
			k.ball(Vector3(0.30, 0.0, 0.26), 0.16, CLAY, true, 1.0, 9)
			k.box(Vector3(0.30, 0, 0.415), Vector3(0.08, 0.07, 0.012), SOOT, 0.0, false)
		"pottery":
			k.tube(Vector3(0.30, 0, 0.20), 0.15, 0.20, CLAY, 0.10, 9)
			for i in 3:
				k.tube(Vector3(0.02 + i * 0.11, 0, 0.36), 0.035, 0.10, CLAY * (0.95 + 0.05 * i), 0.02, 7)
		"oil_press":
			k.tube(Vector3(0.26, 0, 0.26), 0.15, 0.10, DARK_STONE, -1.0, 10)
			k.tube(Vector3(0.26, 0.10, 0.26), 0.10, 0.08, STONE, -1.0, 10)
			k.box(Vector3(0.20, 0.20, 0.26), Vector3(0.50, 0.035, 0.035), WOOD, 0.3, false)
		"quern":
			k.tube(Vector3(0.28, 0, 0.26), 0.14, 0.07, DARK_STONE, -1.0, 12)
			k.tube(Vector3(0.28, 0.07, 0.26), 0.11, 0.06, STONE, -1.0, 12)
			k.box(Vector3(0.0, 0, 0.36), Vector3(0.14, 0.09, 0.10), WHEAT)
		"smithy":
			k.box(Vector3(0.28, 0, 0.20), Vector3(0.18, 0.16, 0.18), DARK_STONE)
			k.box(Vector3(0.28, 0.16, 0.20), Vector3(0.12, 0.012, 0.12), Color(0.95, 0.45, 0.12), 0.0, false)
			k.box(Vector3(-0.30, 0.38, -0.30), Vector3(0.10, 0.22, 0.10), SOOT, 0.0, false)
		"spinnery", "weaver":
			var cloth: Color = CLOTHS[(pick + (2 if type == "weaver" else 0)) % CLOTHS.size()]
			k.sheet(Vector3(0.19, 0.34, -0.36), Vector3(0.46, 0.26, -0.36), Vector3(0.46, 0.26, 0.20), Vector3(0.19, 0.34, 0.20), cloth)
			for z in [-0.34, 0.18]:
				k.box(Vector3(0.45, 0, z), Vector3(0.025, 0.26, 0.025), WOOD, 0.0, false)
			k.ball(Vector3(0.05, 0.05, 0.34), 0.07, WOOL, true, 1.0, 7)
			if type == "weaver":
				k.box(Vector3(0.30, 0, 0.36), Vector3(0.22, 0.20, 0.03), WOOD)
		"scribe_house":
			k.box(Vector3(0.28, 0, 0.26), Vector3(0.22, 0.10, 0.14), WOOD)
			k.box(Vector3(0.28, 0.10, 0.26), Vector3(0.16, 0.012, 0.10), PLASTER, 0.0, false)
		"healer_house":
			for i in 3:
				k.ball(Vector3(0.26, 0.04, 0.02 + i * 0.16), 0.07, Color(0.38, 0.56, 0.30) * (0.9 + 0.1 * i), true, 1.0, 7)
		"tax_house":
			k.box(Vector3(0.28, 0, 0.24), Vector3(0.16, 0.12, 0.12), WOOD)
			k.box(Vector3(0.28, 0.12, 0.24), Vector3(0.10, 0.02, 0.07), Color(0.92, 0.74, 0.20), 0.0, false)


## Большие дворы на 2×2: карьер, яма с глиной, кирпичи, давильня, печь извести.
static func _works(k: Kit, s: float, type: String, pick: int) -> void:
	match type:
		"quarry", "clay_pit":
			var ground := Color(0.80, 0.76, 0.68) if type == "quarry" else Color(0.62, 0.42, 0.30)
			k.box(Vector3(0, -0.2, 0), Vector3(s - 0.1, 0.205, s - 0.1), ground * 0.8, 0.0, false)
			k.box(Vector3(-0.15, 0.0, -0.15), Vector3(s - 0.7, 0.012, s - 0.7), ground * 0.62, 0.0, false)
			for i in 7:
				var at := Vector3(((pick >> i) % 7 - 3) * 0.22, 0, ((pick >> (i + 3)) % 7 - 3) * 0.22)
				if type == "quarry":
					k.box(at, Vector3(0.22, 0.12 + 0.04 * (i % 3), 0.16), Color(0.86, 0.83, 0.76) * (0.9 + 0.04 * (i % 3)), i * 0.5)
				else:
					k.ball(at, 0.12, ground * (0.9 + 0.05 * (i % 3)), true, 0.7, 7)
			_block(k, Vector3(s * 0.5 - 0.36, 0, -s * 0.5 + 0.34), Vector3(0.46, 0.30, 0.42), MUD)
		"brickyard":
			_block(k, Vector3(-0.50, 0, -0.50), Vector3(0.62, 0.36, 0.56), MUD)
			for j in 4:
				for i in 6:
					k.box(Vector3(-0.70 + i * 0.16, 0, 0.10 + j * 0.18), Vector3(0.12, 0.05, 0.08), MUD * (0.92 + 0.06 * ((i + j) % 3)), 0.0, false)
			k.box(Vector3(0.55, 0, -0.45), Vector3(0.45, 0.30, 0.45), CLAY * 0.9)
		"winery":
			_block(k, Vector3(-0.42, 0, -0.42), Vector3(0.80, 0.42, 0.70), PLASTER)
			k.box(Vector3(0.40, 0, 0.36), Vector3(0.70, 0.14, 0.70), STONE)
			k.box(Vector3(0.40, 0.14, 0.36), Vector3(0.56, 0.012, 0.56), Color(0.42, 0.14, 0.24), 0.0, false)
			for i in 4:
				k.tube(Vector3(-0.72 + i * 0.16, 0, 0.44), 0.055, 0.16, CLAY, 0.03, 7)
		"lime_kiln":
			k.tube(Vector3(0.05, -0.3, 0.0), 0.62, 1.05, STONE, 0.44, 14)
			k.tube(Vector3(0.05, 0.75, 0.0), 0.36, 0.012, SOOT, -1.0, 12, false)
			k.box(Vector3(0.05, 0, 0.60), Vector3(0.22, 0.24, 0.06), SOOT, 0.0, false)
			for i in 5:
				k.box(Vector3(-0.72 + (i % 2) * 0.12, 0, -0.5 + i * 0.2), Vector3(0.18, 0.10, 0.14), PLASTER, i * 0.4)


## Склады и дворы: склад, амбар, караванный двор, рынок.
static func _store(k: Kit, s: float, type: String, pick: int) -> void:
	match type:
		"warehouse":
			_block(k, Vector3(-0.10, 0, -0.20), Vector3(1.56, 0.50, 1.10), CREAM)
			k.box(Vector3(-0.10, 0, 0.355), Vector3(0.36, 0.30, 0.012), DOOR, 0.0, false)
			for i in 5:
				k.tube(Vector3(-0.70 + i * 0.20, 0, 0.66), 0.07, 0.18, CLAY * (0.92 + 0.04 * (i % 3)), 0.04, 8)
			k.box(Vector3(0.62, 0, 0.66), Vector3(0.30, 0.16, 0.24), WOOD)
		"granary":
			# Круглые зернохранилища под куполами.
			for i in 4:
				var at := Vector3(-0.44 + (i % 2) * 0.88, 0, -0.44 + (i / 2) * 0.88)
				k.tube(at - Vector3(0, 0.3, 0), 0.36, 0.72, PLASTER, 0.34, 12)
				k.ball(at + Vector3(0, 0.42, 0), 0.34, CREAM, true, 0.75, 12)
			k.box(Vector3(0, 0, 0), Vector3(0.20, 0.24, 0.20), WHEAT)
		"caravan_yard":
			# Двор за стеной с воротами, комнаты вдоль стен, колодец.
			for side in [-1.0, 1.0]:
				k.box(Vector3(side * (s * 0.5 - 0.08), -0.3, 0), Vector3(0.10, 0.74, s - 0.06), CREAM)
				if side < 0:
					k.box(Vector3(0, -0.3, side * (s * 0.5 - 0.08)), Vector3(s - 0.06, 0.74, 0.10), CREAM)
			for side in [-1.0, 1.0]:
				k.box(Vector3(side * (s * 0.25 + 0.2), -0.3, s * 0.5 - 0.08), Vector3(s * 0.5 - 0.46, 0.74, 0.10), CREAM)
			_block(k, Vector3(-s * 0.5 + 0.50, 0, -0.30), Vector3(0.66, 0.44, 1.90), PLASTER, 0.0, false)
			_block(k, Vector3(0.36, 0, -s * 0.5 + 0.50), Vector3(1.80, 0.44, 0.66), PLASTER, 0.0, false)
			k.tube(Vector3(0.45, 0, 0.45), 0.16, 0.12, STONE, -1.0, 10)
			var cloth: Color = CLOTHS[pick % CLOTHS.size()]
			k.sheet(Vector3(0.75, 0.40, 0.0), Vector3(1.30, 0.34, 0.0), Vector3(1.30, 0.34, 0.9), Vector3(0.75, 0.40, 0.9), cloth)
		"market":
			# Торговые ряды под цветными навесами.
			k.box(Vector3(0, -0.2, 0), Vector3(s - 0.1, 0.205, s - 0.1), Color(0.78, 0.72, 0.60), 0.0, false)
			for i in 4:
				var at := Vector3(-0.48 + (i % 2) * 0.96, 0, -0.48 + (i / 2) * 0.96)
				var cloth: Color = CLOTHS[(pick + i) % CLOTHS.size()]
				k.box(at, Vector3(0.56, 0.12, 0.36), WOOD)
				for x in [-0.30, 0.30]:
					for z in [-0.24, 0.24]:
						k.box(at + Vector3(x, 0, z), Vector3(0.03, 0.34 if z < 0 else 0.26, 0.03), WOOD, 0.0, false)
				k.sheet(at + Vector3(-0.34, 0.35, -0.27), at + Vector3(0.34, 0.35, -0.27), at + Vector3(0.34, 0.26, 0.27), at + Vector3(-0.34, 0.26, 0.27), cloth)
				for j in 3:
					k.ball(at + Vector3(-0.16 + j * 0.16, 0.12, 0.0), 0.05, [CLAY, WHEAT, Color(0.5, 0.2, 0.3)][(i + j) % 3], true, 1.0, 6)


## Вода: колодец, водоём, цистерна, запруда паводка, источник. full — сколько воды.
static func _water(k: Kit, s: float, type: String, full: float) -> void:
	# Поверхность воды рисует view/water3d.gd (она живая), здесь — камень и место
	# воды: чем полнее хранилище, тем выше уровень.
	match type:
		"well":
			k.basin(Vector3.ZERO, 0.22, 0.16, 0.15, 0.02, STONE, SOOT, 12)
			if full > 0.02:
				k.pool("disc", Vector3(0, 0.07, 0), Vector2(0.158, 0), WATER * 0.72)
			for x in [-0.24, 0.24]:
				k.box(Vector3(x, 0, 0), Vector3(0.035, 0.42, 0.035), WOOD, 0.0, false)
			k.box(Vector3(0, 0.40, 0), Vector3(0.56, 0.035, 0.035), WOOD, 0.0, false)
		"cistern":
			k.basin(Vector3.ZERO, 0.40, 0.33, 0.19, 0.02, PLASTER, Color(0.50, 0.46, 0.40), 14)
			if full > 0.02:
				k.pool("disc", Vector3(0, lerpf(0.04, 0.17, full), 0), Vector2(0.326, 0), WATER * 0.82)
		"pool", "flood_store":
			var wall := PLASTER if type == "pool" else STONE
			for side in [-1.0, 1.0]:
				k.box(Vector3(0, -0.3, side * (s * 0.5 - 0.12)), Vector3(s - 0.12, 0.46, 0.12), wall)
				k.box(Vector3(side * (s * 0.5 - 0.12), -0.3, 0), Vector3(0.12, 0.46, s - 0.12), wall)
			k.box(Vector3(0, -0.2, 0), Vector3(s - 0.3, 0.215, s - 0.3), Color(0.56, 0.50, 0.42), 0.0, false)
			if full > 0.02:
				k.pool("rect", Vector3(0, lerpf(0.03, 0.135, full), 0), Vector2(s * 0.5 - 0.17, s * 0.5 - 0.17), WATER if type == "pool" else MUD_WATER)
			if type == "pool":
				for i in 3:
					k.box(Vector3(s * 0.5 - 0.2, 0, -0.3 + i * 0.1), Vector3(0.22, 0.04 * (3 - i), 0.10), STONE, 0.0, false)
		"source":
			# Источник: каменная чаша, в которой бьёт вода, навес и кувшины водоносов.
			k.basin(Vector3(-0.30, 0, -0.25), 0.50, 0.41, 0.15, 0.02, STONE, Color(0.44, 0.42, 0.38), 14)
			k.pool("spring", Vector3(-0.30, 0.115, -0.25), Vector2(0.405, 0), WATER * 1.12)
			_block(k, Vector3(0.52, 0, -0.50), Vector3(0.56, 0.36, 0.50), CREAM)
			for i in 5:
				k.tube(Vector3(0.20 + i * 0.14, 0, 0.50), 0.05, 0.14, CLAY * (0.9 + 0.05 * (i % 3)), 0.025, 7)
			k.sheet(Vector3(-0.85, 0.44, 0.30), Vector3(-0.05, 0.44, 0.30), Vector3(-0.05, 0.36, 0.85), Vector3(-0.85, 0.36, 0.85), CLOTHS[1])
			for x in [-0.84, -0.06]:
				for z in [0.31, 0.84]:
					k.box(Vector3(x, 0, z), Vector3(0.03, 0.44 if z < 0.5 else 0.36, 0.03), WOOD, 0.0, false)


static func _civic(k: Kit, s: float, type: String, pick: int) -> void:
	if type == "altar":
		# Жертвенник из нетёсаных камней с четырьмя рогами и ступенями.
		k.box(Vector3(0, -0.2, 0), Vector3(0.86, 0.26, 0.86), STONE)
		k.box(Vector3(0, 0.06, 0), Vector3(0.56, 0.30, 0.56), Color(0.84, 0.80, 0.72))
		for x in [-0.24, 0.24]:
			for z in [-0.24, 0.24]:
				k.box(Vector3(x, 0.36, z), Vector3(0.08, 0.08, 0.08), Color(0.84, 0.80, 0.72), 0.0, false)
		k.box(Vector3(0, 0.36, 0), Vector3(0.24, 0.02, 0.24), SOOT, 0.0, false)
		return
	# Суд у ворот: зал с колоннами и скамьи старейшин.
	_block(k, Vector3(0, 0, -0.30), Vector3(1.64, 0.56, 1.00), PLASTER, 0.0, false)
	k.box(Vector3(0, 0, 0.52), Vector3(1.70, 0.06, 0.70), STONE, 0.0, false)
	for i in 5:
		k.tube(Vector3(-0.72 + i * 0.36, 0.06, 0.78), 0.05, 0.50, PLASTER, 0.045, 8)
	k.box(Vector3(0, 0.56, 0.52), Vector3(1.70, 0.05, 0.70), ROOF, 0.0, false)
	for x in [-0.5, 0.5]:
		k.box(Vector3(x, 0.06, 0.40), Vector3(0.50, 0.07, 0.12), WOOD, 0.0, false)
	k.box(Vector3(0, 0.06, 0.205), Vector3(0.30, 0.34, 0.012), DOOR, 0.0, false)


## Памятные постройки карты Иерусалима (источники — missions/ierusalim/README.md).
## Ось x — на восток, к Кедрону; z — на юг. Часть кладки уходит ниже нуля: постройка
## стоит на склоне, и лишнее скрывает земля.
static func _landmark(k: Kit, type: String) -> void:
	var old := Color(0.70, 0.64, 0.53)
	var dark := Color(0.56, 0.51, 0.43)
	if type == "city_wall":
		# Звено древней городской стены: клетка стены из крупного камня с боевым ходом
		# и зубцами; соседние звенья смыкаются, на склоне стена идёт ступенями.
		k.box(Vector3(0, -1.6, 0), Vector3(1.0, 1.6, 1.0), dark, 0.0, false)
		k.box(Vector3(0, 0, 0), Vector3(1.0, 0.24, 1.0), old)
		k.box(Vector3(0, 0.24, 0), Vector3(0.96, 0.18, 0.96), dark)
		k.box(Vector3(0, 0.42, 0), Vector3(0.70, 0.012, 0.70), SOOT, 0.0, false)
		for a in [-0.36, 0.0, 0.36]:
			for b in [-0.42, 0.42]:
				k.box(Vector3(a, 0.42, b), Vector3(0.20, 0.10, 0.12), old, 0.0, false)
				k.box(Vector3(b, 0.42, a), Vector3(0.12, 0.10, 0.20), old, 0.0, false)
		return
	if type == "spring_tower":
		# Башня у родника: квадрат из огромных глыб, стены толщиной в комнату, внутри —
		# пещера родника; к городу вверх по склону идёт ход между двумя стенами.
		k.box(Vector3(0.25, -1.2, 0), Vector3(1.34, 1.2, 1.34), dark, 0.0, false)
		for i in 4:
			# Ряды глыб: каждый чуть уже нижнего.
			k.box(Vector3(0.25, i * 0.24, 0), Vector3(1.30 - i * 0.03, 0.24, 1.30 - i * 0.03), old if i % 2 == 0 else dark)
		k.box(Vector3(0.25, 0.96, 0), Vector3(0.62, 0.012, 0.62), SOOT, 0.0, false)
		for x in [-0.30, 0.0, 0.30, 0.60, 0.80]:
			for z in [-0.56, 0.56]:
				k.box(Vector3(x, 0.96, z), Vector3(0.14, 0.12, 0.10), old, 0.0, false)
		for z in [-0.30, 0.0, 0.30]:
			for x in [-0.31, 0.81]:
				k.box(Vector3(x, 0.96, z), Vector3(0.10, 0.12, 0.14), old, 0.0, false)
		# Укреплённый ход: две параллельные стены, между ними узкий проход.
		for z in [-0.26, 0.26]:
			k.box(Vector3(-0.70, -1.0, z), Vector3(0.60, 1.62, 0.22), old)
		k.box(Vector3(-0.70, 0, 0), Vector3(0.60, 0.02, 0.30), SOOT, 0.0, false)
		# Скальный водоём рядом с башней.
		k.box(Vector3(0.25, -0.3, 0.84), Vector3(0.90, 0.36, 0.28), dark, 0.0, false)
		k.pool("rect", Vector3(0.25, 0.065, 0.84), Vector2(0.38, 0.09), WATER)
		return
	# Крепость Сион. Ступенчатая каменная конструкция: подпорная «мантия» из рядов
	# камня сбегает по склону к Кедрону и расходится книзу.
	for i in 9:
		var x := 0.62 + i * 0.10
		var wide := 2.0 + i * 0.11
		k.box(Vector3(x, -0.30 * i - 2.4, 0), Vector3(0.12, 2.4, wide), old if i % 2 == 0 else dark)
	# Площадка крепости на подпорных террасах.
	k.box(Vector3(-0.47, -2.0, 0), Vector3(2.04, 2.0, 2.7), dark, 0.0, false)
	# Стены крепости: толстые, из крупного камня, с зубцами.
	for side in [-1.0, 1.0]:
		k.box(Vector3(-0.47, 0, side * 1.24), Vector3(2.04, 0.62, 0.22), old)
		k.box(Vector3(-0.47 + side * 0.91, 0, 0), Vector3(0.22, 0.62, 2.7), old)
		for j in 6:
			k.box(Vector3(-1.35 + j * 0.35, 0.62, side * 1.24), Vector3(0.16, 0.10, 0.22), old, 0.0, false)
		for j in 7:
			k.box(Vector3(-0.47 + side * 0.91, 0.62, -1.05 + j * 0.35), Vector3(0.22, 0.10, 0.16), old, 0.0, false)
	# Ворота с запада, со стороны гребня.
	k.box(Vector3(-1.495, 0, 0.30), Vector3(0.012, 0.40, 0.30), DOOR, 0.0, false)
	# Большое каменное здание над мантией — дом правителя.
	_block(k, Vector3(-0.30, 0, -0.25), Vector3(1.10, 0.70, 1.10), CREAM.darkened(0.08), 0.0, false)
	k.box(Vector3(-0.86, 0, -0.25), Vector3(0.012, 0.30, 0.16), DOOR, 0.0, false)
	# Угловая башня над Кедроном.
	k.box(Vector3(0.20, 0, 1.00), Vector3(0.62, 1.25, 0.62), old)
	k.box(Vector3(0.20, 1.25, 1.00), Vector3(0.50, 0.012, 0.50), SOOT, 0.0, false)
	for x in [-0.03, 0.20, 0.43]:
		for z in [0.76, 1.24]:
			k.box(Vector3(x, 1.25, z), Vector3(0.12, 0.10, 0.10), old, 0.0, false)
	for z in [0.88, 1.12]:
		for x in [-0.06, 0.46]:
			k.box(Vector3(x, 1.25, z), Vector3(0.10, 0.10, 0.12), old, 0.0, false)
	# Двор: цистерна и хозяйственная пристройка.
	k.tube(Vector3(-0.90, 0, 0.75), 0.16, 0.10, dark, -1.0, 10)
	_block(k, Vector3(0.10, 0, 0.20), Vector3(0.50, 0.36, 0.44), MUD, 0.0, false)


# --- Люди на улицах и мелочи ---

const SKIN := Color(0.78, 0.60, 0.46)
const DRESS := Color(0.72, 0.30, 0.26)
const TUNIC := Color(0.52, 0.42, 0.28)
const DONKEY := Color(0.50, 0.46, 0.42)


## Человек на улице (смотрит вдоль +z). kind: "water" — жительница с пустым кувшином,
## "water_full" — с полным, "goods" — носильщик с мешком, "service" — ходок службы
## в одежде цвета cloth, "donkey" — погонщик с ослом и бурдюками.
static func figure(kind: String, cloth: Color = TUNIC) -> Kit:
	var k := Kit.new()
	k.painted = false
	var body := DRESS if kind.begins_with("water") else (cloth if kind == "service" else TUNIC)
	var side := 0.0
	if kind == "donkey":
		side = -0.10
		k.box(Vector3(0.06, 0.09, 0.0), Vector3(0.09, 0.10, 0.26), DONKEY, 0.0, false)
		k.box(Vector3(0.06, 0.15, 0.16), Vector3(0.06, 0.08, 0.10), DONKEY * 0.9, 0.0, false)
		for x in [0.03, 0.09]:
			for z in [-0.10, 0.10]:
				k.box(Vector3(x, 0.0, z), Vector3(0.025, 0.09, 0.025), DONKEY * 0.8, 0.0, false)
		for x in [0.0, 0.12]:
			k.ball(Vector3(x, 0.14, -0.02), 0.05, Color(0.34, 0.25, 0.18), false, 1.1, 6)
	k.box(Vector3(side, 0.0, 0.0), Vector3(0.09, 0.21, 0.065), body, 0.0, false)
	k.ball(Vector3(side, 0.245, 0.0), 0.04, SKIN, false, 1.0, 7)
	match kind:
		"water", "water_full":
			k.tube(Vector3(side, 0.28, 0.0), 0.028, 0.06, CLAY if kind == "water" else WATER, 0.018, 7, false)
		"goods":
			k.ball(Vector3(side, 0.20, -0.05), 0.055, Color(0.88, 0.78, 0.46), false, 1.1, 6)
		"service":
			k.box(Vector3(side + 0.065, 0.0, 0.02), Vector3(0.012, 0.30, 0.012), WOOD, 0.0, false)
	return k


## Застава на дороге: два столба и красная перекладина.
static func roadblock() -> Kit:
	var k := Kit.new()
	for x in [-0.36, 0.36]:
		k.box(Vector3(x, 0.0, 0.0), Vector3(0.06, 0.30, 0.06), WOOD)
	k.box(Vector3(0.0, 0.20, 0.0), Vector3(0.78, 0.05, 0.04), Color(0.74, 0.20, 0.16), 0.0, false)
	return k


## Знак беды над домом: синий шар — жажда, рыжий — голод.
static func alarm(thirst: bool, hunger: bool) -> Kit:
	var k := Kit.new()
	k.painted = false
	if thirst:
		k.ball(Vector3(-0.10 if hunger else 0.0, 0.0, 0.0), 0.09, Color(0.20, 0.45, 0.95), false, 1.0, 8)
	if hunger:
		k.ball(Vector3(0.10 if thirst else 0.0, 0.0, 0.0), 0.09, Color(0.90, 0.38, 0.14), false, 1.0, 8)
	return k
