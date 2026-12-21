extends RefCounted
## Деревья и кусты объёмной карты.
##
## Главное — настоящие модели пород: файлы assets/flora/<порода>.glb, в каждом четыре
## разных дерева (ствол, сучья, ветки, листья). Их выращивает питомник в Blender —
## tools/blender/flora.py; все модели рядом лежат в blender/flora.blend. Игра читает
## модель (models), приводит к высоте 1 и расставляет по карте. У каждого дерева в
## файле есть облегчённая копия (<порода>_1_far …) — её карта показывает издали.
##
## Если файла породы нет, дерево выращивает прежняя программа (sprout) — попроще.
## У неё у каждой породы свой рецепт: ствол (высота развилки, толщина, кривизна), сучья,
## форма кроны и листва. По рецепту и зерну программа строит дерево: ствол и сучья —
## настоящие объёмные трубки, крона — десятки «клубов листвы». Клуб — картинка пучка
## листьев, которую программа тоже рисует сама, лист за листом; клуб всегда повёрнут
## к камере, поэтому крона пышная с любой стороны и при любом наклоне.
##
## Деревья живые: ствол гнётся по ветру, сучья качаются, листья дрожат, у маслины в
## порыв листва блестит серебряной изнанкой. Ветер один на всю карту — view/wind.gd.
##
## Породы — деревья и кусты страны: маслина, дуб, сосна, кипарис, смоковница, гранат,
## акация, тамариск, финиковая пальма; кусты — шалфей, колючий черноголовник, ракитник
## (ротем), олеандр. Где что растёт — в функции grows().

const Wind = preload("res://view/wind.gd")
const Terrain = preload("res://sim/terrain.gd")
const Look = preload("res://view/look.gd")
const Env = preload("res://view/env.gd")

## Сторона одной картинки клуба листвы в точках; в ряду породы их CLUMPS.
const CELL := 128
const CLUMPS := 4
## Сколько разных деревьев одной породы (чтобы лес не был из близнецов).
const SHAPES := 4
const SUN := Look.SUN_FROM

## Рецепты пород. Размеры ствола и кроны — в долях высоты дерева.
## tall — высота в клетках [от, до]; fork — где ствол расходится на сучья;
## crown — форма кроны, from — где крона начинается, wide — её радиус;
## puffs — сколько клубов листвы, puff — размер клуба; limbs — сколько сучьев;
## twigs — видны ли ветки до клубов; leaf — лист: длина и ширина в точках, сколько
## листьев в клубе, как торчат (0 — во все стороны, 1 — вверх), цвета;
## sway — как податливо дерево ветру: [ствол, сучья, листья].
const SPECIES := {
	"olive": {"tall": [1.0, 1.45], "fork": 0.24, "thick": 0.060, "gnarl": 0.07, "lean": 0.10,
		"crown": "lumps", "from": 0.30, "wide": 0.50, "puffs": 30, "puff": 0.26, "limbs": 4, "twigs": true,
		"bark": Color(0.47, 0.42, 0.35), "leaf": [7.5, 1.7, 230, 0.2],
		"green": Color(0.37, 0.45, 0.29), "sun": Color(0.56, 0.63, 0.44), "dark": Color(0.19, 0.25, 0.16),
		"silver": Color(0.74, 0.78, 0.68), "flip": 0.9, "sway": [0.10, 0.07, 0.016]},
	"oak": {"tall": [1.7, 2.4], "fork": 0.27, "thick": 0.054, "gnarl": 0.03, "lean": 0.05,
		"crown": "dome", "from": 0.29, "wide": 0.50, "puffs": 34, "puff": 0.20, "limbs": 5, "twigs": false,
		"bark": Color(0.40, 0.34, 0.28), "leaf": [4.6, 3.1, 260, 0.1],
		"green": Color(0.25, 0.39, 0.14), "sun": Color(0.45, 0.57, 0.20), "dark": Color(0.10, 0.19, 0.07),
		"silver": Color(0.52, 0.62, 0.34), "flip": 0.35, "sway": [0.07, 0.06, 0.014]},
	"pine": {"tall": [1.9, 2.7], "fork": 0.46, "thick": 0.040, "gnarl": 0.04, "lean": 0.12,
		"crown": "cloud", "from": 0.46, "wide": 0.40, "puffs": 24, "puff": 0.18, "limbs": 4, "twigs": true,
		"bark": Color(0.50, 0.37, 0.30), "leaf": [8.0, 0.9, 330, 0.25],
		"green": Color(0.27, 0.42, 0.20), "sun": Color(0.47, 0.60, 0.28), "dark": Color(0.12, 0.22, 0.11),
		"silver": Color(0.50, 0.62, 0.36), "flip": 0.3, "sway": [0.13, 0.06, 0.012]},
	"cypress": {"tall": [2.2, 3.1], "fork": 0.07, "thick": 0.034, "gnarl": 0.0, "lean": 0.02,
		"crown": "cone", "from": 0.07, "wide": 0.135, "puffs": 46, "puff": 0.13, "limbs": 0, "twigs": false,
		"bark": Color(0.42, 0.35, 0.29), "leaf": [5.0, 1.9, 300, 0.9],
		"green": Color(0.17, 0.30, 0.14), "sun": Color(0.33, 0.46, 0.20), "dark": Color(0.07, 0.15, 0.07),
		"silver": Color(0.36, 0.48, 0.24), "flip": 0.2, "sway": [0.20, 0.02, 0.008]},
	"fig": {"tall": [0.95, 1.35], "fork": 0.16, "thick": 0.050, "gnarl": 0.05, "lean": 0.08,
		"crown": "dome", "from": 0.20, "wide": 0.62, "puffs": 22, "puff": 0.24, "limbs": 4, "twigs": true,
		"bark": Color(0.52, 0.49, 0.44), "leaf": [9.0, 7.5, 95, 0.1],
		"green": Color(0.28, 0.47, 0.15), "sun": Color(0.48, 0.65, 0.22), "dark": Color(0.12, 0.24, 0.08),
		"silver": Color(0.55, 0.68, 0.34), "flip": 0.4, "sway": [0.08, 0.08, 0.022]},
	"pomegranate": {"tall": [0.70, 1.0], "fork": 0.12, "thick": 0.050, "gnarl": 0.05, "lean": 0.08,
		"crown": "ball", "from": 0.22, "wide": 0.46, "puffs": 18, "puff": 0.23, "limbs": 4, "twigs": true,
		"bark": Color(0.48, 0.40, 0.33), "leaf": [5.2, 2.0, 210, 0.1],
		"green": Color(0.32, 0.50, 0.17), "sun": Color(0.52, 0.68, 0.24), "dark": Color(0.14, 0.26, 0.09),
		"silver": Color(0.58, 0.70, 0.34), "flip": 0.4, "fruit": Color(0.78, 0.17, 0.10), "sway": [0.10, 0.09, 0.020]},
	"acacia": {"tall": [1.1, 1.6], "fork": 0.42, "thick": 0.050, "gnarl": 0.06, "lean": 0.18,
		"crown": "umbrella", "from": 0.76, "wide": 0.66, "puffs": 30, "puff": 0.27, "limbs": 5, "twigs": true,
		"bark": Color(0.42, 0.35, 0.29), "leaf": [3.2, 1.4, 520, 0.0],
		"green": Color(0.40, 0.49, 0.26), "sun": Color(0.58, 0.66, 0.36), "dark": Color(0.20, 0.27, 0.14),
		"silver": Color(0.62, 0.68, 0.44), "flip": 0.4, "thin": 0.16, "sway": [0.08, 0.08, 0.018]},
	"tamarisk": {"tall": [1.0, 1.5], "fork": 0.20, "thick": 0.055, "gnarl": 0.06, "lean": 0.14,
		"crown": "ball", "from": 0.26, "wide": 0.46, "puffs": 22, "puff": 0.22, "limbs": 4, "twigs": true,
		"bark": Color(0.45, 0.37, 0.32), "leaf": [9.5, 0.8, 340, 0.3],
		"green": Color(0.44, 0.55, 0.42), "sun": Color(0.62, 0.72, 0.56), "dark": Color(0.22, 0.32, 0.24),
		"silver": Color(0.72, 0.80, 0.70), "flip": 0.6, "thin": 0.25, "sway": [0.14, 0.12, 0.026]},
	"palm": {"tall": [2.4, 3.3], "fork": 0.84, "thick": 0.023, "gnarl": 0.0, "lean": 0.10,
		"crown": "fronds", "from": 0.84, "wide": 0.44, "puffs": 19, "puff": 0.0, "limbs": 0, "twigs": false,
		"bark": Color(0.50, 0.42, 0.32), "leaf": [0, 0, 0, 0],
		"green": Color(0.30, 0.46, 0.18), "sun": Color(0.50, 0.63, 0.26), "dark": Color(0.14, 0.24, 0.10),
		"silver": Color(0.58, 0.68, 0.36), "flip": 0.5, "sway": [0.11, 0.10, 0.030]},
	"sage": {"tall": [0.30, 0.46], "fork": 0.0, "thick": 0.0, "gnarl": 0.0, "lean": 0.0, "bush": true,
		"crown": "mound", "from": 0.0, "wide": 0.80, "puffs": 9, "puff": 0.62, "limbs": 0, "twigs": false,
		"bark": Color(0.36, 0.31, 0.25), "leaf": [4.2, 2.5, 210, 0.3],
		"green": Color(0.47, 0.54, 0.40), "sun": Color(0.64, 0.70, 0.54), "dark": Color(0.26, 0.32, 0.23),
		"silver": Color(0.72, 0.76, 0.66), "flip": 0.6, "sway": [0.10, 0.10, 0.030]},
	"burnet": {"tall": [0.22, 0.34], "fork": 0.0, "thick": 0.0, "gnarl": 0.0, "lean": 0.0, "bush": true,
		"crown": "mound", "from": 0.0, "wide": 0.95, "puffs": 8, "puff": 0.70, "limbs": 0, "twigs": false,
		"bark": Color(0.36, 0.31, 0.25), "leaf": [3.2, 1.0, 300, 0.2],
		"green": Color(0.43, 0.42, 0.24), "sun": Color(0.62, 0.60, 0.36), "dark": Color(0.24, 0.22, 0.13),
		"silver": Color(0.66, 0.64, 0.44), "flip": 0.3, "sway": [0.06, 0.05, 0.020]},
	"broom": {"tall": [0.40, 0.62], "fork": 0.0, "thick": 0.0, "gnarl": 0.0, "lean": 0.0, "bush": true,
		"crown": "mound", "from": 0.0, "wide": 0.70, "puffs": 10, "puff": 0.60, "limbs": 0, "twigs": false,
		"bark": Color(0.36, 0.31, 0.25), "leaf": [11.0, 0.8, 250, 0.75],
		"green": Color(0.50, 0.57, 0.44), "sun": Color(0.68, 0.74, 0.58), "dark": Color(0.28, 0.34, 0.26),
		"silver": Color(0.76, 0.80, 0.70), "flip": 0.5, "thin": 0.2, "fruit": Color(0.96, 0.95, 0.88), "sway": [0.22, 0.20, 0.040]},
	"oleander": {"tall": [0.50, 0.75], "fork": 0.0, "thick": 0.0, "gnarl": 0.0, "lean": 0.0, "bush": true,
		"crown": "mound", "from": 0.0, "wide": 0.62, "puffs": 11, "puff": 0.56, "limbs": 0, "twigs": false,
		"bark": Color(0.36, 0.31, 0.25), "leaf": [8.5, 1.9, 200, 0.5],
		"green": Color(0.22, 0.40, 0.18), "sun": Color(0.40, 0.58, 0.26), "dark": Color(0.10, 0.20, 0.09),
		"silver": Color(0.46, 0.60, 0.34), "flip": 0.3, "fruit": Color(0.92, 0.47, 0.62), "sway": [0.12, 0.12, 0.028]},
}

const SHADER := "
shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_opaque;
" + Wind.GLSL + Env.CLOUD_GLSL + "
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D bark : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 bark_base = vec3(0.45, 0.38, 0.32);
uniform float plant_clock=-1.;
uniform float plant_sway=1.;
uniform vec3 plant_tone=vec3(1.);
uniform bool plant_debug=false;
uniform sampler2D town_edge : filter_linear, repeat_disable, hint_default_black;
uniform float town_fade=0.;
uniform bool miniature=false;
uniform bool date_palm=false;
uniform vec3 bark_tone = vec3(1.0);
uniform float bark_grain = 5.0;
uniform vec3 sway = vec3(0.1, 0.07, 0.016);
uniform vec3 silver : source_color = vec3(0.7, 0.75, 0.65);
uniform float flip = 0.5;
uniform vec3 sun = vec3(-0.62, 0.66, 0.42);
uniform vec3 sky_tint=vec3(1.);
uniform vec3 lit_color = vec3(1.20, 1.00, 0.80);
uniform vec3 shade_color = vec3(0.40, 0.44, 0.54);
uniform bool hw_ready=false;
uniform sampler2D hw_direct : filter_linear,repeat_disable;
uniform vec2 hw_world;
uniform vec3 hw_weights;
uniform float hw_match;
varying vec2 hw_xz;
varying float cloud_v;
uniform sampler2D road_map : hint_default_black, filter_linear, repeat_disable;
uniform float road_extent=0.;
varying float leafy;
varying float canopy;
varying float gust_v;
varying float rnd;
varying vec2 quad;
varying vec3 wn;
varying vec3 grain;
varying vec3 grain_n;

void vertex() {
	if(town_fade>0.001 && miniature){
		vec2 center=MODEL_MATRIX[3].xz/vec2(textureSize(town_edge,0));
		float near_wall=textureLod(town_edge,center,0.).r*town_fade;
		float leaf_tip=smoothstep(.08,.7,VERTEX.y);
		VERTEX.xz*=1.-.19*near_wall*leaf_tip;
		VERTEX.y*=1.-.14*near_wall;
	}
	grain = VERTEX;
	grain_n = NORMAL;
	vec3 foot = MODEL_MATRIX[3].xyz;
	if(road_extent>0.) VERTEX*=1.-smoothstep(.13,.72,textureLod(road_map,foot.xz/road_extent,0.).r);
	// Тень облака — одна на всё дерево: по месту, где оно стоит.
	cloud_v = eretz_cloud_shade(foot.xz, 0.62);
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float h = clamp(VERTEX.y, 0.0, 1.3);
	float seed = fract(foot.x * 0.37 + foot.z * 0.71);
	float gust = wind_gust(foot.xz);
	gust_v = gust * wind_power;
	// Сила, с которой ветер давит на дерево сейчас: ровный напор и порывы.
	float push = wind_power * (0.30 + 1.0 * gust);
	float t = plant_clock<0. ? TIME : plant_clock;
	float rock = sin(t * (1.3 + seed) + seed * 40.0) * 0.5 + sin(t * (2.9 + seed * 1.7) + seed * 17.0) * 0.25;
	vec3 along = vec3(wind_dir.x, 0.0, wind_dir.y);
	vec3 across = vec3(-wind_dir.y, 0.0, wind_dir.x);
	// Ствол гнётся по ветру тем сильнее, чем выше, и покачивается.
	vec3 off = (along * (0.75 + 0.5 * rock) + across * rock * 0.25) * push * h * h * sway.x * size;
	// Сучья качаются сами по себе — чем дальше от ствола, тем размашистее.
	float arm = length(VERTEX.xz);
	float ph = dot(VERTEX, vec3(17.1, 9.3, 13.7)) + seed * 30.0;
	off += (across * 0.7 + vec3(0.0, 0.7, 0.0)) * sin(t * 2.6 + ph) * arm * push * sway.y * size * 1.6;
	// Листья дрожат мелко и часто.
	float fl = COLOR.a;
	off += vec3(sin(t * 9.1 + ph * 3.1), cos(t * 7.7 + ph * 2.3) * 0.6, sin(t * 8.3 + ph * 1.7)) * fl * (0.04 + push) * sway.z * size * 1.2;
	if(miniature){
		// The crown lags the grass. Nearby tips move together while the
		// petioles and the base of each trunk stay attached.
		float wave=meadow_wave(foot.xz+wind_dir*(.45+.56*h));
		float load=wind_power*(.46+.62*gust+.39*wave)*(1.+.52*wind_power*wind_power);
		float flex=h*h*(1.52-.52*h);
		float limb=sin(t*2.12+seed*10.+dot(VERTEX.xz,vec2(3.7,2.9)));
		float ripple=sin(t*5.9+ph*.91+.72*sin(t*2.42+ph*.52));
		float tipFlex=max(0.,fl-.013);
		off=along*sway.x*flex*load*(.98+.24*rock);
		off+=across*sway.x*flex*wind_power*(wave*.36+rock*.23);
		off+=(along*.49+across*.37+vec3(0.,.57,0.))*sway.y*arm*load*limb*min(1.,h*5.);
		off+=(across*ripple+vec3(0.,.62*sin(t*4.7+ph),0.))*sway.z*tipFlex*wind_power*(1.7+gust);
		off*=size;
		wn=normalize(wn+tipFlex*wind_power*(along*.41*ripple+across*.37*limb));
	}
	off.y -= length(off.xz) * 0.3 * h;
	wpos += off*plant_sway;
	hw_xz=wpos.xz;
	vec4 vp = VIEW_MATRIX * vec4(wpos, 1.0);
	canopy=smoothstep(.2,1.06,h);
	leafy = step(0.001, fl);
	quad = sign(UV2);
	rnd = fract(ph * 0.173);
	if (dot(UV2, UV2) > 0.0) {
		// Клуб листвы повёрнут к камере и чуть вертится на ветру — листва шелестит.
		float turn = ph * 1.7 + sin(t * 5.3 + ph) * 0.20 * push;
		mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		quad = spin * quad;
		vp.xy += spin * UV2 * size * (miniature ? 1.125 : 1.);
	}
	VERTEX = vp.xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}

void fragment() {
	vec3 col = COLOR.rgb * mix(1.35, 1.0, leafy);
	vec3 n = normalize(wn);
	if (leafy < 0.5) {
		// Кора: картинка породы ложится на ствол и сучья с трёх сторон, волокна — вдоль
		// ствола. Краска вершин даёт только светлее-темнее; плоды и цветы — своего цвета.
		vec3 w3 = abs(normalize(grain_n));
		w3.y *= 0.35;
		w3 /= (w3.x + w3.y + w3.z);
		vec3 skin = texture(bark, grain.zy * bark_grain).rgb * w3.x + texture(bark, grain.xz * bark_grain).rgb * w3.y + texture(bark, grain.xy * bark_grain).rgb * w3.z;
		float base = dot(bark_base, vec3(0.333));
		float mine = dot(COLOR.rgb, vec3(0.333));
		float own = max(smoothstep(0.10, 0.22, distance(COLOR.rgb / max(mine, 0.001), bark_base / base)), smoothstep(1.35, 1.60, mine / base));
		col = mix(skin * bark_tone * clamp(mine / base, 0.6, 1.3), col, own);
		if(miniature && UV.x>0. && UV.x<.07){
			float along=UV.y;
			float width=smoothstep(.003,.022,UV.x);
			float angle=atan(grain_n.z,grain_n.x);
			float scale=date_palm ? 37. : 10.;
			float warp=.43*sin(23.*along+angle*3.)+.25*sin(51.*along);
			float phase=angle*11.+warp;
			float crack=pow(max(0.,cos(phase)),5.);
			float lip=pow(max(0.,cos(phase-.83)),4.);
			float ring=along*scale+sin(6.*angle+along*4.)*.088+.14*sin(43.*along+angle*2.)+.059*sin(17.*angle-7.*along);
			float grooves=1.-smoothstep(.012,.132,abs(fract(ring)-.5));
			float rings=1.-smoothstep(.22,.83,fwidth(ring));
			float lines=1.-smoothstep(.65,3.15,fwidth(phase));
			float fleck=texture(wind_noise,grain.xy*2.7+grain.z*1.6).r;
			float grainLight=1.+lines*(lip*.18-crack*.37)+.28*(fleck-.5);
			if(date_palm) grainLight=mix(1.,grainLight,.36)+rings*(.078*sin(6.283*ring)-.29*grooves);
			vec3 wood=mix(vec3(.286,.202,.145),vec3(.587,.447,.313),clamp(.16+skin.r*.76+grain.y*.53,0.,1.));
			col=mix(col,wood,.39*width)*mix(1.,grainLight,width);
			col*=.89+.16*smoothstep(.0,.21,grain.y);
		}
	} else {
		if(UV.x<0.){
			// Solid blades carry their colour and a bent normal per vertex.
			vec2 blade=vec2(UV.x+2.,UV.y);
			float span=abs(blade.x);
			float px=max(.001,fwidth(blade.x));
			float rib=1.-smoothstep(.007,.042+.39*px,span);
			float side=blade.y*6.2-span*(1.04-.34*blade.y);
			float vein=(1.-smoothstep(.015,.124,abs(fract(side)-.5)))*(1.-smoothstep(.23,.83,fwidth(side)));
			float detail=1.-smoothstep(.28,1.33,px);
			float curl=.081*blade.x+.052*sin(4.7*blade.y);
			col*=1.+curl+.069*gust_v*sin(5.*rnd+plant_clock*3.1);
			col*=mix(vec3(.89,.945,.995),vec3(1.07,1.03,.89),blade.y);
			col+=vec3(.078,.087,.038)*detail*(rib+.37*vein)*(1.-.76*span);
			col*=1.-.09*smoothstep(.76,.99,span);
		}else{
		vec4 px = texture(leaves, UV, miniature ? .95 : 0.);
		if (px.a < (miniature ? .325 : .40)) {
			discard;
		}
		col *= px.rgb;
		// Каждый клуб сам круглится: его край отвёрнут от середины.
		n = normalize(n + (INV_VIEW_MATRIX * vec4(quad * 0.55, 0.25, 0.0)).xyz);
		// В порыв листья показывают светлую изнанку.
		float turned = smoothstep(0.60, 0.85, texture(wind_noise, UV * 9.0 + vec2((plant_clock<0. ? TIME : plant_clock) * 0.5 + rnd, rnd * 7.0)).r);
		col = mix(col, silver * (0.55 + 0.6 * dot(px.rgb, vec3(0.4, 0.5, 0.1))), turned * clamp(gust_v * 2.0, 0.0, 1.0) * flip * 0.75);
		}
	}
	float lit = smoothstep(-0.55, 0.85, dot(n, normalize(sun)));
	if(miniature){
		// Preserve coloured flowers and bark. Give the leafy masses a sage shadow.
		float leaf=leafy*smoothstep(-.03,.07,col.g-col.r*.80);
		float mass=clamp(.59*canopy+.41*lit,0.,1.);
		vec3 sage=mix(vec3(.125,.222,.139),vec3(.446,.593,.23),mass);
		float value=dot(col,vec3(.22,.63,.15));
		sage*=.79+.39*smoothstep(.1,.58,value);
		col=mix(col*vec3(.99,1.08,1.08),sage,(UV.x<0. ? .1 : .49)*leaf);
		lit=mix(lit,.34+.59*mass,.58*leaf);
		if(UV.x<0.){
			float soft=smoothstep(-.64,.94,dot(n,normalize(sun)));
			float glow=pow(max(0.,dot(normalize(-VERTEX),-normalize((VIEW_MATRIX*vec4(sun,0.)).xyz))),3.);
			col*=vec3(.98,.966,1.16)*(.82+.235*canopy);
			col+=vec3(.13,.135,.039)*glow*canopy;
			lit=mix(lit,.32+.64*soft,.42);
		}
		col*=mix(vec3(.88,1.,1.12),vec3(1.08,1.05,.94),mass);
	}
	ALBEDO = sky_tint * col * mix(shade_color, lit_color, lit) * cloud_v * mix(vec3(1.),plant_tone,leafy);
	if(hw_ready){
		vec4 dl=texture(hw_direct,hw_xz/hw_world);
		ALBEDO*=mix(vec3(.79,.85,.91),vec3(1.04,1.025,1.),.72*dl.a+.28*dot(dl.rgb,hw_weights));
	}
	if(plant_debug) ALBEDO=mix(vec3(.32,.16,.1),vec3(.1,.82,.47),leafy);
}
"

## Где лежат модели пород; в файле — деревья <порода>_1 … _4, у каждого две части:
## «kora» (древесина) и «listva» (листья с картинкой листвы).
const MODELS := "res://assets/flora/%s.glb"
## Листва и кора — картинки руководителя (готовит tools/prepare_nature.gd): общий лист
## веточек всех пород (ряд на породу, в ряду CLUMPS веточек, место крепления — внизу
## посередине; у пальмы весь ряд — одна ветвь) и кора по породам; у кустов кора общая.
## Нет файла — листву рисует программа (paint_atlas), кора — краской.
const LEAVES := "res://assets/flora/leaves.png"
const BARK := "res://assets/flora/bark/%s.png"

static var _atlas: ImageTexture
static var _barks := {}
static var _models := {}
static var _meshes := {}
static var _shader: Shader
## For screenshots: every plant becomes this species ("" - by the rules).
static var only := ""


static func names() -> Array:
	return SPECIES.keys()


static func is_bush(species: String) -> bool:
	return SPECIES[species].get("bush", false)


## Высота растения в клетках для зерна pick.
static func tall(species: String, pick: int) -> float:
	var range_: Array = SPECIES[species]["tall"]
	return lerpf(range_[0], range_[1], (pick % 1000) / 999.0)


## Что растёт на клетке. climate — климат карты ("" — как в горах), terrain —
## местность клетки, wet — рядом вода или родник, edge — опушка леса, grove — плавное
## число 0…1 (рощи одной породы), tuft — пятно сухой травы 0…1, pick — зерно клетки.
## Возвращает список пород (может быть пустым): дерево и, бывает, куст рядом.
static func grows(climate: String, terrain: int, wet: bool, edge: bool, grove: float, tuft: float, pick: int) -> Array:
	var list := _grows(climate, terrain, wet, edge, grove, tuft, pick)
	return [only] if only != "" and not list.is_empty() else list


static func _grows(climate: String, terrain: int, wet: bool, edge: bool, grove: float, tuft: float, pick: int) -> Array:
	var dry := climate == "negev" or climate == "aravah"
	var roll := pick % 1000
	var second := (pick >> 10) % 100
	if terrain == Terrain.FOREST:
		if roll < (200 if edge else 50):
			return ["sage" if second < 50 else "burnet"] if edge and second < 70 else []
		var tree := "oak"
		if dry:
			tree = "acacia" if grove < 0.6 else "tamarisk"
			if wet:
				tree = "palm"
		elif climate == "shephelah":
			tree = "oak" if grove < 0.5 else ("fig" if grove > 0.82 else "olive")
		else:
			tree = "oak" if grove < 0.50 else ("pine" if grove < 0.86 else "cypress")
		# В любой роще попадаются чужаки.
		if second < 9:
			tree = "olive"
		elif second < 14:
			tree = "pine" if not dry else "acacia"
		var list := [tree]
		if edge and second > 60:
			list.append("sage" if second < 80 else "burnet")
		return list
	if terrain != Terrain.PLAIN:
		return []
	if wet:
		if roll < 260:
			return ["palm"]
		if roll < 520:
			return ["oleander" if second < 60 else "tamarisk"]
		return []
	if roll < 26:
		return ["acacia" if dry else "olive"]
	if roll < 35 and not dry:
		return ["cypress"]
	if roll < 41:
		return ["pomegranate" if second < 40 else ("fig" if second < 70 else "tamarisk")] if not dry else ["tamarisk"]
	# Кусты держатся пятен сухой травы.
	if roll < 41 + int(tuft * 150.0) + (14 if dry else 6):
		return ["burnet" if second < 45 else ("sage" if second < 75 and not dry else "broom")]
	return []


## Материал породы. Ветер передаётся ему каждый кадр (Wind.apply).
static func material(species: String, wind: RefCounted) -> ShaderMaterial:
	Env.share()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var spec: Dictionary = SPECIES[species]
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("date_palm",species=="palm")
	mat.set_shader_parameter("leaves", atlas())
	var skin := bark(species)
	if skin != null:
		mat.set_shader_parameter("bark", skin)
		mat.set_shader_parameter("bark_base", Vector3(spec["bark"].r, spec["bark"].g, spec["bark"].b))
		mat.set_shader_parameter("bark_tone", Vector3(Look.BARK_TONE.r, Look.BARK_TONE.g, Look.BARK_TONE.b))
		# Высота дерева в модели — 1: чем выше порода, тем чаще повтор, чтобы рисунок
		# коры был одного размера у оливы и у сосны.
		mat.set_shader_parameter("bark_grain", 3.2 * float(spec["tall"][1]))
	var s: Array = spec["sway"]
	mat.set_shader_parameter("sway", Vector3(s[0], s[1], s[2]))
	mat.set_shader_parameter("silver", spec["silver"])
	mat.set_shader_parameter("flip", spec["flip"])
	mat.set_shader_parameter("sun", SUN)
	mat.set_shader_parameter("lit_color", Vector3(Look.LEAF_LIT.r, Look.LEAF_LIT.g, Look.LEAF_LIT.b))
	mat.set_shader_parameter("shade_color", Vector3(Look.LEAF_SHADE.r, Look.LEAF_SHADE.g, Look.LEAF_SHADE.b))
	wind.prepare(mat)
	return mat


## Дерево породы: одна из SHAPES разных форм. Высота дерева — 1, растёт из начала
## координат; настоящий размер задаётся при расстановке. far — облегчённая копия для
## дальнего вида (нет её в файле — вернётся то же полное дерево).
static func tree(species: String, shape: int, far := false) -> ArrayMesh:
	if far and models(species, true).is_empty():
		far = false
	var key := [species, shape % SHAPES, far]
	if not _meshes.has(key):
		_meshes[key] = _mesh(grow(species, shape % SHAPES, far))
	return _meshes[key]


## Части дерева: verts, normals, colors, uv, uv2, order; colors.a — насколько часть
## дрожит на ветру (0 — древесина). Берётся настоящая модель породы; нет её файла —
## дерево выращивает прежняя программа.
## far — облегчённая копия того же дерева для дальнего вида.
static func grow(species: String, shape: int, far := false) -> Dictionary:
	var real: Array = models(species, far)
	if real.is_empty() and far:
		real = models(species)
	if real.is_empty():
		return sprout(species, shape)
	return real[shape % real.size()]


## Настоящие модели породы из файла: список частей (как у grow), по одной на дерево;
## far — облегчённые копии (их имена кончаются на «_far»). Высота самого высокого
## дерева породы приведена к 1. Пустой список — файла (или копий) нет.
static func models(species: String, far := false) -> Array:
	if _models.has(species):
		return _models[species][1 if far else 0]
	var list := []
	var light := []
	var path := MODELS % species
	if SPECIES.has(species) and ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			var root: Node = scene.instantiate()
			var found := []
			_find_models(root, Basis.IDENTITY, found)
			found.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).naturalnocasecmp_to(String(b[0])) < 0)
			var top := 0.0
			for item: Array in found:
				var parts := _read_model(species, item[1], item[2])
				if parts["order"].size() < 3:
					continue
				if String(item[0]).to_lower().contains("_far"):
					light.append(parts)
					continue
				for v: Vector3 in parts["verts"]:
					top = maxf(top, v.y)
				list.append(parts)
			root.free()
			if top > 0.001:
				for parts: Dictionary in list + light:
					var verts: PackedVector3Array = parts["verts"]
					for i in verts.size():
						verts[i] /= top
					parts["verts"] = verts
			else:
				list.clear()
			# Облегчённые копии годятся, только если они есть у каждого дерева.
			if light.size() != list.size():
				light.clear()
	_models[species] = [list, light]
	return light if far else list


static func _find_models(node: Node, basis: Basis, found: Array) -> void:
	var here := basis
	if node is Node3D:
		# Где дерево стоит в файле, не важно: растёт оно из своей точки отсчёта.
		here = basis * (node as Node3D).transform.basis
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		found.append([node.name, (node as MeshInstance3D).mesh, here])
	for child in node.get_children():
		_find_models(child, here, found)


## Сетка модели — в части дерева. Часть с именем «listva» (или leaf) — листья:
## им оставляем картинку и дрожь; остальное — древесина.
static func _read_model(species: String, mesh: Mesh, basis: Basis) -> Dictionary:
	var parts := {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(),
		"uv": PackedVector2Array(), "uv2": PackedVector2Array(), "order": PackedInt32Array()}
	var bark: Color = SPECIES[species]["bark"]
	var turn := basis.inverse().transposed()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var title := ""
		var mat := mesh.surface_get_material(s)
		if mat != null:
			title = mat.resource_name.to_lower()
		if title == "" and mesh is ArrayMesh:
			title = (mesh as ArrayMesh).surface_get_name(s).to_lower()
		var leafy := title.contains("list") or title.contains("leaf")
		var first: int = parts["verts"].size()
		var has_normals: bool = arrays[Mesh.ARRAY_NORMAL] != null
		var has_colors: bool = arrays[Mesh.ARRAY_COLOR] != null
		var has_uv: bool = arrays[Mesh.ARRAY_TEX_UV] != null
		for i in verts.size():
			parts["verts"].append(basis * verts[i])
			parts["normals"].append((turn * arrays[Mesh.ARRAY_NORMAL][i]).normalized() if has_normals else Vector3.UP)
			var c: Color = arrays[Mesh.ARRAY_COLOR][i] if has_colors else (Color(1, 1, 1, 0.8) if leafy else bark)
			c.a = clampf(c.a, 0.05, 1.0) if leafy else 0.0
			parts["colors"].append(c)
			parts["uv"].append(arrays[Mesh.ARRAY_TEX_UV][i] if has_uv and leafy else Vector2.ZERO)
			parts["uv2"].append(Vector2.ZERO)
		if arrays[Mesh.ARRAY_INDEX] != null:
			for i: int in arrays[Mesh.ARRAY_INDEX]:
				parts["order"].append(first + i)
		else:
			for i in verts.size() - verts.size() % 3:
				parts["order"].append(first + i)
	return parts


## Дерево прежней программы: ствол и сучья — трубки, крона — клубы листвы, повёрнутые
## к камере (все четыре вершины клуба стоят в его середине, углы разведены в uv2).
static func sprout(species: String, shape: int) -> Dictionary:
	var spec: Dictionary = SPECIES[species]
	var row: int = SPECIES.keys().find(species)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([species, shape, 7])
	var parts := {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(),
		"uv": PackedVector2Array(), "uv2": PackedVector2Array(), "order": PackedInt32Array()}
	if spec["crown"] == "fronds":
		_palm(parts, spec, row, rng)
		return parts
	# Ствол: от земли до развилки, с изгибами.
	var fork := Vector3(rng.randf_range(-1, 1) * spec["lean"], spec["fork"], rng.randf_range(-1, 1) * spec["lean"])
	var bark: Color = spec["bark"]
	if spec["thick"] > 0.0:
		var knots: Array[Vector3] = [Vector3.ZERO]
		for k in range(1, 4):
			var f := k / 4.0
			knots.append(fork * f + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * spec["gnarl"])
		knots.append(fork)
		var trunk := []
		for s in 9:
			var u := s / 8.0 * (knots.size() - 1)
			var i := mini(int(u), knots.size() - 2)
			trunk.append(knots[i].cubic_interpolate(knots[i + 1], knots[maxi(i - 1, 0)], knots[mini(i + 2, knots.size() - 1)], u - i))
		_limb(parts, trunk, spec["thick"], spec["thick"] * 0.70, 7, bark, 1.55)
	# Клубы листвы по форме кроны.
	var puffs: Array[Vector3] = []
	var lumps := []
	for k in 3:
		var a := TAU * (k + rng.randf()) / 3.0
		lumps.append(Vector3(cos(a) * spec["wide"] * 0.42, lerpf(spec["from"], 1.0, 0.45 + 0.12 * k), sin(a) * spec["wide"] * 0.42))
	var size: float = spec["puff"]
	var tries := 0
	while puffs.size() < spec["puffs"] and tries < 4000:
		tries += 1
		var p := _crown_point(spec, rng, lumps, puffs.size() >= spec["puffs"] * 4 / 5)
		var ok := true
		for q in puffs:
			if p.distance_to(q) < size * 0.50:
				ok = false
				break
		if ok:
			puffs.append(p)
	var heart := Vector3(fork.x * 0.6, lerpf(spec["from"], 1.0, 0.42), fork.z * 0.6)
	if spec["crown"] == "mound":
		heart = Vector3(0, 0.1, 0)
	# Сучья: каждый тянется к своей доле кроны.
	var count: int = spec["limbs"]
	var ends: Array[Vector3] = []
	for k in count:
		var a := TAU * (k + rng.randf_range(0.2, 0.8)) / count
		var sum := Vector3.ZERO
		var n := 0
		for p in puffs:
			if absf(angle_difference(atan2(p.z - fork.z, p.x - fork.x), a)) < PI / count:
				sum += p
				n += 1
		var to: Vector3 = (sum / n if n > 0 else heart + Vector3(cos(a), 0.2, sin(a)) * spec["wide"] * 0.6)
		to = fork.lerp(to, 0.82)
		var bend: Vector3 = fork.lerp(to, 0.5) + Vector3(cos(a), 0.0, sin(a)) * spec["wide"] * 0.10 + Vector3(0, rng.randf_range(0.0, 0.06), 0)
		_limb(parts, [fork, bend, to], spec["thick"] * 0.55, spec["thick"] * 0.20, 4, bark.darkened(0.06), 1.0)
		ends.append(to)
	if spec["twigs"]:
		for p in puffs:
			var from := fork
			for e in ends:
				if e.distance_to(p) < from.distance_to(p):
					from = e
			if from.distance_to(p) > size * 0.3:
				_limb(parts, [from, p], spec["thick"] * 0.16, spec["thick"] * 0.08, 3, bark.darkened(0.12), 1.0)
	# Сами клубы: чем ниже и глубже в кроне, тем темнее.
	var low: float = spec["from"]
	for i in puffs.size():
		var p := puffs[i]
		var out := (p - heart)
		var deep := clampf(out.length() / maxf(spec["wide"], 0.01), 0.0, 1.0)
		var up := clampf((p.y - low) / maxf(1.0 - low, 0.01), 0.0, 1.0)
		var v := lerpf(0.54, 1.0, clampf(up * 0.75 + deep * 0.30, 0.0, 1.0)) * rng.randf_range(0.93, 1.06)
		var tint := Color(v * rng.randf_range(0.96, 1.05), v, v * rng.randf_range(0.90, 1.04))
		var normal := (out.normalized() + Vector3(0, 0.35, 0)).normalized()
		_puff(parts, p, size * rng.randf_range(0.85, 1.15) * (lerpf(1.12, 0.5, up) if spec["crown"] == "cone" else 1.0), row, rng.randi() % CLUMPS, rng.randf() < 0.5, tint, normal, lerpf(0.5, 1.0, deep))
	return parts


## Точка кроны по её форме. inner — точка в глубине (чтобы крона не просвечивала).
static func _crown_point(spec: Dictionary, rng: RandomNumberGenerator, lumps: Array, inner: bool) -> Vector3:
	var wide: float = spec["wide"]
	var low: float = spec["from"]
	var a := rng.randf() * TAU
	var shell := rng.randf_range(0.25, 0.55) if inner else rng.randf_range(0.72, 1.0)
	match spec["crown"]:
		"cone":
			# Кипарис: шире всего на трети высоты, кверху сходит в остриё.
			var t := rng.randf()
			var r := wide * (lerpf(0.55, 1.0, t / 0.3) if t < 0.3 else pow(1.0 - (t - 0.3) / 0.7, 0.8))
			return Vector3(cos(a) * r * shell, lerpf(low, 0.97, t), sin(a) * r * shell)
		"umbrella":
			# Акация: плоский зонт.
			var r := wide * sqrt(rng.randf()) * (0.6 if inner else 1.0)
			return Vector3(cos(a) * r, lerpf(low, 0.97, rng.randf()) - 0.10 * r / wide, sin(a) * r)
		"mound":
			# Куст: приземистая подушка.
			var lift := rng.randf_range(0.0, 1.0)
			var r := wide * 0.5 * sqrt(1.0 - lift * lift * 0.8) * shell
			return Vector3(cos(a) * r, 0.18 + lift * 0.55, sin(a) * r)
		"lumps":
			# Маслина: крона из трёх неровных куп.
			var c: Vector3 = lumps[rng.randi() % lumps.size()]
			var lift := rng.randf_range(-0.5, 1.0)
			var r := wide * 0.56 * sqrt(maxf(1.0 - lift * lift, 0.05)) * shell
			return Vector3(c.x + cos(a) * r, clampf(c.y + lift * (1.0 - low) * 0.42, low, 0.98), c.z + sin(a) * r)
		"cloud":
			# Сосна: крона облаком, плоская снизу.
			var lift := rng.randf_range(-0.15, 1.0)
			var r := wide * sqrt(maxf(1.0 - lift * lift, 0.05)) * shell
			return Vector3(cos(a) * r, lerpf(low + 0.10, 0.97, (lift + 0.15) / 1.15), sin(a) * r)
		"ball":
			var lift := rng.randf_range(-0.8, 1.0)
			var r := wide * sqrt(maxf(1.0 - lift * lift, 0.05)) * shell
			var mid := (low + 1.0) * 0.5
			return Vector3(cos(a) * r, mid + lift * (1.0 - mid) * 0.95, sin(a) * r)
	# Купол: дуб, смоковница.
	var lift := rng.randf_range(-0.25, 1.0)
	var r := wide * sqrt(maxf(1.0 - lift * lift, 0.05)) * shell
	var base := low + (1.0 - low) * 0.30
	return Vector3(cos(a) * r, base + lift * (0.97 - base), sin(a) * r)


## Клуб листвы: четыре вершины в середине, углы — в uv2.
static func _puff(parts: Dictionary, at: Vector3, size: float, row: int, clump: int, mirror: bool, tint: Color, normal: Vector3, flutter: float) -> void:
	var first: int = parts["verts"].size()
	var rows := float(SPECIES.size())
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c: Vector2 in corners:
		parts["verts"].append(at)
		parts["normals"].append(normal)
		parts["colors"].append(Color(tint.r, tint.g, tint.b, flutter))
		var u := (c.x * (-1.0 if mirror else 1.0) * 0.5 + 0.5)
		var v := (0.5 - c.y * 0.5)
		parts["uv"].append(Vector2((clump + u) / CLUMPS, (row + v) / rows))
		parts["uv2"].append(c * size * 0.5 * 1.25)
	parts["order"].append_array([first, first + 1, first + 2, first, first + 2, first + 3])


## Ствол или сук: трубка по точкам, от толщины r0 до r1. flare — расширение у начала.
static func _limb(parts: Dictionary, points: Array, r0: float, r1: float, sides: int, bark: Color, flare: float) -> void:
	var first: int = parts["verts"].size()
	var rings := points.size()
	for k in rings:
		var p: Vector3 = points[k]
		var along: Vector3 = (points[mini(k + 1, rings - 1)] - points[maxi(k - 1, 0)]).normalized()
		var side := along.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var other := along.cross(side)
		var f := float(k) / (rings - 1)
		var r := lerpf(r0, r1, f) * (1.0 + (flare - 1.0) * exp(-f * 9.0))
		for s in sides:
			var a := TAU * s / sides
			var out := side * cos(a) + other * sin(a)
			parts["verts"].append(p + out * r)
			parts["normals"].append(out)
			# Кора: тёмные и светлые полосы вдоль ствола.
			var v := (0.94 if s % 2 == 0 else 1.05) * lerpf(0.86, 1.0, f)
			parts["colors"].append(Color(bark.r * v, bark.g * v, bark.b * v, 0.0))
			parts["uv"].append(Vector2.ZERO)
			parts["uv2"].append(Vector2.ZERO)
	for k in rings - 1:
		for s in sides:
			var a := first + k * sides + s
			var b := first + k * sides + (s + 1) % sides
			parts["order"].append_array([a, b, b + sides, a, b + sides, a + sides])


## Финиковая пальма: гнутый ствол в кольцах и венец перистых листьев.
static func _palm(parts: Dictionary, spec: Dictionary, row: int, rng: RandomNumberGenerator) -> void:
	var lean: Vector3 = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * spec["lean"]
	var top := Vector3(lean.x, spec["fork"], lean.z)
	var trunk := []
	for k in 8:
		var f := k / 7.0
		trunk.append(Vector3(lean.x * f * f, top.y * f, lean.z * f * f))
	var bark: Color = spec["bark"]
	var first: int = parts["verts"].size()
	_limb(parts, trunk, spec["thick"] * 1.35, spec["thick"], 6, bark, 1.25)
	# Кольца от старых черешков.
	for i in range(first, parts["verts"].size()):
		var ring := (i - first) / 6
		var c: Color = parts["colors"][i]
		parts["colors"][i] = Color(c.r, c.g, c.b, 0.0) * (0.84 if ring % 2 == 0 else 1.05)
	var fronds: int = spec["puffs"]
	var rows := float(SPECIES.size())
	for k in fronds:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / fronds
		# Молодые листья торчат вверх, старые свисают.
		var rise := lerpf(1.05, -0.35, float(k % 5) / 4.0 + rng.randf_range(-0.08, 0.08))
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var long: float = spec["wide"] * rng.randf_range(0.85, 1.12)
		var droop := long * rng.randf_range(0.55, 0.85)
		var v := rng.randf_range(0.82, 1.05) * lerpf(0.78, 1.0, clampf(rise * 0.5 + 0.5, 0.0, 1.0))
		var steps := 6
		var base: int = parts["verts"].size()
		for s in steps + 1:
			var f := float(s) / steps
			var p := top + out * (long * f * cos(rise * 0.8)) + Vector3.UP * (long * f * sin(rise) - droop * f * f)
			var half := long * 0.17 * pow(sin(PI * (0.08 + 0.92 * f)), 0.6)
			for sg in [-1.0, 1.0]:
				parts["verts"].append(p + side * half * sg + Vector3.UP * half * 0.25)
				parts["normals"].append((Vector3.UP + out * 0.4).normalized())
				parts["colors"].append(Color(v, v, v * 0.95, 0.25 + 0.75 * f))
				parts["uv"].append(Vector2(f, (row + 0.5 + sg * 0.5 * 0.98) / rows))
				parts["uv2"].append(Vector2.ZERO)
		for s in steps:
			var q := base + s * 2
			parts["order"].append_array([q, q + 1, q + 3, q, q + 3, q + 2])


static func _mesh(parts: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts["verts"]
	arrays[Mesh.ARRAY_NORMAL] = parts["normals"]
	arrays[Mesh.ARRAY_COLOR] = parts["colors"]
	arrays[Mesh.ARRAY_TEX_UV] = parts["uv"]
	arrays[Mesh.ARRAY_TEX_UV2] = parts["uv2"]
	arrays[Mesh.ARRAY_INDEX] = parts["order"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Клубы листвы раздвигаются шейдером — границы для отсечения берём с запасом.
	mesh.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.6, 2.4))
	return mesh


# --- Листва: картинки клубов рисует программа ---

## Общая картинка листвы всех пород: ряд на породу, в ряду CLUMPS клубов (у пальмы
## весь ряд — один перистый лист).
static func atlas() -> ImageTexture:
	if _atlas == null:
		var img := leaf_sheet()
		img.generate_mipmaps()
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## Картинка листвы всех пород: лист веточек руководителя, а нет его — рисует программа.
static func leaf_sheet() -> Image:
	if ResourceLoader.exists(LEAVES):
		var tex := load(LEAVES) as Texture2D
		if tex != null:
			var img := tex.get_image()
			if img != null and not img.is_empty():
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				img.clear_mipmaps()
				return img
	return paint_atlas()


## Картинка коры породы (у кустов — общая) или null, если её нет.
static func bark(species: String) -> Texture2D:
	var key := "bush" if is_bush(species) else species
	if not _barks.has(key):
		var path := BARK % key
		var skin: Texture2D = null
		if ResourceLoader.exists(path):
			var img := (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			skin = ImageTexture.create_from_image(img)
		_barks[key] = skin
	return _barks[key]


static func paint_atlas() -> Image:
	var w := CELL * CLUMPS
	var h := CELL * SPECIES.size()
	var px := PackedByteArray()
	px.resize(w * h * 4)
	var row := 0
	for species: String in SPECIES:
		var spec: Dictionary = SPECIES[species]
		# Прозрачные точки красим цветом листвы: иначе вдали у кроны тёмная кайма.
		var g: Color = spec["green"]
		for y in CELL:
			for x in w:
				var at := ((row * CELL + y) * w + x) * 4
				px[at] = int(g.r * 255.0)
				px[at + 1] = int(g.g * 255.0)
				px[at + 2] = int(g.b * 255.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([species, 11])
		if spec["crown"] == "fronds":
			_paint_frond(px, w, row * CELL, spec, rng)
		else:
			for k in CLUMPS:
				_paint_clump(px, w, k * CELL, row * CELL, spec, rng)
		row += 1
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


## Клуб листвы: тёмная сердцевина и листья поверх — задние темнее, передние светлее,
## сверху-слева (откуда солнце) светлее.
static func _paint_clump(px: PackedByteArray, w: int, x0: int, y0: int, spec: Dictionary, rng: RandomNumberGenerator) -> void:
	var leaf: Array = spec["leaf"]
	var mid := Vector2(CELL * 0.5, CELL * 0.5)
	var reach := CELL * 0.43
	var thin: float = spec.get("thin", 0.0)
	var dark: Color = spec["dark"]
	var green: Color = spec["green"]
	var sunny: Color = spec["sun"]
	# Сердцевина — неровное тёмное пятно.
	var lobes := [rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(0.05, 0.12)]
	var core := reach * (0.66 - thin * 2.0)
	var heart: Color = dark.lerp(spec["green"], clampf(thin * 3.0, 0.0, 1.0))
	for y in CELL:
		for x in CELL:
			var d := Vector2(x, y) - mid
			var a := d.angle()
			var edge: float = core * (1.0 + lobes[2] * sin(a * 3.0 + lobes[0]) + lobes[2] * sin(a * 5.0 + lobes[1]))
			if d.length() < edge:
				var at := ((y0 + y) * w + x0 + x) * 4
				var v: float = 0.85 + 0.3 * (1.0 - d.length() / edge)
				px[at] = int(clampf(heart.r * v, 0.0, 1.0) * 255.0)
				px[at + 1] = int(clampf(heart.g * v, 0.0, 1.0) * 255.0)
				px[at + 2] = int(clampf(heart.b * v, 0.0, 1.0) * 255.0)
				px[at + 3] = 255
	var count: int = leaf[2]
	var list := []
	for i in count:
		var a := rng.randf() * TAU
		var r: float = reach * sqrt(rng.randf()) * (1.0 + lobes[2] * sin(a * 3.0 + lobes[0]))
		var p: Vector2 = mid + Vector2(cos(a), sin(a)) * r
		# Листья торчат от середины клуба; у хвойных и кипариса — больше вверх.
		var heading := lerp_angle(a, -PI * 0.5, leaf[3]) + rng.randf_range(-0.7, 0.7)
		list.append([rng.randf(), p, heading])
	list.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	for item: Array in list:
		var depth: float = item[0]
		var p: Vector2 = item[1]
		var lightward := clampf(0.5 - ((p - mid) / reach).dot(Vector2(0.45, 0.80)) * 0.5, 0.0, 1.0)
		var tone := clampf(depth * 0.65 + lightward * 0.50 + rng.randf_range(-0.12, 0.12), 0.0, 1.0)
		var col: Color = dark.lerp(green, clampf(tone * 2.0, 0.0, 1.0)).lerp(sunny, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
		col = Color(col.r * rng.randf_range(0.93, 1.07), col.g * rng.randf_range(0.95, 1.05), col.b * rng.randf_range(0.90, 1.10))
		_paint_leaf(px, w, x0, y0, p, item[2], leaf[0] * rng.randf_range(0.75, 1.2), leaf[1] * rng.randf_range(0.8, 1.2), col)
	if spec.has("fruit"):
		var fruit: Color = spec["fruit"]
		for i in rng.randi_range(4, 7):
			var a := rng.randf() * TAU
			var p := mid + Vector2(cos(a), sin(a)) * reach * rng.randf_range(0.2, 0.8)
			_paint_leaf(px, w, x0, y0, p, 0.0, 3.2, 3.2, fruit.darkened(0.25))
			_paint_leaf(px, w, x0, y0, p + Vector2(-0.7, -0.8), 0.0, 2.0, 2.0, fruit.lightened(0.15))


## Один лист: вытянутый овал с светлой жилкой, к краю темнее.
static func _paint_leaf(px: PackedByteArray, w: int, x0: int, y0: int, at: Vector2, heading: float, long: float, wide: float, col: Color) -> void:
	var ax := Vector2(cos(heading), sin(heading))
	var reach := int(ceil(maxf(long, wide))) + 1
	var r := int(clampf(col.r, 0.0, 1.0) * 255.0)
	var g := int(clampf(col.g, 0.0, 1.0) * 255.0)
	var b := int(clampf(col.b, 0.0, 1.0) * 255.0)
	for dy in range(-reach, reach + 1):
		var y := int(at.y) + dy
		if y < 1 or y >= CELL - 1:
			continue
		for dx in range(-reach, reach + 1):
			var x := int(at.x) + dx
			if x < 1 or x >= CELL - 1:
				continue
			var d := Vector2(x + 0.5 - at.x, y + 0.5 - at.y)
			var u := d.dot(ax) / long
			var v := (d.x * ax.y - d.y * ax.x) / wide
			var q := u * u + v * v
			if q > 1.0:
				continue
			var i := ((y0 + y) * w + x0 + x) * 4
			# Край листа темнее, жилка светлее.
			var k := 232 - int(q * 62.0) + (26 if absf(v) < 0.28 else 0)
			px[i] = mini(r * k / 232, 255)
			px[i + 1] = mini(g * k / 232, 255)
			px[i + 2] = mini(b * k / 232, 255)
			px[i + 3] = 255


## Перистый лист пальмы во весь ряд: черешок и узкие листочки по обе стороны.
static func _paint_frond(px: PackedByteArray, w: int, y0: int, spec: Dictionary, rng: RandomNumberGenerator) -> void:
	var dark: Color = spec["dark"]
	var green: Color = spec["green"]
	var sunny: Color = spec["sun"]
	var mid := CELL * 0.5
	var x := 6.0
	while x < w - 8.0:
		var f := x / w
		var long := (CELL * 0.46) * pow(sin(PI * (0.06 + 0.94 * f)), 0.55) * rng.randf_range(0.86, 1.0)
		for sg in [-1.0, 1.0]:
			var tone := rng.randf()
			var col: Color = dark.lerp(green, clampf(tone * 2.0, 0.0, 1.0)).lerp(sunny, clampf(tone * 2.0 - 1.0, 0.0, 1.0))
			# Листочек — полоска от черешка вперёд и в сторону.
			var heading: float = sg * rng.randf_range(0.95, 1.2)
			var ax := Vector2(cos(heading), sin(heading))
			var steps := int(long)
			for s in steps:
				var p := Vector2(x, mid) + ax * s
				var half := 1.7 * (1.0 - float(s) / steps) + 0.5
				for t in range(-2, 3):
					if absf(t) > half:
						continue
					var qx := int(p.x - ax.y * t)
					var qy := int(p.y + ax.x * t)
					if qx < 0 or qx >= w or qy < 1 or qy >= CELL - 1:
						continue
					var i := ((y0 + qy) * w + qx) * 4
					var k := 1.0 - 0.18 * absf(t) / 2.0
					px[i] = int(clampf(col.r * k, 0.0, 1.0) * 255.0)
					px[i + 1] = int(clampf(col.g * k, 0.0, 1.0) * 255.0)
					px[i + 2] = int(clampf(col.b * k, 0.0, 1.0) * 255.0)
					px[i + 3] = 255
		x += rng.randf_range(4.5, 6.0)
	# Черешок.
	for qx in range(2, w - 4):
		for t in range(-1, 2):
			var i := ((y0 + int(mid) + t) * w + qx) * 4
			px[i] = int(sunny.r * 215.0)
			px[i + 1] = int(sunny.g * 200.0)
			px[i + 2] = int(sunny.b * 150.0)
			px[i + 3] = 255
