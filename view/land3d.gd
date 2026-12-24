extends Node3D
var offset89=0.
## Объёмная карта: та же земля, те же высоты и те же постройки, что в плоском виде,
## но как настоящая объёмная сцена. Камеру можно плавно поворачивать вокруг любой
## точки, наклонять, приближать и отдалять (view/orbit.gd) — как в Caesar IV и
## Desperados III. Высоты берутся из view/relief.gd, правила игры не меняются.
##
## Деревья и кусты выращивает view/flora.gd, ветер — view/wind.gd: от него качаются
## растения и бежит позёмка по песку.

const Terrain = preload("res://sim/terrain.gd")
const Balance = preload("res://data/balance.gd")
const Orbit = preload("res://view/orbit.gd")
const Build3D = preload("res://view/build3d.gd")
const World = preload("res://sim/world.gd")
const Overlay = preload("res://view/overlay_view.gd")
const Flora = preload("res://view/flora.gd")
const Wind = preload("res://view/wind.gd")
const Water3D = preload("res://view/water3d.gd")
const Water = preload("res://sim/water.gd")
const Look = preload("res://view/look.gd")
const Stones = preload("res://view/stones.gd")
const Grass = preload("res://view/grass.gd")
const Fauna = preload("res://view/fauna.gd")
const Herds = preload("res://view/herds.gd")
const Sea = preload("res://view/sea.gd")
const Sea3D = preload("res://view/sea3d.gd")
const Env = preload("res://view/env.gd")
const Mountain = preload("res://view/mountain.gd")
const Mountain3D = preload("res://view/mountain3d.gd")
const SeaAssets = preload("res://view/sea_assets.gd")

## Сколько единиц мира в одной единице высоты рельефа: при исходном наклоне холмы
## выглядят той же высоты, что на плоской карте.
const RISE := 0.41
## На сколько частей делится сторона клетки в сетке земли.
const SUB := 5
## Земля режется на куски по столько клеток: видеокарта не рисует то, что за кадром.
const CHUNK := 20
## Точек плоской карты в одной клетке — по ней считаются размеры картинок деревьев.
const PX := 45.25
const SKIRT := 2.5
const PERSON := 1.25
const ALARM_HEIGHT := 1.05
const NO_CELL := Vector2i(-1, -1)
## Перепад земли под постройкой (в клетках высоты), с которого под неё подводится
## каменная площадка — на картах с настоящими высотами.
const PODIUM_MIN := 0.04
var _podium_mat: StandardMaterial3D
## Влаголюбивые растения (пальма, олеандр) растут не дальше стольких клеток от воды.
const WET_REACH := 2
## У морского берега пустыни грунтовая вода близко: роща не дальше стольких клеток от
## моря — пальмовая (берег залива у Эцион-Гевера и Акабы).
const COAST_REACH := 6
## Растения собраны кусками карты по PLANT_CHUNK клеток: чего не видно — не рисуется.
## Дальше PLANT_FAR клеток от камеры дерево показано облегчённой копией.
const PLANT_CHUNK := 16
const PLANT_FAR := 46.0
## Камни собраны кусками карты по столько клеток.
const STONE_CHUNK := 24
## Насекомые собраны кусками карты по столько клеток; птицы — все разом.
const FAUNA_CHUNK := 24
## Каменный жёлоб: ширина, высота бортика, шаг точек по земле; длина ручья от родника.
const TROUGH_WIDE := 0.15
const TROUGH_RIM := 0.06
## На сколько клеток в стороны ищется обход для жёлоба.
const ROUTE_MARGIN := 8
const TROUGH_STEP := 0.34
const SPRING_BROOK := 2.2
const ART_GROUND := "res://assets/terrain/"

const Rays=preload("res://view/terrain_rays.gd")
var live=preload("res://view/live_rt.gd").new()
func _exit_tree():
	live.close()
var rain_clock=0.
var saturation=0.
var rock_wet=0.
var gravel_material:ShaderMaterial
var trace_enabled=true
var rtx=preload("res://view/rtx.gd").new()
const LAND_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
" + Wind.GLSL + Water3D.GLSL + Sea3D.GLSL + Env.GLSL + Mountain3D.LAND_GLSL + Rays.GLSL + Rays.GROUND + "
uniform bool living_street=false;
uniform float overview78=0.;
uniform sampler2D court_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 court_size=vec2(1.);
uniform sampler2D wet88:filter_nearest,repeat_disable;
uniform bool mud88=false;
uniform sampler2D road_map : hint_default_black, filter_linear, repeat_disable;
uniform float road_extent=0.;
uniform sampler2D cover: filter_linear, repeat_disable;
uniform sampler2D extra : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D karst : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crag : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ledge : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scree : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_patchy : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_wet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tufts : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shallow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shore : source_color, filter_linear_mipmap, repeat_enable;
uniform float rock_spacing=1.08;
uniform float rock_wet=0.;
uniform bool mixed_cliffs=false;
uniform bool red_cliffs=false;
uniform vec3 rock_palette=vec3(1.);
uniform bool rock_debug=false;
uniform bool flat_coast=false;
uniform bool garden=true;
uniform sampler2D roots : filter_linear_mipmap, repeat_disable;
uniform vec3 weather_mix=vec3(0.);
uniform float wet_film=0.;
uniform float rock_film=0.;
uniform float trickle=0.;
uniform vec3 sand_tone = vec3(0.635, 0.64, 0.62);
uniform vec3 road_tone = vec3(0.50, 0.47, 0.44);
uniform vec3 rock_tone = vec3(0.68, 0.69, 0.71);
uniform vec3 ledge_tone = vec3(0.9, 0.9, 0.9);
uniform vec3 grass_tone = vec3(0.45, 0.76, 0.80);
uniform vec3 soil_tone = vec3(0.70, 0.54, 0.40);
uniform vec3 water_tone = vec3(0.19, 0.44, 0.46);
uniform vec2 map_size = vec2(80.0, 80.0);
uniform float level_h = 0.41;
uniform float grid = 0.0;
varying vec3 wp;
varying vec3 wn;

float joint_line(vec2 p){
	vec2 cell=floor(p);
	vec2 f=fract(p);
	float closest=8.;
	float next=8.;
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 tile=vec2(float(i),float(j));
			vec2 q=cell+tile;
			vec2 seed=fract(sin(vec2(dot(q,vec2(73.17,141.1)),dot(q,vec2(265.4,38.71))))*17413.9);
			vec2 dp=tile+.16+.68*seed-f;
			float ds=dot(dp,dp);
			next=min(next,max(ds,closest));
			closest=min(ds,closest);
		}
	}
	return sqrt(next)-sqrt(closest);
}

uniform sampler2D shore88:filter_linear,repeat_disable;
uniform bool coast88=false;
void vertex() {
	if(coast88){
		vec2 uv88=VERTEX.xz/96.;
		float beach88=textureLod(shore88,vec2(uv88.x,(uv88.y+3.)*.2),0.).r;
		if(beach88<.1)VERTEX.y+=beach88;
		VERTEX.y+=clamp(textureLod(shore88,vec2(uv88.x,(uv88.y+2.)*.2),0.).a,-.115,.09);
	}
	wp = VERTEX;
	wn = NORMAL;
}

uniform float mirror_line=-1000.;
void fragment() {
	if (nature_lab && CAMERA_POSITION_WORLD.y<mirror_line && wp.y<mirror_line+.006) discard;
	vec2 g = wp.xz;
	float n1 = texture(noise, g * 0.071).r;
	float n2 = texture(noise, g * 0.233 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise, g * 0.61 + vec2(0.7, 0.2)).r;
	float iron=red_cliffs ? 1. : 0.;
	float local_spacing=rock_spacing;
	vec3 stone_tint=rock_palette;
	if(mixed_cliffs){
		float contact=g.x+2.4*sin(.36*g.y+.12*g.x)+1.1*sin(.71*g.x-.48*g.y)+.57*(g.y-9.);
		local_spacing=mix(1.12,1.52,1.-smoothstep(33.,46.,contact));
		contact+=1.45*sin(wp.y*1.7+.25*g.x)+2.6*(n2-.5)+.92*(n3-.5);
		iron=1.-smoothstep(33.,46.,contact);
		stone_tint=mix(rock_palette,vec3(1.115,.818,.738),iron);
	}
	vec2 wob = vec2(n1 - 0.5, n2 - 0.5) * 0.8;
	vec4 c = texture(cover, (g + wob) / map_size);
	vec4 e = texture(extra, (g + wob * 0.35) / map_size);
	vec3 nn = normalize(wn);
	// Настоящий наклон грани (а не сглаженный): по нему видно, где стена.
	vec3 fn = normalize(cross(dFdx(wp), dFdy(wp)));
	fn = fn.y < 0.0 ? -fn : fn;
	float steep = 1.0 - mix(nn.y, fn.y, 0.7);

	// Песок, пучки сухой травы, тень под лесом, зелёная трава.
	// Картинки — по образцам руководителя от 2026-12-10 (набор «единый стиль»).
	vec3 col = texture(sand, g / 8.0).rgb * sand_tone;
	// Кочки сухой травы и колючек: тот же песок, но с травой.
	float tuft = garden ? smoothstep(0.50, 0.72, e.b * 1.6 + (n3 - 0.5) * 1.1) : 0.;
	col = mix(col, texture(sand_tufts, g / 7.0).rgb * sand_tone, tuft);
	col = mix(col, col * vec3(0.74, 0.76, 0.58), smoothstep(0.3, 0.7, c.b));
	// Зелёная трава — по образцу руководителя (Grass.png): живая тёплая зелень, местами
	// светлее и темнее, с проплешинами бурой земли; край рваный, кочками.
	float green = smoothstep(0.36, 0.60, c.r + (n2 - 0.5) * 0.3 + (n3 - 0.5) * 0.16);
	// Густая трава, а пятнами и по краю луга — трава кочками с бурой землёй.
	float bald = smoothstep(0.56, 0.68, n1 * 0.6 + n2 * 0.4) + (1.0 - smoothstep(0.60, 0.95, green)) * 0.8;
	vec3 turf = mix(texture(grass, g / 7.0).rgb, texture(grass_patchy, g / 7.0).rgb * soil_tone, clamp(bald, 0.0, 1.0));
	col = mix(col, turf * grass_tone * mix(0.92, 1.08, n1), green);
	// Утоптанная земля во дворах и тёмная грунтовая дорога.
	col = mix(col, col * vec3(0.95, 0.90, 0.82), smoothstep(0.4, 0.7, e.a) * 0.55);
	float way = smoothstep(0.40, 0.54, e.r + (n3 - 0.5) * 0.16);
	// Дорога — утоптанная светлая земля: картинка дороги, почти без её бурого цвета,
	// с тёмной кромкой по краю, чтобы читалась на песке.
	vec3 trod = texture(road, g / 6.0).rgb;
	trod *= road_tone;
	float rim = smoothstep(0.30, 0.44, e.r + (n3 - 0.5) * 0.16) * (1.0 - smoothstep(0.48, 0.62, e.r + (n3 - 0.5) * 0.16));
	col = mix(col, col * vec3(0.80, 0.74, 0.66), rim * 0.55);
	col = mix(col, trod, way);

	// Щебень: на голой земле пятнами лежит мелкий камень — земля не бывает пустой.
	vec3 rubble = texture(scree, g / 4.0).rgb;
	float gravel = smoothstep(0.56, 0.76, n1 + (n3 - 0.5) * 0.28) * (1.0 - green) * (1.0 - way) * (1.0 - smoothstep(0.4, 0.7, e.a));
	col = mix(col, rubble * ledge_tone * vec3(0.98, 0.95, 0.90), gravel * (flat_coast ? 0. : (nature_lab ? .16 : .60)));

	// Камень. Крутые грани — обрыв со слоями породы, пологие — выветренный верх;
	// у подножия — осыпь. На склоне холма крутая грань — природный уступ известняка.
	float stone = smoothstep(0.22, 0.50, c.g + (n2 - 0.5) * 0.22);
	vec2 face = vec2(abs(fn.x), abs(fn.z)) / (abs(fn.x) + abs(fn.z) + 0.0001);
	face = smoothstep(0.25, 0.75, face);
	float up = wp.y / level_h;
	vec3 bluff = texture(crag, vec2(g.y / 4.0, -up / 8.0)).rgb * face.x + texture(crag, vec2(g.x / 4.0, -up / 8.0)).rgb * face.y;
	vec3 scarp = texture(ledge, vec2(g.y / 1.5, -up / 3.66)).rgb * face.x + texture(ledge, vec2(g.x / 1.5, -up / 3.66)).rgb * face.y;
	vec3 top = texture(karst, g / 5.0).rgb;
	// Слои породы: полосы по высоте, чуть наклонённые и рваные.
	float beds = texture(noise, vec2(up * 0.23 + n1 * 0.10 + g.x * 0.004, 0.31 + n2 * 0.03)).r;
	float bed_line = smoothstep(0.42, 0.5, abs(fract(up * 1.9 + n2 * 0.6) - 0.5));
	float side = smoothstep(0.10, 0.34, steep + (n3 - 0.5) * 0.08);
	vec3 mount = mix(top, bluff * (0.88 + 0.24 * beds) * (1.0 - 0.06 * bed_line), side);
	// Трава и кустики на пологих полках горы.
	float perch = (1.0 - smoothstep(0.03, 0.12, steep)) * smoothstep(0.52, 0.68, n2) * smoothstep(0.75, 1.0, c.g);
	mount = mix(mount, texture(grass, g / 5.0).rgb * vec3(0.78, 0.84, 0.50), perch * 0.55);
	// Осыпь у подножия: щебень на границе камня и земли.
	float foot = smoothstep(0.22, 0.42, c.g) * (1.0 - smoothstep(0.50, 0.80, c.g));
	mount = mix(mount, rubble, foot * (1.0 - side) * 0.8);
	mount *= rock_tone;
	if (mt_on > 0.5) {
		// Горы из фотографий (ERETZ Mountain Engine): настоящая порода вместо рисованной.
		// Тёмная порода лежит широкими зонами, как на снимках гор Эйлата.
		float zone = smoothstep(0.50, 0.66, texture(noise, g * 0.019 + vec2(0.13, 0.57)).r + (n2 - 0.5) * 0.12);
		mount = mt_rock(wp, fn, side, foot, zone, beds, n1, dFdx(wp), dFdy(wp));
		mount = mix(mount, mount * vec3(0.80, 0.84, 0.62), perch * 0.35);
	}
	// Уступ холма: на крутой грани — пласты известняка; наверху и у подножия — плиты
	// и щебень, между которыми видна земля.
	float brow = smoothstep(0.08, 0.26, steep + (n3 - 0.5) * 0.07);
	vec3 shelf = mix(col, mix(rubble, top, smoothstep(0.35, 0.65, n2)) * ledge_tone, 0.40 + 0.40 * smoothstep(0.35, 0.70, n1 + foot * 0.3));
	vec3 terrace = mix(shelf, scarp * ledge_tone * (0.90 + 0.22 * beds), brow);
	float step_k = smoothstep(0.35, 0.65, e.g);
	if (mt_on > 0.5) {
		// Уступы на картах Аравы — та же порода, что и горы, только светлее и с пластами:
		// гора переходит в уступ постепенно, пятнами, а не по линии.
		vec3 same = mt_rock(wp, fn, brow, foot, 0.0, beds, n1, dFdx(wp), dFdy(wp));
		vec3 pale = mix(same * 1.22, shelf, 0.45 * (1.0 - brow));
		terrace = mix(terrace, pale, 0.72);
		step_k = smoothstep(0.12, 0.88, e.g + (n1 - 0.5) * 0.55 + (n2 - 0.5) * 0.25);
	}
	float relief_mm=0.;
	float gloss=0.;
	vec3 rocky = mix(mount, terrace, step_k);
	if(nature_lab){
		vec2 beyond=max(abs(g-map_size*.5)-map_size*.5,vec2(0.));
		float outdist=max(beyond.x,beyond.y);
		float outmix=smoothstep(0.,5.,outdist);
		float hills=smoothstep(.6,2.4,wp.y)+smoothstep(.03,.35,steep);
		stone=mix(stone,clamp(hills,0.,1.),outmix);
		vec3 fineSand=texture(sand,(g*vec2(.79,1.1)+vec2(2.,3.))/11.).rgb*sand_tone;
		float drift=smoothstep(.32,.69,n1*.60+n2*.4);
		vec2 uv=vec2(dot(g,vec2(.8,.6)),dot(g,vec2(-.6,.8)));
		vec3 silt=texture(sand,uv/18.+.11*n2).rgb*sand_tone;
		// Alluvium follows the same centre line as the shrubs.
		float across=g.x-27.-2.3*sin(g.y*.32)-.9*sin(g.y*.64)+.64*(n2-.5)+.18*(n3-.5);
		float span=.67+.22*sin(.88*g.y)+.44*n1;
		float channel=abs(across)/span;
		float reachBed=smoothstep(0.,3.,g.y)*(1.-smoothstep(21.,25.,g.y));
		float wadi=flat_coast ? 0. : (1.-smoothstep(.54,1.38,channel))*reachBed;
		float rimBed=flat_coast ? 0. : (1.-smoothstep(.04,.32,abs(channel-.92)))*reachBed;
		float braid=abs(across-.41*sin(g.y*1.6+2.*n1));
		float bar=(1.-smoothstep(.08,.37,braid))*wadi;
		vec3 gravelBed=texture(scree,g/2.3).rgb*ledge_tone;
		float grain=uv.y*15.+1.3*sin(uv.x*1.15+1.4*n1)+1.6*n2;
		float filtered=1.-smoothstep(.7,2.6,fwidth(grain));
		float ripple=(sin(grain)+.21*sin(2.*grain))*filtered;
		float dune=smoothstep(.22,.63,drift+.24*(n3-.5))*(1.-wadi);
		relief_mm=(.002*ripple*dune-.027*wadi+.005*rimBed+.008*(gravelBed.r-.5)*bar+.011*n1)*(1.-stone)*(1.-green);
		col=mix(col,mix(fineSand,silt,.46),.13+.08*drift);
		// Keep the broad strokes of the original sand. Warm exposed faces only.
		float openSand=(1.-green)*(1.-way)*(1.-smoothstep(.3,.7,c.b));
		vec3 honey=mix(vec3(1.055,.99,.93),vec3(1.075,1.04,.99),smoothstep(.24,.78,n1));
		col*=mix(vec3(1.),honey,openSand);
		col*=1.+.018*ripple*dune;
		col=mix(col,silt*vec3(1.02,.9,.82),wadi*.48);
		col=mix(col,gravelBed*vec3(.96,.89,.79),.29*bar+.12*rimBed);
		col*=1.-.045*rimBed;
		// Pale sandstone with broad sunlit caps, warm hollows and sandy toes.
		float crown=smoothstep(.56,.986,mix(nn.y,fn.y,.64));
		float clay=smoothstep(.24,.76,n1*.78+n2*.22);
		vec3 ochre=mix(vec3(.27,.177,.145),vec3(.389,.25,.179),clay);
		vec3 cream=mix(vec3(.437,.296,.209),vec3(.596,.452,.335),clay);
		float layer=wp.y*(2.44/local_spacing)+.046*uv.x+.113*sin(.72*uv.y)+.18*n1;
		float band=sin(6.28318*layer);
		float shadow=1.-smoothstep(.03,.53,1.+band);
		float washRock=1.-smoothstep(.04,.32,wp.y);
		vec3 sculpt=mix(ochre,cream,crown);
		sculpt*=1.+.055*band-.12*shadow*(1.-crown);
		sculpt=mix(sculpt,col,.44*washRock);
		float plane=dot(normalize(mix(nn,fn,.48)),normalize(vec3(-.55,.62,.35)));
		sculpt*=.85+.19*smoothstep(-.24,.87,plane);
		rocky=mix(sculpt,rocky,.22)*stone_tint;
		vec3 skirt=vec3(.47,.369,.34)*(.62+.77*rubble.g);
		rocky=mix(rocky,skirt,.79*(1.-smoothstep(.0,2.,outdist)));
		rocky*=mix(vec3(1.),vec3(.67,.73,.8),rock_wet*(1.-.4*crown));
		if(rock_debug) rocky=mix(vec3(.87,.22,.08),vec3(.14,.81,.72),crown);
		float dustEdge=smoothstep(.04,.41,c.g+.10*(n2-.5))*(1.-stone);
		col=mix(col,mix(skirt,col,.24),dustEdge*.82);
		if(!flat_coast){
			stone=max(stone,smoothstep(.035,.29,wp.y)*.82);
			if(g.y>24. && outdist<.01) stone*=smoothstep(.01,.16,wp.y);
		}
		float poolDist=length(g-vec2(12.5,9.5));
		float oasis=(1.-smoothstep(4.,6.65,poolDist+1.35*(n2-.5)+.7*(n3-.5)))*smoothstep(2.96,3.7,poolDist);
		float rootZone=smoothstep(.18,.76,n1+.26*(n2-.5));
		float grove=1.-smoothstep(1.3,4.,min(length(g-vec2(33.,16.)),length(g-vec2(55.,12.)))+n2);
		if(garden){
			float grassBank=1.-smoothstep(.23,1.,abs(channel-1.04));
			float patch=max(grove,grassBank*reachBed*.54);
			col=mix(col,col*vec3(.67,.88,.63),patch*rootZone*.78);
			float density=texture(roots,(g+.093*wob)/map_size).r;
			float coverRoots=smoothstep(.015,.92,density*(.9+.36*n3))*(1.-way)*(1.-stone);
			vec3 mulch=mix(vec3(.74,.69,.51),vec3(.47,.68,.27),oasis);
			col*=mix(vec3(1.),mulch,coverRoots*.82);
			vec3 sward=mix(vec3(.56,.424,.219),vec3(.281,.421,.118),oasis*(.77+.23*rootZone));
			float thatch=texture(grass_patchy,g*1.64+.075*wob).g;
			sward*=.735+.44*thatch+.14*n3;
			col=mix(col,sward,coverRoots*(.36+.54*oasis));
			col=mix(col,turf*grass_tone*vec3(.99,1.04,.71),oasis*(.09+.21*rootZone));
		}

		if(flat_coast) stone=0.;
	}
	col = mix(col, rocky, stone);
	if(nature_lab && !flat_coast && COLOR.g<.1 && !rock_debug){
		// Broken rock grades into fine, wind-sorted sand at the toe.
		float fan=COLOR.b;
		float grit=texture(scree,g*.87+.14*wob).g;
		float coarse=texture(scree,g*.38+.06*wob).r;
		float broken=.55*grit+.45*coarse;
		float power=fan+(.48*(n2-.5)+.31*(n3-.5)+.42*(broken-.5))*sin(fan*3.14159);
		float bed=smoothstep(.01,.89,power)*(1.-way)*(1.-e.a)*(1.-green);
		vec3 fines=mix(vec3(.75,.62,.507),vec3(.422,.369,.351),smoothstep(.2,.94,fan));
		fines*=mix(vec3(1.),stone_tint,fan)*clamp(1.+1.48*(broken-.52)+.24*(n2-.5),.46,1.46);
		// Small facet highlights break up the sheet of talus at close range.
		vec2 chips=g*10.+wob*.46;
		float fleck=fract(sin(dot(floor(chips),vec2(33.47,121.57)))*5136.);
		vec2 offset=fract(vec2(39.71,83.17)*fleck)-.5;
		vec2 shape=fract(chips)-.5-.52*offset;
		shape*=vec2(1.02,1.19)+.72*abs(offset)+.52*fract(fleck*14.3);
		float facet=(1.-smoothstep(.15,.42,length(shape)))*smoothstep(.31,.82,fleck)*smoothstep(.19,.57,n3+.31*(n1-.5));
		facet*=1.-smoothstep(.19,.77,length(fwidth(chips)));
		fines*=1.+facet*(.43-1.05*smoothstep(-.16,.16,shape.y+.54*shape.x));
		col=mix(col,fines,bed*.85);
		relief_mm+=bed*.034*(broken-.5);
	}

	// Вода.
	float wet = smoothstep(0.40, 0.60, c.a);
	// У воды песок влажный: темнее и глаже.
	float damp = smoothstep(0.06, 0.30, c.a) * (1.0 - stone) * (1.0 - way);
	col = mix(col, texture(sand_wet, g / 6.0).rgb * sand_tone, damp * 0.9);
	// Позёмка: ветер несёт по открытому песку светлые струйки, порывами.
	float bare = (1.0 - green) * (1.0 - stone) * (1.0 - way) * (1.0 - wet) * (1.0 - smoothstep(0.3, 0.7, c.b));
	float run_along = dot(g, wind_dir) - wind_run;
	float run_across = dot(g, vec2(-wind_dir.y, wind_dir.x));
	float streak = texture(noise, vec2(run_along * 0.0625, run_across * 0.37)).r * 0.6 + texture(noise, vec2(run_along * 0.25, run_across * 1.3 + 0.4)).r * 0.4;
	float blow = (1.-wet_film)*smoothstep(0.22, 0.85, wind_power) * (0.30 + 0.70 * wind_gust(g));
	col = mix(col, col * 1.10 + vec3(0.05, 0.04, 0.02), smoothstep(0.54, 0.70, streak) * blow * bare * 0.85);
	if (sea_on > 0.5) {
		// Море (view/sea3d.gd): здесь — только берег и дно. У кромки песок мокрый: тёмная
		// полоса наката ходит вместе с водой, за ней — влажный песок; под водой — дно.
		vec4 sf = sea_field(g);
		float soft = (1.0 - stone) * (1.0 - way);
		float lagoon=nature_lab ? 1.0-smoothstep(4.,6.,length(g-vec2(12.5,9.5))) : 0.;
		lagoon=max(lagoon,nature_lab && map_size.x>70. ? max(0.,sf.a) : 0.);
		float reach = 0.05 * sea_swash(g)*(1.0-.86*lagoon);
		vec3 wet_sand = texture(sand_wet, g / 6.0).rgb * sand_tone;
		if(nature_lab && sea_map_size.x==96.){
			float marine=1.-clamp(lagoon,0.,1.);
			float cliff=smoothstep(.04,.51,sf.b);
			reach=mix(reach,runup80(g,cliff),marine);
			float damp80=smoothstep(-.59,-.12,sf.r+reach+.12*(n2-.5))*marine*soft;
			col=mix(col,wet_sand*.83,damp80*.62);
		}
		vec3 dryCoast=col;
		col = mix(col, wet_sand, smoothstep(-0.60, -0.12, sf.r) * 0.6 * soft);
		col = mix(col, col * 0.80, smoothstep(-0.16 - reach, -0.05 - reach, sf.r) * soft);
		col = mix(col, wet_sand * 0.92, smoothstep(0.0, 0.3, sf.r) * soft);
		if (nature_lab) {
			float wash=smoothstep(-.91,-.27,sf.r+reach+(n3-.5)*.25)*(1.-smoothstep(-.055,.12,sf.r));
			float tideLine=sf.r+.44+reach+.17*(n2-.5)+.12*(n3-.5);
			float film=smoothstep(-.28,.16,tideLine)*soft;
			gloss=.43*film*(1.-smoothstep(-.02,.14,sf.r));
			relief_mm*=1.-film;
			// Soft sunlit band of dry sand just above the wash.
			float beach=smoothstep(-2.35,-.84,sf.r+.2*(n1-.5))*(1.-smoothstep(-.56,-.12,sf.r));
			col*=1.+vec3(.13,.21,.27)*beach*soft*(1.-.38*lagoon);
			vec3 shallows=dryCoast*vec3(.96,.94,.91);
			col=mix(col,shallows,soft*smoothstep(-.82,-.14,sf.r)*.49);
			col*=1.-.05*wash*soft;
			float bank=lagoon*soft*(1.-smoothstep(.2,1.95,abs(sf.r)));
			col=mix(col,vec3(.28,.29,.09)*(.77+.5*n2),bank*smoothstep(.3,.74,n1+.22*n3)*.56);
			col*=1.-.16*bank;
			if(lagoon>.001){
				float turn=g.x>60.?sf.b:0.;
				float bar=smoothstep(.045,.65,turn);
				float cut=smoothstep(.05,.8,-turn);
				float margin=sf.r+.16*(n3-.5)+.22*(n1-.5);
				float moisture=smoothstep(-.75-.23*n2,-.015,margin);
				float shelf=smoothstep(-.42-1.02*bar,-.04,margin)*(1.-smoothstep(.24,.9,sf.r));
				vec3 sediment=texture(sand,g/5.1).rgb*sand_tone;
				vec3 mud=mix(wet_sand*vec3(.67,.57,.45),sediment*vec3(.52,.43,.33),n2);
				vec3 bankSoil=mix(mud,sediment*vec3(1.05,1.04,.99),bar*(1.-.36*moisture));
				col=mix(col,bankSoil,lagoon*soft*max(shelf,moisture*(1.-smoothstep(.08,.58,sf.r)))*.94);
				col*=1.-cut*bank*.22*(.5+.5*sin(52.*wp.y+3.*n3));
				gloss=mix(gloss,.27*moisture*(1.-bar*.72),bank);
			}
		}
	}
	if (wet > 0.01) {
		// Открытая вода карты — живая: рябь по ветру, блики, круги от дождя.
		// На мелководье сквозь воду видно песчаное дно с сеткой бликов.
		float deep = smoothstep(0.55, 0.95, c.a);
		vec3 pool = water_look(g, wind_flow * 0.25, water_tone, deep, PROJECTION_MATRIX[3][3] > 0.5 ? normalize(INV_VIEW_MATRIX[2].xyz) : normalize(CAMERA_POSITION_WORLD - wp));
		vec3 bed = texture(shallow, g / 5.0 + wind_flow * 0.02).rgb;
		col = mix(col, mix(bed, pool, 0.42 + 0.40 * deep), wet);
	}
	// Кромка воды: вдоль любого берега лежит кружево пены с картинки руководителя
	// (с неё берётся только белое — песок и вода под пеной свои); пена тихо набегает
	// и отходит.
	float edge = smoothstep(0.24, 0.36, c.a) * (1.0 - smoothstep(0.64, 0.80, c.a)) * (1.0 - stone) * (1.0 - way);
	if (edge > 0.01) {
		float lap = sin(TIME * 0.8 + n1 * 12.0) * 0.06;
		float across = clamp((c.a - 0.26) / 0.52 + lap + (n3 - 0.5) * 0.12, 0.0, 1.0);
		vec3 strip = texture(shore, vec2((g.x + g.y) * 0.19 + n2 * 0.35, mix(0.70, 0.50, across))).rgb;
		float foam = smoothstep(0.40, 0.66, min(strip.r, min(strip.g, strip.b)));
		col = mix(col, vec3(0.96, 0.94, 0.88), foam * edge * 0.9);
	}
	// Тени облаков (единая среда гор и моря): плывут по ветру, гасят прямой свет.
	float cloud_light = env_cloud_light(g);
	col *= mix(1.0, cloud_light, 0.62 * mt_on);
	// Сетка клеток.
	vec2 cell = abs(fract(g) - 0.5);
	col = mix(col, col * 0.62, smoothstep(0.47, 0.495, max(cell.x, cell.y)) * grid);

	if(nature_lab){
		// Rain soaks the sand. Wind-blown grains stay on exposed ground.
		float soak=wet_film*(1.-wet)*(.68+.32*n1);
		col*=mix(vec3(1.),vec3(.71,.75,.79),soak);
		gloss=max(gloss,soak*.49);
		float gustBand=texture(noise,vec2(run_along*.03125,run_across*.1875+.04*n2)).r;
		float veil=smoothstep(.36,.75,.64*gustBand+.36*streak);
		col=mix(col,vec3(.86,.57,.285),bare*weather_mix.y*veil*.55);
		col*=1.+weather_mix.z*bare*vec3(.03,.03,.015);
		float away=length(max(abs(g-map_size*.5)-map_size*.5,vec2(0.)));
		col=mix(col,vec3(.46,.37,.32),smoothstep(3.,38.,away)*.42*smoothstep(.0,1.,wp.y));
	}
	if(nature_lab && COLOR.g>.9){
		// Directional mapping follows the cliff, with a different projection on the cap.
		vec3 weights=pow(abs(nn),vec3(4.));
		weights/=max(.001,dot(weights,vec3(1.)));
		vec3 uvw=wp+vec3(.17*wp.y,.07*wp.x,.12*wp.y);
		vec3 grainRock=texture(crag,uvw.zy/vec2(1.75,3.4)).rgb*weights.x+
			texture(karst,uvw.xz/2.7).rgb*weights.y+texture(crag,uvw.xy/vec2(1.75,3.4)).rgb*weights.z;
		float val=dot(grainRock,vec3(.30,.54,.16));
		float cut=texture(noise,uvw.xz*.78+wp.y*.036).r;
		float topLight=smoothstep(.25,.91,nn.y);
		// Warm rose beds, darker mineral seams and buff exposed edges.
		float dip=.16*sin(.76*wp.x+.47*wp.z)+.063*sin(1.68*wp.z-.31*wp.x);
		float strata=(wp.y+dip+.061*(cut-.5))/local_spacing;
		float banding=texture(noise,vec2(strata*.58,.37)).r;
		float bedding=strata+.022*(val-.5);
		float face=1.-topLight;
		float shelf=fract(bedding+.38)-.5;
		float bedLine=(1.-smoothstep(.014,.087,abs(shelf+.036)))*smoothstep(.17,.73,cut);
		float edge=(1.-smoothstep(.0,.044,abs(shelf-.022)))*smoothstep(.24,.78,val);
		float stain=smoothstep(.32,.71,texture(noise,wp.xz*.125+vec2(strata*.032)).r+.26*(banding-.5));
		float vein=texture(noise,vec2(strata*2.65,.043*wp.x+.017*wp.z)).r;
		vec3 tone=mix(vec3(.363,.317,.331),vec3(.613,.502,.448),.46*COLOR.b+.54*banding);
		tone=mix(tone,vec3(.722,.621,.536),topLight*.72);
		tone*=mix(vec3(.966,.995,1.031),vec3(1.056,.993,.948),stain);
		tone*=1.+.24*(banding-.5)+face*(.19*(vein-.5)-.24*bedLine+.19*edge);
		float flutes=texture(noise,vec2((wp.x+.71*wp.z)*1.23+.06*wp.y,wp.y*.19)).r;
		float shadeRock=.78+.38*val+.18*(cut-.5)-.23*(1.-smoothstep(.18,.41,flutes));
		// Weathered joints: shallow fractured caps and deeper vertical windows.
		vec2 wall=abs(fn.z)>abs(fn.x) ? uvw.xy : uvw.zy;
		vec2 fracture=fn.y>.72 ? uvw.xz*1.95 : wall*vec2(2.48,.84);
		float mineral=texture(noise,fracture*2.26).r;
		float chip=texture(scree,fracture*.29).g;
		float joint=joint_line(fracture+.128*(mineral-.5)+.08*(cut-.5));
		// Filter subpixel cracks with the screen footprint of the rock.
		float pixel=length(fwidth(fracture));
		float spread=min(.14,pixel*.54);
		float coverage=.065/(.065+spread*.72);
		float line=(1.-smoothstep(.008,.065+spread,joint))*coverage*smoothstep(.14,.68,cut+.1);
		float rim=smoothstep(.02,.058,joint)*(1.-smoothstep(.058,.119,joint));
		shadeRock*=clamp(.98+.51*(mineral-.5)+.51*(chip-.55)-line*.34+.1*rim,.38,1.32);
		col=tone*shadeRock*stone_tint*(1.-.28*rock_wet);
		if(iron>.0){
			vec3 plain=col;
			float pale=.37*topLight+.27*smoothstep(.58,.78,banding+.13*vein);
			col*=mix(vec3(1.,.925,.93),vec3(1.06,1.31,1.38),pale);
			col=mix(col,tone*shadeRock*vec3(1.07,.94,.87)*(1.-.28*rock_wet),.44*(1.-smoothstep(.05,1.2,wp.y)));
			col=mix(plain,col,iron);
		}
		col*=mix(.93,1.,smoothstep(-.01,.68,wp.y));
		col*=mix(1.,cloud_light,.72);
		if(rock_debug) col=mix(vec3(.87,.22,.08),vec3(.14,.81,.72),topLight);
		// Runoff grooves, shallow cavities and chipped seams catch changing light.
		float runoff=(1.-smoothstep(.21,.46,flutes))*smoothstep(.3,.66,cut);
		float pit=smoothstep(.58,.86,mineral+.29*(chip-.52))*smoothstep(.4,.74,stain+.2*cut);
		col*=1.-.19*runoff*face-.23*pit;
		float fade=.80*(1.-smoothstep(.09,.43,pixel));
		relief_mm=fade*(face*(.014*vein-.023*bedLine-.022*runoff)+.009*val-.017*pit-.013*line);
		gloss=0.;
		col*=1.-rock_film*(.19*runoff*face+.07*bedLine);
	}
	if(nature_lab && rt_on && CAMERA_POSITION_WORLD.y>mirror_line && wp.y>=mirror_line-.02){
		col=rt_ground(wp,normalize(wn),col);
	}
	float coating=0.;
	if(nature_lab && max(wet_film,rock_film)>.001){
		vec3 surf=normalize(wn);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
		float cliff=smoothstep(.69,.91,COLOR.g);
		float catchment=smoothstep(.1,.91,surf.y);
		float channels=texture(noise,wp.xz*.41+wp.y*.019).r;
		float streak=texture(noise,vec2(dot(wp.xz,vec2(.79,.55))+.05*channels,wp.y*.095+trickle)).r;
		float stream=smoothstep(.51,.72,streak)*(1.-catchment);
		float ledge_film=clamp(.25+.52*catchment+.32*channels+.45*stream,.0,1.);
		coating=mix(wet_film,rock_film,cliff)*mix((.25+.75*smoothstep(.26,.75,.6*n1+.4*n2))*catchment,ledge_film,cliff);
		float fres=pow(1.-clamp(dot(surf,eye),0.,1.),3.);
		vec3 sky=vec3(.54,.633,.702);
		if(live_on && catchment>.2 && cliff<.5){
			vec4 ray=moving_light(wp.xz+surf.xz*.09);
			sky=mix(sky,ray.rgb,smoothstep(.015,.14,max(ray.r,ray.g)));
		}
		col*=mix(vec3(1.),vec3(.675,.724,.784),coating*mix(.53,.96,cliff));
		col=mix(col,sky,coating*(.105+.62*fres)*(.52+.48*catchment));
		float shine=pow(max(0.,dot(reflect(-eye,surf),normalize(vec3(-.22,.78,.39)))),18.);
		col+=cliff*coating*vec3(.19,.235,.27)*(.13+.61*shine+.22*channels);
		relief_mm*=1.-.32*coating;
	}
	if(road_extent>0. && nature_lab){
		vec3 lane=texture(road_map,g/road_extent).rgb;
		if(mud88)lane.b=texture(wet88,g/road_extent).r;
		float gritRoad=texture(noise,g*.81).r;
		vec2 offset=living_street?vec2(gritRoad-.5,texture(noise,g*.66+.56).r-.5)*.13:vec2(0.);
		vec3 apron=texture(court_mask,(g+offset)/court_size).rgb;
		float court=apron.r*(1.-smoothstep(.01,.16,lane.r));
		float powder=clamp(court+(gritRoad-.5)*court*.65,0.,1.);
		col=mix(col,col*vec3(.76,.71,.67)+vec3(.065,.04,.022)*gritRoad,powder);
		relief_mm*=1.-powder*.49;
		vec3 clay=vec3(.60,.42,.26)*(.80+.26*gritRoad);
		float fleck=texture(noise,g*1.8).r;
		clay*=.9+.22*fleck;
		lane.r=clamp(lane.r+(fleck-.5)*2.*lane.r*(1.-lane.r),0.,1.);
		vec2 tile=g*vec2(6.,9.);
		tile.x+=.5*mod(floor(tile.y),2.);
		vec2 joint=abs(fract(tile)-.5);
		vec3 paving=vec3(.46,.387,.298)*(.84+.3*gritRoad-.29*smoothstep(.38,.49,max(joint.x,joint.y)));
		if(living_street){
			float pad=apron.b;
			float grit=texture(noise,g*5.21).r;
			float street_dust=clamp(.38*powder+.22*pad+.28*lane.r,0.,.72);
			col=mix(col,clay*(.836+.27*grit),street_dust);
			col*=1.-pad*(.32+.18*grit+.18*overview78);
			float shade=1.-smoothstep(.02,.20,abs(lane.r-.52));
			clay*=.97+.16*(grit-.5)-.056*shade;
			paving=mix(paving,clay,.21+.22*grit);
			float shoulder=smoothstep(.04,.37,lane.r)*(1.-smoothstep(.4,.82,lane.r));
			col*=1.-shoulder*(.09+.14*overview78);
			float walk=smoothstep(.46,.91,lane.r);
			clay=mix(clay,vec3(.73,.524,.313)*(.91+.16*gritRoad),walk*.46);
			paving=mix(paving,vec3(.55,.45,.33)*(.94+.12*gritRoad),.32*overview78);
		}
		col=mix(col,mix(clay,paving,lane.g)*(1.-.35*lane.b),lane.r*.91);
	}
	if(coast88){
		vec4 sand88=textureLod(shore88,vec2(wp.x/96.,(wp.z/96.+2.)*.2),0.);
		col*=1.-.31*smoothstep(.001,.035,sand88.b);
		col=mix(col,vec3(.56,.412,.26),min(.32,abs(sand88.a)*4.));
	}
	ALBEDO = col * COLOR.r;
	ROUGHNESS = mix(mix(1.0, 0.25, max(wet,gloss*.83)),.145,coating);
	SPECULAR=.5+.29*coating;
	if(nature_lab){
		// Surface gradient in view space. Preserve the real mesh and simulation heights.
		vec3 px=dFdx(VERTEX), py=dFdy(VERTEX);
		vec3 a=cross(py,NORMAL), b=cross(NORMAL,px);
		float det=dot(px,a);
		vec3 grad=a*dFdx(relief_mm)+b*dFdy(relief_mm);
		NORMAL=normalize(NORMAL-grad*sign(det)/max(abs(det),.0000001));
	}
}
"

const Lab = preload("res://view/nature_lab.gd")
var canopy=preload("res://view/canopy_engine.gd").new()
var motion=preload("res://view/motion_engine.gd").new()
var ridges:bool:
	get: return relief.strata.enabled
	set(value): relief.strata.enabled=value
var gardens:bool:
	get: return canopy.enabled
	set(value): canopy.enabled=value
var wildlife:bool:
	get: return motion.enabled
	set(value): motion.enabled=value

func engines()->Array:
	return [relief.strata,canopy,motion]

var previous_rock:="limestone"
func toggle_red():
	var stone=relief.strata
	if stone.preset=="red":
		stone.set_preset(previous_rock)
	else:
		previous_rock=stone.preset
		stone.set_preset("red")
	configure_engine(0,"refresh")

func configure_engine(i:int,action:String):
	if not nature_available: return
	var reset_all=not nature_mode
	nature_mode=true
	var e=engines()[i]
	e.cycle(action)
	if action!="off": e.enabled=true
	if reset_all or i==0:
		_land_key=0
		_sea_key=0
	if reset_all or i<=1: _cover_key=0
	_dirty=true

func settings()->Array:
	return engines().map(func(e): return e.to_dict())

func restore_engines(state:Variant)->bool:
	if not state is Array or state.size()!=3: return false
	var layers=engines()
	for i in 3:
		if not layers[i].valid(state[i]): return false
	for i in 3: layers[i].from_dict(state[i])
	nature_mode=true
	_land_key=0
	_sea_key=0
	_cover_key=0
	_dirty=true
	return true

func switch_layer(key:int):
	if not nature_available: return
	var rebuild=not nature_mode or key==KEY_M
	nature_mode=true
	match key:
		KEY_M: ridges=not ridges
		KEY_V: gardens=not gardens
		KEY_J: wildlife=not wildlife
	if rebuild:
		_land_key=0
		_sea_key=0
		_cover_key=0
	_dirty=true

var nature_mode := false
var daylight := 0
var preview_mist:=false
var solar=preload("res://view/daylight.gd").new()
var heat := 0.0
var follow_bird:=false
var sky_focus:=0
@onready var air_groups:=[Node3D.new(),Node3D.new(),Node3D.new()]
@onready var sand_veil=preload("res://view/sand_veil.gd").new()
@onready var flock := Node3D.new()
var nature_paused:=false
var nature_available := false
var world: RefCounted
var relief: RefCounted
## Плоская карта: у неё берём картинки деревьев и те же случайные числа клеток.
var map_view: Node2D
var orbit := Orbit.new()
var walkers: Node
## Ветер карты (один на всё) и погода (ей ветер подчиняется).
var wind: RefCounted = Wind.new()
var weather: Node
var camera: Camera3D
## Свет привязан к экрану (ERETZ Hybrid Engine, design/HYBRID.md): солнце всегда
## светит слева сверху, как на картинках старых игр, и тени при повороте карты лежат в
## одну сторону. Выключено — солнце привязано к карте: тени поворачиваются с ней.
var sun_on_screen := false
var show_grid := false:
	set(value):
		show_grid = value
		if _land_mat != null:
			_land_mat.set_shader_parameter("grid", 1.0 if value else 0.0)

var _sun: DirectionalLight3D
## Откуда сейчас светит солнце (чтобы не переставлять его без нужды).
var _sun_from := Vector3.ZERO
## Для чего уже расставлена видимость дальних и ближних копий: [изометрия, расстояние].
var _reach_key := []
var ledge_plants=[]
var cliff_pieces:=0
var _land: Node3D
var _plants: Node3D
var _stones: Node3D
var _grass: Node3D
var _grass_mat: ShaderMaterial
var _stone_mat: ShaderMaterial
var _fauna: Node3D
var _fauna_mats := {}
## Места цветущих кустов — их запоминает расстановка растений, по ним селятся бабочки и пчёлы.
var _blooms := []
## Камни карты (список Stones.spots): на больших греются ящерицы.
var _stone_spots := []
## Газели и даманы: как они себя ведут, решает view/herds.gd; здесь их рисуют.
var _herds: RefCounted = Herds.new()
var _herds_world: RefCounted
## Вид зверя -> [узел, номера зверей в _herds.animals].
var _herd_nodes := {}
## Деревья и кусты открытой земли: звери их обходят. Vector3(x, y, радиус).
var _plant_spots := []
## Где сейчас люди на улицах (клетки): их замечают звери.
var _people_at := PackedVector2Array()
## Высоты земли картинкой: по ней шейдер живности ставит зверей на землю.
var _heights: ImageTexture
var _heights_scale := Vector2.ONE
var _heights_bias := Vector2.ZERO
var _town: Node3D
var _people: Node3D
var _blocks: Node3D
var _figures := []
var _blocks_key := 0
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _land_mat: ShaderMaterial
var _flora_mats := {}
var _water_mat: ShaderMaterial
## Море (view/sea.gd — время, профиль, качество; view/sea3d.gd — картинка).
var sea: RefCounted = Sea.new()
## Игра на паузе — рябь стоит.
var coast_paused89 := false
var sea_paused := false
var _sea: Node3D
## Горы из фотографий (ERETZ Mountain Engine): состояние и выключатель — view/mountain.gd,
## камень — view/mountain3d.gd. Работают на картах с климатом Аравы и Негева.
var mountains: RefCounted = Mountain.new()
## Единая среда гор и моря (view/env.gd): влага камня, время. Шагает вместе с морем.
var env: RefCounted = Env.new()
## Картинки гор на месте; нет библиотеки — рисуется прежний камень.
var mountains_ready := false
## Воздух сцены: по нему ложится дымка дали.
var _air: Environment
## Клубы пыли и лист марева гор (view/mountain3d.gd) и мир, для которого они собраны.
var _mt_dust: MeshInstance3D
var _mt_haze: MeshInstance3D
var _mt_world: RefCounted
## Сколько мест, где может подняться пыль.
const MT_DUST := 900
const MT_DUST_SIZE := 0.7
## Дымка дали: с какой доли расстояния до точки взгляда начинается и на сколько клеток тянется.
const MT_AIR_FROM := 1.15
const MT_AIR_REACH := 420.0
var water_reflection
var riparian
var _sea_field := {}
var fast_view := "--fast-view" in OS.get_cmdline_user_args()
var town_perf := "--quarter" in OS.get_cmdline_user_args() and not "--classic-render" in OS.get_cmdline_user_args()
var _sea_map: ImageTexture
var _sea_key := 0
var _sea_level := 0.0
const Surf80=preload("res://view/surf80.gd")
var surf80
func wave_height80(pos:Vector3)->float:
	if not is_instance_valid(surf80): return 0.
	return Surf80.height(Vector2(pos.x,pos.z),_sea_field,sea)
## Материалы моря: простое качество и полное.
var track_ship82 := false
var _sea_mats := {}
var _sea_low := false
var _noise_tex: ImageTexture
## Что не так с ресурсами моря (пусто — всё на месте); тогда рисуется прежняя вода.
var sea_problems := []
var _works: Node3D
var _works_key := 0
var _build_mat: ShaderMaterial
var _cover: ImageTexture
var _extra: ImageTexture
var _dirty := true
var _land_key := 0
var _cover_key := 0
var _plants_key := 0
## Что уже стоит: ключ постройки -> [узел, состояние].
var _standing := {}
var _meshes := {}
var _mark_key := []


func _ready() -> void:
	var options=OS.get_cmdline_user_args()
	if "--nature" in options and not ("--path-full" in options or "--path-dlss" in options or "--rt-gi" in options):
		rtx.enabled=false
		live.enabled=false
	camera = Camera3D.new()
	camera.fov = Orbit.FOV
	camera.near = 0.5
	camera.far = 900.0
	add_child(camera)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Look.SUN_COLOR
	_sun.light_energy = Look.SUN_ENERGY
	_sun.shadow_enabled = not fast_view
	_sun.shadow_blur = Look.SHADOW_BLUR
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if town_perf else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)
	add_child(flock)
	sand_veil.layers=2
	add_child(sand_veil)
	for group in air_groups: add_child(group)
	_sync_sun()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Look.SHADE_COLOR
	env.ambient_light_energy = Look.SHADE_ENERGY
	var sky := WorldEnvironment.new()
	sky.environment = env
	_air = env
	add_child(sky)
	_land = Node3D.new()
	add_child(_land)
	_plants = Node3D.new()
	add_child(_plants)
	_stones = Node3D.new()
	add_child(_stones)
	_grass = Node3D.new()
	add_child(_grass)
	_fauna = Node3D.new()
	add_child(_fauna)
	_town = Node3D.new()
	add_child(_town)
	_people = Node3D.new()
	add_child(_people)
	_blocks = Node3D.new()
	add_child(_blocks)
	_works = Node3D.new()
	add_child(_works)
	_sea = Node3D.new()
	add_child(_sea)
	_mark = MeshInstance3D.new()
	_mark.layers=2
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark_mat.no_depth_test = true
	add_child(_mark)

	var shader := Shader.new()
	shader.code = LAND_SHADER
	_land_mat = ShaderMaterial.new()
	_land_mat.shader = shader
	for file in ["sand", "grass", "karst", "crag", "ledge", "scree", "road", "grass_patchy", "sand_wet", "sand_tufts", "shallow", "shore"]:
		# Картинки набора «единый стиль» (land_*); нет такой — прежняя или соседняя.
		var art: Texture2D = null
		for path: String in [ART_GROUND + "land_" + file + ".png", ART_GROUND + file + ".png", ART_GROUND + file.get_slice("_", 0) + ".png", ART_GROUND + "water.png"]:
			if art == null:
				art = _art(path)
		_land_mat.set_shader_parameter(file, art)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 1020
	noise.frequency = 0.03
	noise.fractal_octaves = 3
	var noise_img := noise.get_seamless_image(256, 256)
	noise_img.generate_mipmaps()
	_noise_tex = ImageTexture.create_from_image(noise_img)
	_land_mat.set_shader_parameter("noise", _noise_tex)
	Sea3D.share_field(_land_mat, null, _noise_tex, Vector2.ONE, false)
	mountains_ready = Mountain3D.prepare_land(_land_mat)
	_land_mat.set_shader_parameter("level_h", RISE)
	for tone in [["sand_tone", Look.SAND_TONE], ["road_tone", Look.ROAD_TONE], ["rock_tone", Look.ROCK_TONE], ["ledge_tone", Look.LEDGE_TONE], ["grass_tone", Look.GRASS_TONE], ["soil_tone", Look.SOIL_TONE], ["water_tone", Look.WATER_CLEAR]]:
		_land_mat.set_shader_parameter(tone[0], Vector3(tone[1].r, tone[1].g, tone[1].b))
	_land_mat.set_shader_parameter("grid", 1.0 if show_grid else 0.0)
	Water3D.prepare(_land_mat, wind)
	_water_mat = Water3D.material(wind)
	Build3D.living_trees = true
	_build_mat = Build3D.material(Look.BUILD_TONE)


func _art(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func set_world(new_world: RefCounted) -> void:
	if world != null and world.changed.is_connected(_mark_dirty):
		world.changed.disconnect(_mark_dirty)
	world = new_world
	nature_available = world.map_name == "more_stend" and world.width in [64,76,87,96] and world.height==world.width and ("--nature" in OS.get_cmdline_user_args() or OS.get_cmdline_user_args().is_empty())
	nature_mode = nature_available
	world.changed.connect(_mark_dirty)
	_dirty = true
	_land_key = 0
	_cover_key = 0
	_plants_key = 0
	_blocks_key = 0
	_works_key = 0
	_sea_key = 0
	_herds_world = null
	for key in _standing:
		_standing[key][0].queue_free()
	_standing.clear()


func _mark_dirty() -> void:
	_dirty = true


## Навести взгляд на клетку карты (сразу, без плавного перехода — если snap).
func focus(cell: Vector2i, snap := false) -> void:
	relief.update(world)
	var g := Vector2(cell) + Vector2(0.5, 0.5)
	orbit.goal_target = Vector3(g.x, relief.height_at(g) * RISE, g.y)
	if snap:
		orbit.snap()


## Клетка, на которую смотрит середина экрана.
func seen_cell() -> Vector2i:
	return Vector2i(floori(orbit.goal_target.x), floori(orbit.goal_target.z))


## Точка земли под точкой экрана; Orbit.NO_HIT — мимо карты.
func ground_under(screen: Vector2) -> Vector3:
	var view := get_viewport().get_visible_rect().size
	var r := orbit.ray(screen, view)
	return Orbit.hit(relief, r[0], r[1], RISE, world.width, world.height)


## Клетка под точкой экрана; NO_CELL — мимо карты.
func pick(screen: Vector2) -> Vector2i:
	var p := ground_under(screen)
	if p == Orbit.NO_HIT:
		return NO_CELL
	return Vector2i(clampi(floori(p.x), 0, world.width - 1), clampi(floori(p.z), 0, world.height - 1))


func _process(delta: float) -> void:
	if not visible or world == null:
		return
	if not nature_mode and rtx.ready:
		for target in _flora_mats.values()+_fauna_mats.values(): target.set_shader_parameter("hw_ready",false)
	if _dirty:
		_dirty = false
		_sync()
	_sync_people()
	# Ветер шагает вместе с погодой (view/weather_view.gd); без неё — сам.
	if weather == null:
		wind.step(delta, 0.0, 0.0)
	var rain: float = weather.rain() if weather != null else 0.0
	Water3D.update(_land_mat, wind, rain)
	Water3D.update(_water_mat, wind, rain)
	var dt=0. if nature_paused else delta
	var dust_now:float=weather.dust() if weather!=null else 0.
	if nature_mode:
		solar.advance(dt,daylight)
		if is_instance_valid(riparian): riparian.step(dt,wind.dir()*wind.power,dust_now,gardens and _plants.visible,wildlife and _fauna.visible,fast_view and orbit.dist>30.)
		relief.strata.advance(dt,rain,heat)
		if gardens: canopy.advance(dt,wind.power,rain,heat)
		if wildlife: motion.advance(dt,wind.dir()*wind.power,rain,dust_now,heat)
	if nature_available: relief.strata.apply(_land_mat,nature_mode)
	if not nature_mode or (wildlife and _fauna.visible): _sync_herds(dt)
	rain_clock+=dt
	var moisture=clampf(rain*1.58,0.,1.) if nature_mode else 0.
	saturation=move_toward(saturation,moisture,dt*(.37 if moisture>saturation else .055))
	rock_wet=move_toward(rock_wet,moisture,dt*(.78 if moisture>rock_wet else .12))
	_land_mat.set_shader_parameter("rock_film",rock_wet)
	_land_mat.set_shader_parameter("trickle",rain_clock*.049)
	_land_mat.set_shader_parameter("wet_film",saturation)
	if _stone_mat: _stone_mat.set_shader_parameter("wet_film",rock_wet)
	if gravel_material: gravel_material.set_shader_parameter("wet_film",rock_wet)
	_sync_sea(0. if coast_paused89 else delta, rain)
	_sync_mountains(delta, rain)
	for species in _flora_mats:
		if not nature_mode or not nature_paused: wind.apply(_flora_mats[species])
		if nature_available: canopy.apply(_flora_mats[species],nature_mode)
	if _grass_mat != null:
		if not nature_mode or not nature_paused: wind.apply(_grass_mat)
		if nature_available: canopy.apply(_grass_mat,nature_mode)
	# Живность: сколько её видно, зависит от месяца и погоды; осенью клин летит обратно.
	var dust: float = weather.dust() if weather != null else 0.0
	for kind: int in _fauna_mats:
		if nature_available:
			motion.apply(_fauna_mats[kind],nature_mode)
			_fauna_mats[kind].set_shader_parameter("habitat",not nature_mode or ((ridges or kind not in [Fauna.HYRAX,Fauna.LIZARD]) and (gardens or kind not in [Fauna.BUTTERFLY,Fauna.BEE])))
		var density=motion.count_ratio(kind) if nature_mode else 1.
		_fauna_mats[kind].set_shader_parameter("share", minf(1.,density*Fauna.share(kind, world.month, rain, dust)))
	if _fauna_mats.has(Fauna.WEDGE):
		var back: bool = world.month >= 6
		_fauna_mats[Fauna.WEDGE].set_shader_parameter("heading", Vector2(0.0, 1.0 if back else -1.0))
		_fauna_mats[Fauna.WEDGE].set_shader_parameter("wedge_flip", -1.0 if back else 1.0)
	if nature_available:
		orbit.goal_dist=minf(orbit.goal_dist,Orbit.CITY_MAX)
	orbit.keep_inside(world.width, world.height)
	# Точка, на которую смотрим, лежит на земле — тогда поворот идёт вокруг неё.
	if follow_bird and sky_focus<0 and nature_mode and wildlife and is_instance_valid(riparian):
		var wader=riparian.life.birds[-1-sky_focus][0]
		orbit.goal_target=wader.position+Vector3.UP*.24
	elif follow_bird and sky_focus>0 and air_groups[sky_focus-1].visible and air_groups[sky_focus-1].get_child_count()>0:
		var group=air_groups[sky_focus-1]
		var center:=Vector3.ZERO
		var count:=0
		for bird in group.get_children():
			if not bird.visible: continue
			center+=bird.position
			count+=1
			if sky_focus==1: break
		orbit.goal_target=center/maxi(count,1)
		orbit.target=orbit.goal_target
	elif follow_bird and sky_focus==0 and flock.visible and flock.get_child_count()>0:
		var lead=flock.get_child(2 if motion.quality>0 else 0)
		orbit.goal_target=lead.position
		orbit.target=lead.position
	elif not track_ship82:
		orbit.goal_target.y = relief.height_at(Vector2(orbit.goal_target.x, orbit.goal_target.z)) * RISE+offset89
	orbit.step(delta)
	_sync_camera()
	if nature_mode and not _sea_field.is_empty() and _sea.visible:
		if not water_reflection:
			water_reflection=preload("res://view/water_reflection.gd").new()
			add_child(water_reflection)
		rtx.update(self)
		live.update(self,delta)
		# A steep, foam-covered sea loses its coherent planar reflection.
		var coherence88=(1.-smoothstep(1.24,1.76,sea.amp))*(1.-smoothstep(35.,46.,orbit.dist))
		if town_perf and coherence88>.001:
			# Зеркальный проход нужен у воды. На удалении используется
			# отражение неба из материала моря, как при общем плане.
			var shore89:float=Sea.at(_sea_field,Vector2(orbit.target.x,orbit.target.z))[0]
			var reach89:=clampf(orbit.span()*.71,2.,9.)
			coherence88*=smoothstep(-reach89-1.,-reach89+.6,shore89)*(1.-smoothstep(15.,23.,orbit.dist))
		var near_water=coherence88>.001
		if near_water: water_reflection.sync(camera,_sea_level+Sea3D.LIFT,sea.quality)
		else: water_reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		var water_mat=_sea_mats[_sea_low]
		water_mat.set_shader_parameter("rain_event",Vector2(rain_clock,rain))
		for target in [_land_mat,water_mat]:
			Rays.bind(target,_heights,_heights_scale,_heights_bias,sun_from(),trace_enabled)
			rtx.bind(target,sun_from(),trace_enabled)
			live.bind(target)
		for species in _flora_mats: rtx.bind(_flora_mats[species],sun_from(),trace_enabled)
		for kind in _fauna_mats: rtx.bind(_fauna_mats[kind],sun_from(),trace_enabled)
		water_mat.set_shader_parameter("reflection_view",water_reflection.get_texture())
		water_mat.set_shader_parameter("reflect_world",near_water)
		water_mat.set_shader_parameter("mirror87",coherence88 if near_water else 0.)
	elif water_reflection:
		if live.display: live.display.hide()
		water_reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_sync_sun()
	_sync_reach()


## Ставит камеру по виду orbit: с перспективой или без неё (изометрия).
func _sync_camera() -> void:
	if orbit.iso:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = orbit.span()
		camera.near = 0.5
		camera.far = orbit.depth() + 40.0
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = orbit.fov()
		if orbit.narrow > 0.0:
			# Переход к изометрии: камера далеко, обзор узкий — границы обзора по земле.
			camera.near = maxf(orbit.eye_dist() - orbit.reach() - 40.0, 0.5)
			camera.far = orbit.depth() + 40.0
		else:
			camera.near = 0.5
			camera.far = 900.0
	camera.transform = Transform3D(orbit.basis(), orbit.eye())
	_sun.directional_shadow_max_distance = minf(orbit.depth(),orbit.dist*1.8+3.) if town_perf and not orbit.level() else orbit.depth()


## Откуда светит солнце. Привязано к карте — всегда с одной стороны света; привязано
## к экрану — поворачивается вместе с камерой, и свет всегда слева сверху.
func sun_from() -> Vector3:
	var ray:Vector3=Look.SUN_FROM
	if nature_mode: ray=solar.sun
	return ray.rotated(Vector3.UP, orbit.yaw) if sun_on_screen else ray


func _sync_sun() -> void:
	var from := sun_from()
	if from.is_equal_approx(_sun_from):
		return
	_sun_from = from
	_sun.look_at_from_position(from * 100.0, Vector3.ZERO)
	# Листву и блики воды светит своя программа — ей солнце передаём отдельно.
	for species in _flora_mats:
		_flora_mats[species].set_shader_parameter("sun", from)
	for mat: ShaderMaterial in [_land_mat, _water_mat]:
		if mat != null:
			mat.set_shader_parameter("water_sun", from)


## Дальние и ближние копии. С перспективой движок сам меняет их по расстоянию до
## камеры. Без перспективы всё на экране одного размера, как на расстоянии orbit.dist,
## поэтому копия выбирается одна на весь кадр — по приближению.
func _sync_reach() -> void:
	var level: bool = orbit.level()
	var key := [level, snappedf(orbit.dist, 0.25) if level else 0.0]
	if key == _reach_key:
		return
	_reach_key = key
	for group: Node3D in [_plants, _stones, _grass, _fauna]:
		for node in group.get_children():
			if not node is GeometryInstance3D or node.is_queued_for_deletion():
				continue
			if not node.has_meta("reach"):
				node.set_meta("reach", Vector2(node.visibility_range_begin, node.visibility_range_end))
			var reach: Vector2 = node.get_meta("reach")
			if reach == Vector2.ZERO:
				continue
			if level:
				node.visibility_range_begin = 0.0
				node.visibility_range_end = 0.0
				node.visible = orbit.dist >= reach.x and (reach.y <= 0.0 or orbit.dist < reach.y)
			else:
				node.visibility_range_begin = reach.x
				node.visibility_range_end = reach.y
				node.visible = true


func flip_nature():
	if not nature_available: return
	nature_mode = not nature_mode
	_land_key = 0
	_cover_key = 0
	_plants_key = 0
	_sea_key = 0
	_dirty = true

signal cover_rebuilt

func _sync() -> void:
	var sand_flat=nature_mode and not ridges
	relief.coast_style=(2 if sand_flat else 1) if nature_mode else 0
	_plants.visible=not nature_mode or gardens
	_grass.visible=_plants.visible
	_stones.visible=not sand_flat
	_fauna.visible=not nature_available or (wildlife and nature_mode)
	_land_mat.set_shader_parameter("flat_coast",sand_flat)
	_land_mat.set_shader_parameter("garden",_plants.visible)
	_land_mat.set_shader_parameter("nature_lab",nature_mode)
	_air.background_color=Color("dbcfb9") if nature_mode else ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	relief.update(world)
	var mask := PackedByteArray()
	mask.resize(world.terrain.size())
	for i in world.terrain.size():
		mask[i] = 1 if world.terrain[i] == Terrain.ROCK else 0
	# Море: где оно, решает карта; поле моря считается заново, только когда берег изменился.
	var sea_cells := PackedByteArray()
	sea_cells.resize(world.terrain.size())
	for i in world.terrain.size():
		sea_cells[i] = 1 if world.terrain[i] == Terrain.SEA or (nature_mode and world.terrain[i]==Terrain.WATER) else 0
	var sea_key := hash([world.width, world.height, sea_cells, mask, sea.enabled])
	var sea_changed := sea_key != _sea_key
	if sea_changed:
		_sea_key = sea_key
		_prepare_sea()
	var land_key := hash([world.width, world.height, world.levels, mask, sea_key])
	if land_key != _land_key:
		_land_key = land_key
		_build_land()
	if sea_changed:
		_cover_key = 0
		_build_sea()
	var cover_key := hash([world.terrain, world.roads, world.occupied, world.houses.keys()])
	if cover_key != _cover_key:
		_cover_key = cover_key
		_build_cover()
		_build_plants()
		_build_stones()
		_build_grass()
		_build_fauna()
		cover_rebuilt.emit()
		rtx.refresh()
	_sync_town()
	_sync_works()
	var blocks_key := hash(world.roads)
	if blocks_key != _blocks_key:
		_blocks_key = blocks_key
		_sync_blocks()
	# Растения, камни и живность могли быть поставлены заново.
	_reach_key = []
	_sun_from = Vector3.ZERO


# --- Земля ---

func _build_land() -> void:
	riparian=null
	ledge_plants.clear()
	cliff_pieces=0
	for child in _land.get_children():
		child.queue_free()
	var w: int = world.width
	var h: int = world.height
	var nx := w * SUB + 1
	var ny := h * SUB + 1
	var high := PackedFloat32Array()
	high.resize(nx * ny)
	for j in ny:
		for i in nx:
			high[j * nx + i] = relief.height_at(Vector2(float(i) / SUB, float(j) / SUB)) * RISE
	# Под морем земля опущена — это дно; чем глубже, тем ниже (view/sea.gd). Берег и
	# скалы над водой не трогаются; правила и указатель по-прежнему знают уровень моря.
	if not _sea_field.is_empty():
		var shore: PackedFloat32Array = _sea_field["shore"]
		for j in ny:
			var cy := mini(j / SUB, h - 1)
			for i in nx:
				if shore[cy * w + mini(i / SUB, w - 1)] < -1.0:
					continue
				var at := j * nx + i
				var here: Array = Sea.at(_sea_field, Vector2(float(i) / SUB, float(j) / SUB))
				if here[0] > -0.5 and high[at] < _sea_level + 0.05:
					high[at] = minf(high[at], _sea_level - 0.002 * smoothstep(-0.5, 0.0, here[0])) - Sea.bed_drop(here[1])
	if nature_mode and w==96 and not _sea_field.is_empty():
		preload("res://view/riverbanks.gd").sculpt(_land,high,nx,SUB,_sea_field,_sea_level)
		gravel_material=null
		for rocks in _land.get_children():
			if not rocks.is_queued_for_deletion() and rocks is MultiMeshInstance3D and str(rocks.name).begins_with("RiverPebbles"):
				gravel_material=rocks.multimesh.mesh.material
		riparian=preload("res://view/riparian.gd").new()
		_land.add_child(riparian)
		riparian.setup(_sea_field,_sea_level,high,nx,SUB)
	# Нормали и затенение впадин: точка ниже соседей — темнее (щели, подножия стен).
	var normals := PackedVector3Array()
	normals.resize(nx * ny)
	var shade := PackedFloat32Array()
	shade.resize(nx * ny)
	var far := 3
	for j in ny:
		for i in nx:
			var at := j * nx + i
			var l := high[j * nx + maxi(i - 1, 0)]
			var r := high[j * nx + mini(i + 1, nx - 1)]
			var u := high[maxi(j - 1, 0) * nx + i]
			var d := high[mini(j + 1, ny - 1) * nx + i]
			normals[at] = Vector3((l - r) * SUB * 0.5, 1.0, (u - d) * SUB * 0.5).normalized()
			var around := (high[j * nx + maxi(i - far, 0)] + high[j * nx + mini(i + far, nx - 1)] + high[maxi(j - far, 0) * nx + i] + high[mini(j + far, ny - 1) * nx + i]) * 0.25
			shade[at] = clampf(1.0 - 1.1 * maxf(around - high[at], 0.0), 0.62, 1.0)
	var args_pit=OS.get_cmdline_user_args()
	var cut_pit=false
	for cy in range(0, h, CHUNK):
		for cx in range(0, w, CHUNK):
			var i0 := cx * SUB
			var j0 := cy * SUB
			var cols := mini(CHUNK, w - cx) * SUB
			var rows := mini(CHUNK, h - cy) * SUB
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var colors := PackedColorArray()
			var order := PackedInt32Array()
			for j in rows + 1:
				for i in cols + 1:
					var at := (j0 + j) * nx + i0 + i
					verts.append(Vector3(float(i0 + i) / SUB, high[at], float(j0 + j) / SUB))
					norms.append(normals[at])
					colors.append(Color(shade[at], 0, relief.apron(Vector2(i0+i,j0+j)/SUB)))
			for j in rows:
				for i in cols:
					# Проём под площадь (15,20), края скрыты каменной кладкой.
					if cut_pit and i0+i>=72 and i0+i<83 and j0+j>=97 and j0+j<108: continue
					var a := j * (cols + 1) + i
					var b := a + 1
					var c := a + cols + 2
					var d := a + cols + 1
					# Диагональ кладём вдоль гребня: так склоны ровнее.
					if absf(verts[a].y - verts[c].y) > absf(verts[b].y - verts[d].y):
						order.append_array([a, b, d, b, c, d])
					else:
						order.append_array([a, b, c, a, c, d])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = order
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = _land_mat
			node.set_meta("patch90",[i0,j0,cols,rows,mesh])
			_land.add_child(node)
	if nature_mode and not _sea_field.is_empty():
		var surround := MeshInstance3D.new()
		surround.mesh=Lab.geometry(high,SUB,_sea_level,false,ridges,world.width)
		surround.material_override=_land_mat
		surround.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_land.add_child(surround)
		if ridges:
			var clusters=preload("res://view/cliff_cluster.gd").new()
			var cliffs=MeshInstance3D.new()
			cliffs.name="CoastalCliffs"
			cliffs.mesh=clusters.build(world,relief,RISE)
			cliffs.material_override=_land_mat
			_land.add_child(cliffs)
			ledge_plants=clusters.pockets
			cliff_pieces=clusters.pieces
	else:
		_build_skirt(high, nx, ny)
	rtx.grid=high
	rtx.dims=Vector2i(nx,ny)
	rtx.refresh()
	var picture := Image.create_from_data(nx, ny, false, Image.FORMAT_RF, high.to_byte_array())
	picture.convert(Image.FORMAT_RH)
	_heights = ImageTexture.create_from_image(picture)
	_heights_scale = Vector2(float(SUB) / nx, float(SUB) / ny)
	_heights_bias = Vector2(0.5 / nx, 0.5 / ny)
	_fauna_ground()
	_land_mat.set_shader_parameter("map_size", Vector2(w, h))


# --- Море ---

## Поле моря карты и уровень воды. Моря на карте нет, оно выключено или ресурсы набора
## не на месте — поле пустое: земля рисует прежнюю воду (sea_problems говорит почему).
func _prepare_sea() -> void:
	_sea_field = {}
	sea_problems = []
	var fld: Dictionary = Sea.field(world,nature_mode and not ridges,nature_mode and world.width==96) if sea.enabled else {"cells": 0}
	if fld["cells"] > 0:
		var assets: Dictionary = SeaAssets.load_set()
		if not assets["ok"]:
			sea_problems = assets["problems"]
			push_warning("Море: ресурсы набора не в порядке, рисуется прежняя вода: %s" % ", ".join(sea_problems))
		else:
			_sea_field = fld
	if _sea_field.is_empty():
		Sea3D.share_field(_land_mat, null, _noise_tex, Vector2.ONE, false)
		return
	# Уровень моря — высота земли в клетках моря (срединная: гавань и края не мешают).
	var w: int = world.width
	var heights := []
	var step := maxi(1, int(fld["cells"]) / 400)
	var seen := 0
	for i in world.terrain.size():
		if world.terrain[i] == Terrain.SEA:
			if seen % step == 0:
				heights.append(relief.height_at(Vector2(i % w + 0.5, i / w + 0.5)) * RISE)
			seen += 1
	heights.sort()
	_sea_level = heights[heights.size() / 2]
	_land_mat.set_shader_parameter("mirror_line",_sea_level+Sea3D.LIFT)
	_sea_map = ImageTexture.create_from_image(fld["image"])
	Sea3D.share_field(_land_mat, _sea_map, _noise_tex, Vector2(world.width, world.height), true)


## Сетка моря: куски по CHUNK клеток, материал — по качеству.
func _build_sea() -> void:
	surf80=null
	for child in _sea.get_children():
		child.queue_free()
	if _sea_field.is_empty():
		return
	var assets: Dictionary = SeaAssets.load_set()
	for low: bool in [false, true]:
		if not _sea_mats.has(low):
			_sea_mats[low] = Sea3D.material(low)
			if not low:
				Sea3D.prepare(_sea_mats[low], assets, low)
		Sea3D.share_field(_sea_mats[low], _sea_map, _noise_tex, Vector2(world.width, world.height), true)
	_sea_low = sea.quality == 0
	if _sea_low:
		Sea3D.prepare(_sea_mats[true], assets, true)
	if nature_mode and world.width==96:
		surf80=Surf80.new()
		_sea.add_child(surf80)
		surf80.setup(world,_sea_level)
	var surfaces=Sea3D.build(_sea_field, _sea_level, CHUNK)
	for mat in _sea_mats.values(): mat.set_shader_parameter("nature_lab",nature_mode)
	if nature_mode:
		surfaces.append(Lab.geometry(PackedFloat32Array(),SUB,_sea_level+Sea3D.LIFT,true,true,world.width))
	for mesh: ArrayMesh in surfaces:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _sea_mats[_sea_low]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers=2
		_sea.add_child(node)


## Каждый кадр: время моря идёт (на паузе стоит), профиль — по ветру, солнце — по погоде.
func _sync_sea(delta: float, rain: float) -> void:
	var dust: float = weather.dust() if weather != null else 0.0
	sea.coupled81=nature_mode and world!=null and world.width==96
	sea.advance(0.0 if sea_paused else delta, wind.power, 1.0 - clampf(maxf(rain, dust * 0.7), 0.0, 1.0), wind.angle)
	Sea3D.share_time(_land_mat, sea)
	if is_instance_valid(surf80): surf80.sync(sea)
	if _sea_field.is_empty():
		return
	var low: bool = sea.quality == 0
	if low != _sea_low:
		# Качество сменили: другой материал, время моря то же.
		_sea_low = low
		if low:
			Sea3D.prepare(_sea_mats[true], SeaAssets.load_set(), true)
		for node in _sea.get_children():
			if node is MeshInstance3D:
				node.material_override = _sea_mats[low]
	Sea3D.update(_sea_mats[low], sea, sun_from())
	if nature_mode:
		var mat:ShaderMaterial=_sea_mats[low]
		mat.set_shader_parameter("bay_horizon",solar.horizon(rain,dust,heat))
		mat.set_shader_parameter("bay_light",solar.sea)
		mat.set_shader_parameter("bay_glimmer",solar.shimmer*(1.-clampf(maxf(rain,dust)*1.8,0.,1.)))


## Горы из фотографий показаны на этой карте: есть картинки, включены и климат подходит.
func mountains_shown() -> bool:
	return mountains_ready and mountains.enabled and world != null and Mountain.fits(world.climate)


## Горы на кадр: среда шагает (на паузе стоит), камень темнеет от дождя и сохнет.
func _sync_mountains(delta: float, rain: float) -> void:
	var dust: float = weather.dust() if weather != null else 0.0
	if weather!=null:
		sand_veil.sync(weather.storm,wind,Vector2(world.width,world.height),dust,_sea_map)
	else: sand_veil.visible=false
	var pace := 0.0 if sea_paused else delta
	env.step(pace, wind, rain, dust)
	_air.ambient_light_color=solar.ambient if nature_mode else Look.SHADE_COLOR
	_air.ambient_light_energy=solar.bounce if nature_mode else Look.SHADE_ENERGY
	if nature_available:
		var tone=solar.tint if nature_mode else Color.WHITE
		var rgb=Vector3(tone.r,tone.g,tone.b)
		for mat in _flora_mats.values(): mat.set_shader_parameter("sky_tint",rgb)
		for mat in _fauna_mats.values(): mat.set_shader_parameter("sky_tint",rgb)
		if _grass_mat: _grass_mat.set_shader_parameter("sky_tint",rgb)
		motion.sky_tint=tone
	if weather!=null and nature_available:
		weather.miniature=nature_mode and weather.solid_water
	heat=move_toward(heat,1. if nature_mode and weather!=null and weather.force=="heat" else 0.,delta*.78)
	if nature_mode:
		_land_mat.set_shader_parameter("weather_mix",Vector3(rain,dust,heat))
	_sun.light_color=solar.lamp if nature_mode else Look.SUN_COLOR
	_sun.light_energy=Look.SUN_ENERGY*(solar.energy if nature_mode else 1.)
	if nature_mode:
		_sun.light_energy*=1.-rain*.32-dust*.19+heat*.018
		_sun.light_color=_sun.light_color.lerp(Color("d6e7ed"),rain*.65).lerp(Color("ffe2b9"),dust*.64)
	if nature_mode and wildlife:
		motion.sky(air_groups,world.month,rain,dust,orbit.eye(),maxi(0,sky_focus) if follow_bird else 0)
	else:
		for group in air_groups: group.visible=false
	flock.visible=nature_mode and wildlife and not orbit.iso and maxf(rain,dust)<.55
	if flock.visible:
		motion.fly(flock,_sea_level)
	var shown := mountains_shown()
	Mountain3D.update_land(_land_mat, env, mountains, shown)
	env.apply(_land_mat, shown and mountains.on("clouds"), true)
	# Под дождём и в пыльную бурю небо затянуто сплошь, свет уже приглушён погодой игры
	# (view/weather_view.gd) — отдельные тени облаков на это время тают.
	var cloudy: float = 1.0 - clampf(maxf(rain, dust) * 1.5, 0.0, 1.0) if shown and mountains.on("clouds") else 0.0
	_land_mat.set_shader_parameter("env_cloud_on", cloudy * (1.-heat))
	# Та же тень — деревьям, камням, траве и постройкам: под облаком темнеет всё разом.
	env.share_clouds(cloudy * (1.-heat))
	# Дымка дали: воздух сцены бледнеет вдаль, к цвету неба у горизонта. В классике
	# (вид без перспективы) дали нет — нет и дымки.
	var mist:float=1.-smoothstep(.0,.16,minf(solar.progress,1.-solar.progress)) if nature_mode and preview_mist else 0.
	var hazy: bool = shown and mountains.on("air") and not orbit.iso and (not nature_mode or mist>.01 or maxf(rain,maxf(dust,heat))>.02)
	_air.fog_enabled = hazy
	if hazy:
		_air.fog_mode = Environment.FOG_MODE_DEPTH
		_air.fog_light_color = env.horizon_color()
		_air.fog_density = clampf(env.haze + 0.6 * maxf(env.dust, env.lifted), 0.0, 1.0) * 0.85
		_air.fog_depth_begin = orbit.dist * MT_AIR_FROM
		_air.fog_depth_end = orbit.dist * MT_AIR_FROM + MT_AIR_REACH
		_air.fog_depth_curve = 1.0
		if nature_mode:
			_air.fog_light_color=solar.horizon(rain,dust,heat)
			_air.background_color=_air.fog_light_color
			_air.fog_density=1.0
			_air.fog_depth_begin=orbit.dist*(1.04-.36*mist)
			_air.fog_depth_end=orbit.dist+lerpf(91.,22.,maxf(mist*.65,maxf(heat*.57,maxf(dust,rain*.64))))
			_air.fog_depth_curve=1.22
		_air.fog_sky_affect = 0.0
		_air.fog_aerial_perspective = 0.0
	if _mt_world != world or _mt_dust == null:
		_build_mountain_air()
	var dusty: float = clampf(maxf(env.lifted, env.dust), 0.0, 1.0) * (1.0 - env.wetness) * (1.0 - clampf(rain * 3.0, 0.0, 1.0)) if shown and mountains.on("dust") else 0.0
	# Клетка игры меньше метра лаборатории: клубы здесь мельче.
	Mountain3D.sync_dust(_mt_dust, env, wind, dusty, MT_DUST_SIZE)
	Mountain3D.sync_haze(_mt_haze, env, env.heat if shown and mountains.on("haze") else 0.0,
		_sea_level if not _sea_field.is_empty() else -1000.0, orbit.dist, 6.0)


## Пыль и марево гор для этой карты: пыль поднимается с открытого песка и равнины.
func _build_mountain_air() -> void:
	_mt_world = world
	if _mt_dust != null:
		_mt_dust.queue_free()
	if _mt_haze == null:
		_mt_haze = Mountain3D.haze_sheet()
		add_child(_mt_haze)
	var rng := RandomNumberGenerator.new()
	rng.seed = world.width * 7919 + world.height
	var points := PackedVector3Array()
	var tries := 0
	while points.size() < MT_DUST and tries < MT_DUST * 20:
		tries += 1
		var c := Vector2i(rng.randi_range(0, world.width - 1), rng.randi_range(0, world.height - 1))
		var t: int = world.terrain[c.y * world.width + c.x]
		if (t != Terrain.PLAIN and t != Terrain.SAND) or world.building_at(c) >= 0:
			continue
		var at := Vector2(c.x + rng.randf(), c.y + rng.randf())
		points.append(Vector3(at.x, relief.height_at(at) * RISE, at.y))
	_mt_dust = Mountain3D.dust_cloud(points, rng.seed + 1, AABB(Vector3(-20, -10, -20), Vector3(world.width + 40, 80, world.height + 40)))
	add_child(_mt_dust)


## Срез земли по краям карты — карта выглядит как макет на столе.
func _build_skirt(high: PackedFloat32Array, nx: int, ny: int) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	var edges := []
	for i in nx - 1:
		edges.append([Vector2i(i, 0), Vector2i(i + 1, 0), Vector3(0, 0, -1)])
		edges.append([Vector2i(i, ny - 1), Vector2i(i + 1, ny - 1), Vector3(0, 0, 1)])
	for j in ny - 1:
		edges.append([Vector2i(0, j), Vector2i(0, j + 1), Vector3(-1, 0, 0)])
		edges.append([Vector2i(nx - 1, j), Vector2i(nx - 1, j + 1), Vector3(1, 0, 0)])
	for e: Array in edges:
		var at := verts.size()
		for p: Vector2i in [e[0], e[1]]:
			var y := high[p.y * nx + p.x]
			verts.append(Vector3(float(p.x) / SUB, y, float(p.y) / SUB))
			verts.append(Vector3(float(p.x) / SUB, -SKIRT, float(p.y) / SUB))
			colors.append(Color(0.52, 0.42, 0.31))
			colors.append(Color(0.30, 0.24, 0.19))
			norms.append(e[2])
			norms.append(e[2])
		order.append_array([at, at + 1, at + 2, at + 2, at + 1, at + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _build_mat

	_land.add_child(node)


## Есть ли в двух шагах от клетки земля другого уровня — уступ холма.
func _near_step(c: Vector2i) -> bool:
	var lv: int = world.level_at(c)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var n := c + Vector2i(dx, dy)
			if world.in_bounds(n) and world.level_at(n) != lv:
				return true
	return false


## Две картинки «что где лежит», по точке на клетку: шейдер земли сам сглаживает
## границы. cover: трава, камень, лес, вода. extra: дорога, склон холма (там камень —
## природный уступ), пучки сухой травы, двор под постройкой.
func _build_cover() -> void:
	var w: int = world.width
	var h: int = world.height
	var cover := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var extra := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			var t: int = world.terrain[y * w + x]
			cover.set_pixel(x, y, Color(
				1.0 if t == Terrain.FERTILE or t == Terrain.PASTURE else 0.0,
				1.0 if t == Terrain.ROCK and (not nature_mode or ridges) else 0.0,
				1.0 if t == Terrain.FOREST else 0.0,
				# Сухое русло — полоса влажного тёмного песка (вода тут бывает после дождей).
				# Море нового вида рисует своя сетка (view/sea3d.gd) — здесь оно не вода.
				1.0 if (t == Terrain.WATER and (not nature_mode or _sea_field.is_empty())) or (t == Terrain.SEA and _sea_field.is_empty()) else (0.27 if t == Terrain.WADI and not world.has_road(c) else 0.0)))
			var tuft: float = map_view._tuft(x, y) if t == Terrain.PLAIN else 0.0
			var yard: bool = world.building_at(c) != 0 or world.has_house(c)
			# Уступ — только там, где рядом и правда перепад уровней; гора в низине у холма
			# остаётся горой.
			var slope: float = relief.hill_at(Vector2(x + 0.5, y + 0.5))
			if slope > 0.0 and t == Terrain.ROCK and not _near_step(c):
				slope = 0.0
			extra.set_pixel(x, y, Color(
				1.0 if world.has_road(c) else 0.0,
				slope,
				tuft, 1.0 if yard else 0.0))
	if _cover == null or _cover.get_width() != w or _cover.get_height() != h:
		_cover = ImageTexture.create_from_image(cover)
		_extra = ImageTexture.create_from_image(extra)
		_land_mat.set_shader_parameter("cover", _cover)
		_land_mat.set_shader_parameter("extra", _extra)
	else:
		_cover.update(cover)
		_extra.update(extra)


# --- Деревья и кусты ---

## Деревья и кусты выращивает view/flora.gd; здесь решается, на какой клетке что
## стоит (по правилам Flora.grows), какого роста и куда повёрнуто. Растения одной
## породы и формы рисуются видеокартой разом.
func _build_plants() -> void:
	for child in _plants.get_children():
		child.queue_free()
	var w: int = world.width
	var h: int = world.height
	# Где рядом вода: родник, открытая вода или водная постройка в двух клетках.
	var wet := PackedByteArray()
	wet.resize(w * h)
	var dry_land: bool = world.climate == "negev" or world.climate == "aravah"
	for i in w * h:
		var t: int = world.terrain[i]
		if t == Terrain.SEA and dry_land:
			for dy in range(-COAST_REACH, COAST_REACH + 1):
				for dx in range(-COAST_REACH, COAST_REACH + 1):
					var n := Vector2i(i % w + dx, i / w + dy)
					if world.in_bounds(n) and world.terrain[n.y * w + n.x] == Terrain.FOREST:
						wet[n.y * w + n.x] = 1
		if t != Terrain.SPRING and t != Terrain.WATER:
			continue
		for dy in range(-WET_REACH, WET_REACH + 1):
			for dx in range(-WET_REACH, WET_REACH + 1):
				var n := Vector2i(i % w + dx, i / w + dy)
				if world.in_bounds(n):
					wet[n.y * w + n.x] = 1
	var chunk89:=8 if town_perf else PLANT_CHUNK
	var lists := {}
	_blooms.clear()
	_plant_spots.clear()
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			var t: int = world.terrain[y * w + x]
			if (t != Terrain.FOREST and t != Terrain.PLAIN) or world.has_road(c) or world.has_house(c) or world.building_at(c) != 0:
				continue
			var pick: int = map_view._cell_hash(c)
			var edge := false
			if t == Terrain.FOREST:
				for side: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					var n: Vector2i = c + side
					if world.in_bounds(n) and world.terrain_at(n) != Terrain.FOREST:
						edge = true
			var tuft: float = map_view._tuft(x, y) if t == Terrain.PLAIN else 0.0
			var kinds: Array = Flora.grows(world.climate, t, wet[y * w + x] == 1, edge, map_view._soft(c, 9.0, 5), tuft, pick)
			if nature_mode: kinds=[] if y<4 else canopy.plant(x,y,t,pick,kinds)
			if nature_mode and "--quarter" in OS.get_cmdline_user_args(): kinds=preload("res://view/quayside.gd").species(x,y,kinds)
			for k in kinds.size():
				var species: String = kinds[k]
				var roll := pick >> (4 + k * 6)
				var spot := Vector2(x + 0.5 + ((roll >> 3) % 13 - 6) / 26.0, y + 0.5 + ((roll >> 7) % 13 - 6) / 26.0)
				if k > 0:
					spot += Vector2(0.34, 0.30) * (1.0 if roll % 2 == 0 else -1.0)
				var tall: float = ((1.02 if Flora.is_bush(species) else 1.13) if nature_mode else 1.0) * Flora.tall(species, roll) * (0.82 if edge and not Flora.is_bush(species) else 1.0)
				if nature_mode: tall*=canopy.size_factor(spot)
				if species in Fauna.BLOOMING:
					_blooms.append(spot)
				if t == Terrain.PLAIN:
					_plant_spots.append(Vector3(spot.x, spot.y, 0.26 if Flora.is_bush(species) else 0.20))
				var v := 0.90 + ((roll >> 11) % 21) / 100.0
				var tint := Color(v * (0.95 + ((roll >> 15) % 11) / 100.0), v, v * (0.88 + ((roll >> 18) % 17) / 100.0))
				var key := [species, roll % Flora.SHAPES, x / chunk89, y / chunk89]
				if not lists.has(key):
					lists[key] = []
				var at := Vector3(spot.x, relief.height_at(spot) * RISE, spot.y)
				lists[key].append([Transform3D(Basis(Vector3.UP, ((roll >> 2) % 64) / 64.0 * TAU).scaled(Vector3.ONE * tall), at), tint])
	if nature_mode and ridges:
		for peak:Vector3 in ledge_plants:
			var seed_id=hash(peak)
			var species="sage" if seed_id%3==0 else "burnet"
			var key=[species,seed_id%Flora.SHAPES,int(peak.x)/chunk89,int(peak.z)/chunk89,1]
			if not lists.has(key): lists[key]=[]
			var scale=lerpf(.32,.62,(seed_id%91)/90.)*canopy.coverage()
			lists[key].append([Transform3D(Basis(Vector3.UP,float(seed_id%300)*.1).scaled(Vector3.ONE*scale),peak-Vector3.UP*.061),Color(.90,1.,.92)])
	for key: Array in lists:
		var items: Array = lists[key]
		var species: String = key[0]
		if not _flora_mats.has(species):
			_flora_mats[species] = Flora.material(species, wind)
		_flora_mats[species].set_shader_parameter("miniature",nature_mode)
		# Вблизи — полная модель дерева, издали — её облегчённая копия.
		var botany=preload("res://view/botany.gd").new()
		var use_canopy=nature_mode and species in ["palm","acacia","tamarisk","sage","burnet","broom","oleander"]
		var full: ArrayMesh = botany.plant(Flora,species,key[1],false) if use_canopy else Flora.tree(species,key[1])
		var light: ArrayMesh = botany.plant(Flora,species,key[1],true) if use_canopy else Flora.tree(species,key[1],true)
		for far: bool in ([false, true] if light != full else [false]):
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = true
			multi.mesh = light if far else full
			multi.instance_count = items.size()
			for i in items.size():
				multi.set_instance_transform(i, items[i][0])
				multi.set_instance_color(i, items[i][1])
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			node.set_meta("flora", [species, key[1]])
			node.set_meta("far", far)
			var limit89:= (10. if Flora.is_bush(species) else 16.) if town_perf else PLANT_FAR
			if far:
				node.visibility_range_begin = limit89
			elif light != full:
				node.visibility_range_end = limit89
			node.material_override = _flora_mats[species]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.extra_cull_margin = (.37 if town_perf else 4.0)
			_plants.add_child(node)


# --- Камни ---

## Пустынные камни (view/stones.gd): где какой лежит, решает Stones.spots; здесь они
## ставятся на землю. Камни одной формы в одном куске карты рисуются разом.
func _build_stones() -> void:
	for child in _stones.get_children():
		child.queue_free()
	if _stone_mat == null:
		_stone_mat = Stones.material()
	var lists := {}
	_stone_spots = []
	_stone_mat.set_shader_parameter("miniature",nature_mode)
	for spot: Array in Stones.spots(world):
		var at: Vector2 = spot[3]
		if nature_mode and relief.apron(at)>.38: continue
		# Leave the sculpted bank to the sorted river gravel.
		if nature_mode and world.width==96 and (at.x>60. and at.y<25. or at.distance_to(Vector2(12.5,9.5))<5.) and Sea.at(_sea_field,at)[0]>-.54-spot[4]*.38: continue
		if nature_mode and spot[4]>=.40 and hash(at)%100<38: continue
		if nature_mode and spot[4]<.40:
			var cluster=sin(at.x*.86+sin(at.y))+cos(at.y*1.38-at.x*.31)
			if hash(at)%100 < 94.-cluster*11.: continue
		_stone_spots.append(spot)
		var key := [spot[0], spot[1], int(at.x) / STONE_CHUNK, int(at.y) / STONE_CHUNK]
		if not lists.has(key):
			lists[key] = []
		lists[key].append(spot)
	for key: Array in lists:
		var items: Array = lists[key]
		var spec: Dictionary = Stones.SHAPES[key[0]]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = Stones.mesh(key[0], key[1])
		multi.instance_count = items.size()
		for i in items.size():
			var spot: Array = items[i]
			var at: Vector2 = spot[3]
			var size: float = spot[4]*(.875 if nature_mode else 1.)
			var roll := hash(at)
			var v := 0.90 + (roll % 17) / 100.0
			var basis=Basis(Vector3.UP,spot[5])
			var sink=.01
			if nature_mode:
				var u=Vector2(.105,0.)
				var vstep=Vector2(0.,.105)
				var normal=Vector3(relief.height_at(at-u)-relief.height_at(at+u),.21/RISE,relief.height_at(at-vstep)-relief.height_at(at+vstep)).normalized()
				basis=Basis(Quaternion(Vector3.UP,normal))*basis
				sink+=minf(.052,size*.064)
			multi.set_instance_transform(i,Transform3D(basis.scaled(Vector3.ONE*size),Vector3(at.x,relief.height_at(at)*RISE-sink,at.y)))
			multi.set_instance_color(i, Color(v, v * (0.97 + ((roll >> 5) % 7) / 100.0), v * (0.94 + ((roll >> 9) % 9) / 100.0)))
			# Вторая запись — сколько раз картинка повторяется на камне: чем он крупнее, тем чаще.
			multi.set_instance_custom_data(i, Color(float(spot[2]), 1.4 + size * 2.0, 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _stone_mat
		node.set_meta("stones", key[0])
		node.set_meta("variant", key[1])
		node.visibility_range_end = spec["far"]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 1.0
		_stones.add_child(node)


# --- Трава ---

## Живая трава (view/grass.gd): пучки травинок на зелёной земле, кусками карты. Где
## растёт — Grass.spots; качает её ветер карты.
func _build_grass() -> void:
	for child in _grass.get_children():
		child.queue_free()
	if _grass_mat == null:
		_grass_mat = Grass.material(wind)
	var lists := {}
	_grass_mat.set_shader_parameter("miniature",nature_mode)
	var tufts=Grass.spots(world)
	if nature_mode:
		canopy.margins(world,tufts,Grass.VARIANTS)
		if "--quarter" in OS.get_cmdline_user_args(): preload("res://view/quayside.gd").turf(world,tufts,Grass.VARIANTS)
		_land_mat.set_shader_parameter("roots",canopy.roots(world,tufts))
	for spot: Array in tufts:
		var at: Vector2 = spot[0]
		var key := [spot[3], int(at.x) / Grass.CHUNK, int(at.y) / Grass.CHUNK]
		if not lists.has(key):
			lists[key] = []
		lists[key].append(spot)
	for key: Array in lists:
		var items: Array = lists[key]
		# Два вида куска: вблизи — полные пучки, издали — облегчённые и через один.
		for far: bool in [false, true]:
			var step := 2 if far else 1
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = true
			multi.use_custom_data = true
			multi.mesh = preload("res://view/meadow.gd").mesh(key[0],far) if nature_mode else Grass.mesh(key[0],far)
			multi.instance_count = (items.size() + step - 1) / step
			for i in multi.instance_count:
				var spot: Array = items[i * step]
				var at: Vector2 = spot[0]
				var span:=lerpf(.66,1.07,spot[1]) if nature_mode else 1.
				var tall := lerpf(.062,.193,spot[1]) if nature_mode else Grass.height(spot[1])
				var roll := hash(at)
				var v := 0.88 + (roll % 25) / 100.0
				multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, spot[2]).scaled(Vector3(span, tall, span)), Vector3(at.x, relief.height_at(at) * RISE - 0.005, at.y)))
				# Пучки чуть разного тона: одни желтее, другие темнее — луг не ровный ковёр.
				multi.set_instance_color(i, Color(v * (0.94 + ((roll >> 5) % 16) / 100.0), v, v * (0.90 + ((roll >> 9) % 14) / 100.0)))
				multi.set_instance_custom_data(i, Color(spot[4], ((roll >> 13) % 100) / 99.0, tall, canopy.humidity(at) if nature_mode else 0.0))
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			node.material_override = _grass_mat
			node.set_meta("grass_variant",key[0])
			node.set_meta("far",far)
			node.visibility_range_begin = Grass.NEAR if far else 0.0
			node.visibility_range_end = Grass.FAR if far else Grass.NEAR
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin = 1.0
			_grass.add_child(node)


# --- Живность ---

## Птицы, насекомые и звери (view/fauna.gd): кто где живёт, решает Fauna.spots; здесь они
## ставятся над землёй. Летают сами — путь считает шейдер. Птицы — одним куском на
## вид, насекомые — кусками карты: издали их не видно и рисовать не нужно.
func _build_fauna() -> void:
	for child in _fauna.get_children():
		child.queue_free()
	var lists := {}
	var spots: Array = Fauna.spots(world, _blooms, _stone_spots)
	if nature_mode:
		for i in 6:
			var perch=Vector2(12.5,9.5)+Vector2.from_angle(i*TAU/6.+.35)*3.9
			spots.append(Fauna._insect(Fauna.DRAGONFLY,perch,hash(perch)))
	for spot: Array in spots:
		var kind: int = spot[0]
		if nature_mode and kind in [Fauna.SOAR,Fauna.FLOCK,Fauna.WEDGE]: continue
		if kind == Fauna.HYRAX or kind == Fauna.GAZELLE:
			# Этих ведёт игра (view/herds.gd): им — свои куски, см. _build_herds.
			continue
		var at: Vector2 = spot[1]
		var far: float = Fauna.KINDS[kind]["far"]
		var key := [kind, int(at.x) / FAUNA_CHUNK if far > 0.0 else 0, int(at.y) / FAUNA_CHUNK if far > 0.0 else 0]
		if not lists.has(key):
			lists[key] = []
		lists[key].append(spot)
	var lead := Vector3(world.width * 0.5, relief.height_at(Vector2(world.width * 0.5, world.height * 0.5)) * RISE + 9.0, world.height * 0.5)
	var span: float = maxf(world.width, world.height) * Fauna.WEDGE_SPAN
	for key: Array in lists:
		var kind: int = key[0]
		var spec: Dictionary = Fauna.KINDS[kind]
		if not _fauna_mats.has(kind):
			_fauna_mats[kind] = Fauna.material(kind)
		_fauna_mats[kind].set_shader_parameter("close_guard",nature_mode and kind in [Fauna.SOAR,Fauna.WEDGE,Fauna.FLOCK])
		_fauna_mats[kind].set_shader_parameter("span", span)
		_fauna_mats[kind].set_shader_parameter("wedge_lead", lead)
		var items: Array = lists[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = Fauna.mesh(kind)
		multi.instance_count = items.size()
		for i in items.size():
			var spot: Array = items[i]
			var at: Vector2 = spot[1]
			var ground: float = relief.height_at(at) * RISE if kind != Fauna.WEDGE else lead.y - 9.0
			multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(spec["size"])), Vector3(at.x, ground + float(spot[2]), at.y)))
			multi.set_instance_custom_data(i, spot[3])
			multi.set_instance_color(i, spot[4])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _fauna_mats[kind]
		node.set_meta("fauna", kind)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if float(spec["far"]) > 0.0:
			node.visibility_range_end = spec["far"]
			node.extra_cull_margin = 4.0
		else:
			# Птицы улетают далеко от своего места: кусок считается видимым над всей картой.
			node.custom_aabb = AABB(Vector3(-span, -10.0, -span), Vector3(world.width + span * 2.0, 60.0, world.height + span * 2.0))
		_fauna.add_child(node)
	_build_herds(spots)
	_fauna_ground()


## Газели и даманы. Новая карта — звери расселяются заново (Fauna.spots); на прежней
## карте что-то построили — стада остаются, где были, а потревоженные уходят.
func _build_herds(spots: Array) -> void:
	var blocks: Array = _plant_spots.duplicate()
	for stone: Array in _stone_spots:
		if Stones.SHAPES[stone[0]]["name"] in Fauna.LIZARD_STONES:
			blocks.append(Vector3(stone[3].x, stone[3].y, float(stone[4]) * 0.42))
	if _herds_world != world:
		_herds_world = world
		_herds.setup(world, spots, blocks)
	else:
		_herds.resync(world, blocks)
	_herd_nodes.clear()
	var lists := {}
	for i in _herds.animals.size():
		var kind: int = _herds.animals[i]["kind"]
		if not lists.has(kind):
			lists[kind] = []
		lists[kind].append(i)
	for kind: int in lists:
		var spec: Dictionary = Fauna.KINDS[kind]
		if not _fauna_mats.has(kind):
			_fauna_mats[kind] = Fauna.material(kind)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = Fauna.mesh(kind)
		multi.instance_count = lists[kind].size()
		for k in lists[kind].size():
			multi.set_instance_color(k, _herds.animals[lists[kind][k]]["tint"])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _fauna_mats[kind]
		node.set_meta("fauna", kind)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Стадо может убежать далеко: кусок считается видимым над всей картой.
		node.custom_aabb = AABB(Vector3(-2.0, -10.0, -2.0), Vector3(world.width + 4.0, 60.0, world.height + 4.0))
		_fauna.add_child(node)
		_herd_nodes[kind] = [node, lists[kind]]
	_sync_herds(0.0)


## Шаг поведения зверей и их места на карте. Высоту земли и наклон по склону
## добавляет шейдер живности.
func _sync_herds(delta: float) -> void:
	if _herd_nodes.is_empty():
		return
	var rain: float = weather.rain() if weather != null else 0.0
	var dust: float = weather.dust() if weather != null else 0.0
	for kind: int in _herd_nodes:
		_herds.sheltered[kind] = Fauna.share(kind, world.month, rain, dust) <= 0.0
	if delta > 0.0:
		if nature_mode:
			_herds.forage_bias=.32 if motion.preset=="forage" else (-.29 if motion.preset=="active" else 0.)
			motion.tick_herds(_herds,_people_at)
		else:
			_herds.forage_bias=0.
			_herds.step(delta, _people_at)
	for kind: int in _herd_nodes:
		var multi: MultiMesh = _herd_nodes[kind][0].multimesh
		var list: Array = _herd_nodes[kind][1]
		var size: float = Fauna.KINDS[kind]["size"]
		for k in list.size():
			var a: Dictionary = _herds.animals[list[k]]
			var pos: Vector2 = a["pos"]
			multi.set_instance_transform(k, Transform3D(Basis(Vector3.UP, a["yaw"]).scaled(Vector3.ONE * size), Vector3(pos.x, 0.0, pos.y)))
			multi.set_instance_custom_data(k, Color(a["phase"], a["move"], a["pose"], a["show"]))


## Звери ходят по земле: шейдер живности берёт её высоту из картинки высот.
func _fauna_ground() -> void:
	for kind: int in _fauna_mats:
		_fauna_mats[kind].set_shader_parameter("heights", _heights)
		_fauna_mats[kind].set_shader_parameter("heights_scale", _heights_scale)
		_fauna_mats[kind].set_shader_parameter("heights_bias", _heights_bias)


# --- Постройки ---

func _sync_town() -> void:
	var wanted := {}
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		var size: int = Balance.BUILDINGS[type]["size"]
		var grow := 1.0
		if Balance.FIELDS.has(type):
			grow = snappedf(float(b.get("sown", 0.0)), 0.25)
		elif Balance.RAIN_STORES.has(type) or type == "pool":
			# Уровень воды в хранилище виден: восемь ступеней от дна до края.
			var cap: int = maxi(Water.capacity(world, id), 1)
			grow = 0.0 if int(b.get("stock", 0)) <= 0 else clampf(snappedf(float(b["stock"]) / cap, 0.125), 0.125, 1.0)
		wanted["b%d" % id] = [type, size, Vector2i(b["x"], b["y"]), 1, grow]
	for at: int in world.houses:
		var hs: Dictionary = world.houses[at]
		var c := Vector2i(at % world.width, at / world.width)
		if hs["people"] > 0:
			wanted["h%d" % at] = ["house", 1, c, hs["level"], 1.0, (1 if hs["thirst"] > 0 else 0) + (2 if hs["hunger"] > 0 else 0)]
		else:
			wanted["h%d" % at] = ["plot", 1, c, 0, 1.0]
	for key in _standing.keys():
		if not wanted.has(key) or wanted[key] != _standing[key][1]:
			_standing[key][0].queue_free()
			_standing.erase(key)
	for key in wanted:
		if _standing.has(key):
			continue
		var want: Array = wanted[key]
		var type: String = want[0]
		if not Build3D.knows(type):
			continue
		var size: int = want[1]
		var origin: Vector2i = want[2]
		var pick: int = map_view._cell_hash(origin) % 5
		var mesh_key := [type, size, pick, want[3], want[4], 0]
		if not _meshes.has(mesh_key):
			var kit = Build3D.parts(type, size, pick, want[3], want[4])
			_meshes[mesh_key] = [kit.mesh(), Water3D.mesh(Water3D.from_pools(kit.pools)), kit.plants]
		var node := MeshInstance3D.new()
		node.mesh = _meshes[mesh_key][0]
		if _meshes[mesh_key][1] != null:
			var surface := MeshInstance3D.new()
			surface.mesh = _meshes[mesh_key][1]
			surface.material_override = _water_mat
			surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(surface)
		for plant: Array in _meshes[mesh_key][2]:
			var species: String = plant[0]
			if not _flora_mats.has(species):
				_flora_mats[species] = Flora.material(species, wind)
			var tree := MeshInstance3D.new()
			tree.mesh = Flora.tree(species, plant[3])
			tree.set_meta("flora", [species, plant[3]])
			tree.material_override = _flora_mats[species]
			tree.transform = Transform3D(Basis(Vector3.UP, (plant[3] % 16) / 16.0 * TAU).scaled(Vector3.ONE * plant[2]), plant[1])
			node.add_child(tree)
		node.material_override = _build_mat
		var mid := Vector2(origin) + Vector2(size, size) * 0.5
		var high: float = relief.height_at(mid)
		var low := high
		if relief.real:
			# Настоящий склон: постройка встаёт по верхнему краю участка, а под нижний
			# край подведена каменная подпорная площадка — как строят на склоне.
			for k in 9:
				var h: float = relief.height_at(Vector2(origin) + Vector2(k % 3, k / 3) * size * 0.5)
				high = maxf(high, h)
				low = minf(low, h)
		node.position = Vector3(mid.x, high * RISE, mid.y)
		if (high - low) * RISE > PODIUM_MIN and not (type in Balance.LANDMARKS):
			var deep: float = (high - low) * RISE + 0.12
			var podium := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(size - 0.04, deep, size - 0.04)
			podium.mesh = box
			podium.position = Vector3(0, -deep * 0.5 - 0.005, 0)
			if _podium_mat == null:
				_podium_mat = StandardMaterial3D.new()
				_podium_mat.albedo_color = Build3D.STONE.darkened(0.12)
				_podium_mat.roughness = 1.0
			podium.material_override = _podium_mat
			node.add_child(podium)
		if want.size() > 5 and want[5] > 0:
			var sign_key := ["alarm", want[5]]
			if not _meshes.has(sign_key):
				_meshes[sign_key] = Build3D.alarm(want[5] & 1 == 1, want[5] & 2 == 2).mesh()
			var flag := MeshInstance3D.new()
			flag.mesh = _meshes[sign_key]
			flag.material_override = _mark_mat_solid()
			flag.position = Vector3(0, ALARM_HEIGHT, 0)
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(flag)
		_town.add_child(node)
		_standing[key] = [node, want]


var _solid: StandardMaterial3D


func _mark_mat_solid() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.vertex_color_use_as_albedo = true
		_solid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _solid


# --- Указатель ---

## Подсветка участка под указателем: квадрат size×size клеток от клетки corner,
## лежит на земле. corner == NO_CELL — убрать.
func show_mark(corner: Vector2i, size: int, color: Color) -> void:
	var key := [corner, size, color]
	if key == _mark_key:
		return
	_mark_key = key
	if corner == NO_CELL:
		_mark.visible = false
		return
	_mark.visible = true
	var steps := size * 2
	var verts := PackedVector3Array()
	var order := PackedInt32Array()
	for j in steps + 1:
		for i in steps + 1:
			var g := Vector2(corner) + Vector2(i, j) * 0.5
			verts.append(Vector3(g.x, relief.height_at(g) * RISE + 0.03, g.y))
	for j in steps:
		for i in steps:
			var a := j * (steps + 1) + i
			order.append_array([a, a + 1, a + steps + 2, a, a + steps + 2, a + steps + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mark_mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	_mark.mesh = mesh
	_mark.material_override = _mark_mat


# --- Люди на улицах, заставы, знаки бед ---

## Кто сейчас идёт по улицам, знает view/walkers_view.gd (walkers); здесь каждому
## ставится объёмная фигурка на его месте пути.
func _sync_people() -> void:
	if walkers == null:
		return
	var list: Array = walkers._walkers
	_people_at.clear()
	while _figures.size() < list.size():
		var node := MeshInstance3D.new()
		node.material_override = _build_mat
		_people.add_child(node)
		_figures.append(node)
	for i in _figures.size():
		var node: MeshInstance3D = _figures[i]
		node.visible = false
		if i >= list.size():
			continue
		var walker: Dictionary = list[i]
		var path: Array = walker["path"]
		var k := int(walker["at"])
		if k >= path.size() - 1:
			continue
		var a := Vector2(path[k]) + Vector2(0.5, 0.5)
		var b := Vector2(path[k + 1]) + Vector2(0.5, 0.5)
		var g := a.lerp(b, walker["at"] - k)
		_people_at.append(g)
		var kind := "goods"
		var cloth := Build3D.TUNIC
		match int(walker["kind"]):
			0: kind = "water_full" if walker["at"] > (path.size() - 1) * 0.5 else "water"
			2:
				kind = "service"
				cloth = Overlay.SERVICE_COLORS.get(walker["service"], Build3D.TUNIC)
			3: kind = "donkey" if walker["donkey"] else ("water_full" if walker["at"] > (path.size() - 1) * 0.5 else "water")
		var key := [kind, cloth]
		if not _meshes.has(key):
			_meshes[key] = Build3D.figure(kind, cloth).mesh()
		node.mesh = _meshes[key]
		var bob := absf(sin(walker["at"] * TAU)) * 0.015
		node.transform = Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)).scaled(Vector3.ONE * PERSON), Vector3(g.x, relief.height_at(g) * RISE + bob, g.y))
		node.visible = true


## Заставы на дорогах.
func _sync_blocks() -> void:
	for child in _blocks.get_children():
		child.queue_free()
	var key := ["roadblock"]
	for i in world.roads.size():
		if world.roads[i] != World.ROADBLOCK:
			continue
		if not _meshes.has(key):
			_meshes[key] = Build3D.roadblock().mesh()
		var c := Vector2(i % world.width + 0.5, i / world.width + 0.5)
		var node := MeshInstance3D.new()
		node.mesh = _meshes[key]
		node.material_override = _build_mat
		# Перекладина встаёт поперёк дороги.
		var along: bool = world.has_road(Vector2i(c) + Vector2i(1, 0)) or world.has_road(Vector2i(c) - Vector2i(1, 0))
		node.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 if along else 0.0), Vector3(c.x, relief.height_at(c) * RISE, c.y))
		_blocks.add_child(node)


# --- Водоснабжение: родники, желоба, сток ---

## Родники карты, каменные желоба от родников и хранилищ к источникам и ручьи стока
## с водосбора в цистерны. Что куда течёт, решают правила (sim/water.gd); здесь это
## показано живой водой (view/water3d.gd).
func _sync_works() -> void:
	var w: int = world.width
	var springs: Array[Vector2i] = []
	for i in world.terrain.size():
		if world.terrain[i] == Terrain.SPRING:
			springs.append(Vector2i(i % w, i / w))
	# Жёлоб: [клетка начала, размер начала, клетка источника, его размер, течёт ли].
	var troughs := []
	var runoffs := []
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		var size: int = Balance.BUILDINGS[type]["size"]
		var corner := Vector2i(b["x"], b["y"])
		var mid := Vector2(corner) + Vector2(size, size) * 0.5
		if Balance.RAIN_STORES.has(type):
			if not Balance.RAIN_STORES[type].has("flood"):
				var level: int = world.level_at(corner)
				for c: Vector2i in Water.catchment_cells(world, id):
					if Water.runoff_at(world, c, level) > 0:
						runoffs.append([Vector2(c) + Vector2(0.5, 0.5), mid, size * 0.5 - 0.1])
			if type == "pool" and not springs.is_empty() and Water.spring_near(world, id):
				var best := springs[0]
				for s in springs:
					if (s - corner).length_squared() < (best - corner).length_squared():
						best = s
				troughs.append([best, 1, corner, size, true])
		elif type == "source":
			for feeder: Array in Water.feeders(world, id):
				var flows: bool = Water.feeder_jugs(world, feeder, world.month) > 0 and b["workers"] > 0
				if feeder[0] == "spring":
					troughs.append([feeder[2], 1, corner, size, flows])
				elif world.buildings.has(feeder[1]):
					var from: Dictionary = world.buildings[feeder[1]]
					troughs.append([Vector2i(from["x"], from["y"]), int(Balance.BUILDINGS[from["type"]]["size"]), corner, size, flows])
	var key := hash([springs, troughs, runoffs, _land_key, world.occupied])
	if key == _works_key:
		return
	_works_key = key
	for child in _works.get_children():
		child.queue_free()
	var stone := Build3D.Kit.new()
	var water := Water3D.begin()
	for c in springs:
		_spring(stone, water, c)
	# Желоба идут в обход построек; к одному источнику они сливаются в общий.
	var laid := {}
	for t: Array in troughs:
		var path := _route(t[0], t[1], t[2], t[3], laid)
		for k in path.size() - 1:
			var piece := [path[k], path[k + 1]]
			var back := [path[k + 1], path[k]]
			if laid.has(back):
				piece = back
			laid[piece] = laid.get(piece, false) or t[4]
	for piece: Array in laid:
		_trough(stone, water, piece[0], piece[1], laid[piece])
	for r: Array in runoffs:
		var path := _path(r[0], r[1], 0.0, r[2], 0.5, 0.03)
		Water3D.ribbon(water, path, 0.11, Water3D.CLEAR.lightened(0.25), Water3D.RUNOFF, 1.3, true)
	if not stone.verts.is_empty():
		var node := MeshInstance3D.new()
		node.mesh = stone.mesh()
		node.material_override = _build_mat
		_works.add_child(node)
	var wet := Water3D.mesh(water)
	if wet != null:
		var node := MeshInstance3D.new()
		node.mesh = wet
		node.material_override = _water_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_works.add_child(node)


## Путь жёлоба от постройки (или родника) a до источника b: точки карты. Идёт по
## свободным клеткам в обход построек и охотно — по уже проложенному жёлобу (laid).
func _route(a: Vector2i, a_size: int, b: Vector2i, b_size: int, laid: Dictionary) -> Array:
	var w: int = world.width
	var a_mid := Vector2(a) + Vector2(a_size, a_size) * 0.5
	var b_mid := Vector2(b) + Vector2(b_size, b_size) * 0.5
	var used := {}
	for piece: Array in laid:
		used[piece[0]] = true
		used[piece[1]] = true
	var box := Rect2i(a, Vector2i(a_size, a_size)).merge(Rect2i(b, Vector2i(b_size, b_size))).grow(ROUTE_MARGIN)
	var cost := {}
	var came := {}
	var open := []
	var a_rect := Rect2i(a, Vector2i(a_size, a_size))
	var b_rect := Rect2i(b, Vector2i(b_size, b_size))
	# Начинаем с клеток вокруг начала (родник — сам себе начало).
	var from_spring: bool = a_size == 1 and world.terrain_at(a) == Terrain.SPRING
	if from_spring:
		cost[a] = 0.0
		open.append(a)
	else:
		for c in _ring(a_rect):
			if _open_cell(c, box):
				cost[c] = 0.0
				open.append(c)
	var goal := Vector2i(-1, -1)
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if cost[open[i]] < cost[open[best]]:
				best = i
		var c: Vector2i = open[best]
		open.remove_at(best)
		if b_rect.grow(1).has_point(c) and not b_rect.has_point(c):
			goal = c
			break
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n := c + step
			if not _open_cell(n, box):
				continue
			if step.x != 0 and step.y != 0 and not (_open_cell(c + Vector2i(step.x, 0), box) and _open_cell(c + Vector2i(0, step.y), box)):
				continue
			var p := Vector2(n) + Vector2(0.5, 0.5)
			var price: float = cost[c] + (1.0 if step.x == 0 or step.y == 0 else 1.41) * (0.25 if used.has(p) else (3.0 if world.has_road(n) else 1.0))
			if not cost.has(n) or price < cost[n]:
				cost[n] = price
				came[n] = c
				if not open.has(n):
					open.append(n)
	# Обходного пути нет — жёлоб идёт напрямик.
	if goal == Vector2i(-1, -1):
		return [_edge(a_mid, a_size, b_mid), _edge(b_mid, b_size, a_mid)]
	var cells: Array[Vector2i] = [goal]
	while came.has(cells[-1]):
		cells.append(came[cells[-1]])
	cells.reverse()
	var path := []
	var first := Vector2(cells[0]) + Vector2(0.5, 0.5)
	if not from_spring:
		path.append(_edge(a_mid, a_size, first))
	for c in cells:
		path.append(Vector2(c) + Vector2(0.5, 0.5))
	path.append(_edge(b_mid, b_size, path[-1]))
	return path


## Клетки вокруг участка.
func _ring(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y - 1, rect.end.y + 1):
		for x in range(rect.position.x - 1, rect.end.x + 1):
			if not rect.has_point(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


## Можно ли вести жёлоб через клетку: в пределах поиска, не постройка и не дом.
func _open_cell(c: Vector2i, box: Rect2i) -> bool:
	return box.has_point(c) and world.in_bounds(c) and world.building_at(c) == 0 and not world.has_house(c) \
		and world.terrain_at(c) != Terrain.ROCK


## Точка на краю участка со стороной size и серединой mid в сторону точки to.
func _edge(mid: Vector2, size: int, to: Vector2) -> Vector2:
	var way := to - mid
	var reach := maxf(absf(way.x), absf(way.y))
	if reach < 0.001:
		return mid
	return mid + way / reach * (size * 0.5 - (0.24 if size == 1 else 0.06))


## Точки пути по земле от a до b через каждые step клеток; trim_a и trim_b — отступы
## от концов, lift — высота над землёй.
func _path(a: Vector2, b: Vector2, trim_a: float, trim_b: float, step: float, lift: float) -> Array:
	var long := a.distance_to(b)
	var points := []
	if long <= trim_a + trim_b + 0.05:
		return points
	var way := (b - a) / long
	var from := a + way * trim_a
	var reach := long - trim_a - trim_b
	var count := maxi(1, ceili(reach / step))
	for k in count + 1:
		var g := from + way * reach * k / count
		points.append(Vector3(g.x, relief.height_at(g) * RISE + lift, g.y))
	return points


## Кусок каменного жёлоба по земле от a до b: два бортика, дно и вода, если течёт.
func _trough(stone: RefCounted, water: Dictionary, a: Vector2, b: Vector2, flows: bool) -> void:
	var path := _path(a, b, 0.0, 0.0, TROUGH_STEP, 0.0)
	for k in path.size() - 1:
		var p: Vector3 = path[k]
		var q: Vector3 = path[k + 1]
		var mid := (p + q) * 0.5
		var along := q - p
		var turn := atan2(-along.z, along.x)
		var side := Vector3(-along.z, 0, along.x).normalized()
		var long := Vector2(along.x, along.z).length() + TROUGH_WIDE * 0.5
		var low := minf(p.y, q.y) - 0.04
		var high := absf(p.y - q.y) + 0.04
		for sg in [-1.0, 1.0]:
			stone.box(Vector3(mid.x, low, mid.z) + side * sg * TROUGH_WIDE * 0.5, Vector3(long, high + TROUGH_RIM, 0.04), Build3D.STONE, turn, false)
		stone.box(Vector3(mid.x, low, mid.z), Vector3(long, high + 0.012, TROUGH_WIDE), Color(0.50, 0.47, 0.42), turn, false)
	if flows:
		Water3D.ribbon(water, _path(a, b, 0.0, 0.0, TROUGH_STEP, TROUGH_RIM * 0.62), TROUGH_WIDE - 0.035, Water3D.CLEAR, Water3D.FLOW, 0.9)


## Родник: камни вокруг, вода бьёт из середины и ручейком уходит вниз по склону.
func _spring(stone: RefCounted, water: Dictionary, c: Vector2i) -> void:
	var g := Vector2(c) + Vector2(0.5, 0.5)
	var at := Vector3(g.x, relief.height_at(g) * RISE, g.y)
	var pick: int = map_view._cell_hash(c)
	for i in 7:
		var a := TAU * (i + 0.3 * ((pick >> i) % 3)) / 7.0
		var r := 0.36 + 0.03 * ((pick >> (i + 3)) % 3)
		var v := 0.86 + 0.05 * ((pick >> (i * 2)) % 4)
		stone.ball(at + Vector3(cos(a) * r, 0.0, sin(a) * r), 0.09 + 0.02 * ((pick >> (i + 6)) % 3), Build3D.STONE * v, true, 0.8, 6)
	Water3D.disc(water, at + Vector3(0, 0.035, 0), 0.31, Water3D.FRESH, Water3D.SPRING)
	# Ручеёк уходит туда, где ниже; на ровном месте — в сторону по зерну клетки.
	var best := Vector2.from_angle((pick % 16) / 16.0 * TAU)
	var drop := 0.02
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		var fall: float = relief.height_at(g) - relief.height_at(g + way * 1.4)
		if fall > drop:
			drop = fall
			best = way
	var path := _path(g, g + best * SPRING_BROOK, 0.30, 0.0, 0.3, 0.025)
	Water3D.ribbon(water, path, 0.16, Water3D.FRESH, Water3D.FLOW, 0.6, true)
