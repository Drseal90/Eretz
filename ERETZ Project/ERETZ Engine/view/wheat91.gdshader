shader_type spatial;
render_mode cull_disabled;
uniform float season = 1.0;
uniform float clock_s;
uniform float wet;
void vertex(){
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float wave = sin(3.2*p.x+1.9*p.z+clock_s*2.4)+0.35*sin(p.z*5.7-clock_s*3.2);
	VERTEX.x += wave * VERTEX.y * VERTEX.y * 0.118;
	VERTEX.z += wave * VERTEX.y * 0.031;
}
void fragment(){
	vec3 fresh = mix(vec3(.27,.34,.095),vec3(.59,.65,.23),COLOR.r);
	vec3 ripe = mix(vec3(.55,.36,.13),vec3(.97,.79,.41),COLOR.r);
	ALBEDO = mix(fresh,ripe,smoothstep(.33,.88,season))*COLOR.g*(1.-.13*wet);
	ROUGHNESS = .93;
	if(!FRONT_FACING) NORMAL = -NORMAL;
}
