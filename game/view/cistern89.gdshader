shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform float clock_s;
uniform float rain;
uniform float depth_m;
uniform float dip_z;
uniform vec2 yard_hit;
uniform bool domestic=false;
uniform vec2 inner_core=vec2(.955,.884);
uniform float inner_bend=.104;
uniform bool eight_sides=false;
uniform float dip_age = 10.;
varying vec2 point;

void vertex(){
	point = VERTEX.xz;
}

float hash(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
	           mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float bank(vec2 p){
	vec2 q=abs(p);
	if(eight_sides){
		float k=0.70710678;
		q=vec2(max(q.x,q.y),min(q.x,q.y));
		if(q.y>q.x*.41421356) q=vec2(q.x+q.y,q.x-q.y)*k;
		vec2 side=q-vec2(inner_core.x,inner_core.x*.41421356);
		return inner_bend-length(max(side,vec2(0.)))-min(side.x,0.);
	}
	vec2 d=q-inner_core;
	return inner_bend-length(max(d,vec2(0.)))-min(max(d.x,d.y),0.);
}
// Возмущение нормали от расходящихся затухающих волн.
vec2 pulse(vec2 v,float radius,float spread,float rate){
	float d=length(v);
	float q=(d-radius)/spread;
	return v/max(.001,d)*cos(rate*q)*exp(-q*q);
}
void fragment(){
	vec2 p=point;
	float edge=bank(p);
	if(edge<-.023) discard;
	float t=clock_s;
	float cover=smoothstep(.0,.11,edge);
	float a=noise2(p*3.6+vec2(.13,-.07)*t);
	float b=noise2(p*7.4+vec2(-.16,.21)*t+1.7*a);
	vec2 slope=vec2(sin(11.*p.x+6.*p.y+1.04*t+5.*b),cos(15.*p.y-4.*p.x-.86*t+4.*a));
	slope+=.63*vec2(cos(p.y*31.+19.*p.x+t*1.47+6.*a),sin(34.*p.x-17.*p.y-1.8*t+5.*b));
	slope+=.45*vec2(noise2(p*48.+.44*t)-.5,noise2(p*47.-.62*t)-.5);
	slope*=(.027+.014*rain)*(.47+.53*cover);
	if(rain>.005){
		vec2 cells=p*3.8;
		for(int j=-1;j<=1;j++){
			for(int i=-1;i<=1;i++){
				vec2 id=floor(cells)+vec2(float(i),float(j));
				float cycle=t*1.63+hash(id);
				vec2 key=id+floor(cycle)*vec2(9.1,15.8);
				vec2 center=id+vec2(hash(key+7.1),hash(key-4.2));
				float age=fract(cycle);
				float visible=smoothstep(.0,.18,rain-hash(key+3.8));
				slope+=.155*visible*(1.-age)*pulse(cells-center,.67*age,.115,2.75);
			}
		}
	}
	if(dip_age<2.){
		vec2 d=p-(domestic?yard_hit:vec2(-.27,dip_z));
		slope+=.165*exp(-1.93*dip_age)*pulse(d,.044+.62*dip_age,.118,7.);
	}
	if(!domestic && rain>.005){
		vec2 flow=p-vec2(0.,-.663);
		float d=length(flow);
		slope+=flow/max(.002,d)*(.21*rain)*exp(-3.7*d)*cos(d*65.-t*12.);
	}
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float facing=clamp(dot(eye,n),0.,1.);
	vec3 ray=reflect(-eye,n);
	float wall_h=.766-depth_m;
	vec2 projected=p+ray.xz*wall_h/max(.12,ray.y);
	float reflected_edge=bank(projected);
	float sky=smoothstep(-.03,.03,reflected_edge);
	float clouds=noise2(ray.xz*5.7+vec2(t*.015,1.7));
	vec3 reflected=mix(vec3(.26,.32,.28),vec3(.88,.71,.48),smoothstep(-.21,-.02,reflected_edge));
	reflected=mix(reflected,mix(vec3(.44,.65,.73),vec3(.90,.88,.75),clouds),sky);
	vec2 floor_p=p+slope*.58;
	float caustic=pow(clamp(1.-abs(noise2(floor_p*6.+.062*t)-.48)*5.,0.,1.),3.);
	float riser=floor((.96-floor_p.y)/.202);
	float stair=domestic?0.:step(.155,floor_p.y)*(1.-smoothstep(.565,.585,abs(floor_p.x)));
	float depth=max(.01,depth_m-stair*(.554-.135*riser))/max(.68,facing);
	// На мелководье видны швы плит дна, слегка смещённые преломлением.
	vec2 tile=floor_p/vec2(.229,.114);
	tile.x+=.5*mod(floor(tile.y),2.);
	vec2 seam=smoothstep(vec2(.37,.33),vec2(.495),abs(fract(tile)-.5));
	float joint=max(seam.x,seam.y);
	vec3 shallow=vec3(.397,.457,.369)*(.98+.08*hash(floor(tile))-.155*joint);
	shallow=mix(shallow,vec3(.42,.52,.44)*(.94+.055*joint),stair);
	vec3 bed=mix(shallow,vec3(.216,.425,.427),smoothstep(.0,.16,depth));
	bed=mix(bed,vec3(.046,.21,.24),smoothstep(.065,.65,depth));
	bed+=vec3(.112,.108,.064)*caustic*(1.-smoothstep(.05,.54,depth));
	bed*=.93+.18*a;
	float shade=smoothstep(-.04,.085,bank(p+vec2(-.46,.32)*wall_h));
	bed*=mix(.60,1.,shade)*(.69+.31*cover);
	float fresnel=.17+.72*pow(1.-facing,3.);
	float glint=smoothstep(.994,.9999,dot(ray,normalize(vec3(-.51,.58,-.64))));
	vec3 col=mix(bed,reflected,fresnel);
	col+=vec3(1.,.85,.57)*glint*.25*sky;
	col+=vec3(.83,.92,.85)*smoothstep(.067,.163,length(slope))*.31;
	float pool_hit=length((p-vec2(0.,-.663))*vec2(.84,1.));
	if(!domestic) col+=vec3(.56,.69,.63)*rain*(1.-smoothstep(.008,.138,pool_hit))*(.43+.67*noise2(p*62.+t*3.));
	col+=vec3(.085,.094,.081)*exp(-abs(edge-.012)*161.);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO=col;
	ROUGHNESS=.26+.08*rain;
	SPECULAR=.22;
	EMISSION=col*.084;
}
