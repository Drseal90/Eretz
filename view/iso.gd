extends RefCounted
## Изометрия: перевод клеток карты в точки экрана и обратно.
## Клетка — ромб 64×32; один уровень высоты поднимает её на 16 точек.
## Уровень может быть дробным: на экране рельеф плавный (view/relief.gd).

const HALF_W := 32.0
const HALF_H := 16.0
const LEVEL_H := 16.0
const NO_CELL := Vector2i(-1, -1)


## Верхний угол ромба клетки.
static func cell_top(c: Vector2i, level: float) -> Vector2:
	return Vector2((c.x - c.y) * HALF_W, (c.x + c.y) * HALF_H - level * LEVEL_H)


static func cell_center(c: Vector2i, level: float) -> Vector2:
	return cell_top(c, level) + Vector2(0, HALF_H)


## Клетка под точкой, если бы вся карта была на уровне 0.
static func flat_cell(p: Vector2) -> Vector2i:
	var a := p.x / HALF_W
	var b := p.y / HALF_H
	return Vector2i(floori((a + b) / 2.0), floori((b - a) / 2.0))


## Клетка под точкой с учётом высот: верхние уровни заслоняют нижние.
static func pick(world: RefCounted, p: Vector2) -> Vector2i:
	for lv in range(world.MAX_LEVEL, -1, -1):
		var c := flat_cell(p + Vector2(0, lv * LEVEL_H))
		if world.in_bounds(c) and world.level_at(c) == lv:
			return c
	return NO_CELL
