extends CanvasLayer
## Панель этапа 1: календарь, население, запасы, беды города, инструменты,
## скорость игры, сведения о клетке, сообщения.

signal tool_selected(tool: String)
signal action_requested(action: String)

## Порядок совпадает с клавишами 1–9.
const TOOLS := ["road", "house", "well", "pool", "field", "granary", "quern", "bakery", "demolish"]
const ACTIONS := [["save", "BTN_SAVE"], ["load", "BTN_LOAD"], ["new", "BTN_NEW"], ["grid", "BTN_GRID"], ["showcase", "BTN_SHOWCASE"]]
const SPEEDS := ["BTN_PAUSE", "BTN_SPEED_1", "BTN_SPEED_2", "BTN_SPEED_3"]
const MESSAGE_SECONDS := 4.0

var _tool_buttons := {}
var _speed_buttons := []
var _calendar: Label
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

	# Нижняя панель: строка инструментов и строка действий.
	var bar := PanelContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rows := VBoxContainer.new()
	bar.add_child(_with_margin(rows))
	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 6)
	rows.add_child(tool_row)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	rows.add_child(action_row)

	var group := ButtonGroup.new()
	group.allow_unpress = true
	for i in TOOLS.size():
		var button := _button("%s (%d)" % [tr("TOOL_" + TOOLS[i].to_upper()), i + 1])
		button.toggle_mode = true
		button.button_group = group
		button.toggled.connect(_on_tool_toggled.bind(TOOLS[i]))
		tool_row.add_child(button)
		_tool_buttons[TOOLS[i]] = button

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
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info.clip_text = true
	action_row.add_child(_info)


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(120, 36)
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


func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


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
