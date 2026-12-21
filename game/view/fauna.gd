extends RefCounted
## Живность объёмной карты: птицы, насекомые и звери (слова руководителя от
## 2026-12-08: «Мы должны добавить птиц, насекомых и др.»; про зверей — «Да, добавь»).
## Только украшение: на правила не влияет.
##
## Птицы: хищная птица парит кругами над высотами; стайки мелких птиц носятся над
## рощами; в месяцы перелёта через карту идёт клин аистов.
## Насекомые: бабочки вьются над травой, у опушек и цветущих кустов; стрекозы
## дежурят у воды — зависают и срываются с места; пчёлы роятся у цветущих кустов.
##
## Звери: ящерицы греются на больших камнях — вертят головой и отжимаются; даманы
## сидят кучками на скалах и перебегают с места на место; стада газелей пасутся на
## открытой земле вдали от домов и дорог — идут, встают, опускают голову к траве.
## Звери ходят по земле: её высоту шейдер берёт из картинки высот карты (`heights`).
## Газелей и даманов ведёт view/herds.gd: они замечают людей, убегают и прячутся,
## обходят деревья и камни. Шейдер только ставит их на землю и шевелит ноги и шею.
##
## Кто где живёт, решает `spots` (по карте, всегда одинаково). Летают все сами: путь
## каждой птицы и бабочки считает видеокарта по времени (шейдер), игра их по кадрам не
## двигает. Сколько живности видно сейчас, решает `share`: в дождь и пыльную бурю
## насекомых нет, птиц меньше; бабочек больше всего весной; ящериц зимой почти нет.
## На карту живность ставит `_build_fauna` в view/land3d.gd.

const Terrain = preload("res://sim/terrain.gd")
const Look = preload("res://view/look.gd")
const Balance = preload("res://data/balance.gd")
const Stones = preload("res://view/stones.gd")

const SOAR := 0
const FLOCK := 1
const WEDGE := 2
const BUTTERFLY := 3
const DRAGONFLY := 4
const BEE := 5
const LIZARD := 6
const HYRAX := 7
const GAZELLE := 8
## Звери: ходят по земле, а не летают.
const GROUND := [LIZARD, HYRAX, GAZELLE]

## Виды живности. size — размах крыльев (у зверей — длина тела) в клетках (клетка — около 4 м; всё крупнее
## настоящего, чтобы читалось издали, как люди и камни); far — с какого расстояния
## до камеры уже не рисуется (0 — видно всегда); shadow — бросает ли тень.
const KINDS := [
	{"name": "soar", "size": 0.95, "far": 0.0, "shadow": true},
	{"name": "flock", "size": 0.30, "far": 0.0, "shadow": true},
	{"name": "wedge", "size": 0.75, "far": 0.0, "shadow": true},
	{"name": "butterfly", "size": 0.13, "far": 46.0, "shadow": false},
	{"name": "dragonfly", "size": 0.17, "far": 46.0, "shadow": false},
	{"name": "bee", "size": 0.035, "far": 30.0, "shadow": false},
	{"name": "lizard", "size": 0.17, "far": 40.0, "shadow": false},
	{"name": "hyrax", "size": 0.24, "far": 80.0, "shadow": true},
	{"name": "gazelle", "size": 0.52, "far": 0.0, "shadow": true},
]
## Месяцы перелёта аистов (как у стаи плоской карты, view/weather_view.gd).
const WEDGE_MONTHS := [1, 2, 7, 8]
## Доля бабочек, стрекоз и пчёл по месяцам (1 — авив, весна): весной их больше всего,
## в дождливую зиму почти нет.
const BUTTERFLY_YEAR := [1.0, 1.0, 0.85, 0.6, 0.45, 0.35, 0.3, 0.2, 0.12, 0.1, 0.3, 0.7]
const DRAGONFLY_YEAR := [0.5, 0.8, 1.0, 1.0, 1.0, 0.8, 0.6, 0.3, 0.1, 0.0, 0.0, 0.2]
const BEE_YEAR := [1.0, 1.0, 0.9, 0.7, 0.5, 0.4, 0.3, 0.2, 0.1, 0.05, 0.3, 0.8]
## Ящерицы греются на солнце: в тёплые месяцы их много, зимой почти нет.
const LIZARD_YEAR := [0.8, 1.0, 1.0, 1.0, 1.0, 1.0, 0.8, 0.5, 0.2, 0.1, 0.15, 0.5]

## Хищных птиц — одна на столько клеток карты, но не меньше и не больше.
const SOAR_AREA := 3600
const SOAR_MIN := 2
const SOAR_MAX := 7
## Роща держит стайку, если в квадрате GROVE_BLOCK клеток леса хотя бы GROVE_NEED.
const GROVE_BLOCK := 20
const GROVE_NEED := 14
const FLOCK_MAX := 10
const WEDGE_BIRDS := 11
## Как часто бабочка живёт на клетке: трава, опушка леса, цветущий куст.
const BUTTERFLY_GRASS := 0.07
const BUTTERFLY_EDGE := 0.10
const BUTTERFLY_BLOOM := 0.45
## Стрекоза — у клетки рядом с водой; пчелиный рой — у цветущего куста.
const DRAGONFLY_RATE := 0.22
const BEE_RATE := 0.40
const BEE_SWARM := 5
## Ящерица сидит на большом камне — на каждом таком-то по счёту.
const LIZARD_STONES := ["boulder", "block", "slab"]
const LIZARD_RATE := 0.22
## Колония даманов — одна на квадрат HYRAX_BLOCK клеток, если в нём есть скала, до
## которой от домов и построек не ближе HYRAX_SHY клеток, а от дороги — HYRAX_ROAD:
## мимо дороги даманы живут, от прохожих прячутся в щели (view/herds.gd).
const HYRAX_BLOCK := 14
const HYRAX_SHY := 4
const HYRAX_ROAD := 1
const HYRAX_COLONIES := 14
## Стадо газелей — одно на квадрат GAZELLE_BLOCK клеток: ровная открытая земля на
## GAZELLE_ROOM клеток вокруг, и до домов, дорог и построек не ближе GAZELLE_SHY клеток.
const GAZELLE_BLOCK := 28
const GAZELLE_ROOM := 4
const GAZELLE_SHY := 9
const GAZELLE_HERDS := 6
## Цвета бабочек: белянка, лимонница, репейница, голубянка.
const BUTTERFLY_TINTS := [Color(0.97, 0.96, 0.90), Color(0.96, 0.86, 0.32), Color(0.90, 0.52, 0.18), Color(0.50, 0.66, 0.90)]
## Цветущие кусты и деревья: у них держатся бабочки и пчёлы.
const BLOOMING := ["oleander", "broom", "sage", "pomegranate"]
## Клин пролетает карту и уходит далеко за край: над картой он бывает не всё время.
const WEDGE_SPAN := 2.6
## Постройки с открытой водой: у них, как у родника и ручья, держатся стрекозы.
const OPEN_WATER := ["pool", "source", "flood_store"]
const DRAGONFLY_TINTS := [Color(0.20, 0.62, 0.70), Color(0.78, 0.26, 0.18), Color(0.36, 0.58, 0.28)]

const SHADER := "
shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled;
uniform bool hw_ready=false;
uniform sampler2D hw_direct : filter_linear,repeat_disable;
uniform vec2 hw_world;
uniform vec3 hw_weights;
uniform float hw_match;
varying vec2 hw_xz;
varying vec3 local_p;
uniform int mode = 0;
uniform float motion_clock=-1.;
uniform bool motion_debug=false;
uniform bool habitat=true;
uniform vec2 drift=vec2(0.);
uniform bool close_guard=false;
uniform float share = 1.0;
uniform vec2 heading = vec2(0.0, 1.0);
uniform float span = 200.0;
uniform vec3 wedge_lead = vec3(0.0);
uniform float wedge_flip = 1.0;
uniform vec3 sky_tint=vec3(1.);
uniform vec3 lit_color = vec3(1.1, 1.0, 0.85);
uniform vec3 shade_color = vec3(0.5, 0.48, 0.42);
uniform vec3 tip_color = vec3(0.12, 0.11, 0.10);
uniform sampler2D heights : filter_linear, repeat_disable;
uniform vec2 heights_scale = vec2(0.01);
uniform vec2 heights_bias = vec2(0.0);
varying float tip;
varying vec3 wn;

vec3 hop(float i) {
	return vec3(fract(sin(i * 12.9898) * 43758.5453), fract(sin(i * 78.233) * 24634.6345), fract(sin(i * 39.425) * 17431.3713)) * 2.0 - 1.0;
}

// Высота земли в точке карты (для зверей).
float ground(vec2 xz) {
	return textureLod(heights, xz * heights_scale + heights_bias, 0.0).r;
}

// Где живность в миг t: d — её числа (зерно, скорость, размах пути, своё зерно).
vec3 path(float t, vec4 d, vec3 home) {
	float p = d.r * 6.2832;
	if (mode == 0) {
		// Парение: широкий круг, чуть выше и ниже по дороге.
		float a = p + t * d.g / d.b * (d.a > 0.5 ? 1.0 : -1.0);
		return home + vec3(cos(a) * d.b, sin(a * 0.31 + p * 3.0) * 0.6, sin(a) * d.b * 0.8);
	}
	if (mode == 1) {
		// Стайка: петляет над рощей, каждая птица чуть сама по себе.
		float a = p + t * d.g / d.b;
		vec3 own = vec3(sin(t * 1.3 + d.a * 30.0), sin(t * 1.7 + d.a * 17.0) * 0.5, cos(t * 1.1 + d.a * 11.0)) * 0.22;
		return home + vec3(sin(a) * d.b, sin(a * 2.3 + 1.0) * 0.5, sin(a * 1.6 + p * 1.4) * d.b * 0.6) + own;
	}
	if (mode == 2) {
		// Клин: идёт прямо через всю карту и начинает сначала.
		float s = mod(t * d.g + d.r * span, span) - span * 0.5;
		return home + vec3(heading.x, 0.0, heading.y) * s + vec3(0.0, sin(t * 0.7 + d.a * 9.0) * 0.12, 0.0);
	}
	if (mode == 6) {
		// Ящерица: сидит на своём камне.
		return home;
	}
	if (mode >= 7) {
		// Даман и газель: где зверь, решает игра (view/herds.gd), здесь — только земля.
		return vec3(home.x, ground(home.xz), home.z);
	}
	if (mode == 4) {
		// Стрекоза: висит на месте и рывком перелетает.
		float tt = t * d.g + d.r * 50.0;
		float i = floor(tt);
		float f = fract(tt);
		vec3 a = hop(i + d.a * 91.0);
		vec3 b = hop(i + 1.0 + d.a * 91.0);
		vec3 at = mix(a, b, smoothstep(0.0, 0.28, f));
		return home + vec3(at.x * d.b, 0.30 + 0.22 * at.y + sin(t * 9.0 + p) * 0.012, at.z * d.b);
	}
	// Бабочка и пчела: вьются вокруг своего места.
	float sp = d.g;
	return home + vec3(
		(sin(t * 0.9 * sp + p) + 0.5 * sin(t * 2.3 * sp + p * 3.0)) * d.b,
		0.42 + 0.26 * sin(t * 1.7 * sp + p * 5.0) + 0.07 * sin(t * 7.0 * sp + p),
		(cos(t * 0.7 * sp + p * 2.0) + 0.5 * cos(t * 2.9 * sp + p * 7.0)) * d.b);
}

// Взмах: угол, на который крыло поднято над спиной.
float flap(float t, vec4 d) {
	float p = d.a * 40.0 + d.r * 13.0;
	if (mode == 0) {
		// Парит на раскинутых крыльях, изредка несколько взмахов.
		return 0.10 + 0.05 * sin(t * 0.9 + p) + 0.45 * sin(t * 5.0 + p) * smoothstep(0.75, 1.0, sin(t * 0.21 + p));
	}
	if (mode == 1) {
		return .14+sin(t*17.+p)*.78*smoothstep(-.97,-.26,sin(t*3.1+p*.2));
	}
	if (mode == 2) {
		return .08+sin(t*5.5+p)*.53*smoothstep(-.85,-.12,sin(t*.95+d.r*5.+d.a));
	}
	if (mode == 3) {
		return 0.43 + .86 * sin(t * 20.0 + p + .53*sin(t*3.2+p))*(.68+.32*sin(t*4.1+p));
	}
	if (mode == 4) {
		return sin(t * 55.0 + p) * 0.30;
	}
	return 0.25 + sin(t * 70.0 + p) * 0.45;
}

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	vec3 home = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	// Сколько живности сейчас видно: лишние прячутся (птицы стаи и клина — вместе).
	float lot = (mode == 1 || mode == 2) ? fract(d.r * 7.13) : fract(d.r * 7.13 + d.a * 3.71);
	if (mode >= 7) {
		// Газелей и даманов ведёт игра: место и поворот — в матрице, в числах — фаза
		// шага, ход (0 стоит, 1 идёт, 2 бежит), поза (-1 насторожился, 1 щиплет траву)
		// и виден ли зверь.
		size *= d.a;
	} else if (lot > share) {
		size = 0.0;
	}
	if (mode == 2) {
		// Осенью клин идёт обратно — и разворачивается остриём вперёд.
		home = wedge_lead + (home - wedge_lead) * vec3(wedge_flip, 1.0, wedge_flip);
	}
	if(!habitat) size=0.;
	float t = motion_clock<0. ? TIME : motion_clock;
	vec3 at = path(t, d, home);
	vec3 ahead = path(t + 0.10, d, home) - at;
	if(mode<6 && motion_clock>=0.){
		float lift=sin(t*.83+d.r*6.28);
		at.xz+=drift*lift*(mode<3 ? .46 : .09);
		if(mode<3) at.y+=.16*lift;
	}
	vec3 fwd = length(ahead) > 0.0005 ? normalize(ahead) : vec3(cos(d.r * 6.2832), 0.0, sin(d.r * 6.2832));
	if (mode == 4) {
		// Стрекоза смотрит туда, куда прыгнет, и не кувыркается.
		fwd = normalize(vec3(fwd.x, 0.0, fwd.z) + vec3(0.0001, 0.0, 0.0));
	}
	fwd.y *= 0.5;
	float moving = 0.0;
	float graze = 0.0;
	float alert = 0.0;
	if (mode == 6) {
		// Ящерица то и дело поворачивается на камне.
		float tt = t * 0.11 * d.g + d.a * 40.0;
		float yaw = d.r * 6.2832 + mix(hop(floor(tt) + d.a * 17.0).x, hop(floor(tt) + 1.0 + d.a * 17.0).x, smoothstep(0.0, 0.05, fract(tt))) * 1.3;
		fwd = vec3(cos(yaw), 0.0, sin(yaw));
	}
	if (mode >= 7) {
		fwd = MODEL_MATRIX[2].xyz;
		moving = d.g;
		graze = smoothstep(0.,1.,d.b);
		alert = smoothstep(0.,1.,-d.b);
	}
	if (mode >= 6) {
		// Зверь стоит по склону: нос выше или ниже хвоста.
		fwd = normalize(vec3(fwd.x, 0.0, fwd.z) + vec3(0.0001, 0.0, 0.0));
		if (mode != 6) {
			fwd.y = clamp((ground(at.xz + fwd.xz * 0.2) - ground(at.xz - fwd.xz * 0.2)) / 0.4, -0.45, 0.45);
		}
	}
	fwd = normalize(fwd);
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (mode == 0) {
		// В круге птица кренится к его середине.
		vec3 inward = home - at;
		inward.y = 0.0;
		up = normalize(up + normalize(inward + vec3(0.0001)) * 0.38);
	}
	vec3 right = normalize(cross(up, fwd));
	up = cross(fwd, right);
	vec3 v = VERTEX;
	local_p=v;
	if (mode >= 6) {
		// Звери. В uv.x — насколько точка ноги далеко от бедра (знак — какая пара ног),
		// в прозрачности цвета — шея и голова (у них 0).
		float p = d.a * 40.0 + home.x*1.7 + home.z;
		float head = 1.0 - COLOR.a;
		float walk = min(moving, 1.0);
		float run = max(moving - 1.0, 0.0);
		if (mode == 6) {
			// Ящерица отжимается: приподнимает перед тела.
			v.x+=.081*smoothstep(.11,.49,-v.z)*sin(2.2*t+p+v.z*4.);
			v.x+=.028*smoothstep(.29,.48,v.z)*sin(t*1.5+p);
			float push = max(0.0, sin(t * 8.0 + p)) * smoothstep(0.55, 0.9, sin(t * 0.45 + p * 3.0));
			v.y += max(v.z + 0.1, 0.0) * 0.30 * push;
		} else {
			// Фазу шага считает игра по пройденному пути: ноги не скользят по земле.
			float ph = d.r;
			if(motion_clock>=0.){
				float breath=.009*sin(t*3.2+home.x+home.z)*max(0.,1.-walk);
				v.y+=smoothstep(.10,.35,v.y)*breath;
				v.x+=head*.034*sin(t*1.32+d.r)*(1.-walk)*(1.-graze);
				v.x+=.012*walk*sin(ph-.32)*smoothstep(.08,.36,v.y);
			}
			if(mode==8 && motion_clock>=0.){
				// Each knee follows its hoof. Fore and hind joints bend oppositely.
				float joint=abs(UV.x);
				float flick=smoothstep(.55,.98,sin(t*2.6+home.z));
				v.x+=smoothstep(.4,.46,-v.z)*.057*flick*sin(13.*t);
				v.z+=head*smoothstep(.075,.15,abs(v.x))*.032*flick*sin(18.*t+sign(v.x));
				v.y+=.013*walk*sin(ph*2.-.6)*smoothstep(.08,.53,v.y);
				float fore=sign(v.z);
				float pair=fore*sign(v.x);
				float cycle=ph+mix(fore*.32+1.570796*(1.-pair),fore*1.38+sign(v.x)*.43,run);
				float swing=smoothstep(.02,.98,cos(cycle));
				float plant=asin(clamp(.968*sin(cycle),-.99,.99))*.8;
				float advance=mix(plant,sin(cycle),swing);
				v.y+=head*.014*sin(2.*ph-.95)*walk*(1.-graze);
				v.z+=head*.013*cos(2.*ph-.7)*walk;
				v.x+=head*.019*sin(1.67*t+home.z)*graze;
				float fold=4.*joint*(1.-joint)*swing;
				v.z+=(joint*advance*(.108+.155*run)+fore*fold*(.055+.035*run))*walk;
				v.y+=joint*swing*(.067+.055*run)*walk;
			} else {
				v.z += UV.x * sin(ph) * (mode == 7 ? 0.16 : 0.10 + 0.12 * run) * walk;
				v.y += abs(UV.x) * max(0.0, cos(ph) * sign(UV.x)) * (0.05 + 0.05 * run) * walk;
			}
			if (mode == 8) {
				// Шея с головой опускается к траве: поворот вокруг плеч. Насторожилась —
				// шея прямее и выше; на бегу — вытянута вперёд.
				vec2 pivot = vec2(0.60, 0.19);
				vec2 arm = v.yz - pivot;
				float turn = (graze * (1.77+.037*sin(t*6.+p)) - alert * 0.20 + run * 0.40) * head;
				v.yz = pivot + vec2(arm.x * cos(turn) - arm.y * sin(turn), arm.y * cos(turn) + arm.x * sin(turn));
				// И сама чуть припадает на передние ноги: нос достаёт до травы.
				v.y -= graze * max(v.z, 0.0) * 0.32 * step(0.03, v.y);
				// На бегу газель идёт прыжками.
				v.y += run*.104*pow(max(0.,sin(ph-.13)),2.);
			} else {
				// Даман на бегу подпрыгивает; насторожился — встаёт столбиком.
				v.y += 0.033 * walk * abs(sin(ph));
				v.y+=.015*smoothstep(.21,.49,v.z)*sin(t*6.1+p)*(1.-walk);
				float rear = alert * max(v.z + 0.28, 0.0);
				v.y += rear * 0.55;
				v.z -= rear * 0.30;
			}
		}
	} else {
		float a = flap(t - UV.x * 0.07, d);
		if(mode<3) a=mix(a,flap(t-.096,d)-.13,smoothstep(.23,.5,abs(v.x)));
		if(mode==3 || mode==4){
			a=UV.y<1.5 ? 0. : flap(t-UV.x*(mode==4 ? .005 : .018)-(v.z<.073 ? .018 : 0.),d);
		}
		float reach = abs(v.x);
		v.y += reach * sin(a);
		v.x *= mix(1.0, cos(a), step(0.02, reach));
	}
	if(close_guard) size*=smoothstep(4.0,16.0,distance(CAMERA_POSITION_WORLD,at));
	vec3 world = at + (right * v.x + up * v.y + fwd * v.z) * size;
	wn = normalize(right * NORMAL.x + up * NORMAL.y + fwd * NORMAL.z);
	hw_xz=world.xz;
	tip = UV.y;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}

void fragment() {
	vec3 col = mix(tip_color, COLOR.rgb, min(1.,tip));
	if(mode==7){
		vec3 cell=floor(local_p*vec3(177.,183.,81.));
		float fur=fract(sin(dot(cell,vec3(17.13,81.9,22.7)))*4317.);
		col*=.92+.16*fur;
		col=mix(col,vec3(.94,.84,.67),.47*smoothstep(.409,.459,local_p.z)*tip);
	}
	if((mode==3 || mode==4) && tip>1.5){
		float u=UV.x, q=tip-2.;
		float edge=min(1.-u,min(q,1.-q));
		float veins=abs(sin((q+.13*u*u)*17.5));
		if(mode==3){
			float ink=1.-smoothstep(.069,.095,edge);
			ink=max(ink,.57*(1.-smoothstep(.035,.146,veins)));
			col=mix(COLOR.rgb*(.76+.24*u),vec3(.127,.079,.061),ink);
			float spots=length(vec2((u-.843)*1.4,abs(fract(q*5.)-.5)*.16));
			col=mix(col,vec3(.19,.112,.065),1.-smoothstep(.045,.053,spots));
			col=mix(col,vec3(1.,.975,.806),1.-smoothstep(.021,.029,spots));
		}else{
			col=mix(vec3(.76,.904,.876),COLOR.rgb,.19+.43*(1.-u));
			col*=.58+.42*smoothstep(.0,.055,min(edge,veins));
			if(q>.79 && abs(u-.82)<.055) col=vec3(.21,.135,.1);
		}
	}
	float lit = smoothstep(-0.6, 0.8, normalize(wn).y * (FRONT_FACING ? 1.0 : -1.0));
	if((mode==3 || mode==4) && tip>1.5){
		lit=.81+.16*abs(wn.y)-.14*UV.x;
	}
	if(mode==8) {
		float light=dot(normalize(wn),normalize(vec3(-.42,.85,.3)));
		lit=mix(lit,.5+.5*light,.43);
	}
	ALBEDO = sky_tint * col * mix(shade_color, lit_color, lit);
	if(hw_ready && mode>=3){
		vec4 dl=texture(hw_direct,hw_xz/hw_world);
		ALBEDO*=mix(vec3(.74,.82,.88),vec3(1.04,1.01,.97),mix(dl.a,dot(dl.rgb,hw_weights),.64*hw_match));
	}
	if(motion_debug) ALBEDO=mode<3 ? vec3(.2,.9,1.) : (mode<6 ? vec3(1.,.2,.58) : vec3(1.,.68,.09));
}
"

static var _meshes := {}
static var _tops := {}
static var _shader: Shader


static func _hash(x: int, y: int, salt: int) -> int:
	return absi(((x + salt * 131) * 73856093) ^ ((y - salt * 57) * 19349663) ^ ((x + y + salt) * 83492791))


static func _roll(x: int, y: int, salt: int) -> float:
	return (_hash(x, y, salt) % 10000) / 10000.0


## Доля живности вида, которая сейчас видна (0…1): по месяцу и погоде.
## rain и dust — сила дождя и пыльной бури, 0…1.
static func share(kind: int, month: int, rain: float, dust: float) -> float:
	var m := clampi(month, 1, 12) - 1
	match kind:
		SOAR:
			# В грозу и пыльную бурю хищная птица не парит.
			return 0.0 if rain > 0.5 or dust > 0.6 else 1.0
		FLOCK:
			return 0.0 if rain > 0.3 or dust > 0.5 else (0.5 if rain > 0.05 else 1.0)
		WEDGE:
			return 1.0 if month in WEDGE_MONTHS and rain <= 0.3 and dust <= 0.5 else 0.0
		BUTTERFLY:
			return 0.0 if rain > 0.05 or dust > 0.3 else BUTTERFLY_YEAR[m]
		DRAGONFLY:
			return 0.0 if rain > 0.05 or dust > 0.3 else DRAGONFLY_YEAR[m]
		BEE:
			return 0.0 if rain > 0.05 or dust > 0.3 else BEE_YEAR[m]
		LIZARD:
			# Ящерице нужно солнце: в дождь и пыль она под камнем.
			return 0.0 if rain > 0.05 or dust > 0.3 else LIZARD_YEAR[m]
		HYRAX:
			return 0.0 if rain > 0.3 or dust > 0.5 else 1.0
		GAZELLE:
			# В ливень и пыльную бурю стадо уходит в укрытие.
			return 0.0 if rain > 0.5 or dust > 0.6 else 1.0
	return 0.0


## Кто где живёт. blooms — места цветущих кустов (Vector2, в клетках): их знает тот,
## кто расставил растения; stones — камни карты (список Stones.spots): на больших
## греются ящерицы. Возвращает список записей
## [вид, место (Vector2, клетки), высота над землёй, числа пути (Color), цвет (Color)].
## Числа пути: зерно 0…1 (у птиц одной стаи общее), скорость, размах пути в клетках,
## своё зерно 0…1.
static func spots(world: RefCounted, blooms: Array = [], stones: Array = []) -> Array:
	var w: int = world.width
	var h: int = world.height
	var out := []
	# --- Хищные птицы: над самыми высокими местами карты ---
	var top := 0
	for level: int in world.levels:
		top = maxi(top, level)
	var want := clampi(w * h / SOAR_AREA, SOAR_MIN, SOAR_MAX)
	var perches := []
	var block := maxi(8, int(sqrt(float(w * h) / (want * 2.0))))
	for by in range(0, h, block):
		for bx in range(0, w, block):
			var roll := _hash(bx, by, 3)
			var c := Vector2i(mini(bx + roll % block, w - 1), mini(by + (roll >> 8) % block, h - 1))
			var level: int = world.levels[c.y * w + c.x]
			var rock := 1 if world.terrain[c.y * w + c.x] == Terrain.ROCK else 0
			perches.append([level * 10 + rock * 5 + (roll >> 16) % 5, c])
	perches.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and (a[1].x * 1000 + a[1].y) < (b[1].x * 1000 + b[1].y)))
	for k in mini(want, perches.size()):
		var c: Vector2i = perches[k][1]
		var roll := _hash(c.x, c.y, 7)
		var brown := 0.85 + (roll % 20) / 100.0
		out.append([SOAR, Vector2(c) + Vector2(0.5, 0.5), 6.5 + (roll >> 4) % 40 / 10.0,
			Color((roll >> 10) % 1000 / 999.0, 0.75 + (roll >> 20) % 30 / 100.0, 7.0 + (roll >> 6) % 70 / 10.0, float((roll >> 3) % 2)),
			Color(0.42 * brown, 0.31 * brown, 0.22 * brown)])
	# --- Стайки: над рощами ---
	var flocks := 0
	for by in range(0, h, GROVE_BLOCK):
		for bx in range(0, w, GROVE_BLOCK):
			var sum := Vector2.ZERO
			var trees := 0
			for y in range(by, mini(by + GROVE_BLOCK, h)):
				for x in range(bx, mini(bx + GROVE_BLOCK, w)):
					if world.terrain[y * w + x] == Terrain.FOREST:
						sum += Vector2(x + 0.5, y + 0.5)
						trees += 1
			if trees < GROVE_NEED or flocks >= FLOCK_MAX:
				continue
			flocks += 1
			var roll := _hash(bx, by, 13)
			var mid := sum / trees
			var seed := (roll % 1000) / 999.0
			var speed := 3.2 + (roll >> 10) % 20 / 10.0
			var reach := 5.0 + (roll >> 15) % 50 / 10.0
			var grey := 0.8 + (roll >> 4) % 30 / 100.0
			for k in 5 + (roll >> 20) % 5:
				var own := _hash(bx + k, by - k, 17)
				out.append([FLOCK, mid + Vector2((own % 200 - 100) / 70.0, ((own >> 8) % 200 - 100) / 70.0), 3.6 + (own >> 16) % 14 / 10.0,
					Color(seed, speed, reach, (own >> 4) % 1000 / 999.0), Color(0.30 * grey, 0.27 * grey, 0.24 * grey)])
	# --- Перелётный клин: один на карту, идёт через её середину ---
	var lead := Vector2(w * 0.5, h * 0.5)
	for k in WEDGE_BIRDS:
		var row := (k + 1) / 2
		var side := 1.0 if k % 2 == 0 else -1.0
		# Клин идёт на север (к меньшим y): крылья клина расходятся назад.
		out.append([WEDGE, lead + Vector2(side * row * 0.75, row * 0.95), 9.0 + row * 0.06,
			Color(0.37, 2.4, 0.0, k / float(WEDGE_BIRDS)), Color(0.94, 0.93, 0.90)])
	# Открытая вода построек (пруд, источник, запруда): у неё тоже держатся стрекозы.
	var ponds := {}
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		if not b["type"] in OPEN_WATER:
			continue
		var size: int = Balance.BUILDINGS[b["type"]]["size"]
		for dy in size:
			for dx in size:
				ponds[Vector2i(int(b["x"]) + dx, int(b["y"]) + dy)] = true
	# --- Бабочки: трава, опушка леса, цветущие кусты ---
	for y in h:
		for x in w:
			var t: int = world.terrain[y * w + x]
			var c := Vector2i(x, y)
			var busy: bool = world.has_road(c) or world.has_house(c) or world.building_at(c) != 0
			var rate := 0.0
			if Terrain.is_green(t):
				rate = BUTTERFLY_GRASS
			elif Terrain.can_build(t):
				# Опушка: открытая клетка рядом с лесом (в самой кроне бабочки не видно).
				for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					var n: Vector2i = c + side
					if world.in_bounds(n) and world.terrain[n.y * w + n.x] == Terrain.FOREST:
						rate = BUTTERFLY_EDGE
			if not busy and rate > 0.0 and _roll(x, y, 23) < rate:
				out.append(_insect(BUTTERFLY, Vector2(x + 0.5, y + 0.5), _hash(x, y, 29)))
			# --- Стрекозы: у воды ---
			if busy or t == Terrain.WATER or t == Terrain.SPRING or t == Terrain.SEA or t == Terrain.ROCK:
				continue
			var wet := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var n := Vector2i(x + dx, y + dy)
					if world.in_bounds(n) and (world.terrain[n.y * w + n.x] == Terrain.WATER or world.terrain[n.y * w + n.x] == Terrain.SPRING or ponds.has(n)):
						wet = true
			if wet and _roll(x, y, 31) < DRAGONFLY_RATE:
				out.append(_insect(DRAGONFLY, Vector2(x + 0.5, y + 0.5), _hash(x, y, 37)))
	for bloom: Vector2 in blooms:
		var x := floori(bloom.x)
		var y := floori(bloom.y)
		if _roll(x, y, 41) < BUTTERFLY_BLOOM:
			out.append(_insect(BUTTERFLY, bloom, _hash(x, y, 43)))
		if _roll(x, y, 47) < BEE_RATE:
			for k in BEE_SWARM:
				out.append(_insect(BEE, bloom, _hash(x + k * 7, y - k * 3, 53)))
	# --- Ящерицы: на больших камнях ---
	for stone: Array in stones:
		if not Stones.SHAPES[stone[0]]["name"] in LIZARD_STONES:
			continue
		var at: Vector2 = stone[3]
		var roll := _hash(floori(at.x * 16.0), floori(at.y * 16.0), 59)
		if (roll % 1000) / 1000.0 >= LIZARD_RATE:
			continue
		var tone := 0.85 + (roll >> 12) % 30 / 100.0
		out.append([LIZARD, at, stone_top(stone[0], stone[1]) * float(stone[4]) - 0.01,
			Color((roll >> 4) % 1000 / 999.0, 0.6 + (roll >> 14) % 80 / 100.0, 0.0, (roll >> 8) % 1000 / 999.0),
			Color(0.52 * tone, 0.46 * tone, 0.34 * tone) if (roll >> 3) % 3 > 0 else Color(0.50 * tone, 0.54 * tone, 0.32 * tone)])
	# --- Даманы: колонии на скалах, подальше от людей ---
	var colonies := 0
	for by in range(0, h, HYRAX_BLOCK):
		for bx in range(0, w, HYRAX_BLOCK):
			if colonies >= HYRAX_COLONIES:
				break
			for attempt in 24:
				var roll := _hash(bx + attempt * 5, by - attempt * 3, 61)
				var c := Vector2i(bx + roll % HYRAX_BLOCK, by + (roll >> 8) % HYRAX_BLOCK)
				if not world.in_bounds(c) or world.terrain[c.y * w + c.x] != Terrain.ROCK or not hyrax_quiet(world, c):
					continue
				colonies += 1
				# На уступе колония сидит у его верхнего края, а не на отвесной стенке.
				var uphill := Vector2.ZERO
				for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					var n: Vector2i = c + side
					if world.in_bounds(n):
						uphill += Vector2(side) * float(world.levels[n.y * w + n.x] - world.levels[c.y * w + c.x])
				var perch := Vector2(c) + Vector2(0.5, 0.5) + (uphill.normalized() * 0.55 if uphill != Vector2.ZERO else Vector2.ZERO)
				for k in 2 + (roll >> 16) % 3:
					var own := _hash(c.x + k * 3, c.y - k * 5, 67)
					var grey := 0.85 + (own >> 6) % 25 / 100.0
					out.append([HYRAX, perch + Vector2((own % 100 - 50) / 160.0, ((own >> 8) % 100 - 50) / 160.0), 0.0,
						Color((roll % 1000) / 999.0, 0.05 + (own >> 16) % 6 / 100.0, 0.16 + (own >> 20) % 12 / 100.0, (own >> 4) % 1000 / 999.0),
						Color(0.74 * grey, 0.60 * grey, 0.44 * grey)])
				break
	# --- Газели: стада на ровной открытой земле, вдали от людей ---
	var herds := 0
	for by in range(0, h, GAZELLE_BLOCK):
		for bx in range(0, w, GAZELLE_BLOCK):
			if herds >= GAZELLE_HERDS:
				break
			for attempt in 30:
				var roll := _hash(bx - attempt * 7, by + attempt * 11, 71)
				var c := Vector2i(bx + roll % GAZELLE_BLOCK, by + (roll >> 8) % GAZELLE_BLOCK)
				if not _meadow(world, c) or _people_near(world, c, GAZELLE_SHY):
					continue
				herds += 1
				var seed := (roll % 1000) / 999.0
				for k in 3 + (roll >> 16) % 4:
					var own := _hash(c.x - k * 5, c.y + k * 3, 73)
					var fawn := 0.90 + (own >> 6) % 12 / 100.0
					out.append([GAZELLE, Vector2(c) + Vector2(0.5, 0.5) + Vector2((own % 100 - 50) / 45.0, ((own >> 8) % 100 - 50) / 45.0), 0.0,
						Color(seed, 0.055 + (own >> 16) % 5 / 100.0, 1.2 + (own >> 20) % 7 / 10.0, (own >> 4) % 1000 / 999.0),
						Color(1.0 * fawn, 0.96 * fawn, 0.88 * fawn)])
				break
	return out


## Есть ли дорога, дом или постройка не дальше reach клеток от клетки c.
## roads = false — дороги не в счёт, только дома и постройки.
static func _people_near(world: RefCounted, c: Vector2i, reach: int, roads := true) -> bool:
	for y in range(maxi(c.y - reach, 0), mini(c.y + reach, world.height - 1) + 1):
		for x in range(maxi(c.x - reach, 0), mini(c.x + reach, world.width - 1) + 1):
			var n := Vector2i(x, y)
			if (roads and world.has_road(n)) or world.has_house(n) or world.building_at(n) != 0:
				return true
	return false


## Спокойно ли колонии даманов у клетки c: дома и постройки — не ближе HYRAX_SHY
## клеток, дорога — не вплотную.
static func hyrax_quiet(world: RefCounted, c: Vector2i) -> bool:
	return not _people_near(world, c, HYRAX_SHY, false) and not _people_near(world, c, HYRAX_ROAD)


## Годится ли место под стадо: вокруг клетки c на GAZELLE_ROOM клеток — ровная
## открытая земля одного уровня (ни скал, ни леса, ни воды, ни края карты).
static func _meadow(world: RefCounted, c: Vector2i) -> bool:
	if not world.in_bounds(c):
		return false
	var w: int = world.width
	var level: int = world.levels[c.y * w + c.x]
	for y in range(c.y - GAZELLE_ROOM, c.y + GAZELLE_ROOM + 1):
		for x in range(c.x - GAZELLE_ROOM, c.x + GAZELLE_ROOM + 1):
			if not world.in_bounds(Vector2i(x, y)):
				return false
			if world.levels[y * w + x] != level or not Terrain.can_build(world.terrain[y * w + x]):
				return false
	return true


## Высота камня над землёй у его середины (в долях размера камня): там сидит ящерица.
static func stone_top(shape: int, variant: int) -> float:
	var key := [shape, variant % Stones.VARIANTS]
	if not _tops.has(key):
		var top := 0.0
		for v: Vector3 in Stones.build(key[0], key[1])["verts"]:
			if absf(v.x) < 0.14 and absf(v.z) < 0.14:
				top = maxf(top, v.y)
		_tops[key] = top
	return _tops[key]


## Запись насекомого: место, высота, числа пути и цвет — по зерну.
static func _insect(kind: int, at: Vector2, roll: int) -> Array:
	var seed := (roll % 1000) / 999.0
	var own := ((roll >> 10) % 1000) / 999.0
	match kind:
		BUTTERFLY:
			return [kind, at, 0.05, Color(seed, 0.7 + (roll >> 4) % 60 / 100.0, 0.35 + (roll >> 20) % 40 / 100.0, own), BUTTERFLY_TINTS[(roll >> 7) % BUTTERFLY_TINTS.size()]]
		DRAGONFLY:
			return [kind, at, 0.0, Color(seed, 0.55 + (roll >> 4) % 40 / 100.0, 0.9 + (roll >> 20) % 60 / 100.0, own), DRAGONFLY_TINTS[(roll >> 7) % DRAGONFLY_TINTS.size()]]
	return [kind, at, -0.12, Color(seed, 2.2 + (roll >> 4) % 100 / 100.0, 0.16 + (roll >> 20) % 16 / 100.0, own), Color(0.80, 0.60, 0.16)]


## Сетка вида: размах крыльев — 1 (от -0.5 до 0.5 по x), нос — к +z. В uv: x — как
## далеко точка от тела по крылу (конец крыла машет с опозданием), y — 1 у своего
## цвета и 0 у тёмных концов крыльев.
## У зверей длина тела — 1 (от -0.5 до 0.5 по z), ноги стоят на высоте 0. В uv: x —
## насколько точка ноги далеко от бедра (знак — какая пара ног шагает), y — как у
## птиц; в цвете точки — её оттенок (светлое брюхо), в прозрачности — 0 у шеи и головы.
static func mesh(kind: int) -> ArrayMesh:
	if not _meshes.has(kind):
		var parts := build(kind)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = parts["verts"]
		arrays[Mesh.ARRAY_NORMAL] = parts["normals"]
		arrays[Mesh.ARRAY_TEX_UV] = parts["uv"]
		arrays[Mesh.ARRAY_INDEX] = parts["order"]
		if parts["colors"].size() == parts["verts"].size():
			arrays[Mesh.ARRAY_COLOR] = parts["colors"]
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_meshes[kind] = made
	return _meshes[kind]


static func build(kind: int) -> Dictionary:
	var parts := {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "uv": PackedVector2Array(), "order": PackedInt32Array(), "colors": PackedColorArray()}
	match kind:
		LIZARD:
			# Ящерица: плоское тело, голова, длинный хвост, лапы врастопырку.
			_tube(parts, [Vector3(0, 0.07, -0.06), Vector3(0, 0.09, 0.12), Vector3(0, 0.09, 0.30)], [Vector2(0.06, 0.04), Vector2(0.085, 0.05), Vector2(0.06, 0.045)], [1.0, 1.0, 1.0])
			_tube(parts, [Vector3(0, 0.095, 0.30), Vector3(0, 0.10, 0.40), Vector3(0, 0.085, 0.50)], [Vector2(0.05, 0.04), Vector2(0.06, 0.045), Vector2(0.02, 0.015)], [1.0, 0.9, 0.7])
			_tube(parts, [Vector3(0, 0.065, -0.06), Vector3(0, 0.04, -0.28), Vector3(0, 0.015, -0.50)], [Vector2(0.045, 0.035), Vector2(0.025, 0.02), Vector2(0.006, 0.006)], [1.0, 0.85, 0.6])
			for side: float in [1.0, -1.0]:
				_tube(parts, [Vector3(0.05*side,0.123,0.39),Vector3(0.057*side,0.124,0.404),Vector3(0.05*side,0.119,0.416)], [Vector2(0.011,0.011),Vector2(0.012,0.013),Vector2(0.008,0.008)], [0.33,0,0.12], [], 0., [])
				_tube(parts, [Vector3(0.05 * side, 0.07, 0.24), Vector3(0.20 * side, 0.0, 0.30)], [Vector2(0.022, 0.022), Vector2(0.014, 0.014)], [0.9, 0.6])
				_tube(parts, [Vector3(0.05 * side, 0.06, 0.0), Vector3(0.20 * side, 0.0, -0.07)], [Vector2(0.024, 0.024), Vector2(0.014, 0.014)], [0.9, 0.6])
		HYRAX:
			# Rounded rump, short neck, blunt muzzle and small cup-shaped ears.
			_tube(parts,[Vector3(0,.228,-.49),Vector3(0,.25,-.41),Vector3(0,.274,-.22),Vector3(0,.25,.002),Vector3(0,.238,.17),Vector3(0,.266,.28)],
				[Vector2.ONE*.01,Vector2(.18,.181),Vector2(.239,.239),Vector2(.213,.21),Vector2(.171,.187),Vector2(.106,.124)],
				[.68,.83,.98,.94,.89,.86],[],0.,[Color(.99,.95,.84),Color(.84,.79,.72)])
			_oval(parts,Vector3(0,.334,.293),Vector3(.157,.15,.18),.93)
			for s:float in [-1.,1.]:
				_oval(parts,Vector3(.129*s,.431,.238),Vector3(.045,.055,.028),.69)
				_oval(parts,Vector3(.132*s,.433,.251),Vector3(.033,.039,.021),.34,0.,Color(1.,.68,.59))
				_oval(parts,Vector3(.122*s,.37,.384),Vector3(.029,.026,.03),.01)
				_oval(parts,Vector3(.133*s,.382,.405),Vector3.ONE*.007,.99)
				_oval(parts,Vector3(.046*s,.294,.442),Vector3(.072,.056,.063),1.,0.,Color(1.,.99,.91))
				_oval(parts,Vector3(.147*s,.185,-.242),Vector3(.093,.154,.15),.83,-.19*s)
				for pair:float in [-1.,1.]:
					var z:=.163 if pair>0 else -.269
					_tube(parts,[Vector3(.131*s,.19,z),Vector3(.148*s,.089,z-.028),Vector3(.146*s,.033,z)],
						[Vector2(.057,.063),Vector2(.044,.04),Vector2(.032,.03)],[.86,.72,.55],[0.,pair*s*.61,pair*s])
					_oval(parts,Vector3(.146*s,.03,z+.035),Vector3(.049,.03,.075),.62,pair*s)
					for j in [-1,0,1]:
						_oval(parts,Vector3(.146*s+j*.024,.021,z+.093-.007*abs(j)),Vector3(.014,.016,.026),.39,pair*s)
			_oval(parts,Vector3(0,.335,.493),Vector3(.046,.025,.022),.025)
		GAZELLE:
			var back := Color("ba7841")
			var belly := Color("fff4dc")
			_tube(parts, [Vector3(0,0.582,-0.4),Vector3(0,0.58,-0.358),Vector3(0,0.578,-0.28),Vector3(0,0.573,-0.187),Vector3(0,0.556,-0.084),Vector3(0,0.55,0.035),Vector3(0,0.562,0.145),Vector3(0,0.58,0.212),Vector3(0,0.592,0.25)], [Vector2(0.038,0.061),Vector2(0.096,0.118),Vector2(0.121,0.146),Vector2(0.116,0.135),Vector2(0.102,0.12),Vector2(0.115,0.147),Vector2(0.118,0.155),Vector2(0.088,0.12),Vector2(0.039,0.072)], [1,1,1,1,1,1,1,1,1], [], 0., [belly, back])
			_tube(parts, [Vector3(0,0.588,0.153),Vector3(0,0.69,0.224),Vector3(0,0.789,0.28),Vector3(0,0.875,0.332)], [Vector2(0.098,0.109),Vector2(0.081,0.093),Vector2(0.057,0.069),Vector2(0.047,0.057)], [1,1,1,1], [], [0.,.34,.75,1.], [belly, back])
			_tube(parts, [Vector3(0,0.898,0.278),Vector3(0,0.906,0.329),Vector3(0,0.894,0.389),Vector3(0,0.866,0.446),Vector3(0,0.852,0.492),Vector3(0,0.853,0.508)], [Vector2(0.035,0.039),Vector2(0.069,0.077),Vector2(0.063,0.061),Vector2(0.043,0.038),Vector2(0.032,0.031),Vector2(0.027,0.019)], [1,1,1,1,1,0.03], [], 1., [belly, back])
			_tube(parts, [Vector3(0,0.632,-0.377),Vector3(0,0.57,-0.43),Vector3(0,0.469,-0.435)], [Vector2(0.017,0.019),Vector2(0.025,0.026),Vector2(0.009,0.011)], [0.52,0.25,0.02], [], 0., [])
			for side: float in [-1.,1.]:
				_tube(parts, [Vector3(0.036*side,0.95,0.331),Vector3(0.055*side,1.028,0.29),Vector3(0.063*side,1.101,0.263),Vector3(0.055*side,1.158,0.27),Vector3(0.046*side,1.192,0.289)], [Vector2(0.019,0.02),Vector2(0.016,0.018),Vector2(0.012,0.013),Vector2(0.007,0.008),Vector2(0.001,0.001)], [0.24,0.18,0.11,0.08,0.04], [], 1., [])
				_tube(parts, [Vector3(0.041*side,0.93,0.321),Vector3(0.086*side,0.963,0.275),Vector3(0.127*side,0.989,0.246),Vector3(0.151*side,1.005,0.236)], [Vector2(0.014,0.017),Vector2(0.026,0.037),Vector2(0.018,0.021),Vector2(0.001,0.003)], [1,1,1,0.5], [], 1., [belly, Color("935434")])
				_tube(parts, [Vector3(0.061*side,0.913,0.361),Vector3(0.064*side,0.915,0.379),Vector3(0.059*side,0.908,0.394)], [Vector2(0.006,0.008),Vector2(0.013,0.014),Vector2(0.007,0.009)], [0.15,0,0.1], [], 1., [])
				_tube(parts, [Vector3(0.056*side,0.898,0.392),Vector3(0.043*side,0.869,0.447),Vector3(0.031*side,0.856,0.491)], [Vector2(0.006,0.009),Vector2(0.005,0.007),Vector2(0.004,0.004)], [0.32,0.43,0.34], [], 1., [])
				_tube(parts, [Vector3(0.095*side,0.54,-0.34),Vector3(0.115*side,0.539,-0.23),Vector3(0.103*side,0.505,-0.08),Vector3(0.108*side,0.485,0.06),Vector3(0.097*side,0.5,0.16)], [Vector2(0.006,0.008),Vector2(0.008,0.019),Vector2(0.007,0.017),Vector2(0.008,0.017),Vector2(0.006,0.009)], [0.6,0.37,0.33,0.36,0.52], [], 0., [back, back])
				_tube(parts, [Vector3(0.059*side,0.633,0.14),Vector3(0.071*side,0.501,0.136),Vector3(0.076*side,0.413,0.12),Vector3(0.073*side,0.259,0.169),Vector3(0.073*side,0.223,0.163),Vector3(0.073*side,0.072,0.153),Vector3(0.073*side,0.046,0.16),Vector3(0.073*side,0.031,0.17),Vector3(0.073*side,0.006,0.181)], [Vector2(0.047,0.07),Vector2(0.046,0.056),Vector2(0.028,0.037),Vector2(0.021,0.026),Vector2(0.016,0.017),Vector2(0.012,0.016),Vector2(0.017,0.021),Vector2(0.02,0.026),Vector2(0.022,0.034)], [1,1,1,0.84,1,1,0.65,0.14,0.06], [0*side,0.06*side,0.2*side,0.54*side,0.6*side,0.91*side,0.97*side,1*side,1*side], 0., [back, back])
				_tube(parts, [Vector3(0.063*side,0.645,-0.288),Vector3(0.061*side,0.553,-0.294),Vector3(0.074*side,0.416,-0.224),Vector3(0.073*side,0.276,-0.335),Vector3(0.073*side,0.239,-0.337),Vector3(0.073*side,0.067,-0.311),Vector3(0.073*side,0.043,-0.302),Vector3(0.073*side,0.029,-0.295),Vector3(0.073*side,0.006,-0.282)], [Vector2(0.05,0.077),Vector2(0.058,0.096),Vector2(0.036,0.05),Vector2(0.021,0.03),Vector2(0.016,0.02),Vector2(0.013,0.016),Vector2(0.018,0.021),Vector2(0.021,0.026),Vector2(0.022,0.033)], [1,1,1,0.92,1,1,0.63,0.13,0.04], [0*side,0.07*side,0.25*side,0.53*side,0.59*side,0.92*side,0.96*side,1*side,1*side], 0., [belly, back])
		SOAR:
			# Орёл: широкие крылья с тёмными «пальцами», короткий веер хвоста.
			_body(parts, 0.07, 0.05, 0.22, -0.20, 0.8)
			_wings(parts, [Vector2(0.0, 0.12), Vector2(0.24, 0.15), Vector2(0.50, 0.05)], [Vector2(0.0, -0.10), Vector2(0.24, -0.11), Vector2(0.47, -0.08)], [1.0, 0.85, 0.15])
			_fan(parts, -0.16, -0.36, 0.11, 0.55)
		FLOCK:
			# Мелкая птица: короткое тело, острые крылья.
			_body(parts, 0.12, 0.10, 0.30, -0.28, 0.9)
			_wings(parts, [Vector2(0.0, 0.14), Vector2(0.26, 0.12), Vector2(0.50, -0.06)], [Vector2(0.0, -0.12), Vector2(0.24, -0.10), Vector2(0.48, -0.10)], [1.0, 0.9, 0.7])
			_fan(parts, -0.24, -0.46, 0.08, 0.8)
		WEDGE:
			# Аист: длинная шея и ноги, белый с чёрными концами крыльев.
			_body(parts, 0.05, 0.045, 0.42, -0.24, 1.0)
			_wings(parts, [Vector2(0.0, 0.10), Vector2(0.24, 0.13), Vector2(0.50, 0.06)], [Vector2(0.0, -0.09), Vector2(0.22, -0.08), Vector2(0.48, -0.07)], [1.0, 0.75, 0.0])
			_fan(parts, -0.20, -0.44, 0.03, 0.9)
		BUTTERFLY:
			_build_insect(parts,false)
		DRAGONFLY:
			_build_insect(parts,true)
		_:
			# Пчела: издали — золотая точка, вблизи — тельце с тёмным брюшком и крылышки.
			_body(parts, 0.30, 0.30, 0.5, 0.0, 1.0)
			_body(parts, 0.26, 0.26, 0.1, -0.5, 0.35)
			_wings(parts, [Vector2(0.0, 0.25), Vector2(0.30, 0.20), Vector2(0.50, 0.0)], [Vector2(0.0, 0.05), Vector2(0.30, -0.15), Vector2(0.46, -0.12)], [0.75, 0.6, 0.6])
	if kind in GROUND:
		# Лапы стоят на земле: ни одна точка не уходит под неё.
		for i in parts["verts"].size():
			if parts["verts"][i].y < 0.0:
				parts["verts"][i].y = 0.0
	return parts


## Труба по точкам pts: у каждой точки — кольцо из 8–16 вершин (sizes — половина
## ширины и высоты). shades — свой цвет или тёмный (как у крыльев); swing — доля шага
## ноги в этой точке; head — шея и голова (1) или тело (0), одно число или по числу
## на точку; tints — оттенок низа и
## верха. Труба в плоскости x = 0 сама себе зеркальна; ногам и рогам — пара с другой
## стороны.
static func _oval(parts, c:Vector3, r:Vector3, shade:float, walk:=0., tint:=Color.WHITE):
	var pts=[]
	var sizes=[]
	for j in 7:
		var a:=PI*(j/6.-.5)
		pts.append(c+Vector3.BACK*r.z*sin(a))
		sizes.append(Vector2(r.x,r.y)*cos(a))
	_tube(parts,pts,sizes,[shade,shade,shade,shade,shade,shade,shade],[walk,walk,walk,walk,walk,walk,walk],0.,[tint.darkened(.23),tint])

static func _build_insect(parts, dragon:bool):
	var back:=-.50 if dragon else -.235
	_tube(parts,[Vector3.BACK*back,Vector3.BACK*(back+.05),Vector3.ZERO,Vector3.BACK*.085,Vector3.BACK*.16],
		[Vector2.ONE*.004,Vector2.ONE*.014,Vector2.ONE*.02,Vector2(.039,.043),Vector2.ONE*.01],
		[.16,.65,.98,.76,.2] if dragon else [.05,.16,.1,.19,.03])
	_oval(parts,Vector3(0,.005,.16),Vector3(.038,.032,.036),.07)
	if dragon:
		for j in 8:
			_oval(parts,Vector3(0,0,-.04-j*.057),Vector3(.02-j*.00066,.02-j*.00066,.006),.16)
	for s:float in [-1.,1.]:
		_oval(parts,Vector3(.029*s,.015,.17),Vector3.ONE*(.028 if dragon else .014),.36 if dragon else 0.)
		_oval(parts,Vector3(.035*s,.024,.18),Vector3.ONE*(.008 if dragon else .004),.94)
		if not dragon:
			var end:=Vector3(.099*s,.092,.317)
			_tube(parts,[Vector3(.01*s,.02,.17),Vector3(.05*s,.074,.255),end],[Vector2.ONE*.004,Vector2.ONE*.003,Vector2.ONE*.003],[0.,0.,0.])
			_oval(parts,end,Vector3(.006,.006,.011),.04)
		for front in [true,false]:
			var start:int=parts.verts.size()
			for j in 33:
				var u:=j/32.
				var span:=.481 if front else .401
				var breadth:=pow(maxf(.0001,sin(PI*pow(u,1.46))),.54)
				var mid:=.067+(.178 if front else -.258)*sin(1.74*u)
				var half:=breadth*(.18 if front else .159)
				if dragon:
					mid=(.109+.075*u if front else .049-.099*u)
					half=(.048 if front else .063)*pow(maxf(.0001,sin(PI*u)),.46)
				for k in 7:
					var q:=k/6.
					var scallop:=.009*sin(q*23.)*pow(u,6.) if not dragon else 0.
					parts.verts.append(Vector3(s*(.015+u*span+scallop),.027*breadth*sin(PI*q)+(.012 if front else 0.),mid+half*(2.*q-1.)))
					parts.normals.append(Vector3.UP)
					parts.colors.append(Color.WHITE)
					parts.uv.append(Vector2(u,2.+q))
					if j and k:
						var a:=start+j*7+k
						parts.order.append_array(PackedInt32Array([a-8,a-7,a,a-8,a,a-1] if s>0 else [a,a-7,a-8,a-1,a,a-8]))

static func _tube(parts: Dictionary, pts: Array, sizes: Array, shades: Array, swing: Array = [], head: Variant = 0.0, tints: Array = []) -> void:
	var first: int = parts["verts"].size()
	var axis: Vector3 = (pts[pts.size() - 1] - pts[0]).normalized()
	var across := (Vector3.RIGHT - axis * axis.x).normalized()
	var over := axis.cross(across).normalized()
	if over.y < 0.0:
		over = -over
	var width:=0.
	for r:Vector2 in sizes: width=maxf(width,r.x)
	var sides:=16 if width>.04 else (12 if width>.015 else 8)
	var steps:=3 if width>.04 else 2
	var count:=(pts.size()-1)*steps+1
	# Cubic centreline and elliptical sections, linear deformation weights.
	for k in count:
		var i:=mini(k/steps,pts.size()-2)
		var u:=float(k-i*steps)/steps
		var prev:=maxi(i-1,0)
		var next:=mini(i+2,pts.size()-1)
		var center:Vector3=pts[i].cubic_interpolate(pts[i+1],pts[prev],pts[next],u)
		var size:Vector2=sizes[i].cubic_interpolate(sizes[i+1],sizes[prev],sizes[next],u)
		size=size.max(Vector2.ONE*.0005)
		var weight:=lerpf(swing[i],swing[i+1],u) if swing.size()==pts.size() else 0.
		var nod:float=lerpf(head[i],head[i+1],u) if head is Array else head
		for segment in sides:
			var angle:=segment*TAU/sides
			var corner:=across*size.x*cos(angle)+over*size.y*sin(angle)
			parts["verts"].append(center + corner)
			parts["normals"].append((across*maxf(size.y,.0001)*cos(angle)+over*maxf(size.x,.0001)*sin(angle)).normalized())
			parts["uv"].append(Vector2(weight,lerpf(shades[i],shades[i+1],u)))
			var tint: Color = Color.WHITE
			if tints.size() == 2:
				tint = (tints[0] as Color).lerp(tints[1], clampf(corner.dot(over) / maxf(size.y, 0.0001) * 0.5 + 0.75, 0.0, 1.0))
			parts["colors"].append(Color(tint.r, tint.g, tint.b, 1.0 - nod))
	# Follow the changing radius and curvature, including rounded shoulders.
	for k in count:
		for side in sides:
			var v:=first+k*sides+side
			var along:Vector3=parts.verts[v+(sides if k<count-1 else 0)]-parts.verts[v-(sides if k>0 else 0)]
			var crosswise:Vector3=parts.verts[first+k*sides+(side+1)%sides]-parts.verts[first+k*sides+(side+sides-1)%sides]
			var normal:=crosswise.cross(along).normalized()
			if normal.dot(parts.normals[v])<0.: normal=-normal
			if not normal.is_zero_approx(): parts.normals[v]=normal
	for k in count - 1:
		for side in sides:
			var a := first + k * sides + side
			var b := first + k * sides + (side + 1) % sides
			# Лицевая сторона грани в движке — по часовой стрелке, если смотреть снаружи.
			parts["order"].append_array([a, b + sides, b, a, a + sides, b + sides])
	var last := first + (count - 1) * sides
	for i in range(1,sides-1):
		parts["order"].append_array([first, first+i+1, first+i, last, last+i, last+i+1])


## Тело: вытянутый ромб от носа (z = front) до хвоста (z = back).
static func _body(parts: Dictionary, wide: float, high: float, front: float, back: float, shade: float) -> void:
	var first: int = parts["verts"].size()
	var mid := lerpf(back, front, 0.6)
	var ring := [Vector3(wide, 0, mid), Vector3(0, high, mid), Vector3(-wide, 0, mid), Vector3(0, -high, mid)]
	for p: Vector3 in [Vector3(0, 0, front), Vector3(0, 0, back)] + ring:
		parts["verts"].append(p)
		parts["normals"].append(Vector3(p.x, p.y, (p.z - mid) * 0.3).normalized() if p.z == mid else Vector3(0, 0.3, signf(p.z - mid)).normalized())
		parts["uv"].append(Vector2(0.0, shade))
	for k in 4:
		var a := first + 2 + k
		var b := first + 2 + (k + 1) % 4
		parts["order"].append_array([first, a, b, first + 1, b, a])


## Пара крыльев: передняя и задняя кромки заданы точками (x — от тела, z — вперёд),
## shades — цвет по размаху (1 — свой, 0 — тёмный конец).
static func _wings(parts: Dictionary, lead: Array, trail: Array, shades: Array) -> void:
	for side: float in [1.0, -1.0]:
		var first: int = parts["verts"].size()
		for k in lead.size():
			for edge: Vector2 in [lead[k], trail[k]]:
				parts["verts"].append(Vector3(edge.x * side, 0.0, edge.y))
				parts["normals"].append(Vector3.UP)
				parts["uv"].append(Vector2(edge.x * 2.0, shades[k]))
		for k in lead.size() - 1:
			var a := first + k * 2
			if side > 0.0:
				parts["order"].append_array([a, a + 1, a + 3, a, a + 3, a + 2])
			else:
				parts["order"].append_array([a, a + 3, a + 1, a, a + 2, a + 3])


## Хвост веером: от тела (z = from) назад (z = to).
static func _fan(parts: Dictionary, from: float, to: float, wide: float, shade: float) -> void:
	var first: int = parts["verts"].size()
	for p: Vector3 in [Vector3(0, 0, from), Vector3(wide, 0, to), Vector3(-wide, 0, to)]:
		parts["verts"].append(p)
		parts["normals"].append(Vector3.UP)
		parts["uv"].append(Vector2(0.0, shade))
	parts["order"].append_array([first, first + 2, first + 1])


## Материал вида живности. Направление клина и длину его пути задаёт карта.
static func material(kind: int) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("mode", kind)
	mat.set_shader_parameter("lit_color", Vector3(Look.FAUNA_LIT.r, Look.FAUNA_LIT.g, Look.FAUNA_LIT.b))
	mat.set_shader_parameter("shade_color", Vector3(Look.FAUNA_SHADE.r, Look.FAUNA_SHADE.g, Look.FAUNA_SHADE.b))
	return mat
