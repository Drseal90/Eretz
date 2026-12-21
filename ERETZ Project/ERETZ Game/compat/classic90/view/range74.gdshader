shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float distance_mix=0.0;
uniform float crowded=0.;
uniform float wet=0.0;
uniform float evening=0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D condition_map : filter_nearest, repeat_disable;
varying vec3 local;
varying vec3 axis;
varying float patina;
varying float height;
void vertex(){
	height=VERTEX.y;
	local=VERTEX;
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
	ALBEDO=clamp(c,vec3(.045),vec3(.89,.78,.659))*(1.-.16*wet);
	ROUGHNESS=.88-.17*wet;
	EMISSION=ALBEDO*(.017+.009*k)+evening*UV.x*vec3(.94,.39,.085);
}


