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
const LAYERS := ["water", "bread", "services", "troubles"]
const ACTIONS := [["save", "BTN_SAVE"], ["load", "BTN_LOAD"], ["new", "BTN_NEW"], ["grid", "BTN_GRID"]]
const SPEEDS := ["BTN_PAUSE", "BTN_SPEED_1", "BTN_SPEED_2", "BTN_SPEED_3"]
const MESSAGE_SECONDS := 4.0
const Balance = preload("res://data/balance.gd")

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


func _ready() -> void:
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
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	rows.add_child(action_row)

	var group := ButtonGroup.new()
	group.allow_unpress = true
	for i in TOOLS.size():
		tool_row.add_child(_tool_button("%s (%d)" % [tr("TOOL_" + TOOLS[i].to_upper()), i + 1], TOOLS[i], group))
	for tool in TOOLS_1B:
		tool_row.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_2:
		tool_row_2.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
	for tool in TOOLS_3:
		tool_row_3.add_child(_tool_button("TOOL_" + tool.to_upper(), tool, group))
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
