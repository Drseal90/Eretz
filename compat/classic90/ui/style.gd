extends RefCounted
## Оформление панелей по макету экрана (design/maket_ekrana.jpg): тёмное дерево,
## тонкая золотая рамка, светлый «пергаментный» текст, шрифт с засечками.
## Первый шаг: цвета, рамки и шрифт всех панелей и кнопок. Значки ресурсов,
## вкладки меню стройки и мини-карта — следующие шаги (design/MAKET.md).

const WOOD := Color(0.16, 0.105, 0.065, 0.95)
const WOOD_LIGHT := Color(0.27, 0.18, 0.105)
const WOOD_HOVER := Color(0.36, 0.25, 0.14)
const GOLD := Color(0.74, 0.58, 0.27)
const GOLD_DIM := Color(0.50, 0.39, 0.20)
const GOLD_BRIGHT := Color(0.96, 0.82, 0.46)
const CHOSEN := Color(0.50, 0.36, 0.12)
const PARCHMENT := Color(0.94, 0.88, 0.72)
const FADED := Color(0.62, 0.56, 0.45)
const FONT_NAMES := ["Georgia", "PT Serif", "Times New Roman", "DejaVu Serif", "serif"]


static func _box(bg: Color, border: Color, width: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(3)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


## Тема для всех панелей игры.
static func theme() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(FONT_NAMES)
	t.default_font = font
	t.default_font_size = 15

	var panel := _box(WOOD, GOLD, 2, 4, 4)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 6
	# Вторая, тёмная линия внутри золотой — рамка как на макете.
	panel.border_blend = true
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	t.set_stylebox("normal", "Button", _box(WOOD_LIGHT, GOLD_DIM, 1, 10, 4))
	t.set_stylebox("hover", "Button", _box(WOOD_HOVER, GOLD, 1, 10, 4))
	t.set_stylebox("pressed", "Button", _box(CHOSEN, GOLD_BRIGHT, 1, 10, 4))
	t.set_stylebox("hover_pressed", "Button", _box(CHOSEN.lightened(0.1), GOLD_BRIGHT, 1, 10, 4))
	t.set_stylebox("disabled", "Button", _box(WOOD, GOLD_DIM.darkened(0.4), 1, 10, 4))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", PARCHMENT)
	t.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	t.set_color("font_hover_pressed_color", "Button", GOLD_BRIGHT)
	t.set_color("font_focus_color", "Button", PARCHMENT)
	t.set_color("font_disabled_color", "Button", FADED)

	t.set_color("font_color", "Label", PARCHMENT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_stylebox("normal", "LineEdit", _box(Color(0.10, 0.07, 0.05), GOLD_DIM, 1, 8, 4))
	t.set_stylebox("focus", "LineEdit", _box(Color(0.10, 0.07, 0.05), GOLD_BRIGHT, 1, 8, 4))
	t.set_color("font_color", "LineEdit", PARCHMENT)

	var line := StyleBoxLine.new()
	line.color = GOLD_DIM
	line.vertical = true
	t.set_stylebox("separator", "VSeparator", line)
	var hline := StyleBoxLine.new()
	hline.color = GOLD_DIM
	t.set_stylebox("separator", "HSeparator", hline)
	return t
