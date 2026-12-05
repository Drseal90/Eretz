extends Node2D
## Рамка вокруг клетки под указателем. Отдельный узел, чтобы движение мыши
## не заставляло перерисовывать всю карту.

const Iso = preload("res://view/iso.gd")

const NEUTRAL := Color(1, 1, 1, 0.75)
const ALLOWED := Color(0.45, 0.95, 0.45, 0.95)
const REFUSED := Color(1.0, 0.35, 0.30, 0.95)

var _cell := Iso.NO_CELL
var _level := 0
var _color := NEUTRAL


func show_cell(c: Vector2i, level: int, color: Color) -> void:
	if c == _cell and level == _level and color == _color:
		return
	_cell = c
	_level = level
	_color = color
	queue_redraw()


func _draw() -> void:
	if _cell == Iso.NO_CELL:
		return
	var top := Iso.cell_top(_cell, _level)
	var pts := PackedVector2Array([
		top,
		top + Vector2(Iso.HALF_W, Iso.HALF_H),
		top + Vector2(0, Iso.HALF_H * 2),
		top + Vector2(-Iso.HALF_W, Iso.HALF_H),
	])
	draw_colored_polygon(pts, Color(_color, 0.22))
	pts.append(top)
	draw_polyline(pts, _color, 2.0)
