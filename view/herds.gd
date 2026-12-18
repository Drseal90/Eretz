extends RefCounted
## Поведение зверей на земле — шаг 1 из design/ZVERI.md (слово руководителя от
## 2026-12-08: «Шаг 1: убегают»). Стада газелей и колонии даманов замечают людей:
## настораживаются, убегают (даманы — ныряют в щель), успокаиваются и снова пасутся.
## На ходу газели обходят деревья и большие камни, на скалу, в лес, в воду и на дорогу
## не заходят. Рядом с новой стройкой стадо не остаётся — уходит на тихое место, а
## если уйти некуда — уходит с карты.
## Только поведение: еды и ущерба нет, правила игры о зверях не знают.
##
## Узлов здесь нет. `setup` берёт зверей из Fauna.spots, `step` двигает их по времени
## и по местам людей, `resync` — когда на карте что-то построили. Рисует зверей
## view/land3d.gd по списку `animals`.

const Terrain = preload("res://sim/terrain.gd")
const Fauna = preload("res://view/fauna.gd")

## Что делает стадо.
const GRAZE := 0
const ALERT := 1
const FLEE := 2
const CALM := 3
const HIDDEN := 4
const GONE := 5

## Газель: за сколько клеток замечает человека и с какого расстояния бежит.
const GAZELLE_ALERT := 9.0
const GAZELLE_FLEE := 6.0
## Даман подпускает ближе.
const HYRAX_ALERT := 4.0
const HYRAX_FLEE := 3.0
## Скорости, клеток в секунду: шаг и бег газели, перебежка дамана.
const WALK := 0.32
const RUN := 4.0
const HYRAX_DASH := 1.5
## Стадо пасётся не ближе KEEP клеток от дорог, домов и построек и не дальше TETHER
## клеток от своего места; звери стада расходятся на SPREAD клеток.
const KEEP := 5
const TETHER := 3.5
const SPREAD := 1.5
## Сколько шагов по клеткам стадо пробегает от человека: не меньше и не больше.
const FLEE_MIN := 6
const FLEE_REACH := 18
## От стройки стадо ищет тихое место намного дальше.
const MOVE_REACH := 48
## Сколько секунд стадо стоит и смотрит после бегства; сколько даманы сидят в щели
## после того, как человек ушёл.
const CALM_TIME := 5.0
const BURROW_TIME := 7.0
## Половина ширины газели: настолько она обходит камни и стволы.
const BODY := 0.16
## Простор вокруг места, куда бежит стадо: сколько открытых клеток из 25 вокруг
## него — в открытом поле и на поляне.
const OPEN_FIELD := 22
const GLADE := 12
const FAR := 30

## Звери. У каждого: kind, herd — номер стада, pos — место (клетки), yaw — куда
## смотрит, move — ход (0 стоит, 1 идёт, 2 бежит), pose — поза (-1 насторожился,
## 0 стоит, 1 щиплет траву), show — виден ли (0…1), phase — фаза шага, tint — цвет.
var animals: Array[Dictionary] = []
var forage_bias:=0.0
## Стада и колонии. У каждого: kind, state, at — где сейчас держится, home — своё
## место, members — номера зверей, near — как близко человек, threat — где он.
var herds: Array[Dictionary] = []
## Кого спрятала погода (ливень, пыльная буря): вид -> да или нет.
var sheltered := {}

var _world: RefCounted
var _w := 0
var _h := 0
## Клетки, по которым газель ходит: открытая земля без дорог, домов и построек.
var _open := PackedByteArray()
## Сколько клеток до ближайшей дороги, дома или постройки (не больше FAR).
var _calm := PackedByteArray()
## Сколько открытых клеток в квадрате 5×5 вокруг: простор.
var _room := PackedByteArray()
## Деревья и большие камни: клетка -> список Vector3(x, y, радиус).
var _blocks := {}
var _people := PackedVector2Array()


## Заселить карту. spots — список Fauna.spots (берутся только газели и даманы);
## obstacles — деревья и камни, Vector3(x, y, радиус) в клетках.
var town=Rect2i(2,11,32,34) if "--quarter" in OS.get_cmdline_user_args() else Rect2i()

func setup(world: RefCounted, spots: Array, obstacles: Array = []) -> void:
	animals.clear()
	herds.clear()
	_scan(world, obstacles)
	var by := {}
	for spot: Array in spots:
		var kind: int = spot[0]
		if kind != Fauna.GAZELLE and kind != Fauna.HYRAX:
			continue
		if town.has_point(Vector2i(spot[1])): continue
		var key := [kind, spot[3].r]
		if not by.has(key):
			by[key] = herds.size()
			herds.append({"kind": kind, "state": GRAZE, "home": Vector2.ZERO, "at": Vector2.ZERO, "members": [], "timer": 0.0,
				"check": 0.0, "stuck": 0.0, "near": INF, "threat": Vector2.ZERO, "way": [], "drift": 0.0, "calm": FAR, "rng": RandomNumberGenerator.new(),
				"alert": GAZELLE_ALERT if kind == Fauna.GAZELLE else HYRAX_ALERT, "flee": GAZELLE_FLEE if kind == Fauna.GAZELLE else HYRAX_FLEE})
		var herd: Dictionary = herds[by[key]]
		herd["members"].append(animals.size())
		herd["home"] += spot[1]
		animals.append({"kind": kind, "herd": by[key], "pos": spot[1], "perch": spot[1], "offset": Vector2.ZERO, "yaw": 0.0, "speed": 0.0,
			"top": WALK, "goal": spot[1], "going": false, "fleeing": false, "dive": false, "leg": 0, "wait": 0.0, "hold": 0.0, "rest": 0.0,
			"rest_pose": 0.0, "phase": 0.0, "pose": 0.0, "pose_goal": 0.0, "show": 1.0, "show_goal": 1.0, "face": Vector2.ZERO,
			"facing": false, "move": 0.0, "tired": 0.0, "tint": spot[4]})
	for herd in herds:
		var members: Array = herd["members"]
		herd["home"] /= float(members.size())
		herd["at"] = herd["home"]
		herd["calm"] = _calm_at(herd["at"])
		var rng: RandomNumberGenerator = herd["rng"]
		rng.seed = hash([herd["kind"], herd["home"]])
		herd["drift"] = rng.randf_range(6.0, 25.0)
		herd["check"] = rng.randf() * 0.2
		for k: int in members:
			var a: Dictionary = animals[k]
			a["offset"] = a["pos"] - herd["home"]
			a["yaw"] = rng.randf() * TAU
			a["wait"] = rng.randf_range(0.0, 8.0)
			a["pose_goal"] = 1.0 if herd["kind"] == Fauna.GAZELLE and rng.randf() < 0.5 else 0.0
			a["pose"] = a["pose_goal"]


## На карте что-то изменилось (стройка, снос). Стадо, к которому подошла стройка,
## уходит на тихое место; колония даманов у нового дома пропадает.
func resync(world: RefCounted, obstacles: Array = []) -> void:
	_scan(world, obstacles)
	for herd in herds:
		if herd["state"] == GONE:
			continue
		var at: Vector2 = herd["at"]
		if herd["kind"] == Fauna.HYRAX:
			if not Fauna.hyrax_quiet(world, Vector2i(floori(at.x), floori(at.y))):
				_leave(herd)
			continue
		var calm := _calm_at(at)
		if calm < mini(herd["calm"], Fauna.GAZELLE_SHY) or not _open_at(at):
			_bolt(herd, _nearest_build(at), Fauna.GAZELLE_SHY, MOVE_REACH, true)
		else:
			herd["calm"] = calm


## Шаг времени. people — где сейчас люди (клетки).
func step(delta: float, people: PackedVector2Array = PackedVector2Array()) -> void:
	delta = minf(delta, 0.1)
	_people = people
	for herd in herds:
		if herd["state"] != GONE:
			_think(herd, delta)
	for a in animals:
		_move(a, delta)


# --- Карта глазами зверя ---

func _scan(world: RefCounted, obstacles: Array) -> void:
	_world = world
	_w = world.width
	_h = world.height
	var n := _w * _h
	_open.resize(n)
	_calm.resize(n)
	_room.resize(n)
	for i in n:
		var c := Vector2i(i % _w, i / _w)
		var busy: bool = town.has_point(c) or world.has_road(c) or world.has_house(c) or world.building_at(c) != 0
		_open[i] = 1 if not busy and Terrain.can_build(world.terrain[i]) else 0
		_calm[i] = 0 if busy else FAR
	# Расстояние до людского: два прохода по карте, туда и обратно.
	for y in _h:
		for x in _w:
			var i := y * _w + x
			var v := _calm[i]
			if x > 0:
				v = mini(v, _calm[i - 1] + 1)
			if y > 0:
				v = mini(v, _calm[i - _w] + 1)
				if x > 0:
					v = mini(v, _calm[i - _w - 1] + 1)
				if x < _w - 1:
					v = mini(v, _calm[i - _w + 1] + 1)
			_calm[i] = v
	for y in range(_h - 1, -1, -1):
		for x in range(_w - 1, -1, -1):
			var i := y * _w + x
			var v := _calm[i]
			if x < _w - 1:
				v = mini(v, _calm[i + 1] + 1)
			if y < _h - 1:
				v = mini(v, _calm[i + _w] + 1)
				if x < _w - 1:
					v = mini(v, _calm[i + _w + 1] + 1)
				if x > 0:
					v = mini(v, _calm[i + _w - 1] + 1)
			_calm[i] = v
	# Простор: открытые клетки в квадрате 5×5 — сначала по строкам, потом по столбцам.
	var rows := PackedByteArray()
	rows.resize(n)
	for y in _h:
		for x in _w:
			var sum := 0
			for dx in range(maxi(x - 2, 0), mini(x + 2, _w - 1) + 1):
				sum += _open[y * _w + dx]
			rows[y * _w + x] = sum
	for y in _h:
		for x in _w:
			var sum := 0
			for dy in range(maxi(y - 2, 0), mini(y + 2, _h - 1) + 1):
				sum += rows[dy * _w + x]
			_room[y * _w + x] = sum
	_blocks.clear()
	for o: Vector3 in obstacles:
		var c := Vector2i(floori(o.x), floori(o.y))
		if not _blocks.has(c):
			_blocks[c] = []
		_blocks[c].append(o)


func _open_at(p: Vector2) -> bool:
	var x := floori(p.x)
	var y := floori(p.y)
	return x >= 0 and y >= 0 and x < _w and y < _h and _open[y * _w + x] == 1


func _calm_at(p: Vector2) -> int:
	var x := clampi(floori(p.x), 0, _w - 1)
	var y := clampi(floori(p.y), 0, _h - 1)
	return _calm[y * _w + x]


## Свободен ли прямой путь от a до b: вся дорога — по открытым клеткам.
func _clear(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / 0.35))
	for k in steps + 1:
		if not _open_at(a.lerp(b, float(k) / steps)):
			return false
	return true


## Не упирается ли точка в дерево или камень.
func _blocked(p: Vector2, margin: float) -> bool:
	var c := Vector2i(floori(p.x), floori(p.y))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var list: Variant = _blocks.get(c + Vector2i(dx, dy))
			if list == null:
				continue
			for o: Vector3 in list:
				if Vector2(o.x, o.y).distance_to(p) < o.z + margin:
					return true
	return false


## Ближайшая к точке дорога, дом или постройка (середина клетки).
func _nearest_build(at: Vector2) -> Vector2:
	var c := Vector2i(floori(at.x), floori(at.y))
	var best := at + Vector2(0.01, 0.0)
	var best_d := INF
	for y in range(maxi(c.y - FAR, 0), mini(c.y + FAR, _h - 1) + 1):
		for x in range(maxi(c.x - FAR, 0), mini(c.x + FAR, _w - 1) + 1):
			if _calm[y * _w + x] != 0:
				continue
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = p
	return best


static func _disc(rng: RandomNumberGenerator, radius: float) -> Vector2:
	return Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * radius


# --- Что решает стадо ---

func _think(herd: Dictionary, delta: float) -> void:
	herd["timer"] += delta
	herd["stuck"] = maxf(herd["stuck"] - delta, 0.0)
	herd["check"] -= delta
	if herd["check"] <= 0.0:
		herd["check"] = 0.2
		_look(herd)
	var hide: bool = sheltered.get(herd["kind"], false)
	if herd["kind"] == Fauna.HYRAX:
		_think_hyrax(herd, delta, hide)
	else:
		_think_gazelle(herd, delta, hide)


## Как близко к стаду человек и где он.
func _look(herd: Dictionary) -> void:
	var near := INF
	var who := Vector2.ZERO
	var at: Vector2 = herd["at"]
	var reach: float = herd["alert"] + SPREAD + TETHER
	for p in _people:
		if absf(p.x - at.x) > reach or absf(p.y - at.y) > reach:
			continue
		for k: int in herd["members"]:
			var d: float = (animals[k]["pos"] as Vector2).distance_to(p)
			if d < near:
				near = d
				who = p
	herd["near"] = near
	if near < INF:
		herd["threat"] = who
		if herd["state"] == ALERT or herd["state"] == CALM:
			for k: int in herd["members"]:
				animals[k]["face"] = who


func _think_gazelle(herd: Dictionary, delta: float, hide: bool) -> void:
	if hide:
		# В ливень и пыльную бурю стадо уходит в укрытие.
		if herd["state"] != HIDDEN:
			herd["state"] = HIDDEN
			for k: int in herd["members"]:
				animals[k]["show_goal"] = 0.0
				animals[k]["going"] = false
				animals[k]["fleeing"] = false
		return
	if herd["state"] == HIDDEN:
		_settle(herd)
	var near: float = herd["near"]
	match herd["state"]:
		GRAZE:
			if near <= herd["flee"] and herd["stuck"] <= 0.0:
				_bolt(herd, herd["threat"], KEEP, FLEE_REACH, false)
			elif near <= herd["alert"]:
				_stare(herd, ALERT)
			else:
				_graze(herd, delta)
		ALERT:
			if near <= herd["flee"] and herd["stuck"] <= 0.0:
				_bolt(herd, herd["threat"], KEEP, FLEE_REACH, false)
			elif near > herd["alert"] + 1.0:
				herd["state"] = CALM
				herd["timer"] = CALM_TIME * 0.5
		FLEE:
			var running := false
			for k: int in herd["members"]:
				if animals[k]["going"]:
					running = true
			if not running or herd["timer"] > 25.0:
				_stare(herd, CALM)
			elif near <= herd["flee"] * 0.5 and herd["timer"] > 2.0 and herd["stuck"] <= 0.0:
				# Человек идёт следом: бежим дальше.
				_bolt(herd, herd["threat"], KEEP, FLEE_REACH, false)
		CALM:
			if near <= herd["flee"] and herd["stuck"] <= 0.0:
				_bolt(herd, herd["threat"], KEEP, FLEE_REACH, false)
			elif herd["timer"] >= CALM_TIME:
				if near <= herd["alert"]:
					herd["state"] = ALERT
				else:
					_settle(herd)


## Стадо снова пасётся.
func _settle(herd: Dictionary) -> void:
	herd["state"] = GRAZE
	var rng: RandomNumberGenerator = herd["rng"]
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		a["show_goal"] = 1.0
		a["pose_goal"] = 0.0
		a["facing"] = false
		a["wait"] = rng.randf_range(0.5, 4.0)


## Стадо замерло и смотрит на человека.
func _stare(herd: Dictionary, state: int) -> void:
	herd["state"] = state
	herd["timer"] = 0.0
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		a["going"] = false
		a["fleeing"] = false
		a["facing"] = true
		a["face"] = herd["threat"]
		a["pose_goal"] = -1.0


## Пасётся: стадо понемногу переходит с места на место, каждая газель бродит рядом,
## останавливается, щиплет траву или просто стоит.
func _graze(herd: Dictionary, delta: float) -> void:
	var rng: RandomNumberGenerator = herd["rng"]
	herd["drift"] -= delta
	if herd["drift"] <= 0.0:
		herd["drift"] = rng.randf_range(14.0, 34.0)
		for attempt in 6:
			var p: Vector2 = herd["home"] + _disc(rng, TETHER)
			if _open_at(p) and _calm_at(p) >= KEEP and _room[floori(p.y) * _w + floori(p.x)] >= 15 and _clear(herd["at"], p):
				herd["at"] = p
				herd["calm"] = _calm_at(p)
				break
	var at: Vector2 = herd["at"]
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		if a["going"]:
			continue
		a["wait"] -= delta
		if a["wait"] > 0.0:
			continue
		a["wait"] = 1.0
		for attempt in 4:
			var p := at + _disc(rng, SPREAD)
			if not _open_at(p) or _blocked(p, BODY + 0.1) or not _clear(a["pos"], p):
				continue
			var crowded := false
			for other: int in herd["members"]:
				if other != k and (animals[other]["goal"] as Vector2).distance_to(p) < 0.64:
					crowded = true
			if crowded:
				continue
			a["goal"] = p
			a["going"] = true
			a["fleeing"] = false
			a["hold"] = 0.0
			a["tired"] = 0.0
			a["top"] = WALK * rng.randf_range(0.85, 1.3)
			a["pose_goal"] = 0.0
			a["facing"] = false
			a["rest"] = rng.randf_range(3.0, 11.0)*(1.+forage_bias)
			# Не на каждой остановке газель щиплет траву: иногда просто стоит и смотрит.
			a["rest_pose"] = 1.0 if rng.randf() < clampf(.65+forage_bias,.1,.97) else 0.0
			break


## Стадо срывается с места: ищет, куда бежать, и бежит. need — как далеко новое место
## должно быть от дорог и домов; forever — уходит от стройки (некуда — уходит с карты).
func _bolt(herd: Dictionary, threat: Vector2, need: int, reach: int, forever: bool) -> void:
	herd["threat"] = threat
	# Сначала ищем простор — открытое поле; нет его — годится и поляна.
	var way := _refuge(herd, threat, need, OPEN_FIELD, reach, forever)
	if way.is_empty():
		way = _refuge(herd, threat, need, GLADE, reach, forever)
	if way.is_empty() and need > KEEP:
		way = _refuge(herd, threat, KEEP, GLADE, reach, forever)
	if way.is_empty() and forever:
		way = _refuge(herd, threat, 2, GLADE, reach, forever)
	if way.is_empty():
		if forever:
			_leave(herd)
		else:
			# Бежать некуда: стадо замерло; чуть погодя поищет путь снова.
			herd["stuck"] = 1.5
			if herd["state"] != ALERT:
				_stare(herd, ALERT)
		return
	var rng: RandomNumberGenerator = herd["rng"]
	herd["way"] = way
	herd["at"] = way[way.size() - 1]
	herd["home"] = herd["at"]
	herd["calm"] = _calm_at(herd["at"])
	herd["state"] = FLEE
	herd["timer"] = 0.0
	# На новом месте каждая газель встаёт на своё место в стаде, не в кучу.
	var taken := []
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		var spot: Vector2 = herd["at"]
		for attempt in 12:
			var p: Vector2 = herd["at"] + (a["offset"] as Vector2).rotated(attempt * 0.9) * (1.0 if attempt < 7 else 0.6)
			var free := _open_at(p) and not _blocked(p, BODY + 0.1) and _clear(herd["at"], p)
			for other: Vector2 in taken:
				if other.distance_to(p) < 0.5:
					free = false
			if free:
				spot = p
				break
		taken.append(spot)
		a["goal"] = spot
		a["going"] = true
		a["fleeing"] = true
		a["leg"] = 0
		a["top"] = RUN * rng.randf_range(0.9, 1.1)
		# Срываются не разом: кто-то на миг позже.
		a["hold"] = rng.randf_range(0.0, 0.3)
		a["pose_goal"] = -0.4
		a["facing"] = false
		a["face"] = threat
		a["rest"] = 0.0
		a["rest_pose"] = -1.0


## Стадо ушло с карты (колония — пропала).
func _leave(herd: Dictionary) -> void:
	herd["state"] = GONE
	for k: int in herd["members"]:
		animals[k]["show_goal"] = 0.0
		animals[k]["going"] = false
		animals[k]["fleeing"] = false


## Куда бежать: обход открытых клеток от стада. Возвращает путь — точки, по которым
## бежать (последняя — новое место стада), или пустой список.
func _refuge(herd: Dictionary, threat: Vector2, need: int, space: int, reach: int, nearest: bool) -> Array:
	var at: Vector2 = herd["at"]
	var start := clampi(floori(at.y), 0, _h - 1) * _w + clampi(floori(at.x), 0, _w - 1)
	var from := PackedInt32Array()
	from.resize(_w * _h)
	from.fill(-1)
	var steps := PackedInt32Array()
	steps.resize(_w * _h)
	var queue := PackedInt32Array([start])
	from[start] = start
	var scared: float = herd["flee"] + 2.0
	var best := -1
	var best_score := -INF
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var d := steps[i]
		var x := i % _w
		var y := i / _w
		if d >= (3 if nearest else FLEE_MIN) and _calm[i] >= need and _room[i] >= space and x > 0 and y > 0 and x < _w - 1 and y < _h - 1:
			var p := Vector2(x + 0.5, y + 0.5)
			var safe := true
			for man in _people:
				if man.distance_to(p) < scared:
					safe = false
			if safe:
				# От стройки — ближайшее тихое место; от человека — подальше от него, в
				# открытое поле и без лишних петель.
				var score := _room[i] * 0.1 - float(d) if nearest else p.distance_to(threat) + _room[i] * 0.12 - d * 0.3
				if score > best_score:
					best_score = score
					best = i
		if d >= reach:
			continue
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx := x + dx
				var ny := y + dy
				if (dx == 0 and dy == 0) or nx < 0 or ny < 0 or nx >= _w or ny >= _h:
					continue
				var n := ny * _w + nx
				if from[n] != -1 or _open[n] == 0:
					continue
				# Наискосок — только если не срезаем угол скалы или рощи.
				if dx != 0 and dy != 0 and (_open[y * _w + nx] == 0 or _open[ny * _w + x] == 0):
					continue
				from[n] = i
				steps[n] = d + 1
				queue.append(n)
	if best == -1:
		return []
	var cells := []
	var cell := best
	while cell != start:
		cells.append(Vector2(cell % _w + 0.5, cell / _w + 0.5))
		cell = from[cell]
	cells.append(at)
	cells.reverse()
	# Спрямляем: где путь свободен напрямик, промежуточные клетки не нужны.
	var way := []
	var k := 0
	while k < cells.size() - 1:
		var j := cells.size() - 1
		while j > k + 1 and not _clear(cells[k], cells[j]):
			j -= 1
		way.append(cells[j])
		k = j
	return way


func _think_hyrax(herd: Dictionary, delta: float, hide: bool) -> void:
	var near: float = herd["near"]
	var scared: bool = hide or near <= herd["flee"]
	match herd["state"]:
		GRAZE:
			if scared:
				_dive(herd)
			elif near <= herd["alert"]:
				_stare(herd, ALERT)
			else:
				_bask(herd, delta)
		ALERT:
			if scared:
				_dive(herd)
			elif near > herd["alert"] + 0.5:
				_settle(herd)
		HIDDEN:
			# Пока человек рядом, колония сидит в щели; ушёл — выждут и выглянут.
			if scared or near <= herd["alert"]:
				herd["timer"] = 0.0
			elif herd["timer"] >= BURROW_TIME:
				_peek(herd)


## Колония ныряет в щель.
func _dive(herd: Dictionary) -> void:
	var rng: RandomNumberGenerator = herd["rng"]
	herd["state"] = HIDDEN
	herd["timer"] = 0.0
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		a["goal"] = herd["home"]
		a["going"] = true
		a["fleeing"] = false
		a["dive"] = true
		a["hold"] = rng.randf_range(0.0, 0.2)
		a["top"] = HYRAX_DASH * 1.4
		a["pose_goal"] = 0.0
		a["facing"] = false
		a["rest"] = 0.0
		a["rest_pose"] = 0.0


## Колония выглядывает и по одному возвращается на свои камни.
func _peek(herd: Dictionary) -> void:
	var rng: RandomNumberGenerator = herd["rng"]
	herd["state"] = GRAZE
	var turn := 0
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		a["pos"] = herd["home"]
		a["show_goal"] = 1.0
		a["goal"] = a["perch"]
		a["going"] = true
		a["dive"] = false
		a["hold"] = 0.4 + turn * 0.9
		a["top"] = HYRAX_DASH * 0.6
		a["pose_goal"] = 0.0
		a["rest"] = rng.randf_range(3.0, 12.0)
		a["rest_pose"] = 0.0
		turn += 1


## Даманы греются: сидят, изредка перебегают рядом, кто-то встаёт столбиком.
func _bask(herd: Dictionary, delta: float) -> void:
	var rng: RandomNumberGenerator = herd["rng"]
	for k: int in herd["members"]:
		var a: Dictionary = animals[k]
		if a["going"]:
			continue
		a["wait"] -= delta
		if a["wait"] > 0.0:
			continue
		a["wait"] = rng.randf_range(5.0, 18.0)
		if rng.randf() < 0.6:
			a["goal"] = a["perch"] + _disc(rng, 0.22)
			a["going"] = true
			a["dive"] = false
			a["hold"] = 0.0
			a["tired"] = 0.0
			a["top"] = HYRAX_DASH
			a["pose_goal"] = 0.0
			a["rest"] = a["wait"]
			a["rest_pose"] = 0.0
		else:
			a["pose_goal"] = -0.8 if a["pose_goal"] == 0.0 and rng.randf() < 0.5 else 0.0


# --- Как идёт зверь ---

func _move(a: Dictionary, delta: float) -> void:
	var show_goal: float = a["show_goal"]
	if a["show"] != show_goal:
		a["show"] = move_toward(a["show"], show_goal, delta * 3.0)
	var pose_goal: float = a["pose_goal"]
	# A pause between bites, staggered by the individual's home position.
	if pose_goal>0.0 and not a["going"] and a["wait"]>1.1:
		var glance:float=fposmod(a["wait"]+a["perch"].x*1.83+a["perch"].y,6.7)
		if glance<1.15: pose_goal=0.0
	if a["pose"] != pose_goal:
		# Голову вскидывает быстро, к траве опускает не спеша.
		a["pose"] = move_toward(a["pose"], pose_goal, delta * (5.0 if pose_goal<0.0 else (2.3 if pose_goal<a["pose"] else 1.35)))
	var gazelle: bool = a["kind"] == Fauna.GAZELLE
	var speed: float = a["speed"]
	var yaw: float = a["yaw"]
	if not a["going"] or a["hold"] > 0.0:
		a["hold"] = maxf(a["hold"] - delta, 0.0)
		if speed > 0.0:
			speed = move_toward(speed, 0.0, delta * 6.0)
			a["speed"] = speed
			a["move"] = _pace(speed, gazelle)
		if a["facing"]:
			var to_face: Vector2 = a["face"] - a["pos"]
			if to_face.length_squared() > 0.01:
				a["yaw"] = rotate_toward(yaw, atan2(to_face.x, to_face.y), delta * 3.5)
		return
	var herd: Dictionary = herds[a["herd"]]
	var goal: Vector2 = a["goal"]
	var last := true
	if a["fleeing"]:
		var way: Array = herd["way"]
		var leg: int = mini(a["leg"], way.size() - 1)
		last = leg == way.size() - 1
		if not last:
			goal = way[leg] + a["offset"] * 0.5
			if not _open_at(goal) or _blocked(goal, BODY):
				goal = way[leg]
	var pos: Vector2 = a["pos"]
	var to := goal - pos
	var dist := to.length()
	a["tired"] += delta
	if dist < (0.12 if last else 0.7) or (not a["fleeing"] and a["tired"] > 30.0):
		if not last:
			a["leg"] += 1
			return
		a["going"] = false
		a["fleeing"] = false
		a["tired"] = 0.0
		a["wait"] = a["rest"]
		a["pose_goal"] = a["rest_pose"]
		if a["rest_pose"] < 0.0:
			a["facing"] = true
		if a["dive"]:
			a["dive"] = false
			a["show_goal"] = 0.0
		return
	var want := to / dist
	if gazelle:
		want = _steer(pos, want, speed)
	yaw = rotate_toward(yaw, atan2(want.x, want.y), delta * (2.5 + speed * 1.6 if gazelle else 12.0))
	var fwd := Vector2(sin(yaw), cos(yaw))
	var top: float = a["top"]
	# Пока не развернулась — идёт медленно; перед целью притормаживает.
	var aim := top * clampf(fwd.dot(want) * 1.5 - 0.5, 0.15, 1.0)
	if last:
		aim = minf(aim, maxf(dist * 2.5, 0.12))
	speed = move_toward(speed, aim, delta * (top * 2.5 + 0.4))
	var next := pos + fwd * speed * delta
	if gazelle:
		next = _push_out(next)
		if not _open_at(next) and _open_at(pos):
			# Упёрлась в скалу, рощу или дорогу: идёт вдоль края.
			if _open_at(Vector2(next.x, pos.y)):
				next.y = pos.y
			elif _open_at(Vector2(pos.x, next.y)):
				next.x = pos.x
			else:
				next = pos
				speed = 0.0
	a["pos"] = next
	a["yaw"] = yaw
	a["speed"] = speed
	a["move"] = _pace(speed, gazelle)
	# Шаг тем длиннее, чем быстрее бег.
	var stride := lerpf(0.42, 1.5, clampf((speed - WALK * 1.4) / (RUN - WALK * 1.4), 0.0, 1.0)) if gazelle else 0.22
	a["phase"] = fmod(a["phase"] + speed * delta / stride * TAU, TAU)


## Ход для картинки: 0 — стоит, 1 — идёт, 2 — бежит во весь дух.
static func _pace(speed: float, gazelle: bool) -> float:
	if not gazelle:
		return clampf(speed / (HYRAX_DASH * 0.5), 0.0, 1.0)
	# Шагом газели ходят по-разному, чуть быстрее и чуть медленнее: это ещё не бег.
	return clampf(speed / WALK, 0.0, 1.0) + clampf((speed - WALK * 1.4) / (RUN - WALK * 1.4), 0.0, 1.0)


## Обход деревьев и камней: если что-то стоит на пути, забираем в сторону.
func _steer(pos: Vector2, want: Vector2, speed: float) -> Vector2:
	var look := 0.8 + speed * 0.35
	var c := Vector2i(floori(pos.x), floori(pos.y))
	var reach := 2 if look > 1.4 else 1
	var push := Vector2.ZERO
	var side_way := Vector2(-want.y, want.x)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var list: Variant = _blocks.get(c + Vector2i(dx, dy))
			if list == null:
				continue
			for o: Vector3 in list:
				var rel := Vector2(o.x, o.y) - pos
				var ahead := rel.dot(want)
				if ahead < -o.z or ahead > look + o.z:
					continue
				var side := want.x * rel.y - want.y * rel.x
				var room := o.z + BODY + 0.08
				if absf(side) >= room:
					continue
				push += side_way * (-1.0 if side >= 0.0 else 1.0) * (room - absf(side)) / room * (1.0 - clampf(ahead / (look + o.z), 0.0, 1.0) * 0.6)
	return (want + push * 2.2).normalized() if push != Vector2.ZERO else want


## Зверь не заходит внутрь камня и ствола: выталкиваем на край.
func _push_out(p: Vector2) -> Vector2:
	var c := Vector2i(floori(p.x), floori(p.y))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var list: Variant = _blocks.get(c + Vector2i(dx, dy))
			if list == null:
				continue
			for o: Vector3 in list:
				var mid := Vector2(o.x, o.y)
				var d := mid.distance_to(p)
				if d < o.z + BODY and d > 0.0001:
					p = mid + (p - mid) / d * (o.z + BODY)
	return p


