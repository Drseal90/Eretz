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
const Hud = preload("res://ui/hud.gd")
const HousePanel = preload("res://ui/house_panel.gd")
const HouseInfo = preload("res://sim/house_info.gd")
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
var map_view: Node2D
var cursor: Node2D
var camera: Camera2D
var hud: CanvasLayer
var house_panel: CanvasLayer

var _tool := ""
var _painting := false
var _panning := false
var _hover := Iso.NO_CELL
var _mouse := Vector2.ZERO
## Дом, открытый в окне дома, или NO_CELL. Для дома с выставки — дальний угол участка.
var _selected := Iso.NO_CELL
var _selected_showcase := false
## Выставка домов: вид дома -> дальний угол участка. Только для просмотра, не сохраняется.
var _showcase := {}


func _ready() -> void:
	TranslationServer.set_locale("ru")
	map_view = MapView.new()
	add_child(map_view)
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
	house_panel = HousePanel.new()
	add_child(house_panel)
	house_panel.closed.connect(_close_house)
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
	clock.progress = 0.0
	var mid := Vector2i(world.width / 2, world.height / 2)
	camera.position = Iso.cell_center(mid, world.level_at(mid))
	_hover = Iso.NO_CELL
	_close_house()
	_showcase.clear()
	map_view.set_showcase(_showcase)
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
				elif event.pressed and _tool == "":
					if map_view.showcase.has(_hover):
						_open_house(map_view.showcase[_hover][1], true)
					elif HouseInfo.can_open(world, _hover):
						_open_house(_hover)
					else:
						_close_house()
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					hud.select_tool("")
					_close_house()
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
			KEY_ESCAPE:
				if _selected != Iso.NO_CELL:
					_close_house()
				else:
					hud.select_tool("")
			KEY_SPACE: _on_action("speed0" if clock.speed != 0 else "speed1")
			KEY_F5: _on_action("save")
			KEY_F9: _on_action("load")
			KEY_G: _on_action("grid")
			KEY_H: _on_action("showcase")


func _move_camera(offset: Vector2) -> void:
	var reach := Vector2(world.width + world.height, world.width + world.height) * Vector2(Iso.HALF_W, Iso.HALF_H)
	var p := camera.position + offset
	camera.position = Vector2(clampf(p.x, -reach.x * 0.5, reach.x * 0.5), clampf(p.y, 0.0, reach.y))


func _zoom(factor: float) -> void:
	var z := clampf(camera.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)


func _apply_tool(cell: Vector2i, report: bool) -> void:
	if map_view.showcase.has(cell):
		if _tool == "demolish":
			var origin: Vector2i = map_view.showcase[cell][1]
			_showcase.erase(map_view.showcase[cell][0])
			map_view.set_showcase(_showcase)
			if _selected == origin and _selected_showcase:
				_close_house()
		elif report:
			hud.show_message(tr(World.REFUSE_OCCUPIED))
		return
	var refusal := ""
	match _tool:
		"road": refusal = world.place_road(cell)
		"house": refusal = world.place_house(cell)
		"demolish": refusal = world.demolish(cell)
		_: refusal = world.place_building(_tool, cell)
	if refusal != "" and report:
		hud.show_message(tr(refusal))


func _check_tool(cell: Vector2i) -> String:
	if map_view.showcase.has(cell):
		return "" if _tool == "demolish" else World.REFUSE_OCCUPIED
	match _tool:
		"road": return world.check_road(cell)
		"house": return world.check_house(cell)
		"demolish": return world.check_demolish(cell)
		"": return ""
	return world.check_building(_tool, cell)


func _update_cursor() -> void:
	# Без инструмента дом под указателем показывается открытым, его можно открыть щелчком.
	var hover_house := Iso.NO_CELL
	if _tool == "" and map_view.showcase.has(_hover):
		hover_house = map_view.showcase[_hover][1]
	elif _tool == "" and _hover != Iso.NO_CELL and HouseInfo.can_open(world, _hover):
		hover_house = _hover
	map_view.set_open_houses(hover_house, _selected)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover_house != Iso.NO_CELL else Input.CURSOR_ARROW)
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
	if map_view.showcase.has(c):
		parts.append(tr("HOUSE_" + String(map_view.showcase[c][0]).to_upper()))
		parts.append(tr("INFO_SHOWCASE"))
	elif world.terrain_at(c) == Terrain.SPRING:
		parts.append(tr("INFO_SERVES") % Balance.SPRING_JUGS)
	elif world.has_road(c):
		parts.append(tr("INFO_ROAD"))
	elif world.has_house(c):
		var hs: Dictionary = world.houses[world.index_of(c)]
		if not world.house_has_road(c):
			parts.append(tr("INFO_PLOT"))
		elif hs["people"] == 0:
			parts.append(tr("INFO_PLOT_EMPTY"))
		else:
			parts.append(tr("INFO_HUT") if hs["level"] >= 2 else tr("INFO_TENT"))
			parts.append(tr("INFO_PEOPLE") % [hs["people"], world.house_capacity(hs["level"])])
			parts.append(tr(["INFO_WATER_NONE", "INFO_WATER_LOW", "INFO_WATER_FULL"][hs["water"]]))
			parts.append(tr("INFO_BREAD") % hs["bread"])
	elif id != 0:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		parts.append(tr("BUILD_" + type.to_upper()))
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0:
			parts.append(tr("INFO_WORKERS") % [b["workers"], need])
		match type:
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
		people, world.free_housing(), world.report.get("employed", 0), world.report.get("jobs", 0),
	])
	hud.set_stocks(tr("INFO_STOCKS") % [world.wheat_total(), world.flour_total(), world.bread_total(), world.stock_of("pool")])
	var lines := PackedStringArray()
	for trouble in Month.troubles(world):
		var text := tr(trouble[0])
		lines.append(text % trouble[1] if text.contains("%d") else text)
	hud.set_troubles("\n".join(lines))
	_refresh_house()


# --- Окно дома ---

func _open_house(c: Vector2i, from_showcase := false) -> void:
	_selected = c
	_selected_showcase = from_showcase
	_refresh_house()


func _close_house() -> void:
	_selected = Iso.NO_CELL
	_selected_showcase = false
	if house_panel != null:
		house_panel.hide_house()


## Обновляет окно дома; если дом опустел или снесён — закрывает окно.
func _refresh_house() -> void:
	if _selected == Iso.NO_CELL:
		return
	var info := {}
	if _selected_showcase:
		var entry: Array = map_view.showcase.get(_selected, [])
		if not entry.is_empty():
			info = HouseInfo.describe_kind(entry[0])
	else:
		info = HouseInfo.describe(world, _selected)
	if info.is_empty():
		_close_house()
	else:
		house_panel.show_house(info)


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
		"showcase":
			_build_showcase()
		"speed0", "speed1", "speed2", "speed3":
			clock.set_speed(int(action.trim_prefix("speed")))
			hud.set_speed(clock.speed)


# --- Отладка: запуск с параметрами после "--" ---
# --demo         построить пробную улицу с участками
# --save, --load  сохранить или загрузить игру тем же путём, что и кнопки
# --paint-test   провести мышью с зажатой кнопкой и напечатать, что построилось
# --months=<N>   сразу прожить N месяцев
# --open-house  открыть окно первого заселённого дома
# --showcase     поставить выставку всех девяти домов
# --open-showcase=<вид>  открыть окно дома с выставки (tent, hut, palace…)
# --shot-delay=<сек>     подождать перед снимком
# --shot=<файл>  сохранить снимок экрана и выйти

func _run_debug_args() -> void:
	var shot := ""
	var shot_delay := 0.0
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo":
			_build_demo()
		elif arg == "--save":
			_on_action("save")
		elif arg == "--load":
			_on_action("load")
		elif arg == "--paint-test":
			await _paint_test()
		elif arg == "--open-house":
			for i in world.houses:
				if world.houses[i]["people"] > 0:
					_open_house(world.cell_of(i))
					camera.position = Iso.cell_center(_selected, world.level_at(_selected))
					break
		elif arg == "--showcase":
			_build_showcase()
		elif arg.begins_with("--open-showcase="):
			var kind := arg.trim_prefix("--open-showcase=")
			if _showcase.has(kind):
				_open_house(_showcase[kind], true)
				camera.position = Iso.cell_center(_selected, world.level_at(_selected))
		elif arg.begins_with("--shot-delay="):
			shot_delay = float(arg.trim_prefix("--shot-delay="))
		elif arg == "--grid":
			map_view.show_grid = true
		elif arg.begins_with("--months="):
			for i in int(arg.trim_prefix("--months=")):
				var rep := Month.advance(world)
				print("MONTH %d/%d people=%d %s" % [world.month, world.year, world.population(), rep])
			for i in 30:
				walkers.spawn()
		elif arg.begins_with("--zoom="):
			_zoom(float(arg.trim_prefix("--zoom=")) / camera.zoom.x)
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	if shot != "":
		for i in 12:
			await get_tree().process_frame
		if shot_delay > 0.0:
			await get_tree().create_timer(shot_delay).timeout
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


func _build_demo() -> void:
	var mid := Vector2i(world.width / 2, world.height / 2)
	for d in range(-14, 15):
		world.place_road(mid + Vector2i(d, 0))
		world.place_road(mid + Vector2i(-6, d))
	for d in range(-12, 13, 1):
		world.place_house(mid + Vector2i(d, 1))
		world.place_house(mid + Vector2i(d, -2))
	for d in range(-3, 4):
		world.place_house(mid + Vector2i(10 + d, 8))
	# Постройки этапа 1: каждая ставится на первое годное место у дороги.
	for type in ["well", "well", "pool", "field", "field", "field", "granary", "quern", "bakery"]:
		_demo_building(type, mid)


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


## Выставка домов: все девять домов по картинкам ставятся рядом с серединой экрана
## на свободную ровную землю. Они только для просмотра: в них не живут, они не
## сохраняются; убрать — инструментом «Снос».
func _build_showcase() -> void:
	_showcase.clear()
	map_view.set_showcase(_showcase)
	var center := Iso.pick(world, camera.position)
	if center == Iso.NO_CELL:
		center = Vector2i(world.width / 2, world.height / 2)
	var taken := {}
	for kind in HouseInfo.ORDER:
		var size: int = HouseInfo.CATALOG[kind]["size"]
		var best := Iso.NO_CELL
		for radius in range(0, 30):
			for y in range(center.y - radius, center.y + radius + 1):
				for x in range(center.x - radius, center.x + radius + 1):
					if maxi(absi(x - center.x), absi(y - center.y)) != radius:
						continue
					var c := Vector2i(x, y)
					if _showcase_fits(c, size, taken) and (best == Iso.NO_CELL or (c - center).length_squared() < (best - center).length_squared()):
						best = c
			if best != Iso.NO_CELL:
				break
		if best == Iso.NO_CELL:
			continue
		_showcase[kind] = best
		# Вокруг дома оставляем проход, чтобы картинки соседей не наползали друг на друга.
		for dy in range(-2, size + 2):
			for dx in range(-2, size + 2):
				taken[best + Vector2i(dx, dy)] = true
	map_view.set_showcase(_showcase)
	hud.show_message(tr("MSG_SHOWCASE") % _showcase.size())


func _showcase_fits(origin: Vector2i, size: int, taken: Dictionary) -> bool:
	var lv: int = world.level_at(origin) if world.in_bounds(origin) else 0
	for c in World.footprint(origin, size):
		if not world.in_bounds(c) or taken.has(c) or not world.is_free(c):
			return false
		if not Terrain.can_build(world.terrain_at(c)) or world.level_at(c) != lv:
			return false
	return true
