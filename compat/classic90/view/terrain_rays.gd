extends RefCounted
# World-space height field ray tracing. Distances are in map cells. The
# texture contains the final sculpted vertices, including the submerged bed.
const GLSL="""
uniform sampler2D rt_surface : filter_linear, repeat_disable;
uniform vec2 rt_scale;
uniform vec2 rt_bias;
uniform bool rt_on=false;
uniform bool hw_ready=false;
uniform bool live_on=false;
uniform bool dynamic_gi=false;
uniform sampler2D gi_atlas : filter_linear,repeat_disable;
uniform sampler2D live_atlas : filter_linear, repeat_disable;
uniform vec3 live_area;
vec3 indirect_at(vec2 p){
 vec2 u=(p-live_area.xy)/live_area.z+.5;
 vec2 step_uv=vec2(.0035,0.);
 vec3 c=textureLod(gi_atlas,u,0.).rgb*.36;
 c+=.16*(textureLod(gi_atlas,u-step_uv,0.).rgb+textureLod(gi_atlas,u+step_uv,0.).rgb+
          textureLod(gi_atlas,u+step_uv.yx,0.).rgb+textureLod(gi_atlas,u-step_uv.yx,0.).rgb);
 return c*1.5;
}
vec4 moving_light(vec2 p){
 vec2 off=(p-live_area.xy)/max(.01,live_area.z);
 float edge=1.-smoothstep(.42,.5,max(abs(off.x),abs(off.y)));
 return textureLod(live_atlas,.5+off,0.)*edge;
}
uniform sampler2D hw_direct : filter_linear, repeat_disable;
uniform sampler2D hw_bounce : filter_linear, repeat_disable;
uniform vec3 hw_weights;
uniform float hw_match;
uniform vec2 hw_world;
vec4 filtered_light(sampler2D atlas,vec2 pos){
 vec2 du=vec2(1.24)/vec2(textureSize(atlas,0));
 return textureLod(atlas,pos,0.)*.36+.16*(textureLod(atlas,pos+du,0.)+textureLod(atlas,pos-du,0.)+textureLod(atlas,pos+vec2(-du.x,du.y),0.)+textureLod(atlas,pos+vec2(du.x,-du.y),0.));
}
uniform vec3 rt_sun=vec3(.0,1.,.0);
float rt_gap(vec3 p){
 vec2 coord=p.xz*rt_scale+rt_bias;
 if(any(lessThan(coord,rt_bias)) || any(greaterThan(coord,vec2(1.)-rt_bias))) return 1000.;
 return p.y-textureLod(rt_surface,coord,0.).r;
}
// March from the receiver toward the solar disk. A near miss only
// obscures part of the disk, producing a soft transition at silhouettes.
float rt_visibility(vec3 p,vec3 ray){
 float t=.088;
 float visibility=1.;
 for(int i=0;i<19;i++){
  float gap=rt_gap(p+t*ray);
  visibility=min(visibility,smoothstep(-.012,.008+.055*t,gap));
  if(gap<-.012 || gap>9. || t>18.) break;
  t+=clamp(gap*.46,.135,1.24);
 }
 return visibility;
}
"""
const GROUND="""
vec3 rt_ground(vec3 p,vec3 n,vec3 base){
 if(hw_ready && all(greaterThanEqual(p.xz,vec2(0.))) && all(lessThanEqual(p.xz,hw_world))){
  vec2 uv=p.xz/hw_world;
  vec4 dl=filtered_light(hw_direct,uv);
  float direct=dot(dl.rgb,hw_weights);
  if(hw_match<.99) direct=mix(rt_visibility(p+.025*n,rt_sun),direct,hw_match);
  float gi=dot(filtered_light(hw_bounce,uv).rgb,hw_weights);
  vec3 skylight=mix(vec3(.771,.773,.793),vec3(1.015,1.02,1.04),dl.a);
  vec3 colour=base*skylight*mix(vec3(.798,.843,.91),vec3(1.025,1.008,.99),direct);
  float wall=smoothstep(.07,.46,rt_gap(p));
  if(live_on){
   vec4 now=moving_light(p.xz);
   float blend=1.-smoothstep(.39,.5,max(abs(p.x-live_area.x),abs(p.z-live_area.y))/live_area.z);
   // Replace baked visibility within the live footprint to prevent duplicate silhouettes.
   vec3 tracked=base*mix(vec3(.875,.88,.894),vec3(1.),dl.a)*mix(vec3(1.02,1.,.98),vec3(.544,.646,.735),now.a);
   if(dynamic_gi){
    vec3 irradiance=indirect_at(p.xz);
    tracked=base*(vec3(.29,.307,.33)+vec3(.519,.474,.39)*(1.-now.a)+irradiance*.44);
    gi*=1.-blend;
   }
   colour=mix(colour,tracked,blend);
  }
  colour=mix(colour,base*(.85+.16*max(0.,dot(n,rt_sun))),wall);
  return colour+vec3(.122,.071,.031)*gi*(1.-.37*direct);
 }
 vec3 origin=p+.027*n+vec3(0.,.016,0.);
 vec3 axis=normalize(cross(n,abs(n.y)<.96?vec3(0.,1.,0.):vec3(1.,0.,0.)));
 vec3 across=cross(axis,n);
 float shade=0.;
 float bounce=0.;
 for(int k=0;k<6;k++){
  float angle=1.04719755*float(k)+.28;
  vec3 dir=normalize(n*.36+axis*cos(angle)+across*sin(angle));
  float t=.114;
  float last_gap=.03;
  float nearest=1.;
  for(int j=0;j<7;j++){
   float gap=rt_gap(origin+dir*t);
   float vis=smoothstep(-.013,.011+t*.25,gap);
   nearest=min(nearest,mix(vis,1.,smoothstep(.22,2.4,t)));
   if(gap<0.){
    vec3 hit=origin+dir*(t-.42*t*(-gap)/max(.001,last_gap-gap));
    float gx=rt_gap(hit+vec3(.09,0.,0.))-rt_gap(hit-vec3(.09,0.,0.));
    float gz=rt_gap(hit+vec3(0.,0.,.09))-rt_gap(hit-vec3(0.,0.,.09));
    vec3 face=normalize(vec3(gx,.18,gz));
    bounce+=max(0.,dot(face,rt_sun))*(1.-nearest)*max(0.,-dot(face,dir));
    break;
   }
   last_gap=gap;
   t*=1.62;
  }
  shade+=1.-nearest;
 }
 float sun=rt_visibility(origin,rt_sun);
 return base*(1.-.47*shade/6.-.14*(1.-sun))+vec3(.21,.122,.055)*bounce/6.;
}
"""
const WATER="""
// Refract into the actual bed. Refine the first intersection by bisection.
vec3 rt_bottom(vec3 p,vec3 dir,vec3 fallback){
 float gap=rt_gap(p);
 if(gap<=.001 || gap>.65) return fallback;
 float lo=0.;
 float hi=.0;
 for(int i=0;i<10;i++){
  hi+=clamp(gap*.78,.009,.15);
  gap=rt_gap(p+dir*hi);
  if(gap<=0.){
   for(int j=0;j<5;j++){
    float mid=(lo+hi)*.5;
    if(rt_gap(p+dir*mid)>0.) lo=mid; else hi=mid;
   }
   return p+dir*hi;
  }
  lo=hi;
 }
 return fallback;
}
"""
static func bind(mat:ShaderMaterial,map:Texture2D,scale:Vector2,bias:Vector2,sun:Vector3,on:bool):
	mat.set_shader_parameter("rt_on",on and map!=null)
	if not on or map==null: return
	mat.set_shader_parameter("rt_surface",map)
	mat.set_shader_parameter("rt_scale",scale)
	mat.set_shader_parameter("rt_bias",bias)
	mat.set_shader_parameter("rt_sun",sun.normalized())
