shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float distance_mix=0.0;
uniform float crowded=0.;
uniform float wet=0.0;
uniform float evening=0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D condition_map : filter_nearest, repeat_disable;
varying vec3 local;
varying vec2 roof_uv;
varying float rank;
varying vec3 axis;
varying float patina;
varying float height;
void vertex(){
	height=VERTEX.y;
	local=VERTEX;
	roof_uv=UV2;
	rank=UV.y;
	// A small setback opens the shared seam as the projected street narrows.
	float set_back=smoothstep(.28,1.,distance_mix)*crowded;
	float spread=rank<1.5?.018:(rank<3.5?.086:(rank<5.5?.06:.034));
	VERTEX.xz*=1.-spread*set_back;
	axis=NORMAL;
	patina=textureLod(condition_map,(floor(MODEL_MATRIX[3].xz)+vec2(.5))/vec2(textureSize(condition_map,0)),0.).r;
}
void fragment(){
	vec3 c=COLOR.rgb;
	float k=distance_mix;
	float light=dot(c,vec3(.26,.61,.13));
	vec2 plane=abs(axis.y)>.64?local.xz:vec2(local.x+local.z,local.y);
	float grain_value=texture(grain,plane*.59).r-.5;
	float foot=1.-smoothstep(.02,.37,height);
	c=mix(vec3(light),c,.88+.105*k);
	c=(c-vec3(.48,.39,.30))*(1.+.115*k)+vec3(.48,.39,.30);
	float warm=.84+.055*clamp(height,0.,1.)+.117*grain_value;
	c*=warm*(1.-.19*foot-.08*patina)*(1.-.048*abs(axis.y));
	c=mix(c,vec3(.51,.327,.18),.064+.125*foot);
	float edge=smoothstep(.73,1.43,max(abs(local.x),abs(local.z)));
	c*=1.-crowded*(.085+.095*k)*(.55*foot+edge*(1.-abs(axis.y)));
	float border=max(abs(roof_uv.x),abs(roof_uv.y));
	float bevel=smoothstep(.72,1.,border);
	if(rank>2.5 && rank<3.5){ c*=mix(vec3(1.),vec3(.84,.94,1.055),k); }
	if(rank>3.5 && rank<4.5){ c*=mix(vec3(1.),vec3(.92,.82,.84),k); }
	float raised=step(.31,height)*max(axis.y,0.);
	float shadow=1.-smoothstep(.0,.57,height);
	c*=1.-k*(.20*shadow+.11*edge*(1.-abs(axis.y)));
	c*=1.-raised*bevel*(.10+.085*k);
	// Prevent light stone from clipping into the same white as woven linen.
	c*=1.-.085*k*smoothstep(.56,.9,light);
	// Material families remain legible on sloping views and shaded elevations.
	float roof=step(.28,height)*max(axis.y,0.);
	float stone=step(.23,height)*smoothstep(.07,.38,light);
	float ink=smoothstep(.34,1.,k);
	if(rank>1.1 && rank<1.5) c=mix(c,vec3(.99,.885,.69),ink*.94);
	else if(rank<1.5){ c*=mix(vec3(1.),vec3(.47,.41,.49),ink); }
	else if(rank>2.1 && rank<2.5) c=mix(c,local.x>-.074?vec3(1.,.69,.133):vec3(.60,.038,.015),ink*(roof*.45+.51));
	else if(rank<2.5){ c=mix(c,vec3(.96,.49,.087),ink*roof*.61); }
	else if(rank<3.5){ c=mix(c,vec3(.39,.47,.49),ink*(.35*stone+.49*roof)); }
	else if(rank<4.5){
		c=mix(c,vec3(.48,.102,.046),ink*step(1.19,height)*(.50*stone+.42*roof));
		c*=1.-ink*.22*step(1.19,height);
		if(rank>4.14 && rank<4.25) c=mix(c,abs(local.x+.19)<.235?vec3(1.,.81,.48):vec3(.54,.046,.017),ink*roof*.98);
		if(rank>4.25) c=mix(c,local.x<-.21?vec3(.079,.034,.021):vec3(.98,.57,.112),ink*roof*.99);
	}
	else if(rank<5.5){
		c=mix(c,vec3(.96,.81,.56),ink*step(1.27,height)*(.46*stone+.35*roof));
	}
	else if(rank<6.5 && c.g>c.r*.85 && c.b<c.g*.77){ c*=mix(vec3(1.),vec3(.72,1.,.81),ink); }
	ALBEDO=clamp(c,vec3(.045),vec3(.89,.78,.659))*(1.-.16*wet);
	ROUGHNESS=.88-.17*wet;
	EMISSION=ALBEDO*(.017+.009*k)+evening*UV.x*vec3(.94,.39,.085);
}
