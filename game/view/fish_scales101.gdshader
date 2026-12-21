shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float clock;
varying float dive;
varying float glint;
varying float side_light;
void vertex(){
	float seed=INSTANCE_CUSTOM.r;
	float beat=INSTANCE_CUSTOM.g;
	dive=INSTANCE_CUSTOM.b;
	float bank=INSTANCE_CUSTOM.a;
	float z=VERTEX.z;
	float aft=clamp((.113-z)/.325,0.,1.);
	float wave=beat-4.5*aft;
	float sweep=.054*aft*aft*sin(wave);
	float twist=.22*bank+.10*sin(wave+1.7);
	float c=cos(twist);
	float s=sin(twist);
	VERTEX.xy=mat2(vec2(c,s),vec2(-s,c))*VERTEX.xy;
	VERTEX.x+=sweep+.009*sin(beat+.2)*(1.-aft)+.028*bank*aft*aft;
	VERTEX.y+=.004*aft*sin(beat*.54);
	VERTEX.z+=.016*aft*aft*abs(sin(wave));
	side_light=VERTEX.x*12.+bank*.62;
	float ripple=sin(seed*7.0+clock*3.15+z*18.+bank);
	glint=pow(max(0.,ripple),7.)*(1.-dive)*.55;
}
void fragment(){
	vec3 scales=mix(vec3(.032,.218,.254),vec3(.85,.93,.82),smoothstep(.1,.91,UV.y));
	if(UV.y<.14) scales=vec3(.025,.055,.071);
	scales+=vec3(.048,.035,.006)*sin(UV.x*3.);
	float band=smoothstep(.05,.55,abs(side_light));
	scales+=vec3(.56,.68,.62)*glint*band*step(.045,scales.g);
	vec3 sea=vec3(.02,.32,.385);
	ALBEDO=mix(scales,sea,.19+.67*dive);
	ALPHA=clamp(.84-.84*dive,.12,.98);
}
