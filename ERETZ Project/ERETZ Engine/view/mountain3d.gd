extends Node3D
## Горы объёмного вида (ERETZ Mountain Engine): сетки и шейдеры.
##
## Что решено в view/mountain.gd (формы, материалы, осыпь) и в view/env.gd (время,
## солнце, ветер, погода), здесь становится картинкой:
##  - земля и скалы — поле высот кусками; столбы и стены ущелья — отдельные сетки
##    (у них есть навесы, которых поле высот не опишет); осыпные камни — россыпью;
##  - камень раскрашен материалами из фотографий (view/mountain_assets.gd): картинка
##    кладётся с трёх сторон по мировым координатам, поэтому не тянется на обрывах и не
##    скользит при движении камеры; поверх — второй, крупный масштаб, чтобы плитка не
##    читалась; на слоистых породах — полосы пластов по высоте;
##  - свет — солнце среды и тень неба; тени облаков едут по карте с ветром и гасят
##    только прямой свет (в тени горы темнее от облака не становится);
##  - влага: под дождём камень темнеет и блестит, в ложбинах сохнет дольше;
##  - пыль: в сухой ветер над рыхлым грунтом летят клубы, во впадинах камня — налёт;
##  - дымка: дальние хребты бледнеют и уходят в цвет неба, близкое не трогается;
##  - марево: в жару воздух над долиной дрожит — это обработка кадра, земля не движется.
## Сами горы неподвижны. Объёмный вид и классика (без перспективы) — одна сцена.

const Mountain = preload("res://view/mountain.gd")
const Assets = preload("res://view/mountain_assets.gd")
const Env = preload("res://view/env.gd")
const Wind = preload("res://view/wind.gd")
const Flora = preload("res://view/flora.gd")
const Look = preload("res://view/look.gd")

const CHUNK := 64
## На сколько клеток земля уходит вниз по краю карты (срез).
const SKIRT := 3.0
## Дымка: с какого расстояния за точкой взгляда начинается и на скольких клетках
## набирает силу.
const AIR_NEAR := 25.0
const AIR_REACH := 150.0
const DUST_PUFFS := 1400
## Сколько кустов и деревьев на пробной карте и сколько метров в «клетке роста» породы.
const PLANTS := 400
const PLANT_METERS := 3.4
const DUST_LIFE := 8.0
const BOULDERS := 2600

const SHADER := "
shader_type spatial;
render_mode cull_back;
//MT_DEFINES
" + Env.GLSL + "
uniform sampler2DArray mt_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray mt_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray mt_c : filter_linear_mipmap, repeat_enable;
uniform sampler2D mt_noise : filter_linear_mipmap, repeat_enable;
uniform float mt_tiles[8];
uniform vec3 mt_mean[8];
#ifdef MT_SPLAT
uniform sampler2D mt_splat_a : filter_linear, repeat_disable;
uniform sampler2D mt_splat_b : filter_linear, repeat_disable;
uniform sampler2D mt_flow : filter_linear, repeat_disable;
uniform sampler2D mt_family : filter_nearest, repeat_disable;
uniform vec2 mt_size = vec2(128.0, 128.0);
#else
uniform int mt_low = 2;
uniform int mt_high = 3;
uniform vec2 mt_split = vec2(5.0, 2.0);
uniform float mt_steep = 0.0;
#endif
uniform float mt_sea_y = -100.0;
uniform float mt_view_ref = 60.0;
uniform float mt_relief = 1.0;
uniform float mt_air_on = 1.0;
uniform float mt_source = 1.0;
uniform float mt_meter = 0.25;
uniform float mt_light_k = 0.3183;
uniform float mt_blend = 1.0;
uniform int mt_quality = 2;
uniform vec3 mt_tone = vec3(0.70, 0.70, 0.70);
uniform int mt_debug = 0;
varying vec3 wp;
varying vec3 wn;
varying float wet_v;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// Один материал с трёх сторон: цвет и высота (a), наклон, шероховатость, затенение (b),
// уклон мелкого рельефа в мире (grad).
void mt_layer(int i, vec3 tw, vec3 px, vec3 py, out vec4 a, out vec4 b, out vec3 grad) {
	float t = mt_tiles[i];
	float l = float(i);
	a = vec4(0.0);
	b = vec4(0.0);
	grad = vec3(0.0);
	if (tw.y > 0.0) {
		vec4 sa = textureGrad(mt_a, vec3(wp.xz / t, l), px.xz / t, py.xz / t);
		vec4 sb = textureGrad(mt_b, vec3(wp.xz / t, l), px.xz / t, py.xz / t);
		vec2 n = sb.rg * 2.0 - 1.0;
		// Против плитки: местами та же картинка лежит повёрнутой и сдвинутой — пятна
		// выбирает шум, поэтому сетка повторов на ровной земле не читается.
		float sw = smoothstep(0.42, 0.58, texture(mt_noise, wp.xz * 0.0137 / mt_meter * 0.25 + vec2(l * 0.173, 0.5)).r);
		if (sw > 0.0 && mt_quality > 0) {
			const mat2 rot = mat2(vec2(0.454, 0.891), vec2(-0.891, 0.454));
			vec2 uv2 = rot * wp.xz / (t * 1.13) + vec2(0.37, 0.61);
			vec2 dx2 = rot * px.xz / (t * 1.13);
			vec2 dy2 = rot * py.xz / (t * 1.13);
			vec4 sa2 = textureGrad(mt_a, vec3(uv2, l), dx2, dy2);
			vec4 sb2 = textureGrad(mt_b, vec3(uv2, l), dx2, dy2);
			vec2 n2 = sb2.rg * 2.0 - 1.0;
			n2 = vec2(rot[0].x * n2.x + rot[1].x * n2.y, rot[0].y * n2.x + rot[1].y * n2.y);
			sa = mix(sa, sa2, sw);
			sb = mix(sb, sb2, sw);
			n = mix(n, n2, sw);
		}
		float nz = sqrt(max(1.0 - dot(n, n), 0.06));
		a += sa * tw.y;
		b += sb * tw.y;
		grad += vec3(-n.x, 0.0, n.y) / nz * tw.y;
	}
	if (tw.x > 0.0) {
		vec4 sa = textureGrad(mt_a, vec3(vec2(wp.z, -wp.y) / t, l), vec2(px.z, -px.y) / t, vec2(py.z, -py.y) / t);
		vec4 sb = textureGrad(mt_b, vec3(vec2(wp.z, -wp.y) / t, l), vec2(px.z, -px.y) / t, vec2(py.z, -py.y) / t);
		vec2 n = sb.rg * 2.0 - 1.0;
		float nz = sqrt(max(1.0 - dot(n, n), 0.06));
		a += sa * tw.x;
		b += sb * tw.x;
		grad += vec3(0.0, -n.y, -n.x) / nz * tw.x;
	}
	if (tw.z > 0.0) {
		vec4 sa = textureGrad(mt_a, vec3(vec2(wp.x, -wp.y) / t, l), vec2(px.x, -px.y) / t, vec2(py.x, -py.y) / t);
		vec4 sb = textureGrad(mt_b, vec3(vec2(wp.x, -wp.y) / t, l), vec2(px.x, -px.y) / t, vec2(py.x, -py.y) / t);
		vec2 n = sb.rg * 2.0 - 1.0;
		float nz = sqrt(max(1.0 - dot(n, n), 0.06));
		a += sa * tw.z;
		b += sb * tw.z;
		grad += vec3(-n.x, -n.y, 0.0) / nz * tw.z;
	}
}

const vec3 MT_FALSE[8] = vec3[8](vec3(0.72, 0.32, 0.22), vec3(0.16, 0.14, 0.18), vec3(0.86, 0.38, 0.30), vec3(0.95, 0.86, 0.66),
	vec3(0.85, 0.58, 0.12), vec3(0.45, 0.42, 0.62), vec3(0.42, 0.66, 0.72), vec3(0.96, 0.92, 0.50));

void fragment() {
	vec2 g = wp.xz;
	vec3 N = normalize(wn);
	vec3 px = dFdx(wp);
	vec3 py = dFdy(wp);
	float n1 = texture(mt_noise, g * 0.031).r;
	float n2 = texture(mt_noise, g * 0.113 + vec2(0.37, 0.11)).r;
	float n3 = texture(mt_noise, vec2(g.x + g.y, wp.y * 2.0) * 0.21).r;

	// С какой стороны класть картинку: сверху и с двух боков, по наклону грани.
	vec3 tw = pow(abs(N), vec3(5.0));
	tw /= tw.x + tw.y + tw.z;
	tw *= step(0.06, tw);
	tw /= tw.x + tw.y + tw.z;

	float w[8];
	float pool = 0.0;
#ifdef MT_SPLAT
	vec2 suv = (g + (vec2(n2, n3) - 0.5) * 0.5) / mt_size;
	vec4 sa0 = texture(mt_splat_a, suv);
	vec4 sb0 = texture(mt_splat_b, suv);
	w[0] = sa0.r; w[1] = sa0.g; w[2] = sa0.b; w[3] = sa0.a;
	w[4] = sb0.r; w[5] = sb0.g; w[6] = sb0.b; w[7] = sb0.a;
	pool = texture(mt_flow, g / mt_size).r;
#else
	for (int i = 0; i < 8; i++) {
		w[i] = 0.0;
	}
	float high = smoothstep(mt_split.x - mt_split.y, mt_split.x + mt_split.y, wp.y + (n2 - 0.5) * 1.6 + (n3 - 0.5) * 0.6);
	if (mt_steep > 0.0) {
		// Окружение карты: камень ещё и там, где круто, — на склонах дальних гор.
		high = max(high, smoothstep(mt_steep * 0.6, mt_steep * 1.5, 1.0 - N.y + (n2 - 0.5) * 0.08));
	}
	w[mt_low] += 1.0 - high;
	w[mt_high] += high;
#endif

	vec3 col = vec3(0.0);
	vec3 grad = vec3(0.0);
	vec3 masks = vec3(0.0);
	float rough = 0.0;
	float ao = 0.0;
	float total = 0.0;
	float layered = 0.0;
	// Крупный масштаб с главной стороны: по нему цвет плавно гуляет, плитка не читается.
	vec2 duv = tw.y >= max(tw.x, tw.z) ? wp.xz : (tw.x >= tw.z ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec2 ddx = tw.y >= max(tw.x, tw.z) ? px.xz : (tw.x >= tw.z ? vec2(px.z, -px.y) : vec2(px.x, -px.y));
	vec2 ddy = tw.y >= max(tw.x, tw.z) ? py.xz : (tw.x >= tw.z ? vec2(py.z, -py.y) : vec2(py.x, -py.y));
	mat2 turn = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799));
	for (int i = 0; i < 8; i++) {
		if (w[i] < 0.02) {
			continue;
		}
		vec4 a;
		vec4 b;
		vec3 gr;
		mt_layer(i, tw, px, py, a, b, gr);
		float far_k = 0.23 / mt_tiles[i];
		vec3 far = textureGrad(mt_a, vec3(turn * duv * far_k + vec2(0.31, 0.67), float(i)), turn * ddx * far_k, turn * ddy * far_k).rgb;
		vec3 c = a.rgb * mix(vec3(1.0), far / max(mt_mean[i], vec3(0.03)), mt_quality > 0 ? 0.55 : 0.0);
		// На стыке материалов выше тот, у кого выше мелкий рельеф: камень торчит из песка.
		float ww = mix(w[i], w[i] * w[i] * (0.35 + 1.3 * a.a), mt_blend);
		col += c * ww;
		grad += gr * ww;
		rough += b.b * ww;
		ao += b.a * ww;
		masks += texture(mt_c, vec3(duv / mt_tiles[i], float(i))).rgb * ww;
		layered += ((i == 2 || i == 3) ? 1.0 : ((i == 0 || i == 1 || i == 4) ? 0.45 : 0.0)) * ww;
		total += ww;
	}
	if (total < 0.0001) {
		col = mt_mean[7];
		rough = 0.95;
		ao = 1.0;
		total = 1.0;
	} else {
		col /= total;
		grad /= total;
		rough /= total;
		ao /= total;
		masks /= total;
		layered /= total;
	}

	// Пласты породы: полосы по высоте, чуть наклонённые и рваные — на обрывах.
	float steep = 1.0 - abs(N.y);
	float up = wp.y / mt_meter;
	float beds = texture(mt_noise, vec2(up * 0.031 + n1 * 0.05 + g.x * 0.002, 0.31 + n2 * 0.02)).r;
	float bed_line = smoothstep(0.40, 0.5, abs(fract(up * 0.23 + n2 * 0.7 + n1 * 1.3) - 0.5));
	col *= mix(1.0, (0.80 + 0.40 * beds) * (1.0 - 0.10 * bed_line), layered * smoothstep(0.15, 0.55, steep));
	// Цвет гуляет крупными пятнами: гора не одного тона.
	col *= 0.90 + 0.20 * n1;

	// Мелкий рельеф камня.
	// Издалека мелкий рельеф гаснет: иначе он рябит.
	float fine = 1.0 - smoothstep(0.015, 0.09, max(length(px), length(py)));
	vec3 Nw = normalize(N - mt_relief * 0.9 * fine * (1.0 - 0.45 * env_wet) * (grad - dot(grad, N) * N));

	// Пыль во впадинах камня и на пологом: в сухую ветреную погоду.
	float flat_top = smoothstep(0.55, 0.95, N.y);
	col = mix(col, mt_mean[7] * 1.05, masks.r * flat_top * 0.30 * env_dusty);

	// Влага: мокрый камень темнее и блестит; в ложбинах и у воды держится дольше.
	float wet = env_wet * mix(0.70, 1.0, masks.g);
	wet = max(wet, env_pool * smoothstep(0.42, 0.75, pool) * flat_top);
	wet = max(wet, (1.0 - smoothstep(0.03, 0.14, wp.y - mt_sea_y)) * 0.75);
	col *= mix(1.0, 0.70, wet);
	wet_v = wet;

	// Дымка дали: чем дальше за точкой взгляда, тем бледнее и ближе к цвету неба.
	float dist = -VERTEX.z;
	float air = mt_air_on * env_haze * (1.0 - exp(-max(dist - mt_view_ref - MT_AIR_NEAR, 0.0) / MT_AIR_REACH));
	air = clamp(air, 0.0, 0.90);

	// Снимки сняты на солнце: свет в них уже есть. Тон приводит камень к тому, чтобы на
	// солнце он выглядел как на фотографии, а не выгорал.
	vec3 shown = col * mix(1.0, ao, 0.55) * mt_tone;
	if (mt_debug > 0) {
		vec3 d = vec3(0.0);
		if (mt_debug == 1) {
			float sum = 0.0;
			for (int i = 0; i < 8; i++) {
				d += MT_FALSE[i] * w[i];
				sum += w[i];
			}
			d /= max(sum, 0.001);
		} else if (mt_debug == 2) {
			d = mix(vec3(0.15, 0.55, 0.20), vec3(0.95, 0.25, 0.10), smoothstep(0.2, 0.9, steep));
			d = mix(d, vec3(0.95, 0.85, 0.2), smoothstep(0.35, 0.5, steep) * (1.0 - smoothstep(0.5, 0.65, steep)));
		} else if (mt_debug == 3) {
			d = mix(vec3(0.20, 0.65, 0.30), vec3(0.62, 0.30, 0.72), mt_source) * (0.45 + 0.55 * dot(col, vec3(0.33)) * 2.0);
		} else if (mt_debug == 4) {
			d = Nw.xzy * 0.5 + 0.5;
		} else if (mt_debug == 5) {
			d = vec3(env_cloud_light(g));
		} else if (mt_debug == 6) {
			d = mix(vec3(0.85, 0.80, 0.70), vec3(0.05, 0.25, 0.75), pool);
		} else if (mt_debug == 7) {
			d = mix(vec3(0.85, 0.80, 0.70), vec3(0.05, 0.25, 0.75), wet);
		} else if (mt_debug == 9) {
			d = col;
		} else {
#ifdef MT_SPLAT
			int fam = int(texture(mt_family, g / mt_size).r * 255.0 + 0.5);
			d = MT_FALSE[clamp(fam, 0, 7)];
#else
			d = MT_FALSE[4];
#endif
		}
		ALBEDO = vec3(0.0);
		EMISSION = d;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		// Цвета здесь — как на экране (sRGB): движок совместимости сам переводит их для света.
		vec3 lit = shown * (1.0 - air);
		vec3 glow = env_haze_color * air;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		lit = pow(lit, vec3(2.2));
		glow = pow(glow, vec3(2.2));
#endif
		ALBEDO = lit;
		EMISSION = glow;
		ROUGHNESS = mix(rough, 0.55, wet * 0.7);
		SPECULAR = mix(0.3, 0.08, wet);
		NORMAL = normalize((VIEW_MATRIX * vec4(Nw, 0.0)).xyz);
	}
}

void light() {
	// Тень облака гасит только прямой свет: где солнца и так нет, темнее не станет.
	float sun = ATTENUATION * env_cloud_light(wp.xz);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * sun * LIGHT_COLOR * mt_light_k;
	// Блеск мокрого камня.
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 48.0) * wet_v * 0.35 * sun * LIGHT_COLOR;
}
"

## Клубы пыли: плоские облачка лицом к камере. Поднимаются с рыхлого грунта, летят по
## ветру порывами, растут и тают. Двигает их время среды, а не часы видеокарты.
const DUST_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
" + Wind.GLSL + "
uniform sampler2D dust_tex : filter_linear_mipmap, repeat_enable;
uniform float dust_phase = 0.0;
uniform float dust_power = 0.0;
uniform vec3 dust_color : source_color = vec3(0.80, 0.68, 0.50);
uniform float dust_light = 1.0;
uniform float dust_size = 1.0;
varying float fade;
varying float seed;

void vertex() {
	seed = COLOR.r;
	float ph = fract(dust_phase + seed * 7.31);
	float reach = (3.0 + 9.0 * wind_power) * (0.6 + 0.8 * COLOR.g) * dust_size;
	vec3 pos = VERTEX + vec3(wind_dir.x, 0.0, wind_dir.y) * reach * ph + vec3(0.0, 0.25 + (0.5 + 1.6 * COLOR.b) * ph, 0.0) * dust_size;
	float size = mix(0.7, 3.2, ph) * (0.6 + 0.8 * COLOR.g) * dust_size;
	pos += (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * size;
	VERTEX = pos;
	fade = sin(3.14159 * ph) * (0.25 + 0.75 * wind_gust(VERTEX.xz)) * dust_power;
}

void fragment() {
	vec2 c = UV - 0.5;
	float disc = 1.0 - smoothstep(0.12, 0.5, length(c));
	float puff = texture(dust_tex, UV * 0.6 + vec2(seed * 3.7, seed * 9.1)).r;
	ALBEDO = dust_color * dust_light;
	ALPHA = disc * smoothstep(0.25, 0.75, puff) * fade * 0.42;
}
"

## Марево: обработка кадра. Над нагретой долиной вдали картинка мелко дрожит вверх.
## Землю, воду и интерфейс не трогает: смещается только то, что уже нарисовано.
## Кусок шейдера для земли игры (view/land3d.gd): камень гор из фотографий вместо
## прежнего рисованного. p — точка мира, fn — наклон грани, side — доля обрыва,
## foot — доля подножия, zone — где тёмная порода, beds — полосы пластов.
const LAND_GLSL := "
uniform float mt_on = 0.0;
uniform sampler2DArray mt_rock_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mt_rock_tiles = vec3(7.0, 7.0, 5.0);
uniform vec3 mt_rock_tone = vec3(0.70);
uniform float mt_rock_wet = 0.0;

vec3 mt_tri(int i, vec3 p, vec3 tw, float t, vec3 dx, vec3 dy) {
	float l = float(i);
	vec3 c = textureGrad(mt_rock_tex, vec3(p.xz / t, l), dx.xz / t, dy.xz / t).rgb * tw.y;
	c += textureGrad(mt_rock_tex, vec3(vec2(p.z, -p.y) / t, l), vec2(dx.z, -dx.y) / t, vec2(dy.z, -dy.y) / t).rgb * tw.x;
	c += textureGrad(mt_rock_tex, vec3(vec2(p.x, -p.y) / t, l), vec2(dx.x, -dx.y) / t, vec2(dy.x, -dy.y) / t).rgb * tw.z;
	return c;
}

vec3 mt_rock(vec3 p, vec3 fn, float side, float foot, float zone, float beds, float vary, vec3 dx, vec3 dy) {
	// Картинка кладётся с трёх сторон: на обрыве не тянется.
	vec3 tw = pow(abs(fn), vec3(4.0));
	tw /= tw.x + tw.y + tw.z;
	vec3 rust = mt_tri(0, p, tw, mt_rock_tiles.x, dx, dy);
	vec3 dark = mt_tri(1, p, tw, mt_rock_tiles.y, dx, dy);
	vec3 talus = textureGrad(mt_rock_tex, vec3(p.xz / mt_rock_tiles.z, 2.0), dx.xz / mt_rock_tiles.z, dy.xz / mt_rock_tiles.z).rgb;
	// Та же порода крупным планом: цвет гуляет, повтор картинки не читается.
	const mat2 turn = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799));
	float fk = 0.23 / mt_rock_tiles.x;
	vec3 far = textureGrad(mt_rock_tex, vec3(turn * p.xz * fk + vec2(0.31, 0.67), 0.0), turn * dx.xz * fk, turn * dy.xz * fk).rgb;
	float far_l = dot(far, vec3(0.33));
	vec3 rock = mix(rust, dark, zone) * mix(1.0, 0.72 + 0.56 * far_l / 0.52, 0.55);
	rock *= mix(1.0, 0.86 + 0.28 * beds, side);
	// На пологом лежит щебень, на крутом порода голая; у подножия — осыпь.
	vec3 col = mix(mix(rock, talus, 0.65), rock, side);
	col = mix(col, talus, foot * (1.0 - side) * 0.8);
	col *= 0.92 + 0.16 * vary;
	col *= mt_rock_tone * mix(1.0, 0.72, mt_rock_wet);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Vulkan считает свет в линейных числах: цвет снимка переводится в них.
	col = pow(col, vec3(2.2));
#endif
	return col;
}
"

## Струи дождя: картинка поверх вида (под панелями). Время — только из среды: на паузе
## струи стоят. rain_slant — наклон струй по ветру.
const RAIN_SHADER := "
shader_type canvas_item;
uniform sampler2D rain_noise : filter_linear, repeat_enable;
uniform float rain_power = 0.0;
uniform float rain_phase = 0.0;
uniform float rain_slant = 0.15;
uniform vec3 rain_color : source_color = vec3(0.80, 0.84, 0.90);

void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = vec2(UV.x * size.x / size.y, UV.y);
	float a = 0.0;
	for (int l = 0; l < 3; l++) {
		float k = 1.0 + float(l) * 0.6;
		// Шум сильно сжат поперёк и вытянут вдоль — выходят тонкие длинные струи.
		vec2 p = vec2((uv.x + uv.y * rain_slant) * 15.0 * k + float(l) * 0.37, uv.y * 0.45 * k - rain_phase * float(3 + l));
		float n = texture(rain_noise, p).r;
		a += smoothstep(0.66 - 0.04 * rain_power, 0.80, n) * (0.5 - 0.12 * float(l));
	}
	COLOR = vec4(rain_color, clamp(a * rain_power * 0.30, 0.0, 0.35));
}
"

const HAZE_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D hz_screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D hz_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D hz_noise : filter_linear, repeat_enable;
uniform float hz_phase = 0.0;
uniform float hz_power = 0.0;
uniform float hz_sea_y = -100.0;
uniform float hz_ref = 60.0;
uniform float hz_top = 9.0;
uniform int hz_debug = 0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}

vec3 hz_world(vec2 uv, mat4 inv_proj, mat4 inv_view, out float dist) {
	float d = texture(hz_depth, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	v /= v.w;
	dist = -v.z;
	return (inv_view * v).xyz;
}

void fragment() {
	float dist;
	vec3 world = hz_world(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, dist);
	// Дрожит дальнее и низкое: нагретый воздух лежит у земли. Над водой марева нет.
	float mask = smoothstep(hz_ref * 0.85, hz_ref * 1.7, dist) * (1.0 - smoothstep(hz_top * 0.4, hz_top, world.y - hz_sea_y));
	mask *= step(hz_sea_y + 0.01, world.y) * hz_power;
	vec2 n = texture(hz_noise, SCREEN_UV * vec2(5.0, 14.0) + vec2(0.0, hz_phase)).rg - 0.5;
	vec2 off = vec2(n.x * 0.6, n.y) * 0.0045 * mask;
	float dist2;
	vec3 there = hz_world(SCREEN_UV + off, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, dist2);
	if (there.y < hz_sea_y + 0.01) {
		off = vec2(0.0);
	}
	ALBEDO = texture(hz_screen, SCREEN_UV + off).rgb;
	ALPHA = step(0.02, mask);
	if (hz_debug > 0) {
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.2, 0.1), mask * 0.7);
	}
}
"

static var _shaders := {}
static var _noise_tex: ImageTexture
static var _day: RefCounted
static var _swirl_tex: ImageTexture

## Состояние гор (view/mountain.gd) и поле, по которому всё построено.
var state: RefCounted = Mountain.new()
var field := {}
## Сколько единиц мира в метре: высоты и расстояния — в одном масштабе.
var meter := 0.25
var triangles := 0
var problems := []

var _mats: Array[ShaderMaterial] = []
var _dust_mat: ShaderMaterial
var _haze_mat: ShaderMaterial
var _dust: MeshInstance3D
var _haze: MeshInstance3D
var _scree: Node3D
var _far: Node3D
var _plants: Node3D
var _flora_mats := {}
var _quality_shown := -1


# --- Материалы ---

static func noise_texture() -> ImageTexture:
	if _noise_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = 2207
		noise.frequency = 0.03
		noise.fractal_octaves = 3
		var img := noise.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise_tex = ImageTexture.create_from_image(img)
	return _noise_tex


## Шум в двух каналах — для клубов пыли и для дрожи марева.
static func swirl_texture() -> ImageTexture:
	if _swirl_tex == null:
		var a := FastNoiseLite.new()
		a.seed = 818
		a.frequency = 0.035
		a.fractal_octaves = 3
		var b := FastNoiseLite.new()
		b.seed = 819
		b.frequency = 0.035
		b.fractal_octaves = 3
		var ia := a.get_seamless_image(128, 128)
		var ib := b.get_seamless_image(128, 128)
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				img.set_pixel(x, y, Color(ia.get_pixel(x, y).r, ib.get_pixel(x, y).r, 0.0))
		img.generate_mipmaps()
		_swirl_tex = ImageTexture.create_from_image(img)
	return _swirl_tex


static func code(splat: bool) -> String:
	return SHADER.replace("//MT_DEFINES", "#define MT_SPLAT" if splat else "").replace("MT_AIR_NEAR", str(AIR_NEAR)).replace("MT_AIR_REACH", str(AIR_REACH))


## Материал гор: splat — веса материалов из картинок поля (земля); иначе — два
## материала, нижний и верхний, с границей по высоте (столбы, стены, камни).
static func material(splat: bool) -> ShaderMaterial:
	if not _shaders.has(splat):
		var shader := Shader.new()
		shader.code = code(splat)
		_shaders[splat] = shader
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[splat]
	return mat


## Картинки библиотеки и постоянные числа — один раз.
static func prepare(mat: ShaderMaterial, assets: Dictionary, meter_units: float, procedural: bool) -> void:
	mat.set_shader_parameter("mt_a", assets.get("a"))
	mat.set_shader_parameter("mt_b", assets.get("b"))
	mat.set_shader_parameter("mt_c", assets.get("c"))
	mat.set_shader_parameter("mt_noise", noise_texture())
	mat.set_shader_parameter("mt_tiles", assets.get("tiles"))
	var lib: Dictionary = Assets.library(assets.get("dir", Assets.DIR)).get("materials", {})
	var means := PackedVector3Array()
	for m: Dictionary in Assets.MATERIALS:
		var tone := Color(m["tone"])
		if not assets.get("fallback", true) and lib.has(m["name"]):
			tone = Color(str(lib[m["name"]].get("mean_color_srgb", "#" + m["tone"])))
		means.append(Vector3(tone.r, tone.g, tone.b))
	mat.set_shader_parameter("mt_mean", means)
	mat.set_shader_parameter("mt_meter", meter_units)
	mat.set_shader_parameter("mt_tone", Vector3(Look.MOUNTAIN_TONE.r, Look.MOUNTAIN_TONE.g, Look.MOUNTAIN_TONE.b))
	mat.set_shader_parameter("mt_source", 1.0 if procedural else 0.0)
	# Настоящие высоты: клетка крупная, стыки материалов — мягкие, без резкой кромки.
	mat.set_shader_parameter("mt_blend", 1.0 if procedural else 0.0)


## Состояние на кадр: среда, выключатели, служебный вид, расстояние до точки взгляда.
static func update(mat: ShaderMaterial, env: RefCounted, st: RefCounted, view_ref: float) -> void:
	env.apply(mat, st.on("clouds", env.neutral), st.on("wet", env.neutral))
	# Низкое качество: без мелкого рельефа камня и без второго слоя против повторов.
	mat.set_shader_parameter("mt_relief", 1.0 if st.effects["relief"] and st.quality > 0 else 0.0)
	mat.set_shader_parameter("mt_quality", st.quality)
	mat.set_shader_parameter("mt_air_on", 1.0 if st.on("air", env.neutral) else 0.0)
	mat.set_shader_parameter("mt_debug", st.debug)
	mat.set_shader_parameter("mt_view_ref", view_ref)


# --- Сетки ---

static func _mesh(verts: PackedVector3Array, normals: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	if not idx.is_empty():
		arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Сетки земли кусками по CHUNK точек поля; по краю карты — срез вниз.
static func land_meshes(fld: Dictionary) -> Array[ArrayMesh]:
	var n: int = fld["n"]
	var k: float = 1.0 / fld["cell_m"]
	var step: float = fld["step_m"] * k
	var h: PackedFloat32Array = fld["height"]
	var result: Array[ArrayMesh] = []
	for cj in range(0, n - 1, CHUNK):
		for ci in range(0, n - 1, CHUNK):
			var w := mini(CHUNK, n - 1 - ci) + 1
			var d := mini(CHUNK, n - 1 - cj) + 1
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			verts.resize(w * d)
			normals.resize(w * d)
			for j in d:
				var y := cj + j
				for i in w:
					var x := ci + i
					verts[j * w + i] = Vector3(x * step, h[y * n + x] * k, y * step)
					var dx := (h[y * n + mini(x + 1, n - 1)] - h[y * n + maxi(x - 1, 0)]) * k / (step * (2.0 if x > 0 and x < n - 1 else 1.0))
					var dz := (h[mini(y + 1, n - 1) * n + x] - h[maxi(y - 1, 0) * n + x]) * k / (step * (2.0 if y > 0 and y < n - 1 else 1.0))
					normals[j * w + i] = Vector3(-dx, 1.0, -dz).normalized()
			var idx := PackedInt32Array()
			for j in d - 1:
				for i in w - 1:
					var a := j * w + i
					idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
			# Срез по краю карты.
			var edges := []
			if cj == 0:
				edges.append([range(0, w), Vector3(0, 0, -1), false])
			if cj + d == n:
				edges.append([range((d - 1) * w, d * w), Vector3(0, 0, 1), true])
			if ci == 0:
				edges.append([range(0, d * w, w), Vector3(-1, 0, 0), true])
			if ci + w == n:
				edges.append([range(w - 1, d * w, w), Vector3(1, 0, 0), false])
			# Срез — отдельной поверхностью со своим ровным материалом: веса земли на
			# отвесном срезе дали бы полосы.
			var cut_verts := PackedVector3Array()
			var cut_normals := PackedVector3Array()
			var cut_idx := PackedInt32Array()
			for edge: Array in edges:
				var first := cut_verts.size()
				for at: int in edge[0]:
					cut_verts.append(verts[at])
					cut_verts.append(Vector3(verts[at].x, minf(verts[at].y, 0.0) - SKIRT, verts[at].z))
					cut_normals.append(edge[1])
					cut_normals.append(edge[1])
				for s in edge[0].size() - 1:
					var a: int = first + s * 2
					if edge[2]:
						cut_idx.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1])
					else:
						cut_idx.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
			var mesh := _mesh(verts, normals, idx)
			if not cut_verts.is_empty():
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = cut_verts
				arrays[Mesh.ARRAY_NORMAL] = cut_normals
				arrays[Mesh.ARRAY_INDEX] = cut_idx
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			result.append(mesh)
	return result


## Картинки поля для шейдера земли: веса материалов, сток, семейства.
static func share_field(mat: ShaderMaterial, fld: Dictionary) -> void:
	mat.set_shader_parameter("mt_splat_a", ImageTexture.create_from_image(fld["splat_a"]))
	mat.set_shader_parameter("mt_splat_b", ImageTexture.create_from_image(fld["splat_b"]))
	var fl: Dictionary = fld["flow"]
	var m: int = fl["n"]
	mat.set_shader_parameter("mt_flow", ImageTexture.create_from_image(Image.create_from_data(m, m, false, Image.FORMAT_RF, fl["data"].to_byte_array())))
	var n: int = fld["n"]
	mat.set_shader_parameter("mt_family", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_R8, fld["family"])))
	mat.set_shader_parameter("mt_size", Vector2(fld["cells"], fld["cells"]))


func _add(mesh: ArrayMesh, mat: ShaderMaterial, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		triangles += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
	return node


func _fixed(assets: Dictionary, low: int, high: int, split: Vector2) -> ShaderMaterial:
	var mat := material(false)
	prepare(mat, assets, meter, field["source"] == "procedural")
	mat.set_shader_parameter("mt_low", low)
	mat.set_shader_parameter("mt_high", high)
	mat.set_shader_parameter("mt_split", split)
	mat.set_shader_parameter("mt_sea_y", field["sea_level"] * meter if field.get("has_sea", true) else -1000.0)
	_mats.append(mat)
	return mat


## Построить горы по полю (view/mountain.gd). Прежнее убирается.
func setup(fld: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	_mats.clear()
	triangles = 0
	field = fld
	meter = 1.0 / fld["cell_m"]
	var assets: Dictionary = Assets.load_set()
	problems = assets["problems"]
	var procedural: bool = fld["source"] == "procedural"
	var sea_y: float = fld["sea_level"] * meter if fld.get("has_sea", true) else -1000.0
	# Земля и скалы.
	var land := material(true)
	prepare(land, assets, meter, procedural)
	share_field(land, fld)
	land.set_shader_parameter("mt_sea_y", sea_y)
	_mats.append(land)
	var cut_mat := _fixed(assets, Assets.GRAVEL, Assets.SAND, Vector2(0.4, 0.5))
	for mesh in land_meshes(fld):
		var node := _add(mesh, land)
		if mesh.get_surface_count() > 1:
			node.material_override = null
			node.set_surface_override_material(0, land)
			node.set_surface_override_material(1, cut_mat)
	# F04. Столбы: внизу красный слоистый камень, выше — светлый.
	for p: Dictionary in fld["pillars"]:
		var made: Array = Mountain.pillar(p["seed"], p["radius"], p["height"])
		var node := _add(_mesh(made[0], made[1], made[2]), _fixed(assets, Assets.RED, Assets.PALE, Vector2((p["base"] + p["height"] * 0.34) * meter, 1.6)))
		node.transform = Transform3D(Basis.from_scale(Vector3.ONE * meter), Vector3(p["at"].x, p["base"], p["at"].y) * meter)
	# F05. Стены ущелья: охристый камень в нишах, выше — красный.
	if fld["canyon"].has("x_from"):
		var mid_y := (Mountain.height_at(fld, Vector2(400.0, Mountain.canyon_z(400.0))) + 26.0) * meter
		var wall_mat := _fixed(assets, Assets.OCHRE, Assets.RED, Vector2(mid_y, 2.2))
		for wall: Array in Mountain.canyon_walls(fld):
			var node := _add(_mesh(wall[0], wall[1], wall[2]), wall_mat)
			node.transform = Transform3D(Basis.from_scale(Vector3.ONE * meter), Vector3.ZERO)
	# F06. Осыпные камни: тот же камень, что на склоне над ними.
	_scree = Node3D.new()
	add_child(_scree)
	if procedural:
		_build_scree(assets)
	# F07. Дальние хребты за краем карты — на них видна дымка.
	_far = Node3D.new()
	add_child(_far)
	_build_far(assets)
	_build_dust()
	_build_haze()
	_plants = Node3D.new()
	add_child(_plants)
	_flora_mats.clear()
	_quality_shown = -1


## Посадить кусты и деревья пустыни (те же модели, что в игре) — их качает ветер wind.
## Зовётся после setup; на поле из настоящих высот тоже работает.
func plant(wind: RefCounted, count := PLANTS) -> void:
	for child in _plants.get_children():
		child.queue_free()
	var lists := {}
	for spot: Array in Mountain.plant_spots(field, count, int(field.get("seed", 0))):
		var species: String = spot[1]
		var roll: int = spot[2]
		# Рост породы задан в клетках игры; здесь он переведён в метры поля.
		var tall: float = Flora.tall(species, roll) * PLANT_METERS * meter
		var key := [species, roll % Flora.SHAPES]
		if not lists.has(key):
			lists[key] = []
		var v := 0.90 + ((roll >> 11) % 21) / 100.0
		lists[key].append([Transform3D(Basis(Vector3.UP, ((roll >> 2) % 64) / 64.0 * TAU).scaled(Vector3.ONE * tall), spot[0] * meter),
			Color(v * (0.95 + ((roll >> 15) % 11) / 100.0), v, v * (0.88 + ((roll >> 18) % 17) / 100.0))])
	for key: Array in lists:
		var species: String = key[0]
		if not _flora_mats.has(species):
			_flora_mats[species] = Flora.material(species, wind)
		var full: ArrayMesh = Flora.tree(species, key[1])
		var light: ArrayMesh = Flora.tree(species, key[1], true)
		for far: bool in ([false, true] if light != full else [false]):
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = true
			multi.mesh = light if far else full
			multi.instance_count = lists[key].size()
			for i in lists[key].size():
				multi.set_instance_transform(i, lists[key][i][0])
				multi.set_instance_color(i, lists[key][i][1])
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			if light != full:
				node.set_meta("far", far)
			node.material_override = _flora_mats[species]
			node.extra_cull_margin = 4.0
			_plants.add_child(node)
	_quality_shown = -1


## Свет листвы по состоянию среды: [на солнце, в тени]. Листва игры светится сама
## (её шейдер не слушает солнце сцены), поэтому под тучами, на рассвете и ночью её
## приглушает среда — иначе кусты горели бы на тёмной земле.
static func leaf_light(env: RefCounted) -> Array:
	if _day == null:
		_day = Env.new()
		_day.set_preset("day")
	var sun_k := clampf(env.sun_energy() / maxf(_day.sun_energy(), 0.001), 0.0, 1.2)
	var shade_k := clampf(env.shade_energy() / maxf(_day.shade_energy(), 0.001), 0.12, 1.2)
	var warm: Color = env.sun_light()
	var ref: Color = _day.sun_light()
	var tint := Vector3(warm.r / maxf(ref.r, 0.01), warm.g / maxf(ref.g, 0.01), warm.b / maxf(ref.b, 0.01))
	var shade := Vector3(Look.LEAF_SHADE.r, Look.LEAF_SHADE.g, Look.LEAF_SHADE.b) * shade_k
	var lit := Vector3(Look.LEAF_LIT.r, Look.LEAF_LIT.g, Look.LEAF_LIT.b) * tint * maxf(sun_k, shade_k * 0.6)
	return [shade.lerp(lit, minf(sun_k, 1.0)), shade]


## Камень гор для земли игры: картинки и тон — один раз. false — библиотеки нет.
static func prepare_land(mat: ShaderMaterial) -> bool:
	var rock: Dictionary = Assets.rock_set()
	if not rock.get("ok", false):
		return false
	mat.set_shader_parameter("mt_rock_tex", rock["tex"])
	mat.set_shader_parameter("mt_rock_tone", Vector3(Look.MOUNTAIN_LAND_TONE.r, Look.MOUNTAIN_LAND_TONE.g, Look.MOUNTAIN_LAND_TONE.b))
	return true


## Камень гор для земли игры на кадр: включён ли и насколько намок.
static func update_land(mat: ShaderMaterial, env: RefCounted, st: RefCounted, on: bool) -> void:
	mat.set_shader_parameter("mt_on", 1.0 if on else 0.0)
	mat.set_shader_parameter("mt_rock_wet", env.wetness if st.on("wet", env.neutral) else 0.0)


## Картинка струй дождя для слоя поверх вида (её ставит тот, кто показывает горы).
static func rain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = RAIN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("rain_noise", noise_texture())
	return mat


## Сила струй дождя сейчас, 0…1.
func rain_power(env: RefCounted) -> float:
	return env.rain if state.on("rain", env.neutral) else 0.0


## Состояние струй на кадр: сила, время среды, наклон по ветру.
func sync_rain(mat: ShaderMaterial, env: RefCounted) -> void:
	mat.set_shader_parameter("rain_power", rain_power(env))
	mat.set_shader_parameter("rain_phase", fposmod(env.time * 0.9, 1.0))
	mat.set_shader_parameter("rain_slant", clampf(cos(env.wind_angle) * env.wind_power * 0.6, -0.5, 0.5))
	mat.set_shader_parameter("rain_color", env.horizon_color().lerp(Color(0.86, 0.89, 0.94), 0.6))


func _build_scree(assets: Dictionary) -> void:
	var spots: Array = Mountain.scree_spots(field, BOULDERS, field["seed"])
	var n: int = field["n"]
	var step: float = field["step_m"]
	var groups := {Assets.RUST: [], Assets.RED: [], Assets.TALUS: []}
	for spot: Array in spots:
		var i := clampi(int(spot[0].x / step), 0, n - 1)
		var j := clampi(int(spot[0].z / step), 0, n - 1)
		var dark := Mountain.weight(field, i, j, Assets.RUST) + Mountain.weight(field, i, j, Assets.DARK)
		var red := Mountain.weight(field, i, j, Assets.RED) + Mountain.weight(field, i, j, Assets.PALE) + Mountain.weight(field, i, j, Assets.OCHRE)
		groups[Assets.TALUS if dark + red < 0.02 else (Assets.RUST if dark >= red else Assets.RED)].append(spot)
	var shapes := []
	for k in 4:
		var made: Array = Mountain.boulder(field["seed"] + 500 + k)
		shapes.append(_mesh(made[0], made[1], PackedInt32Array()))
	for layer: int in groups:
		var mat := _fixed(assets, layer, layer, Vector2.ZERO)
		for k in shapes.size():
			var mine := []
			for at in groups[layer].size():
				if at % shapes.size() == k:
					mine.append(groups[layer][at])
			if mine.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = shapes[k]
			mm.instance_count = mine.size()
			for at in mine.size():
				var spot: Array = mine[at]
				var size: float = spot[1] * meter
				mm.set_instance_transform(at, Transform3D(Basis(Vector3.UP, spot[2]).scaled(Vector3.ONE * size), Vector3(spot[0].x, spot[0].y, spot[0].z) * meter + Vector3(0, size * 0.12, 0)))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = mat
			_scree.add_child(node)
			triangles += mine.size() * 20


## Окружение карты: земля за её краем продолжается — равнина, дальше горы, а где край
## карты в море, там море. Сетка редкая (FAR_STEP клеток), у края карты она примыкает к
## её высотам, поэтому между картой и далью нет ни щели, ни полосы неба. На дальних
## горах видна дымка. Это декорация: к высотам карты она ничего не добавляет.
func _build_far(assets: Dictionary) -> void:
	var cells: float = field["cells"]
	var cell_m: float = field["cell_m"]
	var grid := cells / 32.0
	var ring := 96
	var side := 32 + ring * 2 + 1
	var procedural: bool = field["source"] == "procedural"
	var lo := INF
	var hi := -INF
	for v: float in field["height"]:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	# Высота дальних гор и уровень равнины, в клетках.
	var tall := cells * 0.42 if procedural else maxf((hi - maxf(lo, 0.0)) * meter * 1.1, cells * 0.05)
	var plain := 9.0 * meter
	if not procedural:
		# Настоящие высоты: окружение держится на средней высоте суши у края карты.
		var n: int = field["n"]
		var total := 0.0
		var count := 0
		for k in n:
			for at: int in [k, (n - 1) * n + k, k * n, k * n + n - 1]:
				if field["height"][at] > 1.0:
					total += field["height"][at]
					count += 1
		plain = (total / count if count > 0 else 4.0) * meter
		tall *= 0.5
	var crest := FastNoiseLite.new()
	crest.seed = int(field.get("seed", 0)) + 77
	crest.frequency = 1.0 / (cells * 0.9)
	crest.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	crest.fractal_octaves = 5
	var roll := FastNoiseLite.new()
	roll.seed = int(field.get("seed", 0)) + 78
	roll.frequency = 1.0 / (cells * 0.35)
	roll.fractal_octaves = 3
	var verts := PackedVector3Array()
	verts.resize(side * side)
	# Доля моря у ближнего края карты для каждой точки окружения (по ней — цвет воды).
	var seas := PackedFloat32Array()
	seas.resize(side * side)
	var fn: int = field["n"]
	var family: PackedByteArray = field["family"]
	for j in side:
		for i in side:
			var p := Vector2((i - ring) * grid, (j - ring) * grid)
			var q := Vector2(clampf(p.x, 0.0, cells), clampf(p.y, 0.0, cells))
			var d := p.distance_to(q)
			var along := Vector2(0.0, 1.0) if p.x != q.x and p.y == q.y else (Vector2(1.0, 0.0) if p.y != q.y and p.x == q.x else Vector2.ZERO)
			var wet := 0.0
			var weight := 0.0
			for k in range(-8, 9):
				var at := q + along * (k / 8.0) * d * 0.9
				var share := 1.0 - absf(k) / 9.0
				var fi := clampi(roundi(clampf(at.x, 0.0, cells) * cell_m / field["step_m"]), 0, fn - 1)
				var fj := clampi(roundi(clampf(at.y, 0.0, cells) * cell_m / field["step_m"]), 0, fn - 1)
				if family[fj * fn + fi] == Mountain.SEA:
					wet += share
				weight += share
			seas[j * side + i] = wet / weight
	# Берег за картой сглажен: без этого он шёл бы зубчиками по сетке окружения. У самого
	# края карты доля моря остаётся точной, чтобы вода сошлась с водой карты.
	var soft := Mountain.soften(seas, side, 5)
	for j in side:
		for i in side:
			var p := Vector2((i - ring) * grid, (j - ring) * grid)
			var d := p.distance_to(Vector2(clampf(p.x, 0.0, cells), clampf(p.y, 0.0, cells)))
			seas[j * side + i] = lerpf(seas[j * side + i], soft[j * side + i], smoothstep(0.0, grid * 4.0, d))
	for j in side:
		var gz := (j - ring) * grid
		for i in side:
			var gx := (i - ring) * grid
			var cx := clampf(gx, 0.0, cells)
			var cz := clampf(gz, 0.0, cells)
			var d := Vector2(gx - cx, gz - cz).length()
			var edge_m := Mountain.height_at(field, Vector2(cx, cz) * cell_m)
			var y := edge_m * meter - 0.3
			if d > 0.0:
				# Суша у края продолжается сушей, море — морем. Чем дальше от карты, тем
				# шире берётся край: берег за картой уходит в воду пологим пляжем, а не
				# обрывается по прямой линии.
				var along := Vector2(0.0, 1.0) if gx != cx and gz == cz else (Vector2(1.0, 0.0) if gz != cz and gx == cx else Vector2.ZERO)
				var wide_m := 0.0
				var weight := 0.0
				for k in range(-4, 5):
					var at := Vector2(cx, cz) + along * (k / 4.0) * d * 0.9
					var share := 1.0 - absf(k) / 5.0
					var on_edge := Vector2(clampf(at.x, 0.0, cells), clampf(at.y, 0.0, cells)) * cell_m
					wide_m += Mountain.height_at(field, on_edge) * share
					weight += share
				var blur := smoothstep(0.0, cells * 0.06, d)
				edge_m = lerpf(edge_m, wide_m / weight, blur)
				var land := smoothstep(0.0, 6.0, edge_m)
				var away := smoothstep(0.0, cells * 0.55, d)
				# Край над водой тянется к равнине, край под водой — ко дну; у самой кромки
				# цель нулевая, поэтому берег за картой лежит на уровне моря — пляж.
				var goal := plain * land
				var base := lerpf(edge_m * meter, goal, away)
				# Где у края море — дно уходит под воду всё глубже; между морем и сушей
				# дно поднимается к берегу полого.
				var sea_y: float = field["sea_level"] * meter - 0.03
				var under := smoothstep(0.25, 0.75, seas[j * side + i]) if field.get("has_sea", false) else 0.0
				base = lerpf(base, sea_y - lerpf(0.02, cells * 0.03, away), under)
				land *= 1.0 - under
				var rise := smoothstep(cells * 0.18, cells * 1.25, d)
				var ridge := pow(0.5 + 0.5 * crest.get_noise_2d(gx, gz), 1.5)
				y = base + land * (tall * rise * ridge * (0.55 + 0.45 * rise) + cells * 0.012 * roll.get_noise_2d(gx, gz) * away)
			verts[j * side + i] = Vector3(gx, y, gz)
	var idx := PackedInt32Array()
	for j in side - 1:
		for i in side - 1:
			# Под самой картой окружения нет.
			if i >= ring and i < ring + 32 and j >= ring and j < ring + 32:
				continue
			var a := j * side + i
			idx.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var mat := _fixed(assets, Assets.SAND, Assets.RUST, Vector2(plain + tall * 0.30, tall * 0.22) if procedural else Vector2(1.0e6, 1.0))
	mat.set_shader_parameter("mt_steep", 0.30 if procedural else 0.12)
	var node := _add(_mesh(verts, Mountain.smooth_normals(verts, idx), idx), mat, _far)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Море за краем карты: ровная вода до горизонта (рябь — только на самой карте). У
	# берега она светлая и прозрачная, как мелководье, вглубь темнеет — пляж без резкой черты.
	if field.get("has_sea", false):
		var sea_y: float = field["sea_level"] * meter - 0.03
		var deep := Look.SEA_DEEP.darkened(0.34)
		var s_verts := PackedVector3Array()
		var s_colors := PackedColorArray()
		var s_normals := PackedVector3Array()
		s_verts.resize(side * side)
		s_colors.resize(side * side)
		s_normals.resize(side * side)
		for k in side * side:
			var depth := sea_y - verts[k].y
			# Глубоко там, где край карты — сплошное море; к берегу вода светлеет.
			var t := smoothstep(0.40, 0.95, seas[k])
			var tone := Look.SEA_AQUA.lerp(Look.SEA_TURQUOISE, smoothstep(0.0, 0.4, t)).lerp(deep, smoothstep(0.3, 1.0, t))
			tone.a = maxf(smoothstep(-cells * 0.0005, cells * 0.008, depth) * lerpf(0.45, 1.0, t), smoothstep(0.75, 0.95, seas[k]))
			s_verts[k] = Vector3(verts[k].x, sea_y, verts[k].z)
			s_colors[k] = tone
			s_normals[k] = Vector3.UP
		var s_idx := PackedInt32Array()
		for j in side - 1:
			for i in side - 1:
				if i >= ring and i < ring + 32 and j >= ring and j < ring + 32:
					continue
				var a := j * side + i
				if maxf(maxf(s_colors[a].a, s_colors[a + 1].a), maxf(s_colors[a + side].a, s_colors[a + side + 1].a)) <= 0.0:
					continue
				s_idx.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
		if not s_idx.is_empty():
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = s_verts
			arrays[Mesh.ARRAY_NORMAL] = s_normals
			arrays[Mesh.ARRAY_COLOR] = s_colors
			arrays[Mesh.ARRAY_INDEX] = s_idx
			var s_mesh := ArrayMesh.new()
			s_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var water := StandardMaterial3D.new()
			water.vertex_color_use_as_albedo = true
			water.roughness = 0.7
			water.metallic_specular = 0.1
			water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var sea := MeshInstance3D.new()
			sea.mesh = s_mesh
			sea.material_override = water
			sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_far.add_child(sea)


## Клубы пыли: где рыхлый грунт (песок, галька), там и поднимаются.
func _build_dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(field.get("seed", 0)) + 99
	var n: int = field["n"]
	var step: float = field["step_m"]
	var loose: PackedFloat32Array = field["loose"]
	var points := PackedVector3Array()
	var tries := 0
	while points.size() < DUST_PUFFS and tries < DUST_PUFFS * 30:
		tries += 1
		var i := rng.randi_range(0, n - 1)
		var j := rng.randi_range(0, n - 1)
		if rng.randf() > loose[j * n + i]:
			continue
		points.append(Vector3(i * step, field["height"][j * n + i], j * step) * meter)
	var cells: float = field["cells"]
	_dust = dust_cloud(points, int(field.get("seed", 0)) + 99, AABB(Vector3(-20, -10, -20), Vector3(cells + 40, 80, cells + 40)))
	_dust_mat = _dust.material_override
	add_child(_dust)


## Узел клубов пыли над точками земли points (в единицах сцены). Его же ставит игра
## (view/land3d.gd). Точек нет — пустой узел без материала.
static func dust_cloud(points: PackedVector3Array, seed_value: int, box: AABB) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if points.is_empty():
		return node
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	for at: Vector3 in points:
		var tint := Color(rng.randf(), rng.randf(), rng.randf())
		var first := verts.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(at)
			uvs.append(corner)
			colors.append(tint)
		idx.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = box
	var shader := Shader.new()
	shader.code = DUST_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = 1
	mat.set_shader_parameter("dust_tex", swirl_texture())
	node.mesh = mesh
	node.material_override = mat
	return node


## Пыль на кадр: сила power 0…1, время и свет — от среды, снос — от ветра карты.
static func sync_dust(node: MeshInstance3D, env: RefCounted, wind: RefCounted, power: float, size := 1.0) -> void:
	var mat: ShaderMaterial = node.material_override
	node.visible = power > 0.01 and mat != null
	if not node.visible:
		return
	wind.prepare(mat)
	mat.set_shader_parameter("dust_phase", fposmod(env.time, DUST_LIFE) / DUST_LIFE)
	mat.set_shader_parameter("dust_power", power)
	mat.set_shader_parameter("dust_size", size)
	mat.set_shader_parameter("dust_color", env.horizon_color().lerp(Color(0.80, 0.66, 0.48), 0.7))
	mat.set_shader_parameter("dust_light", 0.35 if env.night() else 0.55 + 0.45 * env.sun_share())


func _build_haze() -> void:
	_haze = haze_sheet()
	_haze_mat = _haze.material_override
	add_child(_haze)


## Лист марева во весь экран: дрожит далёкая нагретая земля. Его же ставит игра.
static func haze_sheet() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.custom_aabb = AABB(Vector3(-10000, -10000, -10000), Vector3(20000, 20000, 20000))
	var shader := Shader.new()
	shader.code = HAZE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	# Марево рисуется раньше воды и пыли: они ложатся поверх него.
	mat.render_priority = -10
	mat.set_shader_parameter("hz_noise", swirl_texture())
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 16384.0
	return node


## Марево на кадр: сила power 0…1, sea_y — уровень моря (над водой марева нет),
## view_ref — расстояние от камеры до точки взгляда, top — до какой высоты дрожит.
static func sync_haze(node: MeshInstance3D, env: RefCounted, power: float, sea_y: float, view_ref: float, top := 9.0) -> void:
	node.visible = power > 0.02
	if not node.visible:
		return
	var mat: ShaderMaterial = node.material_override
	mat.set_shader_parameter("hz_phase", -fposmod(env.time * 0.35, 1.0))
	mat.set_shader_parameter("hz_power", power)
	mat.set_shader_parameter("hz_sea_y", sea_y)
	mat.set_shader_parameter("hz_ref", view_ref)
	mat.set_shader_parameter("hz_top", top)
	mat.set_shader_parameter("hz_debug", 0)


## Сила марева сейчас, 0…1: жар среды, если марево включено.
func haze_power(env: RefCounted) -> float:
	return env.heat if state.on("haze", env.neutral) and state.quality > 0 else 0.0


## Сила пыли сейчас, 0…1.
func dust_power(env: RefCounted) -> float:
	return clampf(maxf(env.lifted, env.dust), 0.0, 1.0) * (1.0 - env.wetness) if state.on("dust", env.neutral) and state.quality > 0 else 0.0


## Каждый кадр: среда и выключатели — материалам. view_ref — расстояние от камеры до
## точки взгляда; wind — ветер карты (view/wind.gd).
func sync(env: RefCounted, wind: RefCounted, view_ref: float) -> void:
	if field.is_empty():
		return
	for mat in _mats:
		update(mat, env, state, view_ref)
	_scree.visible = state.effects["scree"]
	_plants.visible = state.on("plants", env.neutral)
	if _quality_shown != state.quality:
		_quality_shown = state.quality
		# Обломков: все, две трети или треть; деревья на низком качестве — облегчённые.
		var share: float = [0.34, 0.67, 1.0][state.quality]
		for node in _scree.get_children():
			var mm: MultiMesh = node.multimesh
			mm.visible_instance_count = -1 if share >= 1.0 else int(mm.instance_count * share)
		for node in _plants.get_children():
			if node.has_meta("far"):
				node.visible = node.get_meta("far") == (state.quality == 0)
	if _plants.visible:
		var leaf := leaf_light(env)
		for species: String in _flora_mats:
			wind.apply(_flora_mats[species])
			_flora_mats[species].set_shader_parameter("sun", env.sun_dir())
			_flora_mats[species].set_shader_parameter("lit_color", leaf[0])
			_flora_mats[species].set_shader_parameter("shade_color", leaf[1])
	env.share_clouds(1.0 if state.on("clouds", env.neutral) else 0.0)
	sync_dust(_dust, env, wind, dust_power(env))
	sync_haze(_haze, env, haze_power(env), field["sea_level"] * meter if field.get("has_sea", true) else -1000.0, view_ref)
