extends RefCounted
## Ветер карты. Один ветер на всю карту: у него есть направление и сила, а по карте
## вместе с ним едут пятна порывов. От этого ветра качаются деревья и кусты, бежит
## позёмка по песку, рябит вода, косит дождь и летит пыль — всё в одну сторону.
##
## Это только картинка: правил игры ветер не меняет. Погоду (дождь, шарав) считает
## view/weather_view.gd по календарю и передаёт сюда.
##
## Стороны света на карте: x растёт на восток, y (в объёмной сцене z) — на юг.
## Обычный ветер — морской бриз с запада; дождь приходит с юго-запада; шарав
## (хамсин) — сухой пыльный ветер из пустыни, с востока.

## Через сколько клеток повторяется узор порывов (шейдеры берут частоты, кратные 1/TILE).
const TILE := 64.0
## Сколько клеток в секунду пробегает порыв при полной силе ветра.
const SPEED := 7.0
## Куда дует (угол на карте, 0 — на восток, PI/2 — на юг).
const BREEZE_TO := 0.12
const RAIN_TO := -0.55
const DUST_TO := PI + 0.30
## Как далеко направление гуляет само по себе, радиан.
const WANDER := 0.35
## Ветер поворачивает не быстрее стольких радиан в секунду.
const TURN_SPEED := 0.5
const CALM := 0.05
const USUAL := 0.2

const GLSL := "
uniform sampler2D wind_noise : filter_linear, repeat_enable;
uniform vec2 wind_dir = vec2(1.0, 0.0);
uniform vec2 wind_flow = vec2(0.0, 0.0);
uniform float wind_run = 0.0;
uniform float wind_power = 0.3;

// Advected wavefronts. Frequencies are integral multiples of 2pi/64
// so the field remains continuous when wind_flow wraps at TILE.
float meadow_wave(vec2 g){
	vec2 q=(g-wind_flow)*.09817477;
	float wave=sin(9.*q.x+5.*q.y+.71*sin(7.*q.y-3.*q.x));
	float ripple=sin(16.*q.y-3.*q.x+.52*cos(q.x*8.));
	return .71*wave+.29*ripple;
}

// Порыв в точке карты, 0…1: пятна порывов едут по ветру.
float wind_gust(vec2 g) {
	vec2 p = (g - wind_flow) / 64.0;
	float a = textureLod(wind_noise, p * 3.0, 0.0).r;
	float b = textureLod(wind_noise, p * 11.0 + vec2(0.31, 0.72), 0.0).r;
	return clamp((a * 0.72 + b * 0.28 - 0.36) * 3.2, 0.0, 1.0);
}
"

## Куда дует сейчас (радианы) и с какой силой (0…1).
var angle := BREEZE_TO
var power := 0.3
## Сколько клеток пробежали порывы: вектором (для пятен) и числом (для полос).
var flow := Vector2.ZERO
var run := 0.0
## Для снимков: закрепить направление (радианы) и силу; NAN — как решит погода.
var return88:=0.
var moist88:=0.
var marine81:=0.
var sand81:=0.
var coupled81:=false
var fixed_angle := NAN
var fixed_power := NAN

var _t := 0.0
var _noise_tex: ImageTexture


## Единичный вектор «куда дует» на карте.
func dir() -> Vector2:
	return Vector2.from_angle(angle)


## Куда должен дуть ветер при такой погоде (rain и dust — 0…1).
func goal_angle(rain: float, dust: float) -> float:
	if not is_nan(fixed_angle):
		return fixed_angle
	if marine81>.075: return -2.36+.21*sin(_t*.29)+.07*sin(_t*1.27)
	if sand81>.07: return DUST_TO+.14*sin(_t*.38)
	var to := BREEZE_TO
	if dust > 0.2:
		to = DUST_TO
	elif rain > 0.1:
		to = RAIN_TO
	return to + (_wave(_t * 0.013, 5) - 0.5) * 2.0 * WANDER


## Какой силы ветер при такой погоде.
func goal_power(rain: float, dust: float, calm: bool) -> float:
	if not is_nan(fixed_power):
		return clampf(fixed_power,0.,1.)
	if coupled81:
		if calm and maxf(marine81,sand81)<.001: return 0.
		var base:=.14+return88+.27*_wave(_t*.05,7)+.27*rain
		var gust:=.06*sin(2.18*_t)+.039*sin(4.5*_t+.45)
		return clampf(maxf(base,maxf(.99*marine81,.93*sand81)+gust*maxf(marine81,sand81)),0.,1.)
	return clampf((CALM if calm else USUAL) + 0.45 * _wave(_t * 0.05, 7) + rain * 0.35 + dust * 0.5, 0.0, 1.0)


## Шаг времени: ветер плавно поворачивает и набирает силу. Пока он разворачивается
## в другую сторону, он стихает — как в природе перед сменой погоды.
func step(delta: float, rain: float, dust: float, calm := false, quick := false) -> void:
	quick = quick or _t < 0.3
	_t += delta
	var want := goal_angle(rain, dust)
	var turn := angle_difference(angle, want)
	if quick:
		angle = want
		turn = 0.0
	else:
		angle = wrapf(angle + clampf(turn, -TURN_SPEED * delta, TURN_SPEED * delta), -PI, PI)
	var lull := 1.0 - smoothstep(0.5, 1.6, absf(turn))
	var goal := goal_power(rain, dust, calm) * lull
	power = goal if quick else lerpf(power, goal, clampf(delta * 0.8, 0.0, 1.0))
	var pace := SPEED * (power if coupled81 else .25+.75*power)
	flow = (flow + dir() * pace * delta).posmodv(Vector2(TILE, TILE))
	run = fposmod(run + pace * delta, TILE)


## Порыв в точке карты, 0…1 — то же, что считают шейдеры (приближённо), для того,
## что рисуется не шейдером: дым, пыль.
func gust(g: Vector2) -> float:
	var p := (g - flow) / TILE * 3.0
	return clampf((_wave2(p * 8.0) - 0.36) * 3.2, 0.0, 1.0)


## Картинка шума для порывов (одна на все материалы).
func noise_texture() -> ImageTexture:
	if _noise_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 4107
		noise.frequency = 0.02
		noise.fractal_octaves = 2
		_noise_tex = ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	return _noise_tex


## Передать ветер материалу, шейдер которого начинается с GLSL.
func apply(material: ShaderMaterial) -> void:
	material.set_shader_parameter("wind_dir", dir())
	material.set_shader_parameter("wind_flow", flow)
	material.set_shader_parameter("wind_run", run)
	material.set_shader_parameter("wind_power", power)


func prepare(material: ShaderMaterial) -> void:
	material.set_shader_parameter("wind_noise", noise_texture())
	apply(material)


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


## Плавная волна по времени, 0…1.
static func _wave(x: float, salt: int) -> float:
	var i := floori(x)
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_hash(i, salt), _hash(i + 1, salt), f)


static func _wave2(p: Vector2) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(i)
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var a := _hash(i.x + i.y * 57, 1)
	var b := _hash(i.x + 1 + i.y * 57, 1)
	var c := _hash(i.x + (i.y + 1) * 57, 1)
	var d := _hash(i.x + 1 + (i.y + 1) * 57, 1)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)
