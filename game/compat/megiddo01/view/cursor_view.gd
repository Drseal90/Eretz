extends Node2D
## Рамка вокруг клетки (или квадрата клеток будущей постройки) под указателем.
## Отдельный узел, чтобы движение мыши не заставляло перерисовывать всю карту.

const Iso = preload("res://view/iso.gd")

const NEUTRAL := Color(1, 1, 1, 0.75)
const ALLOWED := Color(0.45, 0.95, 0.45, 0.95)
const REFUSED := Color(1.0, 0.35, 0.30, 0.95)

## Рельеф карты: от него зависит, куда клетка ложится на экран (поворот карты).
var relief: RefCounted

var _cell := Iso.NO_CELL
var _level := 0.0
var _color := NEUTRAL
var _size := 1


## size — сторона квадрата в клетках; c — его дальний от зрителя угол;
## level — высота земли под серединой квадрата (может быть дробной).
func show_cell(c: Vector2i, level: float, color: Color, size: int = 1) -> void:
	if c == _cell and level == _level and color == _color and size == _size:
		return
	_cell = c
	_level = level
	_color = color
	_size = size
	queue_redraw()


func _draw() -> void:
	if _cell == Iso.NO_CELL:
		return
	var top := Iso.cell_top(_cell, _level)
	if relief != null:
		top = relief.project(Vector2(_cell) + Vector2(_size, _size) * 0.5, _level) - Vector2(0, Iso.HALF_H * _size)
	var pts := PackedVector2Array([
		top,
		top + Vector2(Iso.HALF_W, Iso.HALF_H) * _size,
		top + Vector2(0, Iso.HALF_H * 2) * _size,
		top + Vector2(-Iso.HALF_W, Iso.HALF_H) * _size,
	])
	draw_colored_polygon(pts, Color(_color, 0.22))
	pts.append(top)
	draw_polyline(pts, _color, 2.0)
