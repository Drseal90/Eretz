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
##  - пена прибоя и следы судов с деформацией поверхности;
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
const MARGIN := 4.1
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
uniform vec2 rain_event;
vec3 drop_wave(vec2 p,float tick,float strength){
 vec2 cell=floor(p);
 vec3 h=fract(vec3(cell.xyx)*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 h=fract((h.xxy+h.yzz)*h.zyx);
 float cycle=tick*(1.1+h.x*.8)+h.y;
 float phase=fract(cycle);
 vec2 seed=fract(h.xy+floor(cycle)*vec2(.618,.415));
 vec2 delta=fract(p)-.34-.32*seed;
 float r=length(delta);
 float d=r-.31*phase;
 float width=max(.018,min(.12,fwidth(r)*.65));
 float energy=(1.-smoothstep(.38,1.,phase))*smoothstep(.0,.1,phase)*smoothstep(h.z-.07,h.z+.07,strength);
 float crest=exp(-d*d/(width*width));
 float wake=exp(-(d+.069)*(d+.069)/(width*width));
 float aa=1.-smoothstep(.079,.24,fwidth(r));
 return vec3(delta/max(.001,r)*(crest-.53*wake),crest+.23*wake)*energy*aa;
}

// Поле моря в точке g (клетки): r — до берега (в воде > 0), g — глубина в метрах,
// b — доля скал у берега. Край чуть гуляет, чтобы берег не шёл по клеткам.
vec4 sea_field(vec2 g) {
	vec2 w = vec2(texture(sea_wob, g * 0.071).r, texture(sea_wob, g * 0.233 + vec2(0.37, 0.11)).r) - 0.5;
	vec4 original = texture(sea_map, (g + w * 0.6) / sea_map_size);
	if (!nature_lab) return original;
	vec2 off = max(abs(g-sea_map_size*.5)-sea_map_size*.5,vec2(0.0));
	float outside = max(off.x,off.y);
	float coast = g.y - (22.5 + 5.0*sin(g.x/9.0))*(sea_map_size.x==96.0?2.56:1.0) + w.x*0.6;
	if (sea_map_size.x==96.0 && g.x>75.0) coast=max(coast,g.x-90.0+.108*g.y);
	return mix(original,vec4(coast, clamp(coast*.77,0.0,22.0),0.0,0.0),smoothstep(0.0,5.0,outside));
}

// Wave phase in cycles. Positive distance is seaward, so fronts travel towards shore.
// Time frequencies are integral over the shared 409.6 s simulation clock.
uniform vec4 dirs81=vec4(1.,0.,1.,0.);
uniform vec4 state81=vec4(0.,0.,.85,0.); // cycles, turn, energy, gale
vec2 towards81(){return mix(dirs81.xy,dirs81.zw,state81.y);}
float exposure81(vec2 g){
	vec2 d=vec2(.88,0.);
	vec2 normal81=vec2(textureLod(sea_map,(g+d.xy)/sea_map_size,0.).r-textureLod(sea_map,(g-d.xy)/sea_map_size,0.).r,
		textureLod(sea_map,(g+d.yx)/sea_map_size,0.).r-textureLod(sea_map,(g-d.yx)/sea_map_size,0.).r);
	return .67-.42*dot(towards81(),normal81/max(.15,length(normal81)));
}
float surf_phase80(vec2 g){
	return state81.x+dot(g,vec2(.047,.031))+.085*sin(g.x*.67-g.y*.52+sea_slow*(6.2831853*17./409.6));
}
float tide80(){ return sin(sea_slow*(6.2831853*8./409.6)); }
float runup80(vec2 g,float rockiness){
	float p=6.2831853*surf_phase80(g);
	float wash81=state81.z*exposure81(g);
	return clamp(.29*tide80()+wash81*(.166*cos(p-.64)+.041*cos(2.*p-1.9)+.061*state81.w),-.52,.61)*(1.-.78*rockiness);
}
float breaker80(vec2 g,float d){
	return 6.2831853*(surf_phase80(g)+.32*d);
}
vec2 swell81(vec2 g){
	vec2 advance81=vec2(dot(g,dirs81.xy),dot(g,dirs81.zw));
	return 6.2831853*(state81.x*.75-.158*advance81)+.49*sin(.31*g.x-.27*g.y);
}
float swell80(vec2 g){
	vec2 waves81=cos(swell81(g));
	return mix(waves81.x,waves81.y,state81.y);
}
// Накат: от -1 (вода отошла) до 1 (набежала); круг — 6,4 секунды, вдоль берега вразнобой.
float sea_swash(vec2 g) {
	float n = texture(sea_wob, g * 0.05 + vec2(0.2, 0.6)).r;
	return sin(6.2831853 * (sea_frame / 64.0 + n * 3.0));
}
"

const Freshwater = preload("res://view/freshwater.gd")
const Rays=preload("res://view/terrain_rays.gd")
const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
//SEA_DEFINES
" + GLSL + Freshwater.GLSL + Rays.GLSL + Rays.WATER + "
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
uniform sampler2D wake_map84 : filter_linear, repeat_disable;
uniform bool wake_live84 = false;
uniform sampler2D basin85 : filter_linear, repeat_disable;
uniform bool use85=false;
uniform bool contours85=false;
uniform sampler2D ocean87 : filter_linear,repeat_disable;
uniform bool active87=false;
uniform int view87=0;
uniform float blend87=0.;
vec4 oceanSample87(vec2 p,float layer){
	vec2 uv=clamp(p/sea_map_size,vec2(.00261),vec2(.99739));
	uv.y=(uv.y+layer)*.2;
	vec4 current88=textureLod(ocean87,uv,0.);
	if(layer>.5) return current88;
	return mix(textureLod(ocean87,uv+vec2(0.,.8),0.),current88,blend87);
}
uniform bool breaking86=false;
uniform vec4 centers86[8];
uniform sampler2D boil86 : filter_linear,repeat_disable;
float wakeHeight84(vec2 uv){
	if(use85) return textureLod(basin85,uv,0.).r;
	vec2 h84=textureLod(wake_map84,uv,0.).rg;
	return (h84.r-h84.g)*.071;
}
uniform sampler2D sea_foam_tex : filter_linear_mipmap, repeat_enable;
uniform float sea_tile = 1.6;
uniform float sea_amp = 0.85;
uniform float sea_rough = 0.12;
uniform float sea_foam = 0.7;
uniform vec3 bay_horizon : source_color = vec3(.86,.81,.72);
uniform float bay_glimmer=0.;
uniform sampler2D reflection_view : filter_linear, repeat_disable;
uniform bool reflect_world=false;
uniform float mirror87=1.;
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
	if(nature_lab && sea_map_size.x==96. && side<.5){
		vec2 g=wp.xz;
		vec4 field80=textureLod(sea_map,g/sea_map_size,0.);
		float d=field80.r;
		float sea80=(1.-clamp(field80.a,0.,1.))*smoothstep(5.,7.,length(g-vec2(12.5,9.5)));
		float p=breaker80(g,d);
		float shoal=1.-smoothstep(1.,6.,d);
		float wave=mix(.097*swell80(g)+.019*sin(p),(.107*cos(p)+.026*cos(2.*p))*exposure81(g),shoal);
		float dy=sea80*(.008+.027*tide80()+wave*state81.z);
		dy=mix(max(dy,sea80*.005),dy,smoothstep(.94,2.18,d));
		// The coarse horizon skirt and the map meet at a common zero-height seam.
		vec2 to_rim=min(g,sea_map_size-g);
		dy*=smoothstep(0.,1.6,min(to_rim.x,to_rim.y));
		if(active87) dy+=oceanSample87(g,0.).b*smoothstep(.12,.74,d);
		if(wake_live84 || use85) dy+=wakeHeight84(g/sea_map_size)*smoothstep(.12,.74,d);
		if(active87 && d<.65){
			float sheet88=oceanSample87(g,2.).b;
			dy=mix(dy,oceanSample87(g,3.).b+.008,smoothstep(.001,.016,sheet88));
		}
		VERTEX.y+=dy;
		wp.y+=dy;
	}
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
	float inland=(nature_lab && sea_map_size.x>70.) ? clamp(fld.a,0.,1.) : 0.;
	if(nature_lab && sea_map_size.x>70.) inland=outlet(g,inland);
	rock*=1.-inland;
	float stream=inland*smoothstep(6.5,10.,g.y);
	vec3 waters=vec3(pond,inland-stream,stream);
	pond+=waters.g;
	float fresh=pond+stream;
	float bend=g.y-5.;
	float center=67.4+2.25*cos(bend*.42)+.47*sin(.87*g.y);
	vec2 along=normalize(vec2(-.945*sin(bend*.42)+.4089*cos(.87*g.y),1.));
	float tail=smoothstep(24.,27.,g.y);
	center=mix(center,65.45-.43*(g.y-26.),tail);
	along=normalize(mix(along,normalize(vec2(-.43,1.)),tail));
	float cross_dist=g.x-center;
	// Integrated channel width stretches the moving pattern at wider reaches.
	float reach=g.y-.165*cos(.82*g.y)+.057*sin(1.74*g.y)+.28*max(0.,g.y-22.);
	// Two tileable scales of surface movement advect downstream in channel space.
	float lane=cross_dist*.41;
	float current=0.;
	float wake=0.;
	if(stream>.001){
	current=textureLod(sea_wob,vec2(lane*.54,reach*.072-sea_slow*(21./409.6)),0.).r;
	float bank_speed=smoothstep(.06,.91,fld.r);
	wake=textureLod(sea_wob,vec2(lane*.91,reach*.36+.14*current-sea_slow*(54./409.6)),0.).r;
	wake=mix(wake,textureLod(sea_wob,vec2(lane*.77,reach*.34+.17*current-sea_slow*(116./409.6)),0.).r,bank_speed);
	}
	float edge = fld.r + (1.0-fresh*.94)*0.05 * sea_swash(g) * (1.0 - 0.7 * rock);
	float ocean80=(nature_lab && sea_map_size.x==96.) ? (1.-clamp(fresh,0.,1.)):0.;
	float hard80=smoothstep(.04,.51,rock);
	edge=mix(edge,fld.r+runup80(g,hard80),ocean80);
	vec4 sediment88=vec4(0.);
	vec4 bed88=vec4(0.);
	if(active87 && side<.5){
		sediment88=oceanSample87(g,2.);
		bed88=oceanSample87(g,3.);
		depth=max(.0,depth-sediment88.a+sediment88.b);
		edge-=sediment88.a*2.8;
		if(sediment88.b>.002)edge=max(edge,(sediment88.b-.009)*13.);
	}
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
	if(fresh>.001){
		vec2 transverse=vec2(along.y,-along.x);
		float phase=6.2831853*(reach*1.7-sea_slow*(487./409.6)+current*.41+.09*cross_dist*cross_dist);
		vec2 ripple=along*(.035*sin(phase)+.048*(wake-.5))+transverse*(current-.5)*.078;
		slope=mix(slope,slope*.23+ripple*mix(.31,1.,smoothstep(.08,.86,fld.r)),stream);
		slope+=waters.g*.009*vec2(sin(6.2831853*(g.x*.57+g.y*1.2-sea_slow*83./409.6)),0.);
		// Wind-driven capillaries and a faint expanding ripple on still water.
		vec2 radial=g-(g.x>50. ? vec2(69.3,5.6) : vec2(11.8,9.9));
		float ring=fract(length(radial)*.32-sea_slow*(96./409.6));
		slope+=pond*.014*sin(31.415926*ring)*smoothstep(.15,.39,ring)*(1.-smoothstep(.48,.9,ring))*normalize(radial+vec2(.0001));
	}
	vec3 drops=vec3(0.);
	if(nature_lab && rain_event.y>.001 && side<.5){
		drops=drop_wave(g*2.22,rain_event.x,rain_event.y)
		 +drop_wave(g*3.19+vec2(.33,4.74),rain_event.x*.937,rain_event.y)
		 +drop_wave(g*1.66+vec2(12.3,.7),rain_event.x*1.21,rain_event.y*.74);
		drops*=smoothstep(.0,.055,depth);
		slope+=.135*drops.xy;
	}
	float front80=breaker80(g,fld.r);
	float open80=swell80(g);
	float inner80=1.-smoothstep(1.,5.8,fld.r);
	if(ocean80>.001){
		vec2 grad80=vec2(texture(sea_map,(g+vec2(.54,0.))/sea_map_size).r-texture(sea_map,(g-vec2(.54,0.))/sea_map_size).r,
			texture(sea_map,(g+vec2(0.,.54))/sea_map_size).r-texture(sea_map,(g-vec2(0.,.54))/sea_map_size).r);
		vec2 toward80=grad80*.296+vec2(.047,.031);
		vec2 sw81=sin(swell81(g));
		vec2 gradwind81=-.096*mix(dirs81.xy*sw81.x,dirs81.zw*sw81.y,state81.y);
		slope-=ocean80*state81.z*mix(gradwind81,toward80*exposure81(g)*(.67*sin(front80)+.32*sin(2.*front80)),inner80);
	}
	vec3 wake84=vec3(0.);
	if((wake_live84 || use85) && side<.5){
		vec2 pos84=g/sea_map_size;
		vec2 dx84=vec2(.061,0.)/sea_map_size;
		vec2 dy84=dx84.yx;
		if(wake_live84) wake84=textureLod(wake_map84,pos84,0.).rgb;
		vec2 grad84=vec2(wakeHeight84(pos84+dx84)-wakeHeight84(pos84-dx84),
			wakeHeight84(pos84+dy84)-wakeHeight84(pos84-dy84))/.122;
		slope+=grad84*.69*smoothstep(.04,.55,depth);
	}
	vec4 plume86=vec4(0.);
	if(breaking86 && side<.5){
		for(int i=0;i<8;i++){
			vec2 r=(g-centers86[i].xy)/6.4;
			float edge86=max(abs(r.x),abs(r.y));
			if(edge86<.46){
				vec4 local86=textureLod(boil86,vec2(r.x+.5,(float(i)+r.y+.5)/8.),0.).rgba;
				plume86+=local86*centers86[i].z*(1.-smoothstep(.32,.46,edge86));
			}
		}
		slope+=plume86.xy*.087;
	}
	vec4 flow87=vec4(0.);
	if(active87 && side<.5){
		flow87=oceanSample87(g,0.);
		slope+=vec2(oceanSample87(g+vec2(.5,0.),0.).b-oceanSample87(g-vec2(.5,0.),0.).b,
			oceanSample87(g+vec2(0.,.5),0.).b-oceanSample87(g-vec2(0.,.5),0.).b)*smoothstep(.04,.55,depth);
	}
	vec3 N = normalize(vec3(-slope.x, 1.0, -slope.y));

	// Путь взгляда в воде: преломлённый луч идёт до дна.
	vec3 Vr = refract(-V, vec3(0.0, 1.0, 0.0), 0.75);
	float down = max(-Vr.y, 0.45);
	float path = depth / down;
	vec3 tr = exp(-vec3(0.70, 0.24, 0.16) * path);
	vec3 scatter = sea_scatter(depth) * light;
	vec3 local_water=vec3(0.);
	float silt=0.;
	if(fresh>.001){
		float sediment=textureLod(sea_wob,g*.12,0.).r;
		silt=clamp(.06+.17*(sediment-.5)+.14*smoothstep(20.,28.,g.y)+.13*(current-.5),0.,.43);
		local_water=freshwater_body(waters,depth*(.91+.18*sediment),silt);
		// Dark broken reflections at steep banks. Leave the sand shallows lit.
		float shade=(1.-smoothstep(.05,1.1,fld.r+.35*(wake-.5)))*smoothstep(.04,.48,depth);
		local_water*=1.-shade*(.16+.28*max(-fld.b,0.))*stream;
		vec3 loss=vec3(.65,.38,.66)*waters.r+vec3(1.43,.65,1.21)*waters.g+vec3(1.46,.92,1.23)*(1.+silt)*waters.b;
		tr=mix(tr,exp(-loss*path/max(fresh,.001)),fresh);
		scatter=mix(scatter,local_water*light,fresh);
	}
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
	// The baked tile includes blue offshore water. Keep its luminance on
	// inland water, with the same bottom colour as the high-quality profile.
	if(fresh>.001){
		float intensity=dot(baked,vec3(.2126,.7152,.0722));
		baked=mix(baked,local_water*(.53*light+.87*intensity),.78*fresh);
	}
	col = mix(baked, scatter, clamp(1.0 - tr.g * 1.15, 0.0, 1.0));
	alpha *= mix(0.45, 1.0, 1.0 - tr.r);
#else
	// Дно: то, что уже нарисовано под водой, со сдвигом от ряби (преломление). Сдвиг
	// не берётся, если уводит на сушу.
	vec3 q = wp + vec3(N.x, 0.0, N.z) * 0.30 * min(depth / 1.5, 1.0);
	if(nature_lab && rt_on && depth<7.){
		vec3 bent=refract(-V,N,.75);
		q=rt_bottom(wp,bent,q);
	}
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
		float tint=smoothstep(.05,.78,depth)*(1.-fresh);
		vec3 bay=mix(vec3(.19,.75,.74),vec3(.065,.345,.52),smoothstep(.45,4.2,depth));
		col=mix(col,bay*light,tint*.27);
		float reflected=pow(1.-clamp(dot(N,V),0.,1.),3.);
		float sunset=bay_glimmer;
		// Low sun reflects only along the rippled path facing the light.
		vec3 spec_dir=normalize(V+normalize(sea_sun));
		float across=length(spec_dir.xz);
		float path=exp(-19.*across*across);
		float glints=pow(max(0.,dot(N,spec_dir)),92.);
		float visible=smoothstep(.09,.59,depth)*(1.-fresh);
		col+=vec3(1.,.66,.31)*sunset*visible*(.13*path+.81*glints);
		col*=mix(vec3(1.),bay_light,smoothstep(.0,.75,depth));
		col=mix(col,bay_horizon*light,(.021+.24*reflected)*(.38+sunset)*smoothstep(.02,.52,depth));
	}
	if(ocean80>.001){
		float cloud80=texture(sea_wob,g*.217+vec2(.0,.033)*sin(front80)).r;
		float fizz80=smoothstep(.078,.414,lace+.19*cloud80);
		float ridge80=cos(front80+.75*(cloud80-.5)+.27*sin(2.1*g.y+1.4*g.x));
		float curl80=smoothstep(.68,.992,ridge80)*(.28+.72*fizz80);
		float hit80=smoothstep(-.54,.98,cos(6.2831853*surf_phase80(g)-.32));
		float spill80=1.-smoothstep(.045,.31+.43*hard80+.24*hit80,edge);
		float rebound80=smoothstep(.48,.99,cos(6.2831853*surf_phase80(g)-3.6*max(edge,0.)-.45));
		float white80=curl80*(1.-smoothstep(.56,4.8,edge))*(.68+.25*hard80);
		white80+=spill80*(.16+.75*hit80)*(.42+.58*fizz80);
		white80+=hard80*(1.-smoothstep(.25,1.58,edge))*fizz80*(.35*rebound80+.45*hit80);
		float whitecaps84=smoothstep(.54,1.43,state81.z);
		white80+=whitecaps84*smoothstep(.865-.14*state81.w,.999,open80+.14*(cloud80-.5))*(1.-inner80)*smoothstep(.42,.74,cloud80)*fizz80*(.39+.51*state81.w);
		float strength81=smoothstep(.025,.89,state81.z);
		foam*=strength81;
		foam+=white80*ocean80*strength81*(.58+.65*sea_foam)*mix(1.,exposure81(g),inner80);
		col=mix(col,col*vec3(.42,.57,.65)+vec3(.016,.039,.054),state81.w*ocean80);
		col+=vec3(.049,.145,.153)*ocean80*strength81*(.5+.5*mix(open80*(.48+.52*cloud80),ridge80,inner80))*smoothstep(.0,.68,edge);
	}
	if((wake_live84 || use85) && side<.5){
		float ridge84=use85?clamp(wakeHeight84(g/sea_map_size)*11.,-1.,1.):wake84.r-wake84.g;
		vec2 foamUV84=g*.365+drift.yx*2.4;
		float patches84=texture(sea_foam_tex,foamUV84).g;
		float broken84=smoothstep(.16,.58,lace*.76+patches84*.52);
		float water84=smoothstep(.025,.48,depth);
		float white84=(.084+.83*broken84)*wake84.b+.21*max(0.,ridge84)*broken84;
		col+=water84*(vec3(.065,.181,.198)*ridge84+vec3(.016,.085,.102)*wake84.b);
		foam+=white84*water84;
	}
	if(breaking86 && side<.5){
		vec2 flow86=g-plume86.xy*.15;
		float lace86=texture(sea_foam_tex,flow86*.61+drift).r;
		float oxygen86=plume86.w*smoothstep(.018,.31,depth);
		col=mix(col,vec3(.22,.61,.65)*light,clamp(oxygen86*.62+abs(plume86.z)*.1,0.,.78));
		foam+=oxygen86*(.23+.89*smoothstep(.18,.75,lace86+.23*lace));
	}
	foam = clamp(foam+flow87.a*(.22+.52*texture(sea_wob,g*.25-flow87.xy*.42).r), 0.0, 1.0);
	col = mix(col, c_foam * light, foam * (1.0-fresh*.99));
	if(fresh>.001){
		float density=dot(waters,vec3(.53,.55,.62))*smoothstep(.015,.58,depth);
		col=mix(col,local_water*bay_light*light,density);
		float streaks=smoothstep(.58,.81,current+.24*(wake-.5));
		float ruffles=smoothstep(.55,.79,wake)*smoothstep(.33,.65,current);
		col+=stream*(1.-smoothstep(23.,29.,g.y))*light*vec3(.9,1.,.77)*(.026*streaks+.054*ruffles)*smoothstep(.04,.37,depth);
		col+=pond*light*vec3(.65,.89,.69)*glow*.09;
	}

	if (nature_lab && reflect_world && side<.5) {
		vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		vec2 shift=vec2(dot(vec3(slope.x,0.,slope.y),INV_VIEW_MATRIX[0].xyz),dot(vec3(slope.x,0.,slope.y),INV_VIEW_MATRIX[2].xyz));
		vec2 ruv=uv+shift*mix(.077,.046,fresh)*smoothstep(.0,.4,depth);
		vec2 blur=vec2(.0006,.0013)*(1.+min(1.5,length(slope)*7.));
		vec4 reflected=texture(reflection_view,ruv)*.52+
			.24*(texture(reflection_view,ruv+blur)+texture(reflection_view,ruv-blur));
		float rim=smoothstep(.0,.022,min(min(ruv.x,ruv.y),min(1.-ruv.x,1.-ruv.y)));
		float grazing=pow(1.-clamp(dot(N,V),0.,1.),2.);
		float weight=mix(.24,.39,fresh)+.34*grazing;
		weight*=mix(1.-smoothstep(1.3,5.4,edge),1.,clamp(fresh,0.,1.));
		vec3 tint=mix(vec3(.69,.87,.99),vec3(.79,.94,.84),fresh);
		col=mix(col,reflected.rgb*tint+col*.14,weight*mirror87*rim*reflected.a*smoothstep(.01,.21,depth)*(1.-foam*.78));
	}
	if(nature_lab && rt_on && side<.5 && depth<10.){
		float direct=rt_visibility(wp+vec3(0.,.035,0.),rt_sun);
		if(hw_ready && all(greaterThanEqual(g,vec2(0.))) && all(lessThanEqual(g,hw_world))){
			vec4 lightmap=filtered_light(hw_direct,g/hw_world);
			direct=mix(direct,dot(lightmap.rgb,hw_weights),hw_match);
			col*=.83+.17*lightmap.a;
			col+=vec3(.043,.034,.014)*dot(filtered_light(hw_bounce,g/hw_world).rgb,hw_weights);
		}
		col*=mix(vec3(.66,.77,.85),vec3(1.),direct);
		if(live_on){
			vec4 hit=moving_light(g+slope*.28);
			float border=max(abs(g.x-live_area.x),abs(g.y-live_area.y))/live_area.z;
			float cover=1.-smoothstep(.4,.5,border);
			col/=mix(vec3(.66,.77,.85),vec3(1.),direct);
			col*=mix(vec3(.66,.77,.85),vec3(1.),mix(direct,1.-hit.a,cover));
			if(dynamic_gi) col*=mix(vec3(1.),vec3(.82)+.35*indirect_at(g),cover);
			float coverage=smoothstep(.015,.18,max(hit.r,hit.g));
			col=mix(col,hit.rgb*light*vec3(.79,.9,.89)+.09*col,coverage*.47*(1.-foam));
		}
	}
	if (side > 0.5) {
		// Срез воды по краю карты.
		col = mix(c_turq, c_deep, clamp(depth / 12.0, 0.0, 1.0)) * light * 0.85;
		alpha = 0.92;
	}
	if (use85 && contours85 && side<.5){
		float surface85=textureLod(basin85,g/sea_map_size,0.).r;
		float contrast85=1.-exp(-abs(surface85)*56.);
		vec3 tint85=surface85>0.?vec3(.62,1.,.92):vec3(.013,.062,.235);
		col=mix(col,tint85,contrast85*smoothstep(.0,.22,depth));
	}
	if(active87 && side<.5){
		col=mix(col,vec3(.42,.315,.18)*light,bed88.a*.57*(1.-foam));
		if(view87==3)col=mix(vec3(.035,.142,.42),vec3(.98,.39,.11),smoothstep(18.,27.,sediment88.r));
		if(view87==4)col=mix(vec3(.12,.84,.64),vec3(.065,.12,.45),smoothstep(0.,38.,sediment88.g));
		if(view87==5)col=mix(vec3(.013,.096,.16),vec3(.98,.69,.23),sqrt(clamp(bed88.a,0.,1.)));
		if(view87==6)col=mix(col*.52,vec3(1.,.34,.055),smoothstep(.003,.035,sediment88.b));
	}
	if(active87 && (view87==1 || view87==2) && side<.5){
		float layer=view87==2?1.:0.;
		vec2 cell=floor(g*.5);
		vec4 vel=oceanSample87(cell*2.+1.,layer);
		float speed=length(vel.xy);
		vec2 axis=vel.xy/max(.00001,speed);
		vec2 rel=fract(g*.5)-.5;
		float u=dot(rel,axis),w=abs(dot(rel,vec2(-axis.y,axis.x)));
		float shape=min(max(abs(u+.065)-.24,w-.024),max(abs(u-.185)-.115,w-.64*(.30-u)));
		float arrow=(1.-smoothstep(-.007,.018,shape))*smoothstep(.0003,.005,speed);
		vec3 ink=mix(vec3(.009,.045,.115),vec3(.02,.59,.54),smoothstep(0.,.32/(1.+3.*layer),speed));
		ink=mix(ink,vec3(.98,.37,.14),smoothstep(.015,.16,abs(vel.b)));
		col=mix(mix(col,ink,.77),vec3(.94,1.,.87),arrow);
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
	col+=vec3(.36,.47,.51)*min(1.,drops.z)*.39;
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
	if not sea.coupled81:
		mat.set_shader_parameter("state81",Vector4(sea.slow()/3.2,0.,sea.amp,0.))
	if sea.coupled81:
		var a=Vector2.from_angle(sea.heading+Sea.WAVE_ANGLE)
		var b=Vector2.from_angle(sea.heading_to+Sea.WAVE_ANGLE)
		mat.set_shader_parameter("dirs81",Vector4(a.x,a.y,b.x,b.y))
		mat.set_shader_parameter("state81",Vector4(sea.cycles81,sea.turn_share(),sea.amp,sea.gust81))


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
					var divs:=4 if w==96 else 1
					var step:=1.0/divs
					for iz in divs:
						for ix in divs:
							var origin:=a+Vector3(ix*step,0,iz*step)
							var right:=origin+Vector3.RIGHT*step
							var bottom:=origin+Vector3.BACK*step
							var corner:=right+Vector3.BACK*step
							verts.append_array([origin,right,corner,origin,corner,bottom])
							for k in 6: colors.append(Color.BLACK)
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
