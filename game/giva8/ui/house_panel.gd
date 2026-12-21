extends CanvasLayer
## Окно дома: открывается щелчком по дому.
## Слева — сведения о доме, жильцах, еде и товарах.
## Справа — модель дома: 3D (вращать мышью, колесо — ближе/дальше) или картинка.
## Модель берётся из assets/houses/<вид>.glb, а пока её нет — строится из простых
## объёмов (view/house_models.gd). Открытие дома показано так: крыша и верх ближних
## стен плавно поднимаются и исчезают, становится видно, что внутри.

const HouseArt = preload("res://giva8/view/house_art.gd")
const HouseModels = preload("res://giva8/view/house_models.gd")

signal closed

const PANEL_TOP := 230.0
const INFO_WIDTH := 380.0
const MODEL_SIZE := Vector2i(460, 400)
## Вращение модели само по себе, оборотов в секунду.
const TURNS_PER_SECOND := 0.05
## Через сколько секунд после того, как отпустили мышь, модель снова крутится сама.
const IDLE_BEFORE_SPIN := 2.5
## Через сколько секунд после появления модели дом открывается сам.
const AUTO_OPEN_DELAY := 1.0
const DRAG_SPEED := 0.01
const ZOOM_MIN := 3.0
const ZOOM_MAX := 14.0
const MODEL_FIT := 4.6
const ROOF_LIFT := 3.0
const ROOF_SECONDS := 0.7
const WARN_COLOR := Color(1.0, 0.62, 0.45)
const DIM_COLOR := Color(0.72, 0.72, 0.72)
const GOLD := Color(1.0, 0.85, 0.45)

var _info_panel: PanelContainer
var _model_panel: PanelContainer
var _title: Label
var _subtitle: Label
var _sections: Array[Control] = []
var _people: Label
var _water: Label
var _food: Label
var _goods: Label
var _warnings: Label
var _next: Label
var _about: Label
var _stage: Label
var _model_note: Label

var _view3d: SubViewportContainer
var _camera: Camera3D
var _yaw: Node3D
var _pitch: Node3D
var _model: Node3D
var _roof_parts: Array[Node3D] = []
var _view2d: Control
var _picture_closed: TextureRect
var _picture_open: TextureRect
var _btn_3d: Button
var _btn_2d: Button
var _btn_open: Button

var _kind := ""
var _house_open := false
var _distance := 6.5
var _dragging := false
var _idle := 0.0
var _auto_open_left := -1.0
var _roof_tween: Tween
var _picture_tween: Tween


func _ready() -> void:
	_build_info()
	_build_model()
	hide_house()


func _process(delta: float) -> void:
	if not _model_panel.visible:
		return
	if not _dragging:
		_idle += delta
		if _idle > IDLE_BEFORE_SPIN:
			_yaw.rotate_y(TAU * TURNS_PER_SECOND * delta)
	if _auto_open_left > 0.0:
		_auto_open_left -= delta
		if _auto_open_left <= 0.0:
			_set_open(true)


## Открыть окно со сведениями из HouseInfo.describe() или describe_kind().
func show_house(info: Dictionary) -> void:
	var kind: String = info["kind"]
	_title.text = tr("HOUSE_" + kind.to_upper())
	var level: int = info["level"]
	_subtitle.text = tr("HOUSE_LEVEL") % level if level > 0 else tr("HOUSE_SPECIAL")
	var showcase: bool = info.get("showcase", false)
	for section in _sections:
		section.visible = not showcase
	_about.text = tr("HOUSE_ABOUT_" + kind.to_upper())
	if showcase:
		var stage: int = info["stage"]
		_stage.text = tr("HOUSE_IN_GAME") if stage <= 1 else tr("HOUSE_STAGE") % stage
		if info["capacity"] > 0:
			_stage.text += "\n" + tr("HOUSE_CAPACITY") % info["capacity"]
		_warnings.visible = false
		_next.visible = false
	else:
		_stage.text = ""
		_people.text = tr("HOUSE_PEOPLE") % [info["people"], info["capacity"], info["workers"]]
		_water.text = tr(["INFO_WATER_NONE", "INFO_WATER_LOW", "INFO_WATER_FULL"][info["water"]])
		_food.text = tr("HOUSE_BREAD") % [info["bread"], info["bread_months"]]
		var goods: Dictionary = info["goods"]
		if goods.is_empty():
			_goods.text = tr("HOUSE_NO_GOODS")
		else:
			var lines := PackedStringArray()
			for name in goods:
				lines.append("%s: %d" % [tr(name), goods[name]])
			_goods.text = "\n".join(lines)
		var warn := PackedStringArray()
		for w in info["warnings"]:
			warn.append(tr(w[0]) % w[1])
		_warnings.text = "\n".join(warn)
		_warnings.visible = not warn.is_empty()
		var needs := PackedStringArray()
		for need in info["fading"] if not info["fading"].is_empty() else info["missing"]:
			needs.append(tr("NEED_" + String(need).to_upper()))
		if not info["fading"].is_empty():
			warn.append(tr("INFO_FADING") % ", ".join(needs))
			_warnings.text = "\n".join(warn)
			_warnings.visible = true
			_next.text = ""
		elif info["top"]:
			_next.text = tr("INFO_MAX_LEVEL")
		elif not needs.is_empty():
			_next.text = tr("INFO_NEXT") % ", ".join(needs)
		else:
			_next.text = ""
		_next.visible = _next.text != ""
	_stage.visible = _stage.text != ""
	if kind != _kind or not _info_panel.visible:
		_kind = kind
		_set_model(kind)
	_info_panel.visible = true
	_model_panel.visible = true


func hide_house() -> void:
	_info_panel.visible = false
	_model_panel.visible = false
	_auto_open_left = -1.0


func is_open() -> bool:
	return _info_panel.visible


## Открыт ли дом в окне (крыша снята).
func is_house_open() -> bool:
	return _house_open


# --- Левая часть: сведения ---

func _build_info() -> void:
	_info_panel = PanelContainer.new()
	_info_panel.add_theme_stylebox_override("panel", _style())
	add_child(_info_panel)
	_info_panel.position = Vector2(12, PANEL_TOP)
	_info_panel.custom_minimum_size = Vector2(INFO_WIDTH, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_info_panel.add_child(_with_margin(box))

	var head := HBoxContainer.new()
	box.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_title)
	var close := _button("×")
	close.tooltip_text = tr("HOUSE_CLOSE")
	close.custom_minimum_size = Vector2(36, 36)
	close.pressed.connect(_on_close)
	head.add_child(close)
	_subtitle = _label(box, DIM_COLOR)
	_subtitle.add_theme_font_size_override("font_size", 13)

	_sections.append(_heading(box, "HOUSE_SECTION_PEOPLE"))
	_people = _label(box)
	_sections.append(_people)
	var family := _label(box, DIM_COLOR)
	family.text = tr("HOUSE_FAMILY")
	_sections.append(family)
	_sections.append(_heading(box, "HOUSE_SECTION_WATER"))
	_water = _label(box)
	_sections.append(_water)
	_sections.append(_heading(box, "HOUSE_SECTION_FOOD"))
	_food = _label(box)
	_sections.append(_food)
	_sections.append(_heading(box, "HOUSE_SECTION_GOODS"))
	_goods = _label(box, DIM_COLOR)
	_sections.append(_goods)
	_warnings = _label(box, WARN_COLOR)
	_next = _label(box, Color(0.75, 0.90, 0.65))
	_heading(box, "HOUSE_SECTION_ABOUT")
	_about = _label(box, DIM_COLOR)
	_about.add_theme_font_size_override("font_size", 13)
	_stage = _label(box, Color(0.75, 0.90, 0.65))
	var hint := _label(box, DIM_COLOR)
	hint.text = tr("HOUSE_CLOSE")
	hint.add_theme_font_size_override("font_size", 12)


# --- Правая часть: модель ---

func _build_model() -> void:
	_model_panel = PanelContainer.new()
	_model_panel.add_theme_stylebox_override("panel", _style())
	add_child(_model_panel)
	var view_size := get_viewport().get_visible_rect().size
	_model_panel.position = Vector2(view_size.x - MODEL_SIZE.x - 32, PANEL_TOP)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_model_panel.add_child(_with_margin(box))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var group := ButtonGroup.new()
	_btn_3d = _button(tr("HOUSE_VIEW_3D"))
	_btn_3d.toggle_mode = true
	_btn_3d.button_group = group
	_btn_3d.button_pressed = true
	_btn_3d.pressed.connect(_show_view.bind(true))
	row.add_child(_btn_3d)
	_btn_2d = _button(tr("HOUSE_VIEW_2D"))
	_btn_2d.toggle_mode = true
	_btn_2d.button_group = group
	_btn_2d.pressed.connect(_show_view.bind(false))
	row.add_child(_btn_2d)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_btn_open = _button(tr("HOUSE_BTN_OPEN"))
	_btn_open.custom_minimum_size = Vector2(150, 32)
	_btn_open.pressed.connect(func() -> void: _set_open(not _house_open))
	row.add_child(_btn_open)

	_build_3d(box)
	_build_2d(box)

	var hint := _label(box, DIM_COLOR)
	hint.text = tr("HOUSE_MODEL_HINT")
	hint.add_theme_font_size_override("font_size", 12)
	hint.custom_minimum_size = Vector2(MODEL_SIZE.x, 0)
	_model_note = _label(box, DIM_COLOR)
	_model_note.add_theme_font_size_override("font_size", 12)
	_model_note.custom_minimum_size = Vector2(MODEL_SIZE.x, 0)


func _build_3d(parent: Control) -> void:
	_view3d = SubViewportContainer.new()
	_view3d.stretch = true
	_view3d.custom_minimum_size = Vector2(MODEL_SIZE)
	_view3d.gui_input.connect(_on_3d_input)
	parent.add_child(_view3d)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	_view3d.add_child(viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.17, 0.19, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.76, 0.70)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	viewport.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 35
	viewport.add_child(_camera)
	_yaw = Node3D.new()
	viewport.add_child(_yaw)
	_pitch = Node3D.new()
	_yaw.add_child(_pitch)
	_place_camera()


func _build_2d(parent: Control) -> void:
	_view2d = Control.new()
	_view2d.custom_minimum_size = Vector2(MODEL_SIZE)
	_view2d.clip_contents = true
	_view2d.gui_input.connect(_on_2d_input)
	_view2d.visible = false
	parent.add_child(_view2d)
	var bg := ColorRect.new()
	bg.color = Color(0.17, 0.19, 0.22)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view2d.add_child(bg)
	for i in 2:
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = Vector2(MODEL_SIZE)
		pic.pivot_offset = Vector2(MODEL_SIZE) * 0.5
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_view2d.add_child(pic)
		if i == 0:
			_picture_closed = pic
		else:
			_picture_open = pic


## Ставит модель дома (из файла или собранную) и картинки; дом сначала закрыт,
## через секунду открывается сам.
func _set_model(kind: String) -> void:
	if _model != null:
		_model.queue_free()
	_yaw.rotation = Vector3(0, deg_to_rad(-30), 0)
	_pitch.rotation = Vector3.ZERO
	_idle = 0.0
	_distance = 6.5
	_place_camera()
	_model = HouseArt.model(kind)
	if _model != null:
		_roof_parts = []
		_model_note.text = ""
	else:
		_model = HouseModels.build(kind)
		_roof_parts = HouseModels.roof_parts(_model)
		_model_note.text = tr("HOUSE_MODEL_STUB") % kind
	_model_note.visible = _model_note.text != ""
	_pitch.add_child(_model)
	_fit(_model, MODEL_FIT)
	for part in _roof_parts:
		part.set_meta("home", part.position)

	_picture_closed.texture = HouseArt.texture(kind, false)
	_picture_open.texture = HouseArt.texture(kind, true)
	for pic in [_picture_closed, _picture_open]:
		pic.scale = Vector2.ONE
		pic.position = Vector2.ZERO
	_set_open(false, true)
	_auto_open_left = AUTO_OPEN_DELAY


## Открыть или закрыть дом: крыша плавно поднимается и исчезает (или возвращается),
## картинка закрытого дома плавно сменяется открытой.
func _set_open(open: bool, instant := false) -> void:
	_house_open = open
	_auto_open_left = -1.0
	_btn_open.text = tr("HOUSE_BTN_CLOSE") if open else tr("HOUSE_BTN_OPEN")
	_btn_open.disabled = _roof_parts.is_empty() and not _has_two_pictures()
	if _roof_tween != null:
		_roof_tween.kill()
	if _picture_tween != null:
		_picture_tween.kill()
	var open_alpha := 1.0 if open else 0.0
	if not _has_two_pictures():
		open_alpha = 0.0 if _picture_closed.texture != null else 1.0
	if instant:
		for part in _roof_parts:
			part.visible = not open
			part.position = part.get_meta("home") + (Vector3(0, ROOF_LIFT, 0) if open else Vector3.ZERO)
		_picture_open.modulate.a = open_alpha
		return
	_roof_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for part in _roof_parts:
		var home: Vector3 = part.get_meta("home")
		if open:
			_roof_tween.tween_property(part, "position", home + Vector3(0, ROOF_LIFT, 0), ROOF_SECONDS)
			_roof_tween.tween_callback(part.hide).set_delay(ROOF_SECONDS)
		else:
			part.show()
			_roof_tween.tween_property(part, "position", home, ROOF_SECONDS)
	_roof_tween.tween_interval(ROOF_SECONDS)
	_picture_tween = create_tween()
	_picture_tween.tween_property(_picture_open, "modulate:a", open_alpha, ROOF_SECONDS)


func _has_two_pictures() -> bool:
	return HouseArt.has_texture(_kind, false) and HouseArt.has_texture(_kind, true)


func _show_view(three_d: bool) -> void:
	_view3d.visible = three_d
	_view2d.visible = not three_d


## Мышь над 3D-моделью: тянуть — вращать, колесо — ближе и дальше.
func _on_3d_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = event.pressed
				_idle = 0.0
			MOUSE_BUTTON_WHEEL_UP:
				_zoom3d(1.0 / 1.12)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom3d(1.12)
		_view3d.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_yaw.rotate_y(event.relative.x * DRAG_SPEED)
		_pitch.rotation.x = clampf(_pitch.rotation.x + event.relative.y * DRAG_SPEED, -0.5, 0.9)
		_idle = 0.0
		_view3d.accept_event()


func _zoom3d(factor: float) -> void:
	_distance = clampf(_distance * factor, ZOOM_MIN, ZOOM_MAX)
	_place_camera()


func _place_camera() -> void:
	var dir := Vector3(0, 0.55, 1).normalized()
	_camera.look_at_from_position(dir * _distance + Vector3(0, 0.6, 0), Vector3(0, 0.6, 0))


## Мышь над картинкой: колесо — приблизить, тянуть — двигать.
func _on_2d_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var k := 0.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			k = 1.12
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			k = 1.0 / 1.12
		if k != 0.0:
			for pic in [_picture_closed, _picture_open]:
				pic.scale = Vector2.ONE * clampf(pic.scale.x * k, 1.0, 4.0)
				if pic.scale.x == 1.0:
					pic.position = Vector2.ZERO
		_view2d.accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		for pic in [_picture_closed, _picture_open]:
			pic.position += event.relative
		_view2d.accept_event()


## Подгоняет модель под размер окна и ставит её на землю в середине.
func _fit(model: Node3D, size: float) -> void:
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.get_longest_axis_size() <= 0.0:
		return
	var k := size / maxf(box.size.x, box.size.z)
	model.scale = Vector3(k, k, k)
	var c := box.get_center()
	model.position = Vector3(-c.x * k, -box.position.y * k, -c.z * k)


# --- Мелочи ---

## Плотный фон окна, чтобы карта не просвечивала сквозь текст.
func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.15, 0.96)
	style.border_color = Color(1.0, 0.85, 0.35, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(90, 32)
	return button


func _heading(box: VBoxContainer, key: String) -> Label:
	var label := Label.new()
	label.text = tr(key)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", GOLD)
	box.add_child(label)
	return label


func _label(box: VBoxContainer, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(INFO_WIDTH - 20, 0)
	box.add_child(label)
	return label


func _on_close() -> void:
	hide_house()
	closed.emit()


func _with_margin(content: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_child(content)
	return margin
