shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,specular_disabled;
uniform float clock_s;
uniform float rain;
uniform bool falling=false;
void fragment(){
	float y=UV.y;
	float t=clock_s;
	float track=(falling?sqrt(y+.017):y)-t*(falling?1.87:.76);
	float x=UV.x-.5+.018*sin(track*23.0)+.013*sin(track*38.+2.);
	float ribbon=sin(47.*x+sin(19.*track+8.*x)*1.7+sin(11.*track));
	float width=(.21+.28*sqrt(rain))*(falling?1.-.31*smoothstep(0.,1.,y):1.);
	float ends=.024*sin(29.*track+3.)+.025*ribbon;
	float sheet=1.-smoothstep(width-.053,width+.013,abs(x)+ends);
	float grain=sin(x*149.+track*26.+1.2*ribbon)*.5+.5;
	float streak=pow(max(0.,ribbon),6.)*(.3+.7*grain);
	float flash=pow(max(0.,sin(track*41.+x*7.+2.3*ribbon)),9.);
	vec3 hue=falling?vec3(.52,.735,.735):vec3(.19,.41,.426);
	vec3 silver=vec3(.89,.925,.871);
	float strength=.34*grain+.36*flash+.39*streak;
	ALBEDO=mix(hue,silver,strength);
	EMISSION=silver*(.054+.10*strength);
	ALPHA=smoothstep(0.,.17,rain)*sheet*((falling?.36:.69)+.33*streak+.2*grain+.14*flash);
	ROUGHNESS=.36;
}
