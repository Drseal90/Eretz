extends CanvasLayer
## Окно дома: открывается щелчком по дому.
## Слева — сведения о доме, жильцах, еде и товарах; справа — вращающаяся 3D-модель.
## Модель берётся из assets/houses/<вид>.glb, а пока её нет — простая заглушка.

const HouseArt = preload("res://view/house_art.gd")
const World = preload("res://sim/world.gd")

signal closed

const PANEL_TOP := 230.0
const INFO_WIDTH := 380.0
const MODEL_SIZE := Vector2i(380, 380)
## Скорость вращения модели, оборотов в секунду.
const TURNS_PER_SECOND := 0.08
const WARN_COLOR := Color(1.0, 0.62, 0.45)
const DIM_COLOR := Color(0.72, 0.72, 0.72)

var _info_panel: PanelContainer
var _model_panel: PanelContainer
var _title: Label
var _subtitle: Label
var _people: Label
var _water: Label
var _food: Label
var _goods: Label
var _warnings: Label
var _next: Label
var _model_note: Label
var _pivot: Node3D
var _kind := ""


func _ready() -> void:
	_build_info()
	_build_model()
	hide_house()


func _process(delta: float) -> void:
	if _model_panel.visible:
		_pivot.rotate_y(TAU * TURNS_PER_SECOND * delta)


## Открыть окно со сведениями из HouseInfo.describe().
func show_house(info: Dictionary) -> void:
	var kind: String = info["kind"]
	_title.text = tr("HOUSE_" + kind.to_upper())
	_subtitle.text = tr("HOUSE_LEVEL") % info["level"]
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
	_next.text = tr(info["next"]) if info["next"] != "" else ""
	_next.visible = info["next"] != ""
	if kind != _kind:
		_kind = kind
		_set_model(kind)
	_info_panel.visible = true
	_model_panel.visible = true


func hide_house() -> void:
	_info_panel.visible = false
	_model_panel.visible = false


func is_open() -> bool:
	return _info_panel.visible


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
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = tr("HOUSE_CLOSE")
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(36, 36)
	close.pressed.connect(_on_close)
	head.add_child(close)
	_subtitle = _label(box, DIM_COLOR)
	_subtitle.add_theme_font_size_override("font_size", 13)

	_heading(box, "HOUSE_SECTION_PEOPLE")
	_people = _label(box)
	_label(box, DIM_COLOR).text = tr("HOUSE_FAMILY")
	_heading(box, "HOUSE_SECTION_WATER")
	_water = _label(box)
	_heading(box, "HOUSE_SECTION_FOOD")
	_food = _label(box)
	_heading(box, "HOUSE_SECTION_GOODS")
	_goods = _label(box, DIM_COLOR)
	_warnings = _label(box, WARN_COLOR)
	_next = _label(box, Color(0.75, 0.90, 0.65))
	var hint := _label(box, DIM_COLOR)
	hint.text = tr("HOUSE_CLOSE")
	hint.add_theme_font_size_override("font_size", 12)


func _build_model() -> void:
	_model_panel = PanelContainer.new()
	_model_panel.add_theme_stylebox_override("panel", _style())
	add_child(_model_panel)
	var view_size := get_viewport().get_visible_rect().size
	_model_panel.position = Vector2(view_size.x - MODEL_SIZE.x - 32, PANEL_TOP)
	var box := VBoxContainer.new()
	_model_panel.add_child(_with_margin(box))
	var container := SubViewportContainer.new()
	container.stretch = true
	container.custom_minimum_size = Vector2(MODEL_SIZE)
	box.add_child(container)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = MODEL_SIZE
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.17, 0.19, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.66)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 40
	viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0, 3.2, 6.0), Vector3(0, 0.6, 0))
	_pivot = Node3D.new()
	viewport.add_child(_pivot)

	_model_note = _label(box, DIM_COLOR)
	_model_note.add_theme_font_size_override("font_size", 12)
	_model_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_model_note.custom_minimum_size = Vector2(MODEL_SIZE.x, 0)


## Ставит на вращающуюся подставку модель дома или заглушку.
func _set_model(kind: String) -> void:
	for child in _pivot.get_children():
		child.queue_free()
	_pivot.rotation = Vector3.ZERO
	_pivot.add_child(_box(Vector3(4.2, 0.12, 4.2), Vector3(0, -0.06, 0), Color(0.70, 0.63, 0.48)))
	var model := HouseArt.model(kind)
	if model != null:
		_pivot.add_child(model)
		_fit(model, 3.4)
		_model_note.text = ""
		_model_note.visible = false
		return
	_model_note.text = tr("HOUSE_MODEL_STUB") % kind
	_model_note.visible = true
	match kind:
		"hut":
			var wall := Color(0.80, 0.66, 0.48)
			_pivot.add_child(_box(Vector3(2.0, 1.1, 2.4), Vector3(0, 0.55, 0), wall))
			_pivot.add_child(_box(Vector3(2.2, 0.16, 2.6), Vector3(0, 1.18, 0), Color(0.55, 0.46, 0.36)))
			_pivot.add_child(_box(Vector3(0.5, 0.8, 0.06), Vector3(-0.4, 0.4, 1.22), Color(0.25, 0.20, 0.16)))
			_pivot.add_child(_cylinder(0.3, 0.45, Vector3(1.4, 0.22, 0.9), Color(0.72, 0.42, 0.26)))
		_:
			var tent := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(2.2, 1.2, 2.8)
			tent.mesh = prism
			tent.position = Vector3(0, 0.6, 0)
			tent.material_override = _material(Color(0.22, 0.18, 0.15))
			_pivot.add_child(tent)
			_pivot.add_child(_cylinder(0.25, 0.4, Vector3(1.4, 0.2, 1.2), Color(0.72, 0.42, 0.26)))
			_pivot.add_child(_cylinder(0.35, 0.12, Vector3(-1.3, 0.06, 1.3), Color(0.45, 0.43, 0.40)))


## Подгоняет модель под размер подставки и ставит её на землю.
func _fit(model: Node3D, size: float) -> void:
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.global_transform * mesh.get_aabb() if mesh.is_inside_tree() else mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.get_longest_axis_size() <= 0.0:
		return
	var k := size / box.get_longest_axis_size()
	model.scale = Vector3(k, k, k)
	var c := box.get_center()
	model.position = Vector3(-c.x * k, -box.position.y * k, -c.z * k)


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	return node


func _cylinder(radius: float, h: float, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.7
	mesh.bottom_radius = radius
	mesh.height = h
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	return node


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _heading(box: VBoxContainer, key: String) -> void:
	var label := Label.new()
	label.text = tr(key)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	box.add_child(label)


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


## Плотный фон окна, чтобы карта не просвечивала сквозь текст.
func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.15, 0.96)
	style.border_color = Color(1.0, 0.85, 0.35, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style


func _with_margin(content: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_child(content)
	return margin
