shader_type canvas_item;
render_mode unshaded, blend_add;

// One local wave packet per piece of travelled path. Local +Y is the direction
// of travel at emission. R and G carry opposite displacements, B aeration.
uniform sampler2D bathymetry : filter_linear,repeat_disable;
varying vec4 data84;
varying vec2 local84;
varying vec2 axis84;
void vertex(){
	data84=INSTANCE_CUSTOM;
	local84=VERTEX*4.45;
	axis84=normalize(MODEL_MATRIX[1].xy);
}
float bell84(float x){return exp(-x*x);}
void fragment(){
	float age=data84.x;
	float speed=data84.y;
	float weight=data84.z;
	float type=data84.w;
	vec2 q=local84;
	vec2 uv=SCREEN_UV;
	vec2 dir=axis84;
	vec2 worldDelta=vec2(dir.y,-dir.x)*q.x+dir*q.y;
	vec4 field=texture(bathymetry,uv);
	float depth=max(0.,field.g);
	float wet=smoothstep(.02,.48,field.r)*smoothstep(.01,.35,depth);
	if(wet<=0.) discard;
	// A bank interrupts propagation, including across the tips of the island.
	if(dot(q,q)>1.){
		float via=texture(bathymetry,uv-worldDelta*(.5/96.)).r;
		via=min(via,texture(bathymetry,uv-worldDelta*(.75/96.)).r);
		wet*=smoothstep(.0,.37,via);
	}
	float h=0.;
	float bubbles=0.;
	float shallow=smoothstep(.15,3.2,depth);
	if(type>1.5){
		float r=length(q);
		float d=r-.085-age*(.41+.17*shallow);
		h=.18*cos(d*23.)*bell84(d/.23)*exp(-age*1.35);
		bubbles=.48*bell84(d/.055)*exp(-age*2.25);
	}else{
		float raft=step(.5,type);
		float halfBeam=mix(.485,.617,raft);
		float bow=mix(1.39,.81,raft);
		float stern=mix(1.24,.80,raft);
		float s=clamp(speed/1.65,0.,1.);
		float x=abs(q.x);
		// Group velocity increases with speed, limited by the local depth.
		float c=mix(.27,.59,s)*mix(.65,1.,shallow);
		float span=.117+.018*age;
		float lambda=mix(.44,.94,s*s)*mix(.77,1.,shallow);
		float fade=exp(-age*.29)*(1.-smoothstep(4.,6.,age));
		float travel=c*age;
		float flank=halfBeam*mix(.37,.90,raft);
		float spread=flank+travel;
		float longitudinal=q.y-bow+.18*travel;
		float side=x-spread+longitudinal*mix(.41,.12,raft);
		// Short oblique crests intersect the longer transverse train.
		float phase84=6.2831853*(age*speed*.72+q.y*.72)/lambda;
		float arm84=phase84+5.*side/lambda;
		side+=.048*sin(arm84)*smoothstep(.0,1.,age);
		float along=bell84(longitudinal/(.285+.044*age));
		float ridge=bell84(side/span);
		float inner=side+.54*lambda;
		float wave=(ridge-.64*bell84((side+.24*lambda)/span)
			+.48*bell84(inner/span)*smoothstep(.25,1.45,age));
		float folds=cos(arm84+side*4.6/lambda);
		float bowWave=along*(wave*(.75+.23*folds)+.39*folds*bell84((side+.29)/.43)*smoothstep(.1,.8,age));
		// Stern divergence and the shorter transverse waves inside the V.
		float aft=q.y+stern+.15*travel;
		float radius=halfBeam*.86+travel*.79;
		float edge=x-radius;
		float envelope=bell84(aft/(.29+.05*age));
		float crossing=cos(6.2831853*(age*speed*.72+aft*.72-.14*x*x/(.36+travel))/lambda);
		float crossWave=bell84(x/(.46+travel*.52))*crossing;
		edge+=.052*crossing+.046*sin(8.*age+q.x*3.);
		float tail=envelope*(.56*bell84(edge/span)-.43*bell84((edge+.24)/span)+.67*crossWave);
		h=(bowWave+tail)*fade*mix(.29,.215,raft);
		float froth=along*ridge*exp(-age*.90)*(.7+.3*cos(arm84));
		float churn=bell84((x-halfBeam*.41-.076*sin(4.*age+3.*q.x))/(.14+.049*age))*bell84(aft/.31)*exp(-age*.71);
		float rails=bell84(edge/(.105+.046*age))*envelope*exp(-age*.52);
		bubbles=(.30*froth+.23*churn+.136*rails)*mix(1.,.86,raft);
	}
	COLOR=vec4(max(h,0.),max(-h,0.),bubbles,1.)*vec4(vec3(weight*wet),1.);
}
