shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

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
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D condition_map : filter_nearest, repeat_disable;
varying float patina;
uniform float evening=0.;
uniform float distance_mix=0.;
uniform float wet=0.;
uniform float clock_s=0.;
varying vec3 p;
varying vec3 n;
varying vec2 code;
varying vec3 world;
float hash2(vec2 x){return fract(52.982*fract(dot(x,vec2(.06711,.005837))));}
void vertex(){
	p=VERTEX;
	patina=textureLod(condition_map,(floor(MODEL_MATRIX[3].xz)+vec2(.5))/vec2(textureSize(condition_map,0)),0.).r;
	n=NORMAL;
	code=UV2;
	world=(MODEL_MATRIX*vec4(p,1.)).xyz;
	float kind=floor(code.y+.001);
	if(kind>=2.){
		float t=clock_s;
		float k=fract(code.y);
		vec2 pos=world.xz;
		float phase=dot(pos,wind_dir)*3.4-t*2.85;
		float energy=wind_power*(.47+.64*wind_gust(pos)+.22*meadow_wave(pos));
		float wave=sin(phase+1.7*p.y)+.37*sin(phase*1.82+4.2*p.x+3.*p.y);
		vec3 breeze82=vec3(wind_dir.x,0.,wind_dir.y);
		vec2 local82=vec2(dot(breeze82,normalize(MODEL_MATRIX[0].xyz)),dot(breeze82,normalize(MODEL_MATRIX[2].xyz)));
		float bend=energy*k*(1.+.46*wind_power*wind_power);
		if(kind==2. || kind==3. || kind>=7.){
			float scale=kind==3.?1.35:1.04;
			float lift=scale*bend*(.069+.047*wave);
			VERTEX.xz+=local82*lift+vec2(-local82.y,local82.x)*(.023*bend*wave);
			VERTEX.y+=lift*k*.36;
			NORMAL=normalize(NORMAL+vec3(.17*wave,-.32,0.)*bend*sign(NORMAL.z));
		}else if(kind==4. || kind==5.){
			float scale=kind==4.?.047:.082;
			VERTEX.y+=scale*bend*wave;
			VERTEX.xz+=local82*(.02*bend);
			NORMAL=normalize(NORMAL+vec3(.08*wave,0.,.13*cos(phase))*bend);
		}else{
			VERTEX.xz+=local82*(bend*(.058+.052*wave));
			VERTEX.y+=bend*.047*sin(phase+7.*p.z);
		}
	}
}
uniform float basin_level=-20.;
uniform bool courtyard_bowl=false;
void fragment(){
	vec3 an=abs(normalize(n));
	vec2 uv=an.y>.68?p.xz:vec2(an.x>an.z?p.z:p.x,p.y);
	float typ=code.x;
	float detail=1.-smoothstep(.004,.019,max(length(dFdx(p)),length(dFdy(p))));
	float big=texture(grain,uv*.193+MODEL_MATRIX[3].xz*.037).r-.5;
	float mid=texture(grain,uv*.96).r-.5;
	float fine=texture(grain,uv*4.3).r-.5;
	float grit=texture(grain,uv*13.8).r-.5;
	vec3 base=COLOR.rgb;
	float h=mid*.001+fine*.00054;
	float rough=.86;
	float tone=.88+.075*clamp(p.y*.64,0.,1.)+.12*big+.10*mid+.083*fine+.092*grit*detail;
	float bevel=1.-max(an.x,max(an.y,an.z));
	if(typ<5.5){
		bool raw=typ<.5;
		bool brick=typ>1.5 && typ<2.5;
		bool cut=abs(typ-1.)<.1;
		vec2 st=uv+vec2(mid+.45*fine,big+.37*mid)*(raw?.032:(cut?.003:.012));
		st/=vec2(cut?.331:(brick?.195:.229),cut?.149:(brick?.089:.114));
		st.x+=.5*mod(floor(st.y),2.)+.27*hash2(vec2(floor(st.y),5.));
		float salt=hash2(floor(st));
		vec2 q=abs(fract(st)-.5)-vec2(.415,.343);
		float dist=.139-length(max(q*vec2(1.76,1.),0.))-min(max(q.x*1.76,q.y),0.);
		float aa=clamp(length(fwidth(uv)) * 3.8,.008,.31);
		float reveal=typ<2.5?1.:(typ>4.5?0.:smoothstep(.07,.32,.82*big+.41*mid+.25*fine+.117-p.y*.124));
		if(basin_level>-2.) reveal=0.;
		reveal*=(1.-smoothstep(.04,.21,bevel))*smoothstep(.1,.63,detail+.24);
		float face=smoothstep(-.033-aa,.055+aa,dist);
		float lip=smoothstep(-aa,.063+aa,dist)*(1.-smoothstep(.07,.154+aa,dist));
		float chipped=smoothstep(.12,.35,fine*.66+grit*.41)*detail;
		tone+=reveal*((salt-.5)*.179-(1.-face)*.272+lip*(.097-.158*chipped));
		base*=mix(vec3(1.),mix(vec3(1.02,.905,.87),vec3(.94,1.,1.11),salt),reveal*.68);
		h+=reveal*(face*.0034+lip*.00057-chipped*.0013);
		tone+=.34*bevel;
		if(typ>4.5){tone+=big*.13+grit*.11;h+=grit*.00075;}
		if(typ>2.5 && typ<4.5)tone+=.043*sin(uv.y*44.+big*9.)*mid;
	}else if(typ<7.5 && code.y<2.){
		vec2 f=uv;
		if(code.y>.5 && code.y<1.5) f=f.yx;
		float knot=sin(f.x*8.+2.*big+f.y*4.);
		float line=f.y+.004*knot+.008*mid+.0016*fine;
		float bands=texture(grain,vec2(f.x*.36,line*8.)).r-.5;
		float streak=sin(line*335.+2.*bands+3.*knot);
		tone+=.46*bands+(.056*streak-.125*smoothstep(.71,1.,streak))*detail+.39*bevel;
		h+=bands*.00168+.00026*detail*streak;
		rough=.73;
	}else if(typ<10.5 || code.y>=2. && code.y<6.){
		vec2 weave=uv*vec2(471.,603.);
		float threads=sin(weave.x+.46*sin(weave.y))*cos(weave.y);
		tone+=detail*(.062*threads+.049*sin(weave.x*.51))+.063*mid;
		h+=threads*.00020*detail;
		rough=.93;
	}else if(typ<11.5){
		float wheel=sin(p.y*209.+mid*.69);
		h+=wheel*.00038;
		tone+=.047*wheel*detail+.11*bevel;
		rough=.56;
	}
	if(typ<5.5){
		float stain=smoothstep(.03,.38,patina*(.57+.46*mid+.33*big+.25*fine)-.27*p.y);
		base*=mix(vec3(1.),vec3(.78,.66,.55),stain);
		float repair=smoothstep(.18,.24,mid+.32*big+.087*fine)*patina*(1.-smoothstep(.45,1.4,p.y));
		base=mix(base,vec3(.93,.73,.51),repair*.37);
		rough+=.09*stain;
	}else if(typ>=7.5 && typ<10.5 && code.y<6.){base=mix(base,vec3(.85,.63,.42),.19*patina);}
	float earth=texture(grain,world.xz*.81).r;
	float foot=1.-smoothstep(-.016,.218+.13*earth+.088*fine,p.y);
	float water=wet*clamp(.22+.57*an.y+.51*foot+.41*big,.0,1.);
	base=mix(base,vec3(.59,.39,.218)*(.77+.47*earth),foot*(typ<5.5?.53:.17));
	base*=mix(vec3(1.),vec3(.79,.691,.643),.66*foot);
	if(basin_level>-2.){
		float wetline=p.y-basin_level+.019*mid+.009*fine;
		float inside=courtyard_bowl?1.-smoothstep(-.55,.05,dot(p.xz,n.xz)):1.;
		float damp=inside*(1.-smoothstep(.01,.105,wetline));
		float moss=smoothstep(.12,.41,mid+.45*big+.21*fine)*(1.-smoothstep(-.23,.04,p.y));
		base=mix(COLOR.rgb,vec3(.29,.32,.15),moss*(courtyard_bowl?.21:.72));
		base*=mix(vec3(1.),vec3(.61,.66,.64),damp);
		vec2 rock_uv=uv+vec2(.032*mid,.009*big);
		float pores=texture(grain,rock_uv*7.4).r-.5;
		float pit=smoothstep(.215,.40,-pores-.43*mid)*detail;
		float seam=abs(p.y-basin_level-.027+.016*mid+.008*fine);
		float salt=(1.-smoothstep(.003,.021,seam))*smoothstep(-.23,.16,fine+.34*big);
		float track=(1.-smoothstep(.034,.153,abs(abs(p.x)-.27)))*smoothstep(.06,.3,p.z)*an.y;
		float strata=texture(grain,rock_uv*vec2(.91,5.61)).r-.5;
		h+=.0022*mid+.0015*pores-.0033*pit+.0018*strata;
		tone+=.206*mid+.119*fine+.11*strata-.22*pit+.106*bevel;
		base*=.81+.19*smoothstep(-.56,.05,p.y);
		base=mix(base,vec3(.86,.73,.49),salt*.28*inside);
		water=max(water,.32*track+.23*damp);
		rough-=.13*track;
		water=max(water,damp*.67);
	}
	if(typ<11.5){
		float chroma=dot(base,vec3(.26,.62,.12));
		base=mix(vec3(chroma),base,1.+.18*distance_mix);
		tone+=distance_mix*(.083*an.y-.036);
	}
	ALBEDO=base*clamp(tone,.41,1.16)*mix(vec3(1.),vec3(.68,.72,.81),water);
	ROUGHNESS=clamp(rough+.09*mid-water*.34,.37,1.);
	SPECULAR=.21+.16*water;
	EMISSION=vec3(.026,.015,.012)*base;
	if(courtyard_bowl) EMISSION+=base*(.102-.075*an.y);
	if(typ>11.5 && typ<12.5 && abs(code.y-.77)<.01){
		float flicker=1.+.079*sin(clock_s*5.24+world.x)+.047*cos(clock_s*9.14+world.z);
		EMISSION+=vec3(.082,.032,.012)+evening*vec3(1.09,.42,.072)*flicker;
	}
	vec3 a=cross(dFdy(VERTEX),NORMAL);
	vec3 b=cross(NORMAL,dFdx(VERTEX));
	float det=dot(dFdx(VERTEX),a);
	NORMAL=normalize(NORMAL-sign(det)*(a*dFdx(h)+b*dFdy(h))/max(abs(det),.000001));
}
