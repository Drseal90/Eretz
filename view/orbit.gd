extends RefCounted
## Камера объёмной карты (как в Caesar IV и Desperados III): смотрит на точку земли
## с любой стороны (поворот), под любым наклоном и с любого расстояния. У каждой
## величины есть «цель» — куда игрок её направил; сама величина догоняет цель плавно,
## поэтому поворот, наклон и приближение не дёргаются.
##
## Точка мира: x и z — клетки карты (как x и y в правилах), y — высота.
## Чистая математика без узлов сцены — её можно проверять без экрана.
##
## ERETZ Hybrid Engine, шаг 1 (design/HYBRID.md) — три переключателя:
## iso — вид без перспективы, как в старых изометрических играх: дальнее того же
## размера, что ближнее, улицы не сходятся вдаль;
## stops — классические остановки: отпущенная камера доворачивается к ближайшему из
## STOPS направлений и к наклону TILT_CLASSIC (клетка — ромб вдвое шире своей высоты).
## Третий переключатель — свет — в view/land3d.gd (sun_on_screen).

## Угол обзора камеры по вертикали, градусы. Узкий — вид близок к прежней изометрии.
const FOV := 30.0
const TILT_MIN := 0.30
const TILT_MAX := 1.40
const DIST_MIN := 7.0
const DIST_MAX := 260.0
const CITY_MAX := 200.0
## Исходный вид: наклон как у прежней плоской карты (около 33°), взгляд с юго-востока.
const TILT_HOME := 0.58
const DIST_HOME := 62.0
## Наклон старых изометрических игр: 30° — ромб клетки вдвое шире своей высоты.
const TILT_CLASSIC := PI / 6.0
## Сколько направлений у классических остановок (4 — только «ромбом», 8 — ещё и «прямо»).
const STOPS := 8
## Без перспективы камера стоит так, чтобы вся видимая земля была перед ней:
## запас на холмы и деревья у нижнего края экрана и зазор до ближней границы обзора.
const ISO_MARGIN := 24.0
const ISO_GAP := 2.0
## Плавный переход между перспективой и изометрией: до какого угла сжимается обзор
## (градусы) и сколько секунд это длится.
const FOV_FLAT := 2.5
const FLAT_TIME := 0.6
## Скорость, с которой вид догоняет цель (чем больше, тем резче).
const SMOOTH := 9.0
const PICK_STEP := 0.2
const NO_HIT := Vector3(INF, INF, INF)

var target := Vector3.ZERO
var yaw := 0.0
var tilt := TILT_HOME
var dist := DIST_HOME
var goal_target := Vector3.ZERO
var goal_yaw := 0.0
var goal_tilt := TILT_HOME
var goal_dist := DIST_HOME
## Вид без перспективы (изометрия). Присвоить напрямую — переключить сразу;
## плавно — через flatten().
var iso := false:
	set(value):
		iso = value
		_flat_goal = value
		narrow = 0.0
## Классические остановки включены.
var stops := false
## Сколько направлений у остановок сейчас (классический вид — 4, только «ромбом»).
var stop_count := STOPS
## Плавный переход между перспективой и изометрией: 0 — обычная перспектива, 1 — угол
## обзора сжат до FOV_FLAT, а камера отъехала так, что место под взглядом осталось
## того же размера. Картинка при этом почти та же, что без перспективы, — поэтому
## смена на настоящую изометрию в конце незаметна.
var narrow := 0.0
var _flat_goal := false
var _free_tilt := TILT_HOME


## Плавно перейти к виду без перспективы (on) или вернуться к перспективе.
func flatten(on: bool) -> void:
	_flat_goal = on


## Всё на экране одного размера: изометрия или переход к ней (камера далеко, обзор
## узкий). Копии деревьев и травы тогда выбираются по приближению, не по расстоянию.
func level() -> bool:
	return iso or narrow > 0.0


## Куда идёт переход: true — к виду без перспективы.
func flat_goal() -> bool:
	return _flat_goal


## Классический вид старых изометрических игр одним словом: без перспективы,
## остановки на четырёх направлениях «ромбом», наклон 30°. Переход плавный.
func classic(on: bool) -> void:
	if on == is_classic():
		return
	flatten(on)
	stops = on
	stop_count = 4 if on else STOPS
	if on:
		# Наклон свободной камеры запоминаем — к нему вернёмся.
		_free_tilt = goal_tilt
		settle()
	else:
		goal_tilt = _free_tilt


## Классический вид включён (или включается).
func is_classic() -> bool:
	return _flat_goal and stops and stop_count == 4


## Повернуть вид ровно на одну остановку (step: 1 — по часовой, -1 — против).
func notch(step: int) -> void:
	var part := TAU / stop_count
	goal_yaw = (roundf(goal_yaw / part) + step) * part


## Сразу ставит вид в цель, без плавного перехода.
func snap() -> void:
	target = goal_target
	yaw = goal_yaw
	tilt = goal_tilt
	dist = goal_dist
	if iso != _flat_goal:
		iso = _flat_goal
	narrow = 0.0


## Шаг времени: вид плавно догоняет цель. Возвращает true, пока вид ещё движется.
func step(delta: float) -> bool:
	var k := 1.0 - exp(-SMOOTH * delta)
	target = target.lerp(goal_target, k)
	yaw = lerpf(yaw, goal_yaw, k)
	tilt = lerpf(tilt, goal_tilt, k)
	dist = lerpf(dist, goal_dist, k)
	var shifting := _step_flat(delta)
	return shifting or target.distance_to(goal_target) > 0.001 or absf(yaw - goal_yaw) > 0.0005 \
		or absf(tilt - goal_tilt) > 0.0005 or absf(dist - goal_dist) > 0.001


## Шаг перехода между перспективой и изометрией. true — переход ещё идёт.
func _step_flat(delta: float) -> bool:
	var pace := delta / FLAT_TIME
	if _flat_goal and not iso:
		narrow = minf(narrow + pace, 1.0)
		if narrow >= 1.0:
			iso = true
		return true
	if not _flat_goal:
		if iso:
			iso = false
			narrow = 1.0
		if narrow > 0.0:
			narrow = maxf(narrow - pace, 0.0)
			return true
	return false


## Половина угла обзора по вертикали — её тангенс. При переходе к изометрии сжимается.
func half() -> float:
	var wide := tan(deg_to_rad(FOV) * 0.5)
	if narrow <= 0.0:
		return wide
	return exp(lerpf(log(wide), log(tan(deg_to_rad(FOV_FLAT) * 0.5)), smoothstep(0.0, 1.0, narrow)))


## Угол обзора камеры по вертикали сейчас, градусы.
func fov() -> float:
	return rad_to_deg(2.0 * atan(half()))


## Направление от точки, на которую смотрим, к камере.
func back() -> Vector3:
	var a := yaw + PI * 0.25
	return Vector3(cos(tilt) * sin(a), sin(tilt), cos(tilt) * cos(a))


## Высота куска мира, который виден на экране у точки взгляда (в клетках). Без
## перспективы это высота всего кадра: приближение меняет её, а не расстояние.
func span() -> float:
	return 2.0 * dist * tan(deg_to_rad(FOV) * 0.5)


## Без перспективы: на сколько видимая земля уходит от точки взгляда вдоль взгляда
## (к камере и от неё) — с запасом на холмы и деревья.
func reach() -> float:
	return span() * 0.5 / tan(tilt) + ISO_MARGIN


## Насколько далеко камера от точки взгляда. Без перспективы на картинку это не
## влияет — нужно только, чтобы вся видимая земля была перед камерой.
func eye_dist() -> float:
	if iso:
		return reach() + ISO_GAP
	# При переходе к изометрии камера отъезжает: чем уже обзор, тем она дальше.
	return dist if narrow <= 0.0 else span() * 0.5 / half()


## Дальняя граница видимой земли от камеры (для теней и обзора).
func depth() -> float:
	if iso:
		return reach() * 2.0 + ISO_GAP
	return dist * 2.2 + 30.0 if narrow <= 0.0 else eye_dist() + reach()


## Где стоит камера.
func eye() -> Vector3:
	return target + back() * eye_dist()


## Оси камеры: x — вправо по экрану, y — вверх по экрану, z — на зрителя.
func basis() -> Basis:
	return Basis.looking_at(-back(), Vector3.UP)


## Повернуть вид вокруг точки, на которую смотрим (радианы; плюс — по часовой).
func turn(angle: float) -> void:
	goal_yaw += angle


## Наклонить вид (плюс — смотреть круче сверху).
func tip(angle: float) -> void:
	goal_tilt = clampf(goal_tilt + angle, TILT_MIN, TILT_MAX)


## Приблизить (factor > 1) или отдалить вид. toward — точка земли под указателем:
## при приближении вид подтягивается к ней, как в Desperados III.
func zoom(factor: float, toward: Vector3 = NO_HIT, minimum:float=DIST_MIN, maximum:float=DIST_MAX) -> void:
	var before := goal_dist
	goal_dist = clampf(goal_dist / factor, minimum, maximum)
	if goal_dist != before and toward != NO_HIT and before > 0.0:
		goal_target = toward.lerp(goal_target, goal_dist / before)


## Сдвинуть вид по земле: right — вправо по экрану, forward — вдаль (в клетках).
func pan(right: float, forward: float) -> void:
	var a := goal_yaw + PI * 0.25
	var ahead := Vector3(-sin(a), 0.0, -cos(a))
	var side := Vector3(-ahead.z, 0.0, ahead.x)
	goal_target += side * right + ahead * forward


## Сдвиг «за землю»: указатель прошёл pixels точек по экрану высотой view_height.
func drag(pixels: Vector2, view_height: float) -> void:
	var per_pixel := span() / view_height
	pan(-pixels.x * per_pixel, pixels.y * per_pixel / maxf(sin(tilt), 0.2))


## Не даёт увести взгляд за край карты шириной w и высотой h клеток.
func keep_inside(w: float, h: float) -> void:
	goal_target.x = clampf(goal_target.x, 0.0, w)
	goal_target.z = clampf(goal_target.z, 0.0, h)


## Вернуть исходный вид: с юго-востока, наклон и расстояние как при запуске.
func home() -> void:
	# Ближайший полный оборот, чтобы вид не крутился лишние круги.
	goal_yaw = roundf(goal_yaw / TAU) * TAU
	goal_tilt = TILT_CLASSIC if stops else TILT_HOME
	goal_dist = DIST_HOME


## Классическая остановка: камеру отпустили — она доворачивается к ближайшему из
## STOPS направлений и встаёт под наклон старых игр. Без остановок ничего не делает.
func settle() -> void:
	if not stops:
		return
	var part := TAU / stop_count
	goal_yaw = roundf(goal_yaw / part) * part
	goal_tilt = TILT_CLASSIC


## Луч от камеры через точку экрана: [откуда, направление].
func ray(screen: Vector2, view: Vector2) -> Array:
	var b := basis()
	if iso:
		# Без перспективы все лучи идут в одну сторону, а начинаются в разных местах.
		var wide := tan(deg_to_rad(FOV) * 0.5)
		var ix := (screen.x / view.x * 2.0 - 1.0) * wide * view.x / view.y
		var iy := (1.0 - screen.y / view.y * 2.0) * wide
		return [eye() + (b.x * ix + b.y * iy) * dist, -b.z]
	var h := half()
	var nx := (screen.x / view.x * 2.0 - 1.0) * h * view.x / view.y
	var ny := (1.0 - screen.y / view.y * 2.0) * h
	return [eye(), (b.x * nx + b.y * ny - b.z).normalized()]


## Точка экрана, в которую попадает точка мира (обратное к ray).
func screen_of(p: Vector3, view: Vector2) -> Vector2:
	var b := basis()
	var rel := p - eye()
	var h := tan(deg_to_rad(FOV) * 0.5)
	# С перспективой точка тем ближе к середине экрана, чем она дальше; без неё —
	# расстояние до точки ничего не меняет.
	var far := dist
	if not iso:
		h = half()
		far = -rel.dot(b.z)
		if far <= 0.001:
			return Vector2(INF, INF)
	var nx := rel.dot(b.x) / far / (h * view.x / view.y)
	var ny := rel.dot(b.y) / far / h
	return Vector2((nx + 1.0) * 0.5 * view.x, (1.0 - ny) * 0.5 * view.y)


## Где луч встречает землю: relief — высоты карты, rise — сколько единиц мира в
## одной единице высоты рельефа, w и h — размер карты. NO_HIT — мимо карты.
static func hit(relief: RefCounted, from: Vector3, dir: Vector3, rise: float, w: int, h: int) -> Vector3:
	if dir.y >= -0.001:
		return NO_HIT
	var top: float = relief.top_height() * rise
	var t := maxf((from.y - top) / -dir.y, 0.0)
	var t_end := from.y / -dir.y + 1.0
	var before := t
	while t <= t_end:
		var p := from + dir * t
		if p.y <= _ground(relief, p, rise, w, h):
			# Уточняем делением пополам между последним шагом над землёй и этим.
			var a := before
			var b := t
			for i in 10:
				var mid := (a + b) * 0.5
				var q := from + dir * mid
				if q.y <= _ground(relief, q, rise, w, h):
					b = mid
				else:
					a = mid
			var found := from + dir * b
			if found.x < 0.0 or found.z < 0.0 or found.x >= w or found.z >= h:
				return NO_HIT
			return found
		before = t
		t += PICK_STEP
	return NO_HIT


static func _ground(relief: RefCounted, p: Vector3, rise: float, w: int, h: int) -> float:
	if p.x < 0.0 or p.z < 0.0 or p.x > w or p.z > h:
		return 0.0
	return relief.height_at(Vector2(p.x, p.z)) * rise
