shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float evening=0.;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
varying vec2 code;
void vertex(){
	p=VERTEX;
	n=NORMAL;
	code=UV2;
	if(abs(code.y-.33)<.02){
		float breeze=sin(TIME*1.62+p.x*5.+MODEL_MATRIX[3].x)+.28*sin(TIME*3.08+p.z*6.);
		VERTEX.y+=.009*breeze;
	}
}
float rnd(vec2 x){return fract(52.982*fract(dot(x,vec2(.06711,.005837))));}
void fragment(){
	vec3 an=abs(n);
	vec2 uv=an.y>.68?p.xz:vec2(an.x>an.z?p.z:p.x,p.y);
	float typ=code.x;
	float big=texture(grain,uv*.105+code.y).r-.5;
	float mid=texture(grain,uv*.65).r-.5;
	float fine=texture(grain,uv*3.6).r-.5;
	float grainy=texture(grain,uv*11.4).r-.5;
	float wear=big*.17+mid*.14+fine*.13+grainy*.12;
	float h=mid*.0011+fine*.00065;
	float rough=.88;
	vec3 base=COLOR.rgb;
	if(typ<4.5){
		bool brick=typ>1.5 && typ<2.5;
		bool cut=abs(typ-1.)<.1;
		vec2 u=uv+vec2(mid,fine)*(cut?.004:(brick?.009:.036));
		float row=u.y/(brick?.084:(cut?.117:.096));
		float j=floor(row);
		float col=u.x/(brick?.195:(cut?.30:.193))+.5*mod(j,2.)+rnd(vec2(j,1.))*.43;
		vec2 local=abs(fract(vec2(col,row))-.5);
		float edge=min((.5-local.x)*2.15,.5-local.y);
		float aa=clamp(fwidth(row)*.38,.01,.46);
		float joint=1.-smoothstep(.018-aa,.082+aa,edge);
		if(typ<.5){ joint*=.82; wear+=.115*mid; }
		float reveal=typ>2.5?smoothstep(.08,.36,big*.7+mid*.24+.15-p.y*.19)*.56:1.;
		wear+=reveal*((rnd(vec2(floor(col),j))-.5)*(cut?.10:.17)-joint*.205);
		h-=reveal*joint*.0011;
		base=mix(base,vec3(.55,.397,.26),.37*(1.-smoothstep(.0,.28,p.y+mid*.08)));
	}else if(typ<5.5){
		wear+=.14*big+.11*grainy;
		h+=.001*grainy;
	}else if(typ<7.5){
		vec2 fibre=uv;
		if(code.y>.5) fibre=fibre.yx;
		wear+=.24*(texture(grain,fibre*vec2(.26,6.5)).r-.5);
		rough=.82;
	}else if(typ<10.5){
		wear+=.10*sin(uv.x*340.)*clamp(1.-fwidth(uv.x)*95.,0.,1.);
	}
	float shade=.849+.052*clamp(p.y,0.,1.)+wear*.58;
	ALBEDO=base*clamp(shade,.58,1.); EMISSION=vec3(.035,.016,.008)*base; if(typ>11.5 && typ<12.5 && abs(code.y-.77)<.01){ EMISSION+=vec3(.113,.038,.009)+evening*vec3(.88,.375,.051); }
	ROUGHNESS=clamp(rough+mid*.12,.69,.96);
	METALLIC=0.;
	vec3 a=cross(dFdy(VERTEX),NORMAL);
	vec3 b=cross(NORMAL,dFdx(VERTEX));
	float det=dot(dFdx(VERTEX),a);
	NORMAL=normalize(NORMAL-sign(det)*(a*dFdx(h)+b*dFdy(h))/max(abs(det),.000001));
}






