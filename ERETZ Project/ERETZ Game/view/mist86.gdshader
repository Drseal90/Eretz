shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D spray_tex : filter_linear,repeat_enable;
varying vec2 spin86;
void vertex(){
	vec4 center=MODELVIEW_MATRIX[3];
	center.xy+=VERTEX.xy*length(MODEL_MATRIX[0].xyz);
	POSITION=PROJECTION_MATRIX*center;
	spin86=vec2(fract(float(INSTANCE_ID)*.618),fract(float(INSTANCE_ID)*.316));
}
void fragment(){
	float radius=length(UV-.5);
	float spray=texture(spray_tex,UV*.52+spin86).r;
	float halo=(1.-smoothstep(.05,.49,radius))*(.18+.82*spray);
	ALBEDO=vec3(.86,.97,.99);
	ALPHA=halo*COLOR.a;
}
