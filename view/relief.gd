extends RefCounted
## Плавный рельеф для картинки. Правила игры знают только целые уровни клеток
## (0…4), а на экране холмы должны быть покатыми, без ступенек. Здесь из уровней
## получаются высоты углов клеток: уровни сглаживаются, и соседние клетки сходятся
## в общих углах. На правила это не влияет — только на то, где что нарисовано
## и в какую клетку попадает указатель.

const Iso = preload("res://view/iso.gd")

## Во сколько раз холм на экране выше, чем дала бы «ступенька» правил.
const RISE := 1.5
## Сколько раз сглаживать: больше — склоны шире и положе.
const SMOOTH_PASSES := 1
const PICK_STEP := 0.125

var _w := 0
var _h := 0
var _corners := PackedFloat32Array()
var _key := 0
var _built := false
var _top := 0.0


## Пересчитывает высоты, если карта высот изменилась. Возвращает true, если пересчитал.
func update(world: RefCounted) -> bool:
	var key := hash([world.width, world.height, world.levels])
	if _built and key == _key:
		return false
	_key = key
	_built = true
	_w = world.width
	_h = world.height
	var cells := PackedFloat32Array()
	cells.resize(_w * _h)
	for i in _w * _h:
		cells[i] = world.levels[i] * RISE
	for pass_no in SMOOTH_PASSES:
		cells = _blur(_blur(cells, 1, 0), 0, 1)
	_corners.resize((_w + 1) * (_h + 1))
	_top = 0.0
	for y in _h + 1:
		var y0 := maxi(y - 1, 0) * _w
		var y1 := mini(y, _h - 1) * _w
		for x in _w + 1:
			var x0 := maxi(x - 1, 0)
			var x1 := mini(x, _w - 1)
			var v := (cells[y0 + x0] + cells[y0 + x1] + cells[y1 + x0] + cells[y1 + x1]) * 0.25
			_corners[y * (_w + 1) + x] = v
			_top = maxf(_top, v)
	return true


## Среднее из трёх соседних клеток вдоль одной оси; за краем карты — крайняя клетка.
func _blur(src: PackedFloat32Array, dx: int, dy: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size())
	for y in _h:
		for x in _w:
			var a := clampi(y - dy, 0, _h - 1) * _w + clampi(x - dx, 0, _w - 1)
			var b := clampi(y + dy, 0, _h - 1) * _w + clampi(x + dx, 0, _w - 1)
			out[y * _w + x] = (src[a] + src[y * _w + x] + src[b]) / 3.0
	return out


## Высота угла сетки (x: 0…ширина, y: 0…высота); за краем — как на краю.
func corner(x: int, y: int) -> float:
	return _corners[clampi(y, 0, _h) * (_w + 1) + clampi(x, 0, _w)]


## Высота земли в произвольной точке карты (в клетках).
func height_at(g: Vector2) -> float:
	var x := clampi(floori(g.x), 0, _w - 1)
	var y := clampi(floori(g.y), 0, _h - 1)
	var tx := clampf(g.x - x, 0.0, 1.0)
	var ty := clampf(g.y - y, 0.0, 1.0)
	var row := y * (_w + 1) + x
	var near: float = lerp(_corners[row], _corners[row + 1], tx)
	var far: float = lerp(_corners[row + _w + 1], _corners[row + _w + 2], tx)
	return lerp(near, far, ty)


## Высота середины клетки.
func cell_height(c: Vector2i) -> float:
	var row := c.y * (_w + 1) + c.x
	return (_corners[row] + _corners[row + 1] + _corners[row + _w + 1] + _corners[row + _w + 2]) * 0.25


## Уклон в углу сетки: на сколько растёт высота на одну клетку по x и по y.
func slope(x: int, y: int) -> Vector2:
	return Vector2(corner(x + 1, y) - corner(x - 1, y), corner(x, y + 1) - corner(x, y - 1)) * 0.5


## Крутизна клетки: наибольший перепад между её углами.
func cell_steep(c: Vector2i) -> float:
	var row := c.y * (_w + 1) + c.x
	var a := _corners[row]
	var b := _corners[row + 1]
	var d := _corners[row + _w + 1]
	var e := _corners[row + _w + 2]
	return maxf(maxf(a, b), maxf(d, e)) - minf(minf(a, b), minf(d, e))


## Точка экрана для точки карты (в клетках), лежащей на земле.
func ground(g: Vector2) -> Vector2:
	return Vector2((g.x - g.y) * Iso.HALF_W, (g.x + g.y) * Iso.HALF_H - height_at(g) * Iso.LEVEL_H)


## Середина клетки на экране.
func center(c: Vector2i) -> Vector2:
	return Iso.cell_center(c, cell_height(c))


## Клетка под точкой экрана: луч от зрителя опускается, пока не коснётся земли, —
## ближний склон заслоняет то, что за ним.
func pick(world: RefCounted, p: Vector2) -> Vector2i:
	update(world)
	var a := p.x / Iso.HALF_W
	for k in range(ceili(_top / PICK_STEP) + 1, -1, -1):
		var lv := k * PICK_STEP
		var b := (p.y + lv * Iso.LEVEL_H) / Iso.HALF_H
		var g := Vector2((a + b) * 0.5, (b - a) * 0.5)
		if g.x >= 0.0 and g.y >= 0.0 and g.x < _w and g.y < _h and height_at(g) >= lv - 0.0001:
			return Vector2i(floori(g.x), floori(g.y))
	return Iso.NO_CELL
