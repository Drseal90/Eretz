extends Node2D
## Погода и жизнь на карте: дождь, тучи, ветер, пыль, движение воды, дым, стада,
## птицы, каналы и очередь у источника. Это только картинка: правила считает sim/water.gd и
## sim/month.gd, а здесь видно, что они насчитали — идёт ли дождь этого месяца,
## с каких клеток вода стекает в цистерну, слаб ли колодец после засухи.

const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Terrain = preload("res://sim/terrain.gd")
const Water = preload("res://sim/water.gd")

const MAX_DROPS := 700
const CLOUDS := 7
const SMOKERS := ["bakery", "pottery", "smithy", "brickyard", "lime_kiln"]
## Месяцы шарава (хамсина) — сухого пыльного ветра с востока: весна и осень.
const DUST_MONTHS := [2, 3, 7]
## Месяцы перелёта птиц над страной.
const BIRD_MONTHS := [1, 2, 7, 8]
const RAIN_COLOR := Color(0.80, 0.88, 1.0)
const WATER_COLOR := Color(0.45, 0.72, 0.95)
const GLINT_COLOR := Color(0.92, 0.97, 1.0)
const FLOOD_COLOR := Color(0.55, 0.60, 0.62)
const DUST_COLOR := Color(0.86, 0.68, 0.40)

var world: RefCounted
var relief: RefCounted
## Вид карты: ему передаётся сила ветра, чтобы качались деревья.
var map_view: Node2D
## Принудительная погода для снимков: "" — по календарю, rain, storm, dust, calm.
var force := ""

var _t := 0.0
var _rain := 0.0
var _dust := 0.0
var storm=preload("res://view/sandstorm.gd").new()

var sea_event:=false
var sea_age:=0.
var sea_before:=""
var soil_wet:=0.
var sea_phase:=""
func toggle_sea81():
	if sea_event:
		sea_age=maxf(sea_age,28.)
		return
	end_demo()
	sea_before=force
	sea_age=0.
	sea_event=true
	force="storm"

func toggle_sandstorm():
	if sea_event: end_demo()
	if storm.manual:
		storm.returning=true
	else:
		storm.start(force,air.goal_angle(0.,1.))
		force="dust"

func end_demo():
	if sea_event:
		force=sea_before
		sea_event=false
		sea_phase=""
	if storm.manual:
		force=storm.previous
		storm.manual=false
		storm.active=false
var air: RefCounted
## В объёмном виде родники, желоба, сток и блики рисует сама вода (view/water3d.gd).
var solid_water := false
var miniature := false
var _wind := 0.3
## Куда дует ветер по экрану: дождь несёт с запада (слева), шарав — с востока.
var grains81:=Vector2.RIGHT
var _wind_dir := 1.0
var _flash := 0.0
var _dirty := true
var _springs: Array[Vector2] = []
var _wadi: Array[Vector2] = []
## Хранилища: mid — середина, feeds — середины клеток водосбора, canal — родник или null.
var _stores := []
var _smokes: Array[Vector2] = []
var _pastures := []
## Каналы от хранилищ к источникам и сами источники с водоносами.
var _channels := []
var _taps := []


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(_mark_dirty):
		world.changed.disconnect(_mark_dirty)
	end_demo()
	storm.clear()
	soil_wet=0.
	_dust=0.
	world = new_world
	world.changed.connect(_mark_dirty)
	_dirty = true
	queue_redraw()


func _mark_dirty() -> void:
	_dirty = true


## Сила дождя сейчас, от 0 до 1 (её спрашивает main, чтобы люди под дождём спешили).
func rain() -> float:
	return _rain


## Сила пыльной бури сейчас, от 0 до 1 (её спрашивает живность объёмной карты).
func dust() -> float:
	return _dust


func wind() -> float:
	return _wind


## Число 0…1 по номеру — одно и то же при каждом запуске.
static func _h(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


## Плавный шум по времени, 0…1.
static func _noise(x: float, salt: int) -> float:
	var i := floori(x)
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_h(i, salt), _h(i + 1, salt), f)


## Какой дождь должен идти сейчас по календарю и по дождю этого года.
func rain_target() -> float:
	match force:
		"rain": return 0.6
		"storm": return 1.0
		"dust", "calm", "heat": return 0.0
	if world == null:
		return 0.0
	var base := clampf(Water.month_rain(world, world.month) / 150.0, 0.0, 1.0)
	# Дождь идёт не весь месяц, а полосами: то льёт, то проясняется.
	return base * smoothstep(0.35, 0.65, _noise(_t * 0.06, 3))


func dust_target() -> float:
	match force:
		"dust": return 1.0
		"rain", "storm", "calm", "heat": return 0.0
	if world == null or _rain > 0.05 or not (world.month in DUST_MONTHS):
		return 0.0
	var dry_year := Water.is_on(world) and Water.year_kind(Water.rain_now(world), world.climate) <= Water.YEAR_LEAN
	return (1.0 if dry_year else 0.6) * smoothstep(0.55, 0.8, _noise(_t * 0.04, 11))


func _process(delta: float) -> void:
	if world == null:
		return
	_t += delta
	var quick := 1.0 if force != "" and _t < 0.5 else clampf(delta * 0.5, 0.0, 1.0)
	var coupled=air!=null and world.map_name=="more_stend" and world.width==96
	var target81:=rain_target()
	if air!=null: air.coupled81=coupled
	if coupled:
		if sea_event:
			sea_age+=delta
			sea_phase="Шквал" if sea_age<10. else ("Морской шторм" if sea_age<28. else "Шторм уходит")
			target81=smoothstep(3.,13.,sea_age)*(1.-smoothstep(27.,39.,sea_age))
			if sea_age>=40.: end_demo()
		if force=="" and not sea_event: target81=clampf(target81+.28*maxf(0.,air.moist88-.69),0.,1.)
		var marine:=smoothstep(.67,.98,target81)
		if sea_event: marine=smoothstep(0.,8.,sea_age)*(1.-smoothstep(28.,40.,sea_age))
		air.marine81=marine
		var blowing:=dust_target()
		if storm.manual: blowing=smoothstep(0.,4.,storm.age)*(1.-smoothstep(22.,33.,storm.age))
		air.sand81=blowing
		soil_wet=clampf(soil_wet+delta*(.27*_rain-.061),0.,1.)
	_rain = lerpf(_rain,target81,quick)
	if air!=null:
		var playing=storm.manual
		if coupled:
			var lift:float=smoothstep(.19,.68,air.power)*(1.-smoothstep(.04,.55,_rain))*(1.-soil_wet*.9)
			_dust=storm.step(delta,dust_target(),air.angle,lift,air.power)
		else: _dust=storm.step(delta,dust_target(),air.goal_angle(0.,1.))
		if playing and not storm.manual: force=storm.previous
	else:
		_dust = lerpf(_dust, dust_target(), quick)
	if air != null:
		air.step(delta, _rain, _dust, force == "calm", force != "" and _t < 0.5)
		_wind = air.power
		var mid := Vector2(world.width, world.height) * 0.5
		var on_screen: Vector2 = relief.project(mid + air.dir(), relief.height_at(mid)) - relief.project(mid, relief.height_at(mid))
		_wind_dir = clampf(on_screen.x / maxf(on_screen.length(), 0.001) * 1.6, -1.0, 1.0)
		if miniature and get_viewport().get_camera_3d()!=null:
			var eye=get_viewport().get_camera_3d().global_basis
			var breeze=Vector3(air.dir().x,0.,air.dir().y)
			grains81=Vector2(breeze.dot(eye.x),-breeze.dot(eye.y)).normalized()
			_wind_dir=grains81.x
	if _rain > 0.85 and _flash <= 0.0 and randf() < delta * 0.25:
		_flash = 1.0
	_flash = maxf(0.0, _flash - delta * 4.0)
	if map_view != null and map_view.material is ShaderMaterial:
		map_view.material.set_shader_parameter("wind", _wind * _wind_dir)
	queue_redraw()


func _mid(id: int) -> Vector2:
	var sum := Vector2.ZERO
	var cells: Array = world.building_cells(id)
	for c: Vector2i in cells:
		sum += relief.center(c)
	return sum / cells.size()


## Запоминает, где на карте вода, дым и стада: пересчёт — только когда мир изменился.
func _rebuild() -> void:
	_dirty = false
	_springs.clear()
	_wadi.clear()
	_stores.clear()
	_smokes.clear()
	_pastures.clear()
	_channels.clear()
	_taps.clear()
	var spring_cells: Array[Vector2i] = []
	var terrain: PackedByteArray = world.terrain
	var i := terrain.find(Terrain.SPRING)
	while i >= 0:
		var cell: Vector2i = world.cell_of(i)
		spring_cells.append(cell)
		_springs.append(relief.center(cell))
		i = terrain.find(Terrain.SPRING, i + 1)
	i = terrain.find(Terrain.WADI)
	while i >= 0:
		_wadi.append(relief.center(world.cell_of(i)))
		i = terrain.find(Terrain.WADI, i + 1)
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		var mid := _mid(id)
		if Balance.RAIN_STORES.has(type):
			var feeds: Array[Vector2] = []
			if not Balance.RAIN_STORES[type].has("flood"):
				var level: int = world.level_at(Vector2i(b["x"], b["y"]))
				for c: Vector2i in Water.catchment_cells(world, id):
					if Water.runoff_at(world, c, level) > 0:
						feeds.append(relief.center(c))
			var canal = null
			if type == "pool" and not spring_cells.is_empty() and Water.spring_near(world, id):
				var best := spring_cells[0]
				for s: Vector2i in spring_cells:
					if (s - Vector2i(b["x"], b["y"])).length_squared() < (best - Vector2i(b["x"], b["y"])).length_squared():
						best = s
				canal = relief.center(best)
			_stores.append({"id": id, "type": type, "mid": mid, "feeds": feeds, "canal": canal})
		elif type == "source":
			var wet := false
			for feeder: Array in Water.feeders(world, id):
				var flows: bool = Water.feeder_jugs(world, feeder, world.month) > 0
				wet = wet or flows
				var from: Vector2 = relief.center(feeder[2]) if feeder[0] == "spring" else _mid(feeder[1])
				_channels.append({"from": from, "to": mid, "flows": flows and b["workers"] > 0, "salt": id * 13 + _channels.size()})
			# Очередь у источника: воды нет или водоносы не справляются.
			var limit: int = Balance.CARRIER_JUGS * int(b["workers"])
			var waiting := 0
			if b["workers"] > 0 and not wet:
				waiting = 4
			elif limit > 0 and b["stock"] >= limit:
				waiting = 3
			_taps.append({"mid": mid, "waiting": waiting, "dry": not wet})
		elif type == "pasture" and b["workers"] > 0:
			_pastures.append({"id": id, "mid": mid, "dry": b["dry"]})
		elif type in SMOKERS and b["workers"] > 0:
			_smokes.append(mid)


# The native path camera integrates rainfall and dust in its own output.
var path_display:TextureRect
func _draw() -> void:
	if is_instance_valid(path_display) and path_display.visible and path_display.material==null: return
	if world == null or relief == null:
		return
	relief.update(world)
	if _dirty:
		_rebuild()
	var inv := get_canvas_transform().affine_inverse()
	var zoom: float = get_canvas_transform().get_scale().x
	var view := Rect2(inv * Vector2.ZERO, get_viewport_rect().size / zoom)
	var near := view.grow(96.0)
	if not (miniature and solid_water): _draw_cloud_shadows(view)
	_draw_water(near)
	_draw_life(near)
	_draw_birds(view)
	_draw_dust(view, zoom)
	_draw_rain(view, zoom)
	# Общий тон: под дождём темнее и холоднее, в шарав — жёлтая мгла.
	if _rain > 0.02:
		draw_rect(view, Color(0.20, 0.27, 0.40, 0.24 * _rain))
	if _dust > 0.02:
		draw_rect(view, Color(DUST_COLOR.r, DUST_COLOR.g, DUST_COLOR.b, (.08 if solid_water else .20) * _dust))
	if _flash > 0.0:
		draw_rect(view, Color(1, 1, 1, 0.35 * _flash))


## Тени туч плывут по земле по ветру; в дождь их больше и они гуще.
func _draw_cloud_shadows(view: Rect2) -> void:
	var cover := 0.35 + 0.65 * _rain
	if world != null and not Calendar.is_rainy(world.month) and force == "":
		cover *= 0.4
	var span := view.size * 1.6
	for i in CLOUDS:
		if _h(i, 21) > cover:
			continue
		var drift := _t * (0.010 + 0.012 * _h(i, 22)) * (0.4 + _wind)
		var p := Vector2(fposmod(_h(i, 23) + drift, 1.0), fposmod(_h(i, 24) + drift * 0.35, 1.0))
		var at := view.position - view.size * 0.3 + p * span
		var radius := view.size.x * (0.10 + 0.10 * _h(i, 25))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, radius, Color(0.05, 0.07, 0.12, 0.07 + 0.08 * _rain))
		draw_circle(Vector2(radius * 0.6, radius * 0.2), radius * 0.7, Color(0.05, 0.07, 0.12, 0.06 + 0.06 * _rain))
	draw_set_transform(Vector2.ZERO)


## Движение воды: блики и круги от капель на водоёмах, струйки стока к цистернам,
## канал от родника, родник, паводок в сухом русле.
func _draw_water(near: Rect2) -> void:
	for p: Vector2 in _springs:
		if solid_water or not near.has_point(p):
			continue
		for k in 3:
			var phase := fposmod(_t * 0.5 + k / 3.0, 1.0)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
			draw_arc(Vector2.ZERO, 3.0 + 11.0 * phase, 0.0, TAU, 20, Color(GLINT_COLOR.r, GLINT_COLOR.g, GLINT_COLOR.b, 0.55 * (1.0 - phase)), 1.2)
		draw_set_transform(Vector2.ZERO)
	# Паводок: в сильный дождь по сухому руслу идёт мутная вода.
	if _rain > 0.45:
		var strength := (_rain - 0.45) / 0.55
		for i in _wadi.size():
			var p := _wadi[i]
			if not near.has_point(p):
				continue
			for k in 3:
				var phase := fposmod(_t * 0.9 + _h(i, 31 + k), 1.0)
				var from := p + Vector2(-26.0 + 52.0 * phase, -6.0 + 6.0 * k + 2.0 * sin(_t * 3.0 + i))
				draw_line(from, from + Vector2(10, 5), Color(FLOOD_COLOR.r, FLOOD_COLOR.g, FLOOD_COLOR.b, 0.75 * strength * sin(phase * PI)), 2.5)
	# Каналы к источникам: каменный жёлоб, по которому бежит вода, пока она есть.
	for ch: Dictionary in _channels:
		var from: Vector2 = ch["from"]
		var to: Vector2 = ch["to"]
		if solid_water or (not near.has_point(from) and not near.has_point(to)):
			continue
		draw_line(from, to, Color(0.42, 0.38, 0.32, 0.85), 4.0)
		draw_line(from, to, Color(0.74, 0.69, 0.58, 0.9), 2.0)
		if ch["flows"]:
			var steps := maxi(2, int(from.distance_to(to) / 26.0))
			for k in steps:
				var phase := fposmod(_t * 0.5 + float(k) / steps + _h(ch["salt"], 43), 1.0)
				draw_line(from.lerp(to, phase), from.lerp(to, minf(1.0, phase + 0.07)), Color(WATER_COLOR.r, WATER_COLOR.g, WATER_COLOR.b, 0.95), 1.8)
	for s: Dictionary in _stores:
		var mid: Vector2 = s["mid"]
		if solid_water or not near.has_point(mid):
			continue
		# Сток: в дождь вода бежит с клеток водосбора к устью хранилища.
		if _rain > 0.08:
			var feeds: Array = s["feeds"]
			for i in feeds.size():
				var phase := fposmod(_t * 0.7 + _h(i, 41 + s["id"]), 1.0)
				var a: Vector2 = feeds[i]
				var p := a.lerp(mid, phase)
				var q := a.lerp(mid, minf(1.0, phase + 0.16))
				draw_line(p, q, Color(WATER_COLOR.r, WATER_COLOR.g, WATER_COLOR.b, 0.85 * _rain * sin(phase * PI)), 1.6)
		if s["type"] == "flood_store" and _rain > 0.45:
			for k in 4:
				var phase := fposmod(_t * 1.1 + k * 0.25, 1.0)
				draw_circle(mid + Vector2(-30.0 + 30.0 * phase, 10.0 - 6.0 * phase), 2.0, Color(FLOOD_COLOR.r, FLOOD_COLOR.g, FLOOD_COLOR.b, 0.8 * sin(phase * PI)))
		# Канал: вода родника идёт в водоём круглый год.
		if s["canal"] != null:
			var from: Vector2 = s["canal"]
			draw_line(from, mid, Color(0.50, 0.46, 0.40, 0.8), 3.0)
			for k in 5:
				var phase := fposmod(_t * 0.45 + k * 0.2, 1.0)
				draw_line(from.lerp(mid, phase), from.lerp(mid, minf(1.0, phase + 0.08)), Color(WATER_COLOR.r, WATER_COLOR.g, WATER_COLOR.b, 0.9), 1.6)
		if s["type"] != "pool" or world.buildings[s["id"]]["stock"] <= 0:
			continue
		# Открытая вода: ветер гонит блики, дождь оставляет круги.
		for k in 4:
			var phase := fposmod(_t * (0.15 + 0.35 * _wind) + _h(k, 51 + s["id"]), 1.0)
			var at := mid + Vector2((-16.0 + 32.0 * phase) * _wind_dir, -5.0 + 4.0 * k + sin(_t * 2.0 + k) * 1.5)
			draw_line(at, at + Vector2(6, 0), Color(GLINT_COLOR.r, GLINT_COLOR.g, GLINT_COLOR.b, 0.6 * sin(phase * PI)), 1.2)
		if _rain > 0.08:
			for k in 5:
				var phase := fposmod(_t * 1.6 + _h(k, 61 + s["id"]), 1.0)
				var at := mid + Vector2(-16.0 + 32.0 * _h(k + floori(_t * 1.6 + _h(k, 61 + s["id"])), 62), -6.0 + 12.0 * _h(k, 63))
				draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, 1.0 + 5.0 * phase, 0.0, TAU, 12, Color(GLINT_COLOR.r, GLINT_COLOR.g, GLINT_COLOR.b, 0.7 * _rain * (1.0 - phase)), 1.0)
			draw_set_transform(Vector2.ZERO)


## Жизнь города: дым над пекарней и мастерскими, овцы на пастбище, очередь с кувшинами
## у источника, когда воды нет или водоносы не успевают.
func _draw_life(near: Rect2) -> void:
	for i in _smokes.size():
		var base := _smokes[i] + Vector2(6, -34)
		if not near.has_point(base):
			continue
		for k in 6:
			var phase := fposmod(_t * 0.28 + k / 6.0 + _h(i, 71), 1.0)
			var lean := _wind * _wind_dir * 46.0 * phase * phase
			var at := base + Vector2(lean + sin(_t * 1.3 + k) * 2.0, -44.0 * phase)
			draw_circle(at, 3.0 + 6.0 * phase, Color(0.82, 0.80, 0.78, 0.34 * (1.0 - phase) * (1.0 - 0.5 * _rain)))
	for entry: Dictionary in _pastures:
		var mid: Vector2 = entry["mid"]
		if not near.has_point(mid):
			continue
		# В дождь и без воды овцы сбиваются в кучу, в ясный день разбредаются.
		var spread := 0.35 if (_rain > 0.3 or entry["dry"]) else 1.0
		for k in 6:
			var salt: int = 81 + entry["id"] * 7 + k
			var wander := Vector2(sin(_t * (0.11 + 0.05 * _h(k, salt)) + TAU * _h(k, salt + 1)) * 40.0, cos(_t * (0.09 + 0.05 * _h(k, salt + 2)) + TAU * _h(k, salt + 3)) * 18.0) * spread
			var at := mid + wander
			var heading := 1.0 if cos(_t * (0.11 + 0.05 * _h(k, salt)) + TAU * _h(k, salt + 1)) > 0.0 else -1.0
			var nod := 1.5 if sin(_t * 1.5 + k) > 0.3 else 0.0
			draw_set_transform(at, 0.0, Vector2(1.0, 0.7))
			draw_circle(Vector2.ZERO, 4.2, Color(0.93, 0.91, 0.85))
			draw_set_transform(Vector2.ZERO)
			draw_circle(at + Vector2(4.5 * heading, -1.0 + nod), 1.8, Color(0.25, 0.22, 0.20))
	# Очередь у источника: воды в хранилищах нет или водоносы не успевают — люди
	# сами стоят с пустыми кувшинами.
	for i in _taps.size():
		var tap: Dictionary = _taps[i]
		var p: Vector2 = tap["mid"]
		if not near.has_point(p):
			continue
		for k in int(tap["waiting"]):
			var shuffle := sin(_t * 0.8 + k * 1.7 + i) * 1.5
			var foot := p + Vector2(-30.0 + 9.0 * k + shuffle, 30.0 + 2.0 * k)
			draw_line(foot, foot + Vector2(0, -9), Color(0.72, 0.30, 0.26), 4.0)
			draw_circle(foot + Vector2(0, -11), 2.6, Color(0.78, 0.60, 0.46))
			draw_circle(foot + Vector2(0, -15.5), 2.8, Color(0.70, 0.45, 0.30))


## Стая птиц пересекает небо; весной и осенью — перелёт, стаи больше.
func _draw_birds(view: Rect2) -> void:
	# На объёмной карте птицы настоящие (view/fauna.gd) — нарисованная стая не нужна.
	if _rain > 0.3 or _dust > 0.5 or relief.lens != null:
		return
	var period := 26.0
	var pass_no := floori(_t / period)
	var phase := fposmod(_t, period) / 9.0
	if phase > 1.0 or _h(pass_no, 91) < 0.25:
		return
	var migration: bool = world.month in BIRD_MONTHS
	var count := 11 if migration else 5
	var from := view.position + Vector2(-0.1 * view.size.x, view.size.y * (0.2 + 0.4 * _h(pass_no, 92)))
	var to := view.position + Vector2(1.1 * view.size.x, view.size.y * (0.1 + 0.4 * _h(pass_no, 93)))
	var lead := from.lerp(to, phase)
	var unit := view.size.x / 1600.0
	for k in count:
		# Клин: птицы по обе стороны от вожака.
		var row := (k + 1) / 2
		var side := 1.0 if k % 2 == 0 else -1.0
		var at := lead + Vector2(-18.0 * row, 9.0 * row * side) * unit
		var flap := sin(_t * 9.0 + k) * 3.0 * unit
		var color := Color(0.12, 0.12, 0.14, 0.85)
		draw_line(at, at + Vector2(-6.0 * unit, -3.0 * unit + flap), color, 1.5 * unit)
		draw_line(at, at + Vector2(-6.0 * unit, 3.0 * unit - flap), color, 1.5 * unit)


## Шарав: ветер с востока несёт пыль низко над землёй.
func _draw_dust(view: Rect2, zoom: float) -> void:
	if miniature and solid_water and _dust>.09:
		var direction=grains81
		for k in 165:
			var speed=.088+.175*_h(k,104)
			var offset=Vector2(_h(k,102),_h(k,103))+direction*storm.travel*speed*.17
			var grain=view.position+offset.posmod(1.)*view.size
			draw_line(grain,grain+direction*speed*34./zoom,Color(1.,.8,.51,.34*_dust*_h(k,106)),1.18/zoom)
		return
	if _dust < 0.03:
		return
	for i in 90:
		var speed := 0.10 + 0.15 * _h(i, 101)
		var x := fposmod(_h(i, 102) - _t * speed, 1.0)
		var y := fposmod(_h(i, 103) + sin(_t * 0.4 + i) * 0.01, 1.0)
		var at := view.position + Vector2(x, y) * view.size
		var length := (30.0 + 60.0 * _h(i, 104)) / zoom
		draw_line(at, at + Vector2(-length, length * 0.12), Color(DUST_COLOR.r, DUST_COLOR.g, DUST_COLOR.b, 0.30 * _dust * _h(i, 105)), 2.0 / zoom)


## Дождь: косые струи по ветру и всплески на земле. Чем дождливее месяц, тем гуще.
func _draw_rain(view: Rect2, zoom: float) -> void:
	if _rain < 0.02:
		return
	var slant := 0.25 + 0.5 * _wind
	var fall := Vector2(slant * _wind_dir, 1.0).normalized()
	var length := (10.0 + 14.0 * _rain) / zoom * (.7 if miniature else 1.)
	var color := Color(RAIN_COLOR.r, RAIN_COLOR.g, RAIN_COLOR.b, 0.30 + 0.25 * _rain)
	if miniature: color.a*=.68
	var drops := int(MAX_DROPS * _rain)
	var streaks := PackedVector2Array()
	streaks.resize(2 * drops)
	for i in drops:
		var speed := 1.3 + 0.9 * _h(i, 111)
		var y := fposmod(_h(i, 112) + _t * speed, 1.0)
		var x := fposmod(_h(i, 113) + _t * speed * slant * _wind_dir * 0.6, 1.0)
		var at := view.position + Vector2(x, y) * view.size
		streaks[i * 2] = at
		streaks[i * 2 + 1] = at + fall * length
	if drops: draw_multiline(streaks, color, 1.2 / zoom)
	for i in int(120 * _rain):
		var beat := _t * 2.2 + _h(i, 121)
		var phase := fposmod(beat, 1.0)
		var turn := floori(beat)
		var at := view.position + Vector2(_h(i + turn * 131, 122), _h(i + turn * 137, 123)) * view.size
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, (1.0 + 5.0 * phase) / zoom, 0.0, TAU, 10, Color(RAIN_COLOR.r, RAIN_COLOR.g, RAIN_COLOR.b, 0.5 * (1.0 - phase)), 1.0 / zoom)
	draw_set_transform(Vector2.ZERO)
