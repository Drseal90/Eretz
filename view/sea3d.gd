extends RefCounted
## Море объёмной карты (ERETZ Water Engine — Aqua Splash): сетка воды и её шейдер.
##
## Море — отдельная поверхность на уровне воды. Под ней земля опущена (дно), и воду
## рисует шейдер по правилам набора руководителя:
##  - рябь — 64 кадра нормалей набора, соседние кадры плавно перетекают друг в друга;
##    чтобы плитка не повторялась, поверх идут ещё два слоя — повёрнутые, другого
##    размера и с другой фазой;
##  - дно видно сквозь воду и преломляется рябью; с глубиной оно гаснет, а вода
##    набирает цвет: прозрачное мелководье -> Aqua Splash -> бирюза -> тёмно-синяя глубина;
##  - на дне играют солнечные блики (каустики) — привязаны к дну, а не к камере, гаснут
##    с глубиной, в дождь и в пыльную бурю;
##  - небо отражается тем сильнее, чем положе взгляд; на гребнях ряби — искры солнца;
##  - пена — только у берега: у скал заметная, на песке редкая, в открытой воде её нет;
##  - кромка воды тихо набегает на берег и отходит (накат), за ней остаётся мокрый песок
##    (его рисует шейдер земли — общий кусок GLSL ниже).
## Что рисовать и когда — решает view/sea.gd (время, профиль, качество); здесь только
## картинка. Объёмный вид и классика (F10) — одна и та же вода.
##
## Качество: low — запечённые цветные кадры набора с поправкой на глубину, без
## преломления и бликов дна; medium — всё перечисленное, два слоя ряби; high — три слоя
## ряби и два слоя бликов.

const Sea = preload("res://view/sea.gd")
const SeaAssets = preload("res://view/sea_assets.gd")
const Look = preload("res://view/look.gd")

## На сколько вода выше земли у самой кромки (чтобы не рябила с землёй).
const LIFT := 0.004
## Сколько клеток суши у берега накрывает сетка (кромку обрезает шейдер).
const MARGIN := 1.6
const SIDE_DOWN := 0.02

## Общий кусок для шейдера моря и шейдера земли: поле моря и накат.
const GLSL := "
uniform sampler2D sea_map : filter_linear, repeat_disable;
uniform sampler2D sea_wob : filter_linear_mipmap, repeat_enable;
uniform vec2 sea_map_size = vec2(80.0, 80.0);
uniform float sea_frame = 0.0;
uniform float sea_slow = 0.0;
uniform float sea_on = 0.0;
uniform bool nature_lab = false;

// Поле моря в точке g (клетки): r — до берега (в воде > 0), g — глубина в метрах,
// b — доля скал у берега. Край чуть гуляет, чтобы берег не шёл по клеткам.
vec4 sea_field(vec2 g) {
	vec2 w = vec2(texture(sea_wob, g * 0.071).r, texture(sea_wob, g * 0.233 + vec2(0.37, 0.11)).r) - 0.5;
	vec4 original = texture(sea_map, (g + w * 0.6) / sea_map_size);
	if (!nature_lab) return original;
	vec2 off = max(abs(g-vec2(32.0))-vec2(32.0),vec2(0.0));
	float outside = max(off.x,off.y);
	float coast = g.y - 22.5 - 5.0*sin(g.x/9.0) + w.x*0.6;
	return mix(original,vec4(coast, clamp(coast*.77,0.0,22.0),0.0,0.0),smoothstep(0.0,5.0,outside));
}

// Накат: от -1 (вода отошла) до 1 (набежала); круг — 6,4 секунды, вдоль берега вразнобой.
float sea_swash(vec2 g) {
	float n = texture(sea_wob, g * 0.05 + vec2(0.2, 0.6)).r;
	return sin(6.2831853 * (sea_frame / 64.0 + n * 3.0));
}
"

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
//SEA_DEFINES
" + GLSL + "
uniform sampler2DArray sea_normal : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray sea_height : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray sea_caustics : filter_linear_mipmap, repeat_enable;
#ifdef SEA_LOW
uniform sampler2DArray sea_color : source_color, filter_linear_mipmap, repeat_enable;
#else
uniform sampler2D sea_screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D sea_depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif
uniform float sea_turn_a = 0.0;
uniform float sea_turn_b = 0.0;
uniform float sea_turn_mix = 0.0;
uniform sampler2D sea_foam_tex : filter_linear_mipmap, repeat_enable;
uniform float sea_tile = 1.6;
uniform float sea_amp = 0.85;
uniform float sea_rough = 0.12;
uniform float sea_foam = 0.7;
uniform vec3 bay_horizon : source_color = vec3(.86,.81,.72);
uniform vec3 bay_light=vec3(1.);
uniform float sea_sun_share = 1.0;
uniform float sea_layers = 1.0;
uniform float sea_bed_drop = 0.45;
uniform int sea_debug = 0;
uniform vec3 sea_sun = vec3(-0.475, 0.819, 0.322);
uniform vec3 c_shallow : source_color = vec3(0.64, 0.87, 0.82);
uniform vec3 c_aqua : source_color = vec3(0.40, 0.78, 0.78);
uniform vec3 c_turq : source_color = vec3(0.19, 0.62, 0.68);
uniform vec3 c_edge : source_color = vec3(0.09, 0.47, 0.56);
uniform vec3 c_deep : source_color = vec3(0.06, 0.29, 0.44);
uniform vec3 c_caustic : source_color = vec3(0.78, 0.93, 0.89);
uniform vec3 c_foam : source_color = vec3(0.93, 0.98, 0.96);
uniform vec3 c_sky : source_color = vec3(0.56, 0.72, 0.90);
uniform vec3 c_horizon : source_color = vec3(0.86, 0.91, 0.94);
varying vec3 wp;
varying float side;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = COLOR.r;
}

// Кадр f (0..64) листа: два соседних слоя плавно смешаны; после 63-го идёт нулевой.
vec4 sea_anim(sampler2DArray tex, vec2 uv, float f) {
	float i0 = min(floor(f), 63.0);
	float i1 = mod(i0 + 1.0, 64.0);
	return mix(texture(tex, vec3(uv, i0)), texture(tex, vec3(uv, i1)), clamp(f - i0, 0.0, 1.0));
}

// Уклон ряби (dh/dx, dh/dy) из картинки нормалей: в ней записано (-dx, -dy, 1).
vec2 sea_slope(vec2 uv, float f) {
	vec3 n = sea_anim(sea_normal, uv, f).rgb * 2.0 - 1.0;
	return -n.xy / max(n.z, 0.2);
}

// Поворот на угол a.
mat2 sea_rot(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

// Уклон ряби в точке g (клетки) для поля, повёрнутого на угол turn — рябь бежит по
// ветру. Основной слой и два повёрнутых: плитка не читается. crest — высота гребня.
vec2 sea_waves(vec2 g, float turn, float f, float patch, out float crest) {
	mat2 back = sea_rot(turn);
	vec2 q = g * back;
	vec2 p = q / sea_tile;
	vec2 slope = sea_slope(p, f);
	crest = sea_anim(sea_height, p, f).r;
	mat2 rot_c = mat2(vec2(0.530, -0.848), vec2(0.848, 0.530));
	vec2 pc = rot_c * q / (sea_tile * 5.3) + vec2(0.71, 0.19);
	// Издалека крупный слой гаснет: иначе его плитка складывается в сетку.
	float near = 1.0 - smoothstep(0.004, 0.018, max(fwidth(pc.x), fwidth(pc.y)));
	slope = slope * mix(1.0, 0.45, patch) + (sea_slope(pc, mod(f + 41.0, 64.0)) * rot_c) * 0.5 * near;
	if (sea_layers > 0.5) {
		mat2 rot_b = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799));
		vec2 pb = rot_b * q / (sea_tile * 1.7) + vec2(0.31, 0.67);
		slope += (sea_slope(pb, mod(f + 23.0, 64.0)) * rot_b) * mix(0.35, 0.9, patch);
		crest = mix(crest, sea_anim(sea_height, pb, mod(f + 23.0, 64.0)).r, 0.5 * patch);
	}
	return back * slope;
}

// Блики на дне в точке bed для того же повёрнутого поля.
float sea_glint(vec2 bed, float turn, float f) {
	vec2 q = bed * sea_rot(turn);
	float ca = sea_anim(sea_caustics, q / sea_tile, f).r;
	if (sea_layers > 0.5) {
		ca = ca * 0.75 + sea_anim(sea_caustics, q.yx / (sea_tile * 1.9) + vec2(0.4, 0.1), mod(f + 17.0, 64.0)).r * 0.55;
	}
	return ca;
}

vec3 sea_scatter(float d) {
	vec3 c = mix(c_shallow, c_aqua, smoothstep(0.0, 1.5, d));
	c = mix(c, c_turq, smoothstep(1.2, 4.5, d));
	c = mix(c, c_edge, smoothstep(4.0, 9.0, d));
	return mix(c, c_deep, smoothstep(8.0, 18.0, d));
}

void fragment() {
	vec2 g = wp.xz;
	vec4 fld = sea_field(g);
	float depth = max(fld.g, 0.0);
	float rock = clamp(fld.b, 0.0, 1.0);
	// Кромка воды с накатом: на пологом песке ходит заметнее, у скал почти стоит.
	float pond=nature_lab ? 1.0-smoothstep(4.,6.,length(g-vec2(12.5,9.5))) : 0.;
	float edge = fld.r + (1.0-pond*.86)*0.05 * sea_swash(g) * (1.0 - 0.7 * rock);
	float coastWidth=nature_lab ? clamp(.69*fwidth(edge),.03,.105) : .03;
	float cover = smoothstep(-coastWidth, coastWidth, edge);
	if (side < 0.5 && cover < 0.004) {
		discard;
	}
	// Без перспективы (классика) взгляд на всю воду — с одной стороны.
	vec3 V = PROJECTION_MATRIX[3][3] > 0.5 ? normalize(INV_VIEW_MATRIX[2].xyz) : normalize(CAMERA_POSITION_WORLD - wp);
	float f = sea_frame;
	float light = mix(0.70, 1.0, sea_sun_share);

	// Рябь бежит по ветру карты. Ветер повернул — прежнее поле ряби плавно сменяется
	// новым (оба считаются только на время перехода).
	vec2 p = (g * sea_rot(sea_turn_a)) / sea_tile;
	float patch = smoothstep(0.35, 0.65, texture(sea_wob, g * 0.011 + vec2(0.13, 0.57)).r);
	float crest;
	vec2 slope = sea_waves(g, sea_turn_a, f, patch, crest);
	if (sea_turn_mix > 0.001) {
		float crest_b;
		vec2 slope_b = sea_waves(g, sea_turn_b, f, patch, crest_b);
		slope = mix(slope, slope_b, sea_turn_mix);
		crest = mix(crest, crest_b, sea_turn_mix);
	}
	// На мелководье рябь слабее.
	slope *= (1.0-pond*.75)*sea_amp * mix(0.35, 1.0, smoothstep(0.05, 0.7, depth));
	if (nature_lab) slope*=mix(.65,.88,smoothstep(.3,3.,depth));
	vec3 N = normalize(vec3(-slope.x, 1.0, -slope.y));

	// Путь взгляда в воде: преломлённый луч идёт до дна.
	vec3 Vr = refract(-V, vec3(0.0, 1.0, 0.0), 0.75);
	float down = max(-Vr.y, 0.45);
	float path = depth / down;
	vec3 tr = exp(-vec3(0.70, 0.24, 0.16) * path);
	vec3 scatter = sea_scatter(depth) * light;
	// Точка дна под этим местом воды: блики привязаны к дну, а не к камере.
	vec2 bed_at = g + Vr.xz / down * sea_bed_drop * (1.0 - exp(-depth / 6.0));
	float ca = sea_glint(bed_at, sea_turn_a, f);
	if (sea_turn_mix > 0.001) {
		ca = mix(ca, sea_glint(bed_at, sea_turn_b, f), sea_turn_mix);
	}
	float glow = ca * exp(-depth / 2.8) * smoothstep(0.0, 0.3, depth) * sea_sun_share;

	vec3 col;
	float alpha = cover;
	if (nature_lab && side>0.5) discard;
	float front = 0.0;
#ifdef SEA_LOW
	// Простое качество: запечённые цветные кадры набора (блики в них уже есть) с
	// поправкой на глубину; дно просвечивает на мелководье.
	vec3 baked = sea_anim(sea_color, p, f).rgb * light;
	col = mix(baked, scatter, clamp(1.0 - tr.g * 1.15, 0.0, 1.0));
	alpha *= mix(0.45, 1.0, 1.0 - tr.r);
#else
	// Дно: то, что уже нарисовано под водой, со сдвигом от ряби (преломление). Сдвиг
	// не берётся, если уводит на сушу.
	vec3 q = wp + vec3(N.x, 0.0, N.z) * 0.30 * min(depth / 1.5, 1.0);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(q, 1.0));
	vec2 suv = clip.xy / clip.w * 0.5 + 0.5;
	if (sea_field(q.xz).r < 0.08 || suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
		suv = SCREEN_UV;
	}
	// Сдвиг не берётся и тогда, когда попадает на то, что стоит ближе воды (дерево,
	// камень, постройка на переднем плане): иначе оно «затекало» бы в воду.
	float seen = texture(sea_depth_tex, suv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 behind = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, seen * 2.0 - 1.0, 1.0);
#else
	vec4 behind = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, seen, 1.0);
#endif
	if (-behind.z / behind.w < -VERTEX.z - 0.03) {
		suv = SCREEN_UV;
		front = 1.0;
	}
	vec3 bed = texture(sea_screen, suv).rgb;
	bed *= 1.0 + (nature_lab ? .76 : 1.5) * glow * c_caustic;
	vec3 body = bed * tr + scatter * (1.0 - tr);
	// Отражение неба и искры солнца.
	float fres = 0.0204 + 0.9796 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 5.0);
	vec3 R = reflect(-V, N);
	vec3 sky = mix(c_horizon, c_sky, clamp(R.y, 0.0, 1.0)) * light;
	vec3 H = normalize(normalize(sea_sun) + V);
	float shine = mix(420.0, 110.0, clamp((sea_rough - 0.07) / 0.17, 0.0, 1.0));
	// Издалека искры гаснут: иначе они складываются в сетку.
	float fine = 1.0 - smoothstep(0.08, 0.45, max(fwidth(p.x), fwidth(p.y)));
	float spark = pow(max(dot(N, H), 0.0), shine) * 1.0 * sea_sun_share * fine;
	col = (1.0 - fres) * body + fres * sky + vec3(1.0, 0.97, 0.90) * spark;
#endif

	// Пена: полоса у берега × гребень ряби × живые пятна × берег (скала или песок) × ветер.
	vec2 drift = vec2(4.0, 2.0) * sea_slow / 409.6;
	float lace = texture(sea_foam_tex, g * 0.9 + drift).r * texture(sea_foam_tex, g * 1.7 - drift.yx * 1.5).g;
	float band = 1.0 - smoothstep(0.0, mix(0.10, 0.55, rock), edge);
	float foam = band * mix(0.30, 1.0, smoothstep(0.45, 0.60, crest)) * smoothstep(0.10, 0.30, lace) * mix(0.22, 1.0, rock) * sea_foam;
	// Тонкая рваная ниточка пены по самой кромке наката.
	foam += (1.0 - smoothstep(0.0, 0.045, edge)) * smoothstep(0.16, 0.34, lace) * 0.45;
	if (nature_lab) {
		float shoal=texture(sea_foam_tex,g*.086).r;
		float shelf=smoothstep(.12,.65,depth)*(1.-smoothstep(.75,2.6,depth));
		col*=mix(vec3(1.),vec3(.86,.94,.91),shelf*smoothstep(.38,.71,shoal));
		float surge = 0.15 + 0.10 * sea_swash(g)+.065*(shoal-.5);
		float fringe = 1.0 - smoothstep(.012,.085,abs(edge-surge));
		foam = .58 * foam + fringe * smoothstep(.10,.4,lace)*.24;
		// Broken scallops share the shoreline phase, including when paused.
		float wavelet=sea_swash(g);
		float ribbon=abs(edge-.065-.034*wavelet);
		float trace=1.-smoothstep(.012,.056+fwidth(edge)*.45,ribbon);
		// Rounded rocks break the wave into small fans. Keep the oasis still.
		float fan=(1.-smoothstep(.05,.45,abs(edge-.18-.095*wavelet)))*rock;
		foam+=fan*(.11+.33*smoothstep(.12,.41,lace))*(.8+.2*wavelet);
		foam+=trace*(.15+.29*smoothstep(.24,.65,shoal+.17*wavelet))*(1.-rock);
		col=mix(col,col*vec3(.84,.94,.98),rock*smoothstep(.04,.46,depth));
		float tint=smoothstep(.05,.78,depth)*(1.-pond);
		vec3 bay=mix(vec3(.19,.75,.74),vec3(.065,.345,.52),smoothstep(.45,4.2,depth));
		col=mix(col,bay*light,tint*.27);
		float reflected=pow(1.-clamp(dot(N,V),0.,1.),3.);
		float sunset=clamp((1.-bay_light.g)*4.5,0.,1.);
		col*=mix(vec3(1.),bay_light,smoothstep(.0,.75,depth));
		col=mix(col,bay_horizon*light,(.021+.24*reflected)*(.38+sunset)*smoothstep(.02,.52,depth));
	}
	foam = clamp(foam, 0.0, 1.0);
	col = mix(col, c_foam * light, foam * (1.0-pond*.98));
	if(nature_lab){
		vec3 spring=mix(vec3(.46,.78,.64),vec3(.11,.54,.52),smoothstep(.14,1.3,depth));
		col=mix(col,col*vec3(.84,.955,.91),pond);
		col=mix(col,spring*bay_light*light,pond*.29*smoothstep(.02,.48,depth));
	}

	if (side > 0.5) {
		// Срез воды по краю карты.
		col = mix(c_turq, c_deep, clamp(depth / 12.0, 0.0, 1.0)) * light * 0.85;
		alpha = 0.92;
	}
	if (sea_debug == 1) {
		col = vec3(depth / 20.0, depth / 5.0, depth / 1.5);
	} else if (sea_debug == 2) {
		col = vec3(fract(fld.r), fld.r / 12.0, step(fld.r, 0.0));
	} else if (sea_debug == 3) {
		col = N.xzy * 0.5 + 0.5;
	} else if (sea_debug == 4) {
		col = vec3(glow);
	} else if (sea_debug == 5) {
		col = vec3(foam, band, lace);
	} else if (sea_debug == 6) {
		vec2 t = abs(fract(p) - 0.5);
		col = mix(col, vec3(1.0, 0.2, 0.1), step(0.485, max(t.x, t.y)));
	} else if (sea_debug == 7) {
		col = mix(col, vec3(1.0, 0.0, 0.0), front);
	}
	ALBEDO = col;
	ALPHA = alpha;
}
"

static var _shaders := {}
static var _foam: ImageTexture


## Картинка пены: в красном — ячеистое кружево, в зелёном — мягкие пятна. Рисует
## программа (шум движка, зерно 1227), края сшиты.
static func foam_texture() -> ImageTexture:
	if _foam == null:
		var cells := FastNoiseLite.new()
		cells.noise_type = FastNoiseLite.TYPE_CELLULAR
		cells.seed = 1227
		cells.frequency = 0.045
		cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		var soft := FastNoiseLite.new()
		soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		soft.seed = 1228
		soft.frequency = 0.02
		soft.fractal_octaves = 2
		var a := cells.get_seamless_image(256, 256)
		var b := soft.get_seamless_image(256, 256)
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				img.set_pixel(x, y, Color(a.get_pixel(x, y).r, b.get_pixel(x, y).r, 0.0))
		img.generate_mipmaps()
		_foam = ImageTexture.create_from_image(img)
	return _foam


static func code(low: bool) -> String:
	return SHADER.replace("//SEA_DEFINES", "#define SEA_LOW" if low else "")


## Материал моря: low — простое качество (без снимка экрана под водой).
static func material(low: bool) -> ShaderMaterial:
	if not _shaders.has(low):
		var shader := Shader.new()
		shader.code = code(low)
		_shaders[low] = shader
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[low]
	mat.render_priority = -1
	return mat


## Картинки набора и цвета палитры — один раз.
static func prepare(mat: ShaderMaterial, assets: Dictionary, low: bool) -> void:
	mat.set_shader_parameter("sea_normal", assets.get("normal"))
	mat.set_shader_parameter("sea_height", assets.get("height"))
	mat.set_shader_parameter("sea_caustics", assets.get("caustics"))
	if low:
		mat.set_shader_parameter("sea_color", SeaAssets.color_layers(assets.get("dir", SeaAssets.DIR)))
	mat.set_shader_parameter("sea_foam_tex", foam_texture())
	mat.set_shader_parameter("sea_tile", Sea.TILE_CELLS)
	mat.set_shader_parameter("sea_bed_drop", Sea.BED_DROP)
	for tone: Array in [["c_shallow", Look.SEA_SHALLOW], ["c_aqua", Look.SEA_AQUA], ["c_turq", Look.SEA_TURQUOISE], ["c_edge", Look.SEA_DEEP_EDGE],
			["c_deep", Look.SEA_DEEP], ["c_caustic", Look.SEA_CAUSTIC], ["c_foam", Look.SEA_FOAM], ["c_sky", Look.SEA_SKY], ["c_horizon", Look.SEA_HORIZON]]:
		mat.set_shader_parameter(tone[0], tone[1])


## Поле моря карты — и материалу моря, и материалу земли (общий кусок GLSL).
static func share_field(mat: ShaderMaterial, map: Texture2D, wob: Texture2D, size: Vector2, on: bool) -> void:
	mat.set_shader_parameter("sea_map", map)
	mat.set_shader_parameter("sea_wob", wob)
	mat.set_shader_parameter("sea_map_size", size)
	mat.set_shader_parameter("sea_on", 1.0 if on else 0.0)


## Время моря — каждый кадр, и морю, и земле.
static func share_time(mat: ShaderMaterial, sea: RefCounted) -> void:
	mat.set_shader_parameter("sea_frame", sea.frame())
	mat.set_shader_parameter("sea_slow", sea.slow())


## Состояние моря на кадр — материалу моря.
static func update(mat: ShaderMaterial, sea: RefCounted, sun_from: Vector3) -> void:
	share_time(mat, sea)
	mat.set_shader_parameter("sea_amp", sea.amp)
	mat.set_shader_parameter("sea_rough", sea.rough)
	mat.set_shader_parameter("sea_foam", sea.foam)
	mat.set_shader_parameter("sea_sun_share", sea.sun)
	mat.set_shader_parameter("sea_layers", 1.0 if sea.quality >= 2 else 0.0)
	mat.set_shader_parameter("sea_debug", sea.debug)
	mat.set_shader_parameter("sea_sun", sun_from)
	mat.set_shader_parameter("sea_turn_a", sea.heading)
	mat.set_shader_parameter("sea_turn_b", sea.heading_to)
	mat.set_shader_parameter("sea_turn_mix", sea.turn_share())


## Сетки моря кусками по chunk клеток: вода и полоса берега шириной MARGIN (кромку
## обрезает шейдер), по краю карты — срез воды до дна. Моря нет — пустой список.
static func build(fld: Dictionary, level: float, chunk: int) -> Array[ArrayMesh]:
	var result: Array[ArrayMesh] = []
	if fld.get("cells", 0) == 0:
		return result
	var w: int = fld["w"]
	var h: int = fld["h"]
	var shore: PackedFloat32Array = fld["shore"]
	var depth: PackedFloat32Array = fld["depth"]
	var y := level + LIFT
	for cy in range(0, h, chunk):
		for cx in range(0, w, chunk):
			var verts := PackedVector3Array()
			var colors := PackedColorArray()
			for j in range(cy, mini(cy + chunk, h)):
				for i in range(cx, mini(cx + chunk, w)):
					var at := j * w + i
					if shore[at] < -MARGIN:
						continue
					var a := Vector3(i, y, j)
					var b := Vector3(i + 1, y, j)
					var c := Vector3(i + 1, y, j + 1)
					var d := Vector3(i, y, j + 1)
					verts.append_array([a, b, c, a, c, d])
					for k in 6:
						colors.append(Color(0, 0, 0))
					if shore[at] <= 0.0:
						continue
					# Срез по краю карты: от воды вниз до дна.
					var low := Vector3(0, -Sea.bed_drop(depth[at]) - LIFT - SIDE_DOWN, 0)
					var walls := []
					if i == 0:
						walls.append([a + Vector3(-0.002, 0, 0), d + Vector3(-0.002, 0, 0)])
					if i == w - 1:
						walls.append([b + Vector3(0.002, 0, 0), c + Vector3(0.002, 0, 0)])
					if j == 0:
						walls.append([a + Vector3(0, 0, -0.002), b + Vector3(0, 0, -0.002)])
					if j == h - 1:
						walls.append([d + Vector3(0, 0, 0.002), c + Vector3(0, 0, 0.002)])
					for wall: Array in walls:
						verts.append_array([wall[0], wall[1], wall[1] + low, wall[0], wall[1] + low, wall[0] + low])
						for k in 6:
							colors.append(Color(1, 0, 0))
			if verts.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_COLOR] = colors
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			result.append(mesh)
	return result
