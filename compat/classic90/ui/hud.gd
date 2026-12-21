extends CanvasLayer
## Панель: календарь, население, запасы, беды города, инструменты, слои-подсказки,
## скорость игры, сведения о клетке, сообщения.

signal tool_selected(tool: String)
signal action_requested(action: String)

## Порядок совпадает с клавишами 1–9.
const TOOLS := ["road", "house", "well", "pool", "field", "granary", "quern", "bakery", "demolish"]
## Застава и сад — в первой строке после сноса, без клавиш.
const TOOLS_1B := ["roadblock", "garden"]
## Службы и сборщик налогов — вторая строка, без клавиш.
const TOOLS_2 := ["market", "altar", "court", "scribe_house", "healer_house", "guard_post", "tax_house"]
## Хозяйство части 3а — третья строка, без клавиш.
const TOOLS_3 := ["warehouse", "lentil_field", "fig_orchard", "clay_pit", "pottery", "olive_grove", "oil_press", "vineyard", "winery", "pasture", "spinnery", "weaver"]
## Материалы и торговля части 3в — четвёртая строка, без клавиш.
const TOOLS_4 := ["quarry", "woodcutter", "brickyard", "smithy", "caravan_yard"]
## Вода (ТЗ C5): хранилища, источник для водоносов, печь извести, обмазка и чистка.
const TOOLS_5 := ["cistern", "source", "flood_store", "lime_kiln", "plaster", "clean"]
const LAYERS := ["water", "bread", "services", "troubles"]
## Кнопки вида карты — в строке материалов, справа.
const VIEW_ACTIONS := [["grid", "BTN_GRID"], ["turn", "BTN_TURN"], ["view3d", "BTN_VIEW3D"], ["classic", "BTN_CLASSIC"]]
const ACTIONS := [["save", "BTN_SAVE"], ["load", "BTN_LOAD"], ["new", "BTN_NEW"], ["trade", "BTN_TRADE"], ["maps", "BTN_MAPS"], ["editor", "BTN_EDITOR"]]
const SPEEDS := ["BTN_PAUSE", "BTN_SPEED_1", "BTN_SPEED_2", "BTN_SPEED_3"]
const MESSAGE_SECONDS := 4.0
const Balance = preload("res://data/balance.gd")
const Terrain = preload("res://sim/terrain.gd")
const Style = preload("res://ui/style.gd")
## Размеры кисти редактора и число уровней высоты — как в sim/map_edit.gd и sim/world.gd.
const BRUSHES := [1, 3, 5, 9]
const MAX_LEVEL := 4

var _tool_buttons := {}
var _speed_buttons := []
var _layer_buttons := {}
var _calendar: Label
var _treasury: Label
var _population: Label
var _stocks: Label
var _troubles: Label
var _info: Label
var _message: Label
var _message_left := 0.0
var _trade_panel: PanelContainer
## Товар -> [надпись с запасом, кнопка состояния].
var _trade_rows := {}
var _trade_last: Label
var _tool_group: ButtonGroup
var _editor_panel: PanelContainer
var _editor_name: LineEdit
var _editor_report: Label
var _editor_climate: Button
var _brush_buttons := {}


func _ready() -> void:
	var look := Style.theme()
	child_entered_tree.connect(func(node: Node) -> void:
		if node is Control:
			node.theme = look)
	# Верхняя плашка: календарь, население, запасы, беды, сообщения.
	var top := PanelContainer.new()
	add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(12, 12)
	var top_box := VBoxContainer.new()
	top.add_child(_with_margin(top_box))
	_calendar = Label.new()
	_calendar.add_theme_font_size_override("font_size", 20)
	top_box.add_child(_calendar)
	_treasury = Label.new()
	top_box.add_child(_treasury)
	_population = Label.new()
	top_box.add_child(_population)
	_stocks = Label.new()
	top_box.add_child(_stocks)
	_troubles = Label.new()
	_troubles.add_theme_color_override("font_color", Color(1.0, 0.62, 0.45))
	top_box.add_child(_troubles)
	_message = Label.new()
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	top_box.add_child(_message)
	var help := Label.new()
	help.text = "HELP"
	help.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
	help.add_theme_font_size_override("font_size", 13)
	top_box.add_child(help)

	# Нижняя панель: сведения о клетке, три строки инструментов и строка действий.
	var bar := PanelContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rows := VBoxContainer.new()
	bar.add_child(_with_margin(rows))
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.x = 1500
	_info.add_theme_color_override("font_color", Color(0.95, 0.93, 0.80))
	rows.add_child(_info)
	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row)
	var tool_row_2 := HBoxContainer.new()
	tool_row_2.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row_2)
	var tool_row_3 := HBoxContainer.new()
	tool_row_3.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row_3)
	var tool_row_4 := HBoxContainer.new()
	tool_row_4.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row_4)
	var tool_row_5 := HBoxContainer.new()
	tool_row_5.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row_5)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	rows.add_child(action_row)

	var group := ButtonGroup.new()
	group.allow_unpress = true
	_tool_group = group
	for i in TOOLS.size():
		tool_row.add_child(_tool_button("%s (%d)" % [tr("TOOL_" + TOOLS[i].to_upper()), i + 1], TOOLS[i], group))
	for tool in TOOLS_1B:
		tool_row.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_2:
		tool_row_2.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_3:
		tool_row_3.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_5:
		tool_row_5.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_4:
		tool_row_4.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	tool_row_2.add_child(VSeparator.new())
	var layer_group := ButtonGroup.new()
	layer_group.allow_unpress = true
	for layer in LAYERS:
		var button := _button("BTN_LAYER_" + layer.to_upper())
		button.toggle_mode = true
		button.button_group = layer_group
		button.custom_minimum_size.x = 150
		button.pressed.connect(action_requested.emit.bind("layer_" + layer))
		tool_row_2.add_child(button)
		_layer_buttons[layer] = button

	var speed_group := ButtonGroup.new()
	for i in SPEEDS.size():
		var button := _button(SPEEDS[i])
		button.toggle_mode = true
		button.button_group = speed_group
		button.pressed.connect(action_requested.emit.bind("speed%d" % i))
		action_row.add_child(button)
		_speed_buttons.append(button)
	action_row.add_child(VSeparator.new())
	for entry in ACTIONS:
		var button := _button(entry[1])
		button.pressed.connect(action_requested.emit.bind(entry[0]))
		action_row.add_child(button)
	tool_row_4.add_child(VSeparator.new())
	for entry in VIEW_ACTIONS:
		var button := _button(entry[1])
		button.pressed.connect(action_requested.emit.bind(entry[0]))
		tool_row_4.add_child(button)



	_build_trade_panel()
	_build_editor_panel()


## Панель редактора карт (справа вверху): кисти по типам клеток и высоте, вход и
## выход переселенцев, старые рощи, размер кисти, имя карты, сохранение и проверка.
func _build_editor_panel() -> void:
	_editor_panel = PanelContainer.new()
	add_child(_editor_panel)
	_editor_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_editor_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_editor_panel.position.y = 12
	_editor_panel.visible = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.10, 0.10, 0.12, 0.94)
	back.border_color = Color(0.55, 0.85, 1.0, 0.8)
	back.set_border_width_all(2)
	_editor_panel.add_theme_stylebox_override("panel", back)
	var box := VBoxContainer.new()
	_editor_panel.add_child(_with_margin(box))
	var title := Label.new()
	title.text = "EDITOR_TITLE"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	box.add_child(_small_label("EDITOR_TERRAIN"))
	var terrain_grid := GridContainer.new()
	terrain_grid.columns = 4
	box.add_child(terrain_grid)
	for t in Terrain.COUNT:
		if t in Terrain.RETIRED:
			continue
		var button := _tool_button(Terrain.name_key(t), "ed:t_%d" % t, _tool_group)
		button.custom_minimum_size = Vector2(112, 32)
		var swatch := StyleBoxFlat.new()
		swatch.bg_color = Terrain.color(t).darkened(0.35)
		button.add_theme_stylebox_override("normal", swatch)
		terrain_grid.add_child(button)
	box.add_child(_small_label("EDITOR_HEIGHT"))
	var level_row := HBoxContainer.new()
	box.add_child(level_row)
	for level in MAX_LEVEL + 1:
		var button := _tool_button(str(level), "ed:h_%d" % level, _tool_group)
		button.custom_minimum_size = Vector2(88, 32)
		level_row.add_child(button)
	box.add_child(_small_label("EDITOR_OBJECTS"))
	var object_grid := GridContainer.new()
	object_grid.columns = 3
	box.add_child(object_grid)
	for tool in ["entry", "exit", "road", "old_olive_grove", "old_vineyard", "erase"]:
		var button := _tool_button("EDITOR_" + tool.to_upper(), "ed:" + tool, _tool_group)
		button.custom_minimum_size = Vector2(150, 32)
		object_grid.add_child(button)
	box.add_child(_small_label("EDITOR_BRUSH"))
	var brush_row := HBoxContainer.new()
	box.add_child(brush_row)
	var brush_group := ButtonGroup.new()
	for size: int in BRUSHES:
		var button := _button("%d×%d" % [size, size])
		button.toggle_mode = true
		button.button_group = brush_group
		button.custom_minimum_size = Vector2(88, 32)
		button.pressed.connect(action_requested.emit.bind("brush_%d" % size))
		brush_row.add_child(button)
		_brush_buttons[size] = button
	box.add_child(_small_label("EDITOR_NAME"))
	_editor_name = LineEdit.new()
	_editor_name.max_length = 40
	box.add_child(_editor_name)
	var file_row := HBoxContainer.new()
	box.add_child(file_row)
	for entry in [["map_save", "EDITOR_SAVE"], ["map_check", "EDITOR_CHECK"], ["map_blank", "EDITOR_BLANK"]]:
		var button := _button(entry[1])
		button.custom_minimum_size = Vector2(150, 36)
		button.pressed.connect(action_requested.emit.bind(entry[0]))
		file_row.add_child(button)
	_editor_climate = _button("")
	_editor_climate.custom_minimum_size = Vector2(450, 36)
	_editor_climate.pressed.connect(action_requested.emit.bind("map_climate"))
	box.add_child(_editor_climate)
	_editor_report = Label.new()
	_editor_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_editor_report.custom_minimum_size.x = 450
	_editor_report.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	box.add_child(_editor_report)


func _small_label(key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	label.add_theme_font_size_override("font_size", 13)
	return label


## Показать или спрятать панель редактора; name — название открытой карты.
func set_editor(on: bool, name: String, climate: String = "") -> void:
	_editor_panel.visible = on
	_editor_name.text = name
	_editor_name.release_focus()
	set_editor_climate(climate)
	_editor_report.text = ""


func is_editor_open() -> bool:
	return _editor_panel.visible


## Имя карты, набранное в редакторе.
func editor_name() -> String:
	return _editor_name.text.strip_edges()


## Идёт ли набор текста: тогда клавиши камеры и инструментов молчат.
func is_typing() -> bool:
	return _editor_name.has_focus()


func set_editor_report(text: String) -> void:
	_editor_report.text = text


func set_brush(size: int) -> void:
	for id in _brush_buttons:
		_brush_buttons[id].set_pressed_no_signal(id == size)


## Окно «Торговля»: по строке на товар — запас на складах, кнопка «не торговать /
## продавать / покупать» и кто из караванов что берёт и по какой цене.
func _build_trade_panel() -> void:
	_trade_panel = PanelContainer.new()
	add_child(_trade_panel)
	_trade_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_trade_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_trade_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_trade_panel.visible = false
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.10, 0.10, 0.12, 0.96)
	back.border_color = Color(0.98, 0.86, 0.50, 0.8)
	back.set_border_width_all(2)
	_trade_panel.add_theme_stylebox_override("panel", back)
	var box := VBoxContainer.new()
	_trade_panel.add_child(_with_margin(box))
	var title := Label.new()
	title.text = "TRADE_TITLE"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var hint := Label.new()
	hint.text = tr("TRADE_HINT") % [Balance.TRADE_KEEP, Balance.TRADE_BUY_UP_TO, Balance.CARAVAN_DUTY]
	hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 900
	box.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	box.add_child(grid)
	for good: String in Balance.STORED:
		var deals := PackedStringArray()
		for caravan: Dictionary in Balance.CARAVANS:
			var who := tr("CARAVAN_" + caravan["name"].to_upper() + "_SHORT")
			if caravan["buys"].has(good):
				deals.append(tr("TRADE_BUYS") % [who, caravan["buys"][good], Balance.SELL_PRICES[good]])
			if caravan["sells"].has(good):
				deals.append(tr("TRADE_SELLS") % [who, caravan["sells"][good], Balance.BUY_PRICES[good]])
		if deals.is_empty():
			continue
		var name_label := Label.new()
		name_label.text = "GOOD_" + good.to_upper()
		grid.add_child(name_label)
		var stock := Label.new()
		grid.add_child(stock)
		var button := _button("TRADE_STATE_NONE")
		button.custom_minimum_size.x = 150
		button.pressed.connect(action_requested.emit.bind("trade_" + good))
		grid.add_child(button)
		var info := Label.new()
		info.text = " · ".join(deals)
		info.add_theme_color_override("font_color", Color(0.80, 0.80, 0.72))
		grid.add_child(info)
		_trade_rows[good] = [stock, button]
	_trade_last = Label.new()
	_trade_last.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	_trade_last.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_last.custom_minimum_size.x = 900
	box.add_child(_trade_last)
	var months := Label.new()
	var when := PackedStringArray()
	for caravan: Dictionary in Balance.CARAVANS:
		when.append(tr("TRADE_WHEN") % [tr("CARAVAN_" + caravan["name"].to_upper()), caravan["months"][0], caravan["months"][1]])
	months.text = " · ".join(when)
	months.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	box.add_child(months)


func toggle_trade() -> void:
	_trade_panel.visible = not _trade_panel.visible


func is_trade_open() -> bool:
	return _trade_panel.visible


## Обновляет окно «Торговля»: запасы на складах, выбранное для каждого товара и
## строку о последнем караване.
func update_trade(stocks: Dictionary, states: Dictionary, last: String) -> void:
	for good in _trade_rows:
		_trade_rows[good][0].text = tr("TRADE_STOCK") % stocks.get(good, 0)
		var state: String = states.get(good, "")
		var button: Button = _trade_rows[good][1]
		button.text = "TRADE_STATE_" + ("NONE" if state == "" else state.to_upper())
		button.add_theme_color_override("font_color", {"": Color(0.8, 0.8, 0.8), "sell": Color(0.55, 0.95, 0.55), "buy": Color(0.55, 0.80, 1.0)}[state])
	_trade_last.text = last


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(120, 36)
	return button


## Кнопка инструмента: в подсказке — цена постройки.
func _tool_button(text: String, tool: String, group: ButtonGroup) -> Button:
	var button := _button(text)
	button.toggle_mode = true
	button.button_group = group
	button.toggled.connect(_on_tool_toggled.bind(tool))
	if Balance.COSTS.has(tool):
		button.tooltip_text = tr("TOOLTIP_COST") % Balance.COSTS[tool]
	_tool_buttons[tool] = button
	return button


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


## Выбрать инструмент извне (клавишей). Пустая строка снимает выбор.
func select_tool(tool: String) -> void:
	for id in _tool_buttons:
		_tool_buttons[id].set_pressed_no_signal(id == tool)
	tool_selected.emit(tool)


## Показать, какая скорость выбрана: 0 — пауза.
func set_speed(index: int) -> void:
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == index)


func set_calendar(text: String) -> void:
	_calendar.text = text


## Казна и её счета; долг показывается красным.
func set_treasury(text: String, in_debt: bool) -> void:
	_treasury.text = text
	_treasury.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40) if in_debt else Color(0.98, 0.86, 0.50))


func set_population(text: String) -> void:
	_population.text = text


func set_stocks(text: String) -> void:
	_stocks.text = text


## Беды города, по одной в строке. Пустой текст прячет строку.
func set_troubles(text: String) -> void:
	_troubles.text = text
	_troubles.visible = text != ""


func set_info(text: String) -> void:
	_info.text = text


func show_message(text: String, seconds: float = MESSAGE_SECONDS) -> void:
	_message.text = text
	_message_left = seconds


## Показать, какой слой включён; пустая строка — никакой.
func show_layer(layer: String) -> void:
	for id in _layer_buttons:
		_layer_buttons[id].set_pressed_no_signal(id == layer)


func _on_tool_toggled(pressed: bool, tool: String) -> void:
	if pressed:
		tool_selected.emit(tool)
	elif not _any_tool_pressed():
		tool_selected.emit("")


func _any_tool_pressed() -> bool:
	for id in _tool_buttons:
		if _tool_buttons[id].button_pressed:
			return true
	return false


func _with_margin(content: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_child(content)
	return margin


## Кнопка климата карты в редакторе: climate — "" или ключ из Balance.WATER_CLIMATES.
func set_editor_climate(climate: String) -> void:
	_editor_climate.text = tr("EDITOR_CLIMATE") % tr("CLIMATE_" + (climate.to_upper() if climate != "" else "NONE"))
