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
const Hud = preload("res://ui/hud.gd")

const MAP_SIZE := 80
const FIRST_SEED := 1020
const SAVE_PATH := "user://saves/slot1.json"
const PAN_SPEED := 900.0
const ZOOM_MIN := 0.4
const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.15

var world: RefCounted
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
	_run_debug_args()


func _new_world(seed_value: int) -> RefCounted:
	var w := World.new()
	MapGen.generate(w, MAP_SIZE, MAP_SIZE, seed_value)
	return w


func _use_world(w: RefCounted) -> void:
	world = w
	world.changed.connect(_update_counts)
	map_view.set_world(world)
	var mid := Vector2i(world.width / 2, world.height / 2)
	camera.position = Iso.cell_center(mid, world.level_at(mid))
	_hover = Iso.NO_CELL
	_update_counts()


func _process(delta: float) -> void:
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
		match event.keycode:
			KEY_1: hud.select_tool("road")
			KEY_2: hud.select_tool("house")
			KEY_3: hud.select_tool("demolish")
			KEY_ESCAPE: hud.select_tool("")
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
	if refusal != "" and report:
		hud.show_message(tr(refusal))


func _check_tool(cell: Vector2i) -> String:
	match _tool:
		"road": return world.check_road(cell)
		"house": return world.check_house(cell)
		"demolish": return world.check_demolish(cell)
	return ""


func _update_cursor() -> void:
	if _hover == Iso.NO_CELL:
		cursor.show_cell(Iso.NO_CELL, 0, CursorView.NEUTRAL)
		hud.set_info("")
		return
	var color: Color = CursorView.NEUTRAL
	if _tool != "":
		color = CursorView.ALLOWED if _check_tool(_hover) == "" else CursorView.REFUSED
	var lv: int = world.level_at(_hover)
	cursor.show_cell(_hover, lv, color)
	var parts := PackedStringArray([
		"%s %d, %d" % [tr("INFO_CELL"), _hover.x, _hover.y],
		tr(Terrain.name_key(world.terrain_at(_hover))),
		"%s %d" % [tr("INFO_LEVEL"), lv],
	])
	if world.has_road(_hover):
		parts.append(tr("INFO_ROAD"))
	elif world.has_house(_hover):
		parts.append(tr("INFO_TENT") if world.house_has_road(_hover) else tr("INFO_PLOT"))
	hud.set_info(" · ".join(parts))


func _update_counts() -> void:
	hud.set_counts(tr("INFO_COUNTS") % [world.road_count(), world.houses.size(), world.settled_count()])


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


# --- Отладка: запуск с параметрами после "--" ---
# --demo         построить пробную улицу с участками
# --save, --load  сохранить или загрузить игру тем же путём, что и кнопки
# --paint-test   провести мышью с зажатой кнопкой и напечатать, что построилось
# --shot=<файл>  сохранить снимок экрана и выйти

func _run_debug_args() -> void:
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--demo":
			_build_demo()
		elif arg == "--save":
			_on_action("save")
		elif arg == "--load":
			_on_action("load")
		elif arg == "--paint-test":
			await _paint_test()
		elif arg == "--grid":
			map_view.show_grid = true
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
	print("PAINT-TEST painted=%d after_release=%d after_demolish_one=%d" % [painted, idle, after_demolish])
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
	hud.select_tool("house")
