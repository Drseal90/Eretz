shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float seconds;
uniform vec2 breeze;
varying float age;
varying float fullness;
void vertex(){
	vec3 source=MODEL_MATRIX[3].xyz;
	float id=UV2.x;
	float u=fract(seconds*.302+id+source.x*.267);
	age=u;
	fullness=.69+.31*sin(source.z*7.+seconds*.978-u*3.2);
	float r=u*(.31+.19*sin(source.x))+.073;
	float wave=sin(seconds*2.4-u*5.1+source.x*2.5);
	vec3 center=source+vec3(0.,u*1.86,0.);
	center.xz+=breeze*u*u*2.3+u*vec2(.113*wave,.086*cos(u*9.+source.z));
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(center,1.)+vec4(VERTEX.xy*r,0.,0.));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float density=max(0.,1.-dot(p,p));
	ALBEDO=mix(vec3(.46,.38,.31),vec3(.96,.904,.807),smoothstep(.0,.38,age));
	ALPHA=.31*fullness*density*density*smoothstep(.0,.13,age)*(1.-smoothstep(.27,1.,age));
}
