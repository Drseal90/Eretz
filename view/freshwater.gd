extends RefCounted
## Optical profiles shared by both quality levels. The outlet follows the final
## bend, then spreads over the bay independently of the shoreline/depth field.
const GLSL := "
float outlet(vec2 g, float inland) {
	if(g.y<22. || g.y>35. || abs(g.x-65.)>9.) return inland;
	float z=g.y-26.;
	float travel=sea_slow/409.6;
	float spread=1.45+.23*max(z,0.);
	float x=g.x-65.45+.43*z;
	float flow=textureLod(sea_wob,vec2(.10*x,.078*z-19.*travel),0.).r-.5;
	float pulse=textureLod(sea_wob,vec2(.24*x,.19*z-36.*travel),0.).r-.5;
	float drift=.39*sin(z*.84-6.2831853*17.*travel)+flow*1.5+pulse*.46;
	float core=1.-smoothstep(.14,1.3,abs(x+drift)/spread);
	float plume=core*(1.-smoothstep(25.,32.4,g.y))*(.79+.26*flow+.16*pulse);
	return max(inland,plume*smoothstep(23.,26.,g.y));
}

// R, G, B weights are oasis, headwater lake and moving channel respectively.
vec3 freshwater_body(vec3 w,float d,float silt) {
	vec3 spring=mix(vec3(.685,.774,.577),vec3(.181,.513,.391),smoothstep(.04,1.55,d));
	vec3 lake=mix(vec3(.594,.702,.495),vec3(.076,.324,.268),smoothstep(.025,1.62,d));
	vec3 channel=mix(vec3(.68,.701,.476),vec3(.164,.385,.305),smoothstep(.015,1.12,d));
	channel=mix(channel,vec3(.55,.57,.413),silt);
	return (spring*w.r+lake*w.g+channel*w.b)/max(dot(w,vec3(1.)),.0001);
}
"
