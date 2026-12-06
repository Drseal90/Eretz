extends Node2D
## Главная сцена: связывает мир (sim), отрисовку (view) и панель (ui),
## разбирает мышь и клавиатуру.

const World = preload("res://sim/world.gd")
const MapGen = preload("res://sim/map_gen.gd")
const SaveGame = preload("res://sim/save_game.gd")
const Terrain = preload("res://sim/terrain.gd")
const Iso = preload("res://view/iso.gd")
const MapView = preload("res://view/map_view.gd")
const CursorView = preload("res://view/cursor_view.gd")
const WalkersView = preload("res://view/walkers_view.gd")
const OverlayView = preload("res://view/overlay_view.gd")
const Hud = preload("res://ui/hud.gd")
const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Roads = preload("res://sim/roads.gd")
const Clock = preload("res://sim/clock.gd")
const Month = preload("res://sim/month.gd")

const MAP_SIZE := 80
const FIRST_SEED := 1020
const SAVE_PATH := "user://saves/slot1.json"
const PAN_SPEED := 900.0
const ZOOM_MIN := 0.4
const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.15

var world: RefCounted
var clock := Clock.new()
var walkers: Node2D
var overlay: Node2D
var map_view: Node2D
var cursor: Node2D
var camera: Camera2D
var hud: CanvasLayer

var _tool := ""
var _painting := false
var _panning := false
var _hover := Iso.NO_CELL
var _mouse := Vector2.ZERO


func _ready() -> void:
	TranslationServer.set_locale("ru")
	map_view = MapView.new()
	add_child(map_view)
	overlay = OverlayView.new()
	add_child(overlay)
	walkers = WalkersView.new()
	add_child(walkers)
	cursor = CursorView.new()
	add_child(cursor)
	camera = Camera2D.new()
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	hud.tool_selected.connect(_on_tool_selected)
	hud.action_requested.connect(_on_action)
	_mouse = get_viewport().get_mouse_position()
	_use_world(_new_world(FIRST_SEED))
	hud.set_speed(clock.speed)
	_run_debug_args()


func _new_world(seed_value: int) -> RefCounted:
	var w := World.new()
	MapGen.generate(w, MAP_SIZE, MAP_SIZE, seed_value)
	return w


func _use_world(w: RefCounted) -> void:
	world = w
	world.changed.connect(_update_counts)
	map_view.set_world(world)
	walkers.set_world(world)
	overlay.set_world(world)
	clock.progress = 0.0
	var mid := Vector2i(world.width / 2, world.height / 2)
	camera.position = Iso.cell_center(mid, world.level_at(mid))
	_hover = Iso.NO_CELL
	_update_counts()


func _process(delta: float) -> void:
	for i in clock.tick(delta):
		Month.advance(world)
	walkers.speed = clock.multiplier()

	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1
	if move != Vector2.ZERO:
		_move_camera(move.normalized() * PAN_SPEED * delta / camera.zoom.x)

	var cell := Iso.pick(world, get_canvas_transform().affine_inverse() * _mouse)
	if cell != _hover:
		_hover = cell
		if _painting:
			_apply_tool(cell, false)
	_update_cursor()


## Положение указателя запоминаем по событиям мыши, в том числе над панелью.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_painting = event.pressed and _tool != ""
				if _painting:
					_apply_tool(_hover, true)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					hud.select_tool("")
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(1.0 / ZOOM_STEP)
	elif event is InputEventMouseMotion and _panning:
		_move_camera(-event.relative / camera.zoom.x)
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.keycode - KEY_1
		if number >= 0 and number < Hud.TOOLS.size():
			hud.select_tool(Hud.TOOLS[number])
			return
		match event.keycode:
			KEY_ESCAPE: hud.select_tool("")
			KEY_SPACE: _on_action("speed0" if clock.speed != 0 else "speed1")
			KEY_F1: _on_action("layer_water")
			KEY_F2: _on_action("layer_bread")
			KEY_F3: _on_action("layer_services")
			KEY_F4: _on_action("layer_troubles")
			KEY_F5: _on_action("save")
			KEY_F9: _on_action("load")
			KEY_G: _on_action("grid")


func _move_camera(offset: Vector2) -> void:
	var reach := Vector2(world.width + world.height, world.width + world.height) * Vector2(Iso.HALF_W, Iso.HALF_H)
	var p := camera.position + offset
	camera.position = Vector2(clampf(p.x, -reach.x * 0.5, reach.x * 0.5), clampf(p.y, 0.0, reach.y))


func _zoom(factor: float) -> void:
	var z := clampf(camera.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)


func _apply_tool(cell: Vector2i, report: bool) -> void:
	var refusal := ""
	match _tool:
		"road": refusal = world.place_road(cell)
		"house": refusal = world.place_house(cell)
		"demolish": refusal = world.demolish(cell)
		_: refusal = world.place_building(_tool, cell)
	if refusal != "" and report:
		hud.show_message(tr(refusal))


func _check_tool(cell: Vector2i) -> String:
	match _tool:
		"road": return world.check_road(cell)
		"house": return world.check_house(cell)
		"demolish": return world.check_demolish(cell)
		"": return ""
	return world.check_building(_tool, cell)


func _update_cursor() -> void:
	overlay.set_preview(_tool, _hover)
	if _hover == Iso.NO_CELL:
		cursor.show_cell(Iso.NO_CELL, 0, CursorView.NEUTRAL)
		hud.set_info("")
		return
	var color: Color = CursorView.NEUTRAL
	if _tool != "":
		color = CursorView.ALLOWED if _check_tool(_hover) == "" else CursorView.REFUSED
	var lv: int = world.level_at(_hover)
	var size: int = Balance.BUILDINGS[_tool]["size"] if Balance.BUILDINGS.has(_tool) else 1
	cursor.show_cell(_hover, lv, color, size)
	hud.set_info(" · ".join(_cell_info(_hover)))


## Что известно о клетке под указателем.
func _cell_info(c: Vector2i) -> PackedStringArray:
	var parts := PackedStringArray([
		tr(Terrain.name_key(world.terrain_at(c))),
		"%s %d" % [tr("INFO_LEVEL"), world.level_at(c)],
	])
	var id: int = world.building_at(c)
	if world.terrain_at(c) == Terrain.SPRING:
		parts.append(tr("INFO_SERVES") % Balance.SPRING_JUGS)
	elif world.has_road(c):
		parts.append(tr("INFO_ROAD"))
	elif world.has_house(c):
		var hs: Dictionary = world.houses[world.index_of(c)]
		if not world.house_has_road(c):
			parts.append(tr("INFO_PLOT"))
		elif hs["people"] == 0:
			var dry: bool = world.report.has("arrived") and not hs["water_ok"]
			parts.append(tr("INFO_PLOT_NO_WATER") if dry else tr("INFO_PLOT_EMPTY"))
		else:
			parts.append(tr("HOUSE_%d" % hs["level"]))
			parts.append(tr("INFO_PEOPLE") % [hs["people"], world.house_capacity(hs["level"])])
			if hs["people"] < world.house_capacity(hs["level"]) and hs["water_room"] == 0 and world.report.has("arrived"):
				parts.append(tr("INFO_NO_WATER_ROOM"))
			parts.append(tr(["INFO_WATER_NONE", "INFO_WATER_LOW", "INFO_WATER_FULL"][hs["water"]]))
			parts.append(tr("INFO_BREAD") % hs["bread"])
			if world.cistern_capacity(hs["level"]) > 0:
				parts.append(tr("INFO_CISTERN") % hs["cistern"])
			if hs["level"] >= Balance.MAX_HOUSE_LEVEL - 1:
				parts.append(tr("INFO_APPEAL") % [world.appeal_at(c), Balance.APPEAL_FOR_NOBLE])
			# Причины: что пропало и чего не хватает для роста.
			var fading := PackedStringArray()
			for pair in Month.fading(hs):
				fading.append(tr("NEED_" + pair[0].to_upper()))
			if not fading.is_empty():
				parts.append(tr("INFO_FADING") % ", ".join(fading))
			elif hs["level"] >= Balance.MAX_HOUSE_LEVEL:
				parts.append(tr("INFO_MAX_LEVEL"))
			elif not hs["status"].is_empty():
				var missing := PackedStringArray()
				for need in Month.next_level_missing(hs):
					missing.append(tr("NEED_" + need.to_upper()))
				parts.append(tr("INFO_NEXT") % ", ".join(missing))
	elif id != 0:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		parts.append(tr("BUILD_" + type.to_upper()))
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0:
			parts.append(tr("INFO_WORKERS") % [b["workers"], need])
		if Balance.BUILDINGS[type].has("service"):
			parts.append(tr("NEED_" + Balance.BUILDINGS[type]["service"].to_upper()))
			parts.append(tr("INFO_WALKER") % Balance.SERVICE_REACH)
		match type:
			"garden": parts.append(tr("INFO_GARDEN"))
			"well": parts.append(tr("INFO_SERVES") % Balance.WELL_JUGS)
			"pool": parts.append(tr("INFO_POOL") % [b["stock"], Balance.POOL_CAPACITY])
			"field":
				parts.append(tr("INFO_FIELD") % [roundi(world.field_fertility(id) * 100), roundi(b["sown"] * 100), b["stock"]])
			"granary": parts.append(tr("INFO_GRANARY") % [b["stock"], Balance.GRANARY_CAPACITY])
			"quern": parts.append(tr("INFO_FLOUR") % b["stock"])
			"bakery": parts.append(tr("INFO_BREAD") % b["stock"])
	return parts


## Обновляет панель: календарь, население, запасы, беды.
func _update_counts() -> void:
	var m: int = world.month
	var month_name := tr("MONTH_NUMBER") % m
	if Calendar.name_key(m) != "":
		month_name = "%s (%s)" % [tr(Calendar.name_key(m)), month_name]
	hud.set_calendar("%s, %s · %s · %s" % [
		month_name, tr("INFO_YEAR") % world.year,
		tr("SEASON_RAINY") if Calendar.is_rainy(m) else tr("SEASON_DRY"),
		tr(Calendar.farm_key(m)),
	])
	var people: int = world.population()
	hud.set_population(tr("INFO_POPULATION") % [
		people, world.free_housing(), world.fields_feed(), world.report.get("employed", 0), world.report.get("jobs", 0),
	])
	hud.set_stocks(tr("INFO_STOCKS") % [world.wheat_total(), world.flour_total(), world.bread_total(), world.stock_of("pool")])
	var lines := PackedStringArray()
	for trouble in Month.troubles(world):
		var text := tr(trouble[0])
		lines.append(text % trouble[1] if text.contains("%d") else text)
	hud.set_troubles("\n".join(lines))


func _on_tool_selected(tool: String) -> void:
	_tool = tool
	_painting = false


func _on_action(action: String) -> void:
	match action:
		"save":
			hud.show_message(tr("MSG_SAVED") if SaveGame.save(world, SAVE_PATH) else tr("MSG_SAVE_FAILED"))
		"load":
			if not FileAccess.file_exists(SAVE_PATH):
				hud.show_message(tr("MSG_NO_SAVE"))
				return
			var loaded := SaveGame.load_world(SAVE_PATH)
			if loaded == null:
				hud.show_message(tr("MSG_LOAD_FAILED"))
				return
			_use_world(loaded)
			hud.show_message(tr("MSG_LOADED"))
		"new":
			_use_world(_new_world(randi() % 100000))
			hud.show_message(tr("MSG_NEW_MAP"))
		"grid":
			map_view.show_grid = not map_view.show_grid
		"layer_water", "layer_bread", "layer_services", "layer_troubles":
			var layer := action.trim_prefix("layer_")
			overlay.set_layer("" if overlay.layer == layer else layer)
			hud.show_layer(overlay.layer)
			if overlay.layer == "":
				hud.show_message(tr("LAYER_OFF"))
			else:
				hud.show_message(tr("LAYER_%s_HINT" % layer.to_upper()), 12.0)
		"speed0", "speed1", "speed2", "speed3":
			clock.set_speed(int(action.trim_prefix("speed")))
			hud.set_speed(clock.speed)


# --- Отладка: запуск с параметрами после "--" ---
# --demo         построить пробную улицу с участками
# --town         ровная карта с продуманным городом: богатая улица, службы, рабочая улица
# --save, --load  сохранить или загрузить игру тем же путём, что и кнопки
# --paint-test   провести мышью с зажатой кнопкой и напечатать, что построилось
# --months=<N>   сразу прожить N месяцев
# --layer=<имя>  включить слой: water, bread, services, troubles
# --shot=<файл>  сохранить снимок экрана и выйти

func _run_debug_args() -> void:
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo":
			_build_demo()
		elif arg == "--town":
			_build_town()
		elif arg == "--save":
			_on_action("save")
		elif arg == "--load":
			_on_action("load")
		elif arg == "--paint-test":
			await _paint_test()
		elif arg == "--grid":
			map_view.show_grid = true
		elif arg.begins_with("--months="):
			for i in int(arg.trim_prefix("--months=")):
				var rep := Month.advance(world)
				print("MONTH %d/%d people=%d feed=%d wheat=%d flour=%d bread=%d %s" % [world.month, world.year, world.population(), world.fields_feed(), world.wheat_total(), world.flour_total(), world.bread_total(), rep])
			for i in 30:
				walkers.spawn()
		elif arg.begins_with("--layer="):
			_on_action("layer_" + arg.trim_prefix("--layer="))
		elif arg.begins_with("--zoom="):
			_zoom(float(arg.trim_prefix("--zoom=")) / camera.zoom.x)
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	if shot != "":
		for i in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _paint_test() -> void:
	var before: int = world.road_count()
	hud.select_tool("road")
	await _fake_mouse(Vector2(700, 520), -1)
	await _fake_mouse(Vector2(700, 520), 1)
	for i in 12:
		await _fake_mouse(Vector2(700 + i * 16, 520 + i * 8), -1)
	await _fake_mouse(Vector2(892, 616), 0)
	var painted: int = world.road_count() - before
	await _fake_mouse(Vector2(1100, 300), -1)
	var idle: int = world.road_count() - before - painted
	hud.select_tool("demolish")
	await _fake_mouse(Vector2(700, 520), 1)
	await _fake_mouse(Vector2(700, 520), 0)
	var after_demolish: int = world.road_count() - before
	hud.select_tool("field")
	await _fake_mouse(Vector2(900, 420), -1)
	await _fake_mouse(Vector2(900, 420), 1)
	await _fake_mouse(Vector2(900, 420), 0)
	print("PAINT-TEST painted=%d after_release=%d after_demolish_one=%d buildings=%d" % [painted, idle, after_demolish, world.buildings.size()])
	hud.select_tool("")


## Подставная мышь: state -1 — движение, 1 — нажать левую, 0 — отпустить.
func _fake_mouse(pos: Vector2, state: int) -> void:
	var event: InputEventMouse
	if state == -1:
		event = InputEventMouseMotion.new()
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = state == 1
		event = button
	event.position = pos
	event.global_position = pos
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## Продуманный город на ровной пашне: слева дома у садов (растут до знати), в середине
## службы и хлеб, справа рабочая улица, поля вдоль дороги.
func _build_town() -> void:
	var w := World.new()
	w.setup(40, 24)
	w.terrain.fill(Terrain.FERTILE)
	_use_world(w)
	for x in 40:
		w.place_road(Vector2i(x, 10))
	for x in [2, 12, 22, 36, 28, 34, 0]:
		w.place_building("well", Vector2i(x, 9))
	for x in range(5, 7):
		w.place_house(Vector2i(x, 9))
	for x in range(4, 8):
		w.place_building("garden", Vector2i(x, 8))
	for x in range(14, 22):
		w.place_house(Vector2i(x, 9))
	for x in [0, 4, 8, 11, 32, 36]:
		w.place_building("field", Vector2i(x, 11))
	# Рабочая улица: здесь живут те, кто кормит город.
	for c in [Vector2i(37, 9), Vector2i(38, 9), Vector2i(39, 9), Vector2i(23, 11), Vector2i(25, 11), Vector2i(27, 11), Vector2i(30, 11), Vector2i(31, 11), Vector2i(35, 11), Vector2i(39, 11)]:
		w.place_house(c)
	var plan := [
		["market", 14, 11], ["altar", 17, 11], ["court", 19, 11], ["scribe_house", 22, 11],
		["healer_house", 24, 11], ["guard_post", 26, 11], ["granary", 28, 11],
		["granary", 28, 7], ["field", 24, 6], ["quern", 30, 9], ["bakery", 26, 9],
		["quern", 29, 9], ["quern", 31, 9], ["quern", 33, 9],
		["bakery", 23, 9], ["bakery", 25, 9], ["bakery", 27, 9],
	]
	for entry in plan:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))


func _build_demo() -> void:
	var mid := Vector2i(world.width / 2, world.height / 2)
	for d in range(-14, 15):
		world.place_road(mid + Vector2i(d, 0))
		world.place_road(mid + Vector2i(-6, d))
	for d in range(-12, 13, 1):
		if d % 3 != 0:
			world.place_house(mid + Vector2i(d, 1))
	# Постройки этапа 1: каждая ставится на первое годное место у дороги.
	for type in ["well", "well", "well", "pool", "field", "field", "field", "field", "field",
			"granary", "quern", "quern", "quern", "bakery", "bakery", "bakery",
			"market", "altar", "court", "scribe_house", "healer_house", "guard_post"]:
		_demo_building(type, mid)
	for d in range(-12, 13, 3):
		world.place_building("garden", mid + Vector2i(d, 1))


## Ставит постройку на ближайшее к mid место, с которого есть выход на дорогу.
func _demo_building(type: String, mid: Vector2i) -> void:
	var best := Iso.NO_CELL
	for y in range(mid.y - 16, mid.y + 17):
		for x in range(mid.x - 16, mid.x + 17):
			var c := Vector2i(x, y)
			if world.check_building(type, c) != "":
				continue
			if Roads.access(world, World.footprint(c, Balance.BUILDINGS[type]["size"])).is_empty():
				continue
			if best == Iso.NO_CELL or (c - mid).length_squared() < (best - mid).length_squared():
				best = c
	if best != Iso.NO_CELL:
		world.place_building(type, best)
