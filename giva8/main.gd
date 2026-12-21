extends Node2D
## Главная сцена: связывает мир (sim), отрисовку (view) и панель (ui),
## разбирает мышь и клавиатуру.

const World = preload("res://giva8/sim/world.gd")
const MapGen = preload("res://giva8/sim/map_gen.gd")
const SaveGame = preload("res://sim/save_game.gd")
const Terrain = preload("res://giva8/sim/terrain.gd")
const Iso = preload("res://giva8/view/iso.gd")
const MapView = preload("res://giva8/view/map_view.gd")
const CursorView = preload("res://giva8/view/cursor_view.gd")
const WalkersView = preload("res://giva8/view/walkers_view.gd")
const WaterFx = preload("res://giva8/view/water_fx.gd")
const OverlayView = preload("res://giva8/view/overlay_view.gd")
const Hud = preload("res://giva8/ui/hud.gd")
const HousePanel = preload("res://giva8/ui/house_panel.gd")
const HouseInfo = preload("res://giva8/sim/house_info.gd")
const Balance = preload("res://giva8/data/balance.gd")
const Calendar = preload("res://giva8/sim/calendar.gd")
const Roads = preload("res://giva8/sim/roads.gd")
const Clock = preload("res://giva8/sim/clock.gd")
const Month = preload("res://giva8/sim/month.gd")
const Simulation = preload("res://sim/month.gd")
const MapFile = preload("res://giva8/sim/map_file.gd")
const MapEdit = preload("res://giva8/sim/map_edit.gd")
const MapCheck = preload("res://giva8/sim/map_check.gd")
const Water = preload("res://sim/water.gd")

## Карта, с которой открывается игра; если её нет — пробная из генератора.
const FIRST_MAP := "giva"
## Приставка инструментов редактора карт.
const EDIT := "ed:"
const MAP_SIZE := 80
const FIRST_SEED := 1020
const SAVE_PATH := SaveGame.SLOT8
const PAN_SPEED := 900.0
const ZOOM_MIN := 0.15
const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.15

var world: RefCounted
var clock := Clock.new()
var walkers: Node2D
var water_fx: Node2D
var overlay: Node2D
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
## Включён ли редактор карт и какой стороной кисть.
var _editor := false
var _brush := 1
## Дом, открытый в окне дома, или NO_CELL. Для дома с выставки — дальний угол участка.
var _selected := Iso.NO_CELL
var _selected_showcase := false
## Выставка домов: вид дома -> дальний угол участка. Только для просмотра, не сохраняется.
var _showcase := {}


func _ready() -> void:
	TranslationServer.remove_translation(load("res://locale/strings.ru.translation"))
	TranslationServer.add_translation(load("res://giva8/locale/strings.ru.translation"))
	TranslationServer.set_locale("ru")
	map_view = MapView.new()
	add_child(map_view)
	water_fx = WaterFx.new()
	add_child(water_fx)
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
	house_panel = HousePanel.new()
	add_child(house_panel)
	house_panel.closed.connect(_close_house)
	_mouse = get_viewport().get_mouse_position()
	var first := MapFile.load_map(MapFile.ROOT.path_join(FIRST_MAP))
	_use_world(first if first != null else _new_world(FIRST_SEED))
	hud.set_speed(clock.speed)
	hud.set_brush(_brush)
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
	water_fx.set_world(world)
	overlay.set_world(world)
	clock.progress = 0.0
	var mid := Vector2i(world.width / 2, world.height / 2)
	camera.position = Iso.cell_center(mid, world.level_at(mid))
	_hover = Iso.NO_CELL
	if _editor:
		hud.set_editor(true, world.map_name)
	_close_house()
	_showcase.clear()
	map_view.set_showcase(_showcase)
	_update_counts()


func _process(delta: float) -> void:
	for i in clock.tick(delta):
		var month_rep := Simulation.advance(world)
		if month_rep["caravan"] != "":
			hud.show_message(_caravan_text(), 12.0)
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
	if move != Vector2.ZERO and not hud.is_typing():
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
				get_viewport().gui_release_focus()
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
			KEY_F1: _on_action("layer_water")
			KEY_F2: _on_action("layer_bread")
			KEY_F3: _on_action("layer_services")
			KEY_F4: _on_action("layer_troubles")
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
	if not _tool.begins_with(EDIT) and map_view.showcase.has(cell):
		if _tool == "demolish":
			var origin: Vector2i = map_view.showcase[cell][1]
			_showcase.erase(map_view.showcase[cell][0])
			map_view.set_showcase(_showcase)
			if _selected == origin and _selected_showcase:
				_close_house()
		elif report:
			hud.show_message(tr(World.REFUSE_OCCUPIED))
		return
	var refusal: String
	if _tool.begins_with(EDIT):
		if cell == Iso.NO_CELL:
			return
		refusal = MapEdit.apply(world, _tool.trim_prefix(EDIT), cell, _brush)
	else:
		refusal = world.buy(_tool, cell)
	if refusal != "" and report:
		hud.show_message(tr(refusal))


func _check_tool(cell: Vector2i) -> String:
	if _tool == "":
		return ""
	if not _tool.begins_with(EDIT) and map_view.showcase.has(cell):
		return "" if _tool == "demolish" else World.REFUSE_OCCUPIED
	if not _tool.begins_with(EDIT):
		return world.check_buy(_tool, cell)
	var tool := _tool.trim_prefix(EDIT)
	if tool == "entry" or tool == "exit":
		return world.check_gate(cell)
	if tool == "road":
		return world.check_road(cell)
	if tool.begins_with("old_"):
		return world.check_building(tool.trim_prefix("old_"), cell)
	return ""


## Сторона квадрата под указателем: постройка, кисть редактора или одна клетка.
func _tool_size() -> int:
	if Balance.BUILDINGS.has(_tool):
		return Balance.BUILDINGS[_tool]["size"]
	var tool := _tool.trim_prefix(EDIT)
	if not _tool.begins_with(EDIT):
		return 1
	if tool.begins_with("old_"):
		return Balance.BUILDINGS[tool.trim_prefix("old_")]["size"]
	if tool.begins_with("h_") or tool == "erase" or (tool.begins_with("t_") and tool != "t_%d" % Terrain.SPRING):
		return _brush
	return 1


func _update_cursor() -> void:
	overlay.set_preview(_tool, _hover)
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
	var size := _tool_size()
	# Кисть редактора — квадрат вокруг клетки под указателем.
	var brush_shift := Vector2i(size / 2, size / 2) if _tool.begins_with(EDIT) and not _tool.begins_with(EDIT + "old_") else Vector2i.ZERO
	cursor.show_cell(_hover - brush_shift, lv, color, size)
	var info := " · ".join(_cell_info(_hover))
	if World.cost_of(_tool) > 0:
		info = tr("INFO_COST") % [tr("TOOL_" + _tool.to_upper()), World.cost_of(_tool)] + " · " + info
	hud.set_info(info)


## Что известно о клетке под указателем.
func _cell_info(c: Vector2i) -> PackedStringArray:
	var parts := PackedStringArray([
		tr(Terrain.name_key(world.terrain_at(c))),
		"%s %d" % [tr("INFO_LEVEL"), world.level_at(c)],
	])
	var id: int = world.building_at(c)
	if c == world.entry:
		parts.append(tr("INFO_ENTRY"))
	if c == world.exit_point:
		parts.append(tr("INFO_EXIT"))
	if map_view.showcase.has(c):
		parts.append(tr("HOUSE_" + String(map_view.showcase[c][0]).to_upper()))
		parts.append(tr("INFO_SHOWCASE"))
	elif world.terrain_at(c) == Terrain.SPRING:
		parts.append(tr("INFO_SERVES") % Balance.SPRING_JUGS)
	elif world.has_road(c):
		parts.append(tr("INFO_ROADBLOCK") if world.has_roadblock(c) else tr("INFO_ROAD"))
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
			# Причины: что пропало и чего не хватает для роста.
			var fading := PackedStringArray()
			for pair in Month.fading(hs):
				fading.append(_need_text(hs, pair[0]))
			if not fading.is_empty():
				parts.append(tr("INFO_FADING") % ", ".join(fading))
			elif hs["level"] >= Balance.MAX_HOUSE_LEVEL:
				parts.append(tr("INFO_MAX_LEVEL"))
			elif not hs["status"].is_empty():
				var missing := PackedStringArray()
				for need in Month.next_level_missing(hs):
					missing.append(_need_text(hs, need))
				parts.append(tr("INFO_NEXT") % ", ".join(missing))
			if hs["people"] < world.house_capacity(hs["level"]) and hs["water_room"] == 0 and world.report.has("arrived"):
				parts.append(tr("INFO_NO_WATER_ROOM"))
			parts.append(tr(["INFO_WATER_NONE", "INFO_WATER_LOW", "INFO_WATER_FULL"][hs["water"]]))
			parts.append(tr("INFO_BREAD") % hs["bread"])
			if hs["tax"] > 0:
				parts.append(tr("INFO_TAX_PAID") % maxi(1, roundi(hs["tax"] * Balance.TAX_RATE * Calendar.MONTHS / 200.0)))
			elif hs["tax"] < 0:
				parts.append(tr("INFO_TAX_NONE"))
			if world.cistern_capacity(hs["level"]) > 0:
				parts.append(tr("INFO_CISTERN") % hs["cistern"])
			if hs["level"] >= Balance.MAX_HOUSE_LEVEL - 1:
				parts.append(tr("INFO_APPEAL") % [world.appeal_at(c), Balance.APPEAL_FOR_NOBLE])
			var in_house := PackedStringArray()
			for good in World.wanted_goods(hs["level"]):
				in_house.append("%s %d" % [tr("GOOD_" + good.to_upper()), hs["goods"].get(good, 0)])
			if not in_house.is_empty():
				parts.append(tr("INFO_HOUSE_GOODS") % ", ".join(in_house))
	elif id != 0:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		parts.append(tr("BUILD_" + type.to_upper()))
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0:
			parts.append(tr("INFO_WORKERS") % [b["workers"], need])
			if b["workers"] > 0:
				parts.append(tr("INFO_WAGES") % roundi(b["workers"] * Balance.WAGES_PER_10_YEAR / 10.0))
		if Balance.BUILDINGS[type].has("service"):
			parts.append(tr("NEED_" + Balance.BUILDINGS[type]["service"].to_upper()))
			parts.append(tr("INFO_WALKER") % Balance.SERVICE_REACH)
		match type:
			"garden": parts.append(tr("INFO_GARDEN"))
			"well": parts.append(tr("INFO_SERVES") % Balance.WELL_JUGS)
			"pool", "cistern":
				var net: Dictionary = Water.networks(world)[id]
				parts.append(tr("INFO_POOL") % [b["stock"], Water.capacity(b)])
				parts.append(tr("INFO_CATCH") % (net["gain"] + (Balance.POOL_RAIN_GAIN if type == "pool" else 0)))
				if type == "cistern":
					if net["settled"]:
						parts.append(tr("INFO_SETTLED"))
					else:
						parts.append(tr("INFO_SILT") % [b["silt"], Balance.SILT_PER_WINTER])
			"channel", "settling":
				parts.append(tr("INFO_CHANNEL_OK") if Water.receiver_of(world, id) != 0 else tr("INFO_CHANNEL_NONE"))
			"catchment":
				parts.append(tr("INFO_CATCHMENT_OK") % Balance.CATCH_JUGS["catchment"] if Water.source_of(world, c) != 0 else tr("INFO_CATCHMENT_NONE"))
			"field":
				parts.append(tr("INFO_FIELD") % [roundi(world.field_fertility(id) * 100), roundi(b["sown"] * 100), b["stock"]])
			"granary": parts.append(tr("INFO_GRANARY") % [b["stock"], Balance.GRANARY_CAPACITY])
			"quern": parts.append(tr("INFO_FLOUR") % b["stock"])
			"bakery": parts.append(tr("INFO_BREAD") % b["stock"])
			"lentil_field":
				parts.append(tr("INFO_SOWN") % [roundi(world.field_fertility(id) * 100), roundi(b["sown"] * 100)])
			"pasture":
				parts.append(tr("INFO_PASTURE_LAND") % roundi(world.land_share(id, Terrain.PASTURE) * 100))
			"caravan_yard":
				parts.append(tr("INFO_CARAVAN_YARD") % Balance.GOODS_REACH)
			"warehouse":
				var shelf := PackedStringArray()
				for good in Balance.STORED:
					if b["goods"].get(good, 0) > 0:
						shelf.append("%s %d" % [tr("GOOD_" + good.to_upper()), b["goods"][good]])
				if shelf.is_empty():
					parts.append(tr("INFO_WAREHOUSE_EMPTY") % Balance.GOODS_REACH)
				else:
					parts.append(tr("INFO_WAREHOUSE") % [", ".join(shelf), Balance.WAREHOUSE_PER_GOOD])
		if Balance.ORCHARDS.has(type):
			var wait: int = world.years_to_bear(id)
			if wait == 0 and int(b["planted"]) + Balance.ORCHARDS[type]["bears_year"] - 1 == world.year and b["stock"] == 0 and Balance.ORCHARDS[type]["bears_year"] > 1:
				parts.append(tr("INFO_YOUNG_SOON"))
			elif wait == 0:
				parts.append(tr("INFO_BEARS") % Balance.ORCHARDS[type]["harvest"])
			else:
				parts.append(tr("INFO_YOUNG") % wait)
		if Balance.FIELDS.has(type) or type in Balance.TOOLS_MONTHLY_USERS:
			parts.append(tr("INFO_TOOLED") if b["tooled"] else tr("INFO_NO_TOOLS"))
		if Balance.WORKSHOPS.has(type):
			parts.append(tr("INFO_TAKES_FROM") % tr("BUILD_" + Balance.WORKSHOPS[type]["from"].to_upper()))
		var product := World.product_of(type)
		if product != "" and type != "field":
			if Balance.FIELDS.has(type) or Balance.ORCHARDS.has(type):
				parts.append("%s: %d" % [tr("GOOD_" + product.to_upper()), b["stock"]])
			else:
				parts.append(tr("INFO_PRODUCT") % [tr("GOOD_" + product.to_upper()), b["stock"], World.stock_cap(type)])
	return parts


## Название потребности, а для товара — ещё и причина, почему его нет.
func _need_text(hs: Dictionary, need: String) -> String:
	var text := tr("NEED_" + need.to_upper())
	var why := Month.need_reason(hs, need)
	return text if why == "" else "%s — %s" % [text, tr(why)]


## Обновляет панель: календарь, население, запасы, беды.
func _update_counts() -> void:
	var m: int = world.month
	var month_name := tr("MONTH_NUMBER") % m
	if Calendar.name_key(m) != "":
		month_name = "%s (%s)" % [tr(Calendar.name_key(m)), month_name]
	hud.set_calendar("%s, %s · %s · %s · %s" % [
		month_name, tr("INFO_YEAR") % world.year,
		tr("SEASON_RAINY") if Calendar.is_rainy(m) else tr("SEASON_DRY"),
		tr(Calendar.farm_key(m)),
		tr("INFO_MAP_TEST") if world.map_name == "" else tr("INFO_MAP") % world.map_name,
	])
	var people: int = world.population()
	hud.set_population(tr("INFO_POPULATION") % [
		people, world.free_housing(), world.fields_feed(), world.report.get("employed", 0), world.report.get("jobs", 0),
	])
	var rep: Dictionary = world.report
	var now: Dictionary = world.books
	var last: Dictionary = world.books_last
	hud.set_treasury(tr("INFO_TREASURY") % [world.treasury, rep.get("tax", 0), rep.get("sold", 0), rep.get("wages", 0), rep.get("interest", 0), rep.get("bought", 0), rep.get("built", 0), world.spent]
		+ "\n" + tr("INFO_TREASURY_YEAR") % [now["tax"], now["sold"], now["wages"], now["interest"], now["bought"], now["build"], last["tax"], last["sold"], last["wages"], last["interest"], last["bought"], last["build"]], world.treasury < 0)
	var goods := []
	for good in Balance.GOODS:
		goods.append(world.goods_total(good))
	var materials := []
	var stored := {}
	for good in Balance.MATERIALS:
		materials.append(world.goods_total(good))
	for good in Balance.STORED:
		stored[good] = world.goods_total(good)
	hud.set_stocks(tr("INFO_STOCKS") % [world.wheat_total(), world.flour_total(), world.bread_total(), world.stock_of("pool") + world.stock_of("cistern")] + "\n" + tr("INFO_GOODS") % goods + "\n" + tr("INFO_MATERIALS") % materials)
	hud.update_trade(stored, world.trade, _caravan_text())
	var lines := PackedStringArray()
	for trouble in Simulation.troubles(world):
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


## Что принёс последний караван: одна строка для сообщения и окна «Торговля».
func _caravan_text() -> String:
	var deal: Dictionary = world.caravan_log
	if deal.is_empty():
		return tr("TRADE_NO_CARAVAN_YET")
	var parts := PackedStringArray()
	for pair in [["sold", "TRADE_SOLD"], ["bought", "TRADE_BOUGHT"]]:
		var items := PackedStringArray()
		for good in deal[pair[0]]:
			items.append("%s %d" % [tr("GOOD_" + good.to_upper()), deal[pair[0]][good]])
		if not items.is_empty():
			parts.append(tr(pair[1]) % ", ".join(items))
	return tr("MSG_CARAVAN") % [tr("CARAVAN_" + deal["name"].to_upper()), deal["income"], deal["spend"], deal["duty"]] + ("" if parts.is_empty() else " · " + " · ".join(parts))


func _on_tool_selected(tool: String) -> void:
	_tool = tool
	_painting = false


func _on_action(action: String) -> void:
	match action:
		"save":
			hud.show_message(tr("MSG_SAVED") if SaveGame.save(world, SAVE_PATH) else tr("MSG_SAVE_FAILED"))
		"load":
			var loaded := SaveGame.load_world(SAVE_PATH,Input.is_key_pressed(KEY_SHIFT))
			if loaded == null:
				hud.show_message(SaveGame.notice)
				return
			_use_world(loaded)
			hud.show_message(SaveGame.notice)
		"new":
			_use_world(_new_world(randi() % 100000))
			hud.show_message(tr("MSG_NEW_MAP"))
		"grid":
			map_view.show_grid = not map_view.show_grid
		"trade":
			hud.toggle_trade()
		"maps":
			var names := MapFile.list_maps()
			if names.is_empty():
				hud.show_message(tr("MSG_NO_MAPS"))
				return
			var next: String = names[(names.find(world.map_name) + 1) % names.size()]
			_open_map(next)
		"editor":
			_editor = not _editor
			hud.set_editor(_editor, world.map_name)
			if _editor:
				_on_action("speed0")
				hud.show_message(tr("MSG_EDITOR_ON"), 12.0)
			else:
				if _tool.begins_with(EDIT):
					hud.select_tool("")
				hud.show_message(tr("MSG_EDITOR_OFF"))
		"map_save":
			var map_name: String = hud.editor_name()
			if not MapFile.is_valid_name(map_name):
				hud.set_editor_report(tr("MSG_MAP_NAME_BAD"))
				return
			world.map_name = map_name
			var saved := MapFile.save(world, MapFile.ROOT.path_join(map_name))
			hud.set_editor_report(tr("MSG_MAP_SAVED") % map_name if saved else tr("MSG_MAP_SAVE_FAILED"))
			_update_counts()
		"map_check":
			hud.set_editor_report(_map_check_text())
		"map_blank":
			var blank_name: String = hud.editor_name()
			_use_world(MapEdit.blank(Balance.MAP_MAX_SIZE, blank_name if MapFile.is_valid_name(blank_name) else "new_map"))
			hud.set_editor_report(tr("MSG_MAP_BLANK") % [world.width, world.height])
		"layer_water", "layer_bread", "layer_services", "layer_troubles":
			var layer := action.trim_prefix("layer_")
			overlay.set_layer("" if overlay.layer == layer else layer)
			hud.show_layer(overlay.layer)
			if overlay.layer == "":
				hud.show_message(tr("LAYER_OFF"))
			else:
				hud.show_message(tr("LAYER_%s_HINT" % layer.to_upper()), 12.0)
		"showcase":
			_build_showcase()
		"speed0", "speed1", "speed2", "speed3":
			clock.set_speed(int(action.trim_prefix("speed")))
			hud.set_speed(clock.speed)
		_:
			if action.begins_with("trade_"):
				world.cycle_trade(action.trim_prefix("trade_"))
			elif action.begins_with("brush_"):
				_brush = int(action.trim_prefix("brush_"))
				hud.set_brush(_brush)


## Открывает карту из папки missions/<имя>.
func _open_map(map_name: String) -> void:
	var loaded := MapFile.load_map(MapFile.ROOT.path_join(map_name))
	if loaded == null:
		hud.show_message(tr("MSG_MAP_BAD") % map_name)
		return
	_use_world(loaded)
	hud.show_message(tr("MSG_MAP_OPENED") % [map_name, world.width, world.height])


## Итог проверки карты: замечания по одному в строке и что доступно от входа.
func _map_check_text() -> String:
	var lines := PackedStringArray()
	var problems := MapCheck.check(world)
	for p in problems:
		var text := tr(p[0])
		lines.append("• " + (text % p.slice(1) if p.size() > 1 else text))
	if problems.is_empty():
		lines.append(tr("MAPCHECK_OK"))
	if world.entry != World.NO_CELL:
		var s := MapCheck.stats(world)
		lines.append(tr("MAPCHECK_STATS") % [s["buildable"], s["fertile"], s["springs"], s["wells"]])
	return "\n".join(lines)


# --- Отладка: запуск с параметрами после "--" ---
# --demo         построить пробную улицу с участками
# --town         ровная карта с продуманным городом: богатая улица, службы, рабочая улица
# --water        квартал с цистерной на самом высоком годном месте открытой карты: улица,
#                дома, отстойник, желоба, водосбор; месяц дождливый (после --map=…)
# --save, --load  сохранить или загрузить игру тем же путём, что и кнопки
# --paint-test   провести мышью с зажатой кнопкой и напечатать, что построилось
# --months=<N>   сразу прожить N месяцев
# --trade        открыть окно «Торговля»
# --info=<x,y>   напечатать строку сведений о клетке (то, что видно при наведении)
# --map=<имя>    открыть карту из missions/<имя>; --map=test — пробная из генератора
# --editor       включить редактор карт; --tool=<инструмент>, --brush=<N> — выбрать кисть
# --map-check    проверить карту и напечатать итог
# --cam=<x,y>    навести камеру на клетку
# --layer=<имя>  включить слой: water, bread, services, troubles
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
		elif arg == "--town":
			_build_town()
		elif arg == "--water":
			_build_water_demo()
		elif arg == "--save":
			_on_action("save")
		elif arg == "--load":
			_on_action("load")
		elif arg == "--paint-test":
			await _paint_test()
		elif arg == "--trade":
			_on_action("trade")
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
				var rep := Simulation.advance(world)
				var levels := [0, 0, 0, 0, 0, 0, 0]
				for h in world.houses:
					if world.houses[h]["people"] > 0:
						levels[world.houses[h]["level"]] += 1
				var goods := []
				for good in Balance.STORED:
					goods.append(world.goods_total(good))
				if rep["caravan"] != "":
					print("CARAVAN %d/%d %s" % [world.month, world.year, _caravan_text()])
				print("MONTH %d/%d treasury=%d people=%d feed=%d wheat=%d flour=%d bread=%d levels=%s goods=%s %s" % [world.month, world.year, world.treasury, world.population(), world.fields_feed(), world.wheat_total(), world.flour_total(), world.bread_total(), levels.slice(1), goods, rep])
			for i in 30:
				walkers.spawn()
		elif arg.begins_with("--info="):
			var xy := arg.trim_prefix("--info=").split(",")
			print("INFO %s: %s" % [arg.trim_prefix("--info="), " · ".join(_cell_info(Vector2i(int(xy[0]), int(xy[1]))))])
		elif arg.begins_with("--layer="):
			_on_action("layer_" + arg.trim_prefix("--layer="))
		elif arg.begins_with("--map="):
			if arg == "--map=test":
				_use_world(_new_world(FIRST_SEED))
			else:
				_open_map(arg.trim_prefix("--map="))
		elif arg == "--editor":
			_on_action("editor")
		elif arg == "--map-check":
			_on_action("map_check")
			print("MAP-CHECK %s:\n%s" % [world.map_name, _map_check_text()])
		elif arg.begins_with("--tool="):
			hud.select_tool(arg.trim_prefix("--tool="))
		elif arg.begins_with("--brush="):
			_on_action("brush_" + arg.trim_prefix("--brush="))
		elif arg.begins_with("--cam="):
			var at := arg.trim_prefix("--cam=").split(",")
			var cam_cell := Vector2i(int(at[0]), int(at[1]))
			if world.in_bounds(cam_cell):
				camera.position = Iso.cell_center(cam_cell, world.level_at(cam_cell))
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


## Продуманный город на ровной пашне: слева дома у садов (растут до знати), в середине
## службы и хлеб, дальше рабочая улица и поля вдоль дороги, справа — хозяйство
## части 3а: склад, мастерские, сады, старые рощи и виноградники.
func _build_town() -> void:
	var w := World.new()
	w.setup(80, 24)
	w.terrain.fill(Terrain.FERTILE)
	# Пробный город строится даром: казна в нём — как у богатого старого города.
	_use_world(w)
	for x in 80:
		w.place_road(Vector2i(x, 10))
	# Южная улица хозяйственного квартала и три переулка к ней.
	for x in range(39, 80):
		w.place_road(Vector2i(x, 15))
	for x in [39, 68, 79]:
		for y in range(11, 15):
			w.place_road(Vector2i(x, y))
	for x in [2, 12, 22, 36, 28, 34, 0]:
		w.place_building("well", Vector2i(x, 9))
	for x in [12, 13, 22, 23]:
		w.place_building("well", Vector2i(x, 8))
	for x in range(5, 7):
		w.place_house(Vector2i(x, 9))
	for x in range(4, 8):
		w.place_building("garden", Vector2i(x, 8))
	for x in range(14, 22):
		w.place_house(Vector2i(x, 9))
		w.place_house(Vector2i(x, 8))
	for x in [0, 4, 8, 11, 32, 36]:
		w.place_building("field", Vector2i(x, 11))
	# Рабочая улица: здесь живут те, кто кормит город.
	for c in [Vector2i(37, 9), Vector2i(38, 9), Vector2i(39, 9), Vector2i(23, 11), Vector2i(25, 11), Vector2i(27, 11), Vector2i(30, 11), Vector2i(31, 11), Vector2i(35, 11)]:
		w.place_house(c)
	var plan := [
		["market", 14, 11], ["altar", 17, 11], ["court", 19, 11], ["scribe_house", 22, 11],
		["healer_house", 24, 11], ["guard_post", 26, 11], ["granary", 28, 11], ["tax_house", 16, 11],
		["granary", 28, 7], ["field", 24, 6], ["quern", 30, 9], ["bakery", 26, 9],
		["quern", 29, 9], ["quern", 31, 9], ["quern", 33, 9],
		["bakery", 23, 9], ["bakery", 25, 9], ["bakery", 27, 9],
	]
	for entry in plan:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	# Хозяйство части 3а. Между улицами — склад, мастерские, поля чечевицы, пастбища
	# и инжирные сады; над главной дорогой — старые рощи и виноградники (плодоносят
	# сразу) и молодой виноградник; на южной улице живут работники.
	var goods_plan := [
		["warehouse", 40, 11], ["clay_pit", 42, 11], ["pottery", 44, 11], ["oil_press", 45, 11],
		["spinnery", 46, 11], ["weaver", 47, 11], ["winery", 48, 11],
		["lentil_field", 50, 11], ["lentil_field", 53, 11], ["lentil_field", 56, 11], ["lentil_field", 59, 11],
		["pasture", 62, 11], ["pasture", 65, 11],
		["fig_orchard", 69, 11], ["fig_orchard", 71, 11], ["fig_orchard", 73, 11],
		["fig_orchard", 75, 11], ["fig_orchard", 73, 8], ["granary", 75, 8],
		["well", 48, 9], ["well", 49, 9], ["well", 50, 9],
		["bakery", 51, 9], ["quern", 52, 9], ["bakery", 53, 9], ["quern", 54, 9],
		["vineyard", 55, 7],
		["quern", 40, 16], ["bakery", 41, 16], ["quern", 42, 16], ["bakery", 43, 16], ["granary", 58, 16],
		["quern", 51, 16], ["bakery", 52, 16],
	]
	# Под пастбищами — луг: на нём шерсти вдвое больше.
	for cell in World.footprint(Vector2i(62, 11), 3) + World.footprint(Vector2i(65, 11), 3):
		w.terrain[w.index_of(cell)] = Terrain.PASTURE
	for entry in goods_plan:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	for x in [58, 61, 64, 67, 70]:
		w.place_building("field", Vector2i(x, 7))
	for x in [60, 63, 66, 69, 72]:
		w.place_building("field", Vector2i(x, 16))
	for entry in [["olive_grove", 40], ["olive_grove", 43], ["vineyard", 46], ["vineyard", 49]]:
		w.place_old(entry[0], Vector2i(entry[1], 6))
	# Сборщики налогов хозяйственного квартала: у верхней улицы и у южной.
	w.place_building("tax_house", Vector2i(47, 9))
	w.place_building("tax_house", Vector2i(60, 14))
	for x in range(40, 47):
		w.place_house(Vector2i(x, 9))
	for x in range(44, 60):
		w.place_house(Vector2i(x, 14))
	for x in range(44, 50):
		w.place_building("well", Vector2i(x, 16))
	# Часть 3в: квартал материалов и караванный двор на новой улице южнее. Скала —
	# для каменоломни, лес — для лесоруба. Торговля настроена: излишки продаём,
	# железо для кузницы покупаем.
	for y in range(16, 21):
		w.place_road(Vector2i(39, y))
	for y in range(16, 20):
		w.place_road(Vector2i(57, y))
	for x in range(40, 71):
		w.place_road(Vector2i(x, 20))
	for x in range(40, 45):
		w.terrain[w.index_of(Vector2i(x, 23))] = Terrain.ROCK
	for x in range(47, 53):
		w.terrain[w.index_of(Vector2i(x, 23))] = Terrain.FOREST
	for entry in [
		["quarry", 40, 21], ["clay_pit", 40, 18], ["woodcutter", 49, 21], ["brickyard", 43, 18], ["smithy", 46, 19],
		["caravan_yard", 52, 17], ["tax_house", 56, 19], ["quern", 45, 21], ["bakery", 46, 21],
		["well", 61, 21], ["well", 62, 21], ["field", 64, 21], ["field", 67, 21],
	]:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	for x in range(55, 61):
		w.place_house(Vector2i(x, 21))
	w.trade = {"oil": "sell", "wine": "sell", "cloth": "sell", "pottery": "sell", "lentils": "sell", "figs": "sell", "stone": "sell", "brick": "sell", "iron": "buy"}
	# Заставы: ходоки служб и торговец не уходят в хозяйственный квартал.
	w.place_roadblock(Vector2i(40, 10))
	w.place_roadblock(Vector2i(39, 12))


func _build_demo() -> void:
	# Пробная улица строится на пробной карте из генератора.
	if world.map_name != "":
		_use_world(_new_world(FIRST_SEED))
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
			"market", "altar", "court", "scribe_house", "healer_house", "guard_post", "tax_house",
			"warehouse", "clay_pit", "pottery", "lentil_field", "fig_orchard", "fig_orchard",
			"oil_press", "winery", "pasture", "spinnery", "weaver", "brickyard", "smithy", "caravan_yard"]:
		_demo_building(type, mid)
	for d in range(-12, 13, 3):
		world.place_building("garden", mid + Vector2i(d, 1))


## Квартал «Года цистерн»: ищет на карте самое высокое место, где цистерну 2×2 можно
## поставить, а от неё вверх (или по ровному) провести желоб на 6 клеток с улицей
## над ним. Ставит улицу, дома, отстойник, желоба и водосбор, наводит камеру.
func _build_water_demo() -> void:
	var best := Iso.NO_CELL
	var best_score := -1
	for y in range(3, world.height - 4):
		for x in range(2, world.width - 12):
			var o := Vector2i(x, y)
			if world.check_building("cistern", o) != "":
				continue
			var ok := true
			var prev: int = world.level_at(o)
			for k in range(2, 10):
				var c := o + Vector2i(k, 0)
				var street := c + Vector2i(0, -1)
				if world.check_building("channel", c) != "" or world.level_at(c) < prev:
					ok = false
					break
				prev = world.level_at(c)
				if world.check_road(street) != "" and not world.has_road(street):
					ok = false
					break
				if world.check_house(street + Vector2i(0, -1)) != "":
					ok = false
					break
			if not ok:
				continue
			var score: int = world.level_at(o) * 100 + world.level_at(o + Vector2i(9, 0)) - world.level_at(o)
			if score > best_score:
				best_score = score
				best = o
	if best == Iso.NO_CELL:
		print("WATER: места для квартала не нашлось")
		return
	var o := best
	for k in range(-1, 11):
		world.place_road(o + Vector2i(k, -1))
	for k in range(0, 10):
		var c := o + Vector2i(k, -2)
		if world.place_house(c) == "":
			var hs: Dictionary = world.houses[world.index_of(c)]
			hs["people"] = 8
			hs["level"] = 3
			hs["bread"] = 1000
	world.place_building("cistern", o)
	world.place_building("settling", o + Vector2i(2, 0))
	for k in range(3, 9):
		world.place_building("channel", o + Vector2i(k, 0))
	world.place_building("catchment", o + Vector2i(9, 0))
	for k in [5, 6, 7]:
		world.place_building("catchment", o + Vector2i(k, 1))
	world.place_building("channel", o + Vector2i(4, 1))
	world.place_building("channel", o + Vector2i(4, 2))
	# Водоём ниже по улице: первое годное место под желобами.
	for k in range(0, 12):
		if world.place_building("pool", o + Vector2i(k, 3)) == "":
			world.buildings[world.building_at(o + Vector2i(k, 3))]["stock"] = 220
			break
	world.month = 10
	world.buildings[world.building_at(o)]["stock"] = 160
	world.changed.emit()
	camera.position = Iso.cell_center(o + Vector2i(4, 0), world.level_at(o)) + Vector2(40, -40)
	var net: Dictionary = Water.networks(world)[world.building_at(o)]
	print("WATER: квартал у %s, уровень %d, сбор %d кувшинов, отстойник %s" % [o, world.level_at(o), net["gain"], net["settled"]])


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
