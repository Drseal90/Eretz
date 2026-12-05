extends RefCounted
## Состояние города: карта, дороги, жильё. Чистая логика без графики.
## Правила возвращают "" при успехе или ключ перевода с причиной отказа.

const Terrain = preload("res://sim/terrain.gd")

const SAVE_VERSION := 1
const MAX_SIZE := 512
## Наибольшая высота клетки (ТЗ C1: уровни 0–4).
const MAX_LEVEL := 4
## На каком расстоянии от участка должна быть дорога, чтобы на нём поселились.
const HOUSE_ROAD_REACH := 2

const REFUSE_OUT := "REFUSE_OUT"
const REFUSE_TERRAIN := "REFUSE_TERRAIN"
const REFUSE_OCCUPIED := "REFUSE_OCCUPIED"
const REFUSE_NOTHING := "REFUSE_NOTHING"

## Что-то на карте изменилось: отрисовке пора обновиться.
signal changed

var width := 0
var height := 0
var seed_value := 0
var terrain := PackedByteArray()
var levels := PackedByteArray()
var roads := PackedByteArray()
## Номер клетки -> данные участка. Пока данных нет; словарь оставлен под уровни домов.
var houses := {}


func setup(w: int, h: int) -> void:
	width = w
	height = h
	terrain.resize(w * h)
	terrain.fill(Terrain.PLAIN)
	levels.resize(w * h)
	levels.fill(0)
	roads.resize(w * h)
	roads.fill(0)
	houses.clear()


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func index_of(c: Vector2i) -> int:
	return c.y * width + c.x


func cell_of(index: int) -> Vector2i:
	return Vector2i(index % width, index / width)


func terrain_at(c: Vector2i) -> int:
	return terrain[index_of(c)]


func level_at(c: Vector2i) -> int:
	return levels[index_of(c)]


func has_road(c: Vector2i) -> bool:
	return in_bounds(c) and roads[index_of(c)] == 1


func has_house(c: Vector2i) -> bool:
	return in_bounds(c) and houses.has(index_of(c))


func road_count() -> int:
	return roads.count(1)


func settled_count() -> int:
	var n := 0
	for i in houses:
		if house_has_road(cell_of(i)):
			n += 1
	return n


# --- Дороги ---

func check_road(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if has_road(c) or has_house(c):
		return REFUSE_OCCUPIED
	if not Terrain.can_road(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


func place_road(c: Vector2i) -> String:
	var refusal := check_road(c)
	if refusal == "":
		roads[index_of(c)] = 1
		changed.emit()
	return refusal


# --- Жильё ---

func check_house(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if has_road(c) or has_house(c):
		return REFUSE_OCCUPIED
	if not Terrain.can_build(terrain_at(c)):
		return REFUSE_TERRAIN
	return ""


func place_house(c: Vector2i) -> String:
	var refusal := check_house(c)
	if refusal == "":
		houses[index_of(c)] = {}
		changed.emit()
	return refusal


## Участок заселяется, только если рядом есть дорога, до которой можно дойти:
## не дальше HOUSE_ROAD_REACH клеток и без обрыва выше одного уровня.
func house_has_road(c: Vector2i) -> bool:
	var lv := level_at(c)
	for dy in range(-HOUSE_ROAD_REACH, HOUSE_ROAD_REACH + 1):
		for dx in range(-HOUSE_ROAD_REACH, HOUSE_ROAD_REACH + 1):
			var n := c + Vector2i(dx, dy)
			if has_road(n) and absi(level_at(n) - lv) <= 1:
				return true
	return false


# --- Снос ---

func check_demolish(c: Vector2i) -> String:
	if not in_bounds(c):
		return REFUSE_OUT
	if not has_road(c) and not has_house(c):
		return REFUSE_NOTHING
	return ""


func demolish(c: Vector2i) -> String:
	var refusal := check_demolish(c)
	if refusal == "":
		var i := index_of(c)
		roads[i] = 0
		houses.erase(i)
		changed.emit()
	return refusal


# --- Сохранение ---

func to_dict() -> Dictionary:
	var house_cells := houses.keys()
	house_cells.sort()
	return {
		"version": SAVE_VERSION,
		"width": width,
		"height": height,
		"seed": seed_value,
		"terrain": Marshalls.raw_to_base64(terrain),
		"levels": Marshalls.raw_to_base64(levels),
		"roads": Marshalls.raw_to_base64(roads),
		"houses": house_cells,
	}


## Возвращает мир или null, если данные не годятся.
static func from_dict(d: Dictionary) -> RefCounted:
	for key in ["version", "width", "height", "seed", "terrain", "levels", "roads", "houses"]:
		if not d.has(key):
			return null
	if int(d["version"]) != SAVE_VERSION:
		return null
	var w := int(d["width"])
	var h := int(d["height"])
	if w < 1 or h < 1 or w > MAX_SIZE or h > MAX_SIZE:
		return null
	if not (d["terrain"] is String and d["levels"] is String and d["roads"] is String and d["houses"] is Array):
		return null
	var world := new()
	world.setup(w, h)
	world.seed_value = int(d["seed"])
	var t := Marshalls.base64_to_raw(d["terrain"])
	var l := Marshalls.base64_to_raw(d["levels"])
	var r := Marshalls.base64_to_raw(d["roads"])
	if t.size() != w * h or l.size() != w * h or r.size() != w * h:
		return null
	for i in w * h:
		if not Terrain.is_valid(t[i]) or l[i] > MAX_LEVEL or r[i] > 1:
			return null
		if r[i] == 1 and not Terrain.can_road(t[i]):
			return null
	world.terrain = t
	world.levels = l
	world.roads = r
	for value in d["houses"]:
		var i := int(value)
		if i < 0 or i >= w * h or r[i] == 1 or not Terrain.can_build(t[i]):
			return null
		world.houses[i] = {}
	return world
