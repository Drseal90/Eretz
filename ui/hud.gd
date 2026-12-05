extends CanvasLayer
## Панель этапа 0: инструменты, сохранение, сведения о клетке, сообщения.

signal tool_selected(tool: String)
signal action_requested(action: String)

const TOOLS := [["road", "TOOL_ROAD"], ["house", "TOOL_HOUSE"], ["demolish", "TOOL_DEMOLISH"]]
const ACTIONS := [["save", "BTN_SAVE"], ["load", "BTN_LOAD"], ["new", "BTN_NEW"], ["grid", "BTN_GRID"]]
const MESSAGE_SECONDS := 4.0

var _tool_buttons := {}
var _info: Label
var _counts: Label
var _message: Label
var _message_left := 0.0


func _ready() -> void:
	# Верхняя плашка: название, подсказка, сообщения.
	var top := PanelContainer.new()
	add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(12, 12)
	var top_box := VBoxContainer.new()
	top.add_child(_with_margin(top_box))
	var title := Label.new()
	title.text = "TITLE"
	title.add_theme_font_size_override("font_size", 20)
	top_box.add_child(title)
	var help := Label.new()
	help.text = "HELP"
	help.add_theme_color_override("font_color", Color(0.80, 0.80, 0.80))
	top_box.add_child(help)
	_counts = Label.new()
	top_box.add_child(_counts)
	_message = Label.new()
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	top_box.add_child(_message)

	# Нижняя панель: инструменты и действия.
	var bar := PanelContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(_with_margin(row))

	var group := ButtonGroup.new()
	group.allow_unpress = true
	for entry in TOOLS:
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(130, 40)
		button.toggled.connect(_on_tool_toggled.bind(entry[0]))
		row.add_child(button)
		_tool_buttons[entry[0]] = button
	row.add_child(VSeparator.new())
	for entry in ACTIONS:
		var button := Button.new()
		button.text = entry[1]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(130, 40)
		button.pressed.connect(action_requested.emit.bind(entry[0]))
		row.add_child(button)
	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_info)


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


func set_info(text: String) -> void:
	_info.text = text


func set_counts(text: String) -> void:
	_counts.text = text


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
