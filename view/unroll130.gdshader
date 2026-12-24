shader_type canvas_item;
render_mode unshaded;
uniform sampler2D city : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform vec2 sheet_origin;
uniform vec2 sheet_size;
uniform float progress;
uniform float seam;
uniform float height;
uniform float radius;
uniform float mid;
float grain(vec2 p){
 return fract(52.982*fract(dot(floor(p),vec2(.06711,.005837))));
}
float lum(vec3 c){return dot(c,vec3(.299,.587,.114));}
uniform int style=0;
float field(vec2 p){
 vec2 k=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(grain(k),grain(k+vec2(1,0)),f.x),mix(grain(k+vec2(0,1)),grain(k+vec2(1)),f.x),f.y);
}
float mist(vec2 p){
 return .51*field(p)+.27*field(p*2.13)+.15*field(p*4.37)+.07*field(p*9.);
}
vec3 variation(vec2 uv,vec3 town,vec3 sand,vec3 mapcol,vec3 rod,float t){
 vec2 p=(uv-.5)*vec2(1.78,1.);
 float r=length(p);
 float a=atan(p.y,p.x+.00001);
 float n=mist(p*6.);
 float m=mist(p*17.);
 float q=smoothstep(.0,1.,t);
 float fade=smoothstep(0.,.16,t)*(1.-smoothstep(.8,1.,t));
 vec3 gold=vec3(1.,.69,.25),cream=vec3(1.,.885,.68);
 vec3 old=mix(town,sand,fade*.69);
 vec3 c=town;
 if(style==1){
  float d=abs(p.x)-(q*1.06-.075);
  c=mix(old,mapcol,1.-smoothstep(-.01,.01,d));
  c*=1.-.54*exp(-abs(d)/.068)*fade;
  float x=clamp(d/.043,-1.,1.);
  vec3 wood=texture(atlas,vec2(.978+.012*asin(x)+.002*sin(34.*t),uv.y)).rgb;
  c=mix(c,wood*(.94-.28*x-.28*x*x),1.-smoothstep(.92,1.,abs(x)));
 }else if(style==2){
  float d=min(min(length(p-vec2(-.37,.06)),length(p-vec2(.36,-.19))+.13),length(p-vec2(.46,.34))+.26)+.38*(n-.5)+.09*(m-.5)-1.4*t+.24;
  c=mix(old,vec3(.08,.041,.023),1.-smoothstep(-.08,.05,d));
  c=mix(c,mapcol,1.-smoothstep(-.22,-.072,d));
 }else if(style==3){
  vec2 wind=p*3.8+vec2(t*2.,t*.6);
  float clouds=mist(wind)+.22*mist(wind*3.1);
  float veil=smoothstep(.03,.47,t)*(1.-smoothstep(.52,.98,t));
  c=mix(town,mapcol,smoothstep(.42,.57,t));
  c=mix(c,mix(vec3(.42,.49,.57),vec3(1.09,1.03,.95),clouds),smoothstep(.66,1.08,clouds+veil*1.28)*veil);
 }else if(style==4){
  float dust=mist(vec2(p.x*4.-12.*t,p.y*28.+n*2.));
  float d=uv.x+.24*p.y+.25*dust+.13*n-2.05*t+.26;
  c=mix(old,mapcol,1.-smoothstep(-.24,.03,d));
  c=mix(c,mix(vec3(.62,.31,.12),cream,dust),fade*(1.-smoothstep(.02,.46,abs(d+.04)))*(.74+.26*grain(uv*1800.+t*413.)));
 }else if(style==5){
  float d=r-1.22*q+.06;
  float sun=pow(abs(cos(8.*a)),8.);
  c=mix(old,mapcol,1.-smoothstep(-.07,.04,d));
  c+=gold*fade*(.7*exp(-abs(d)*24.)+.44*sun*exp(-abs(d)*6.)+exp(-abs(d-.052)*300.)+.7*exp(-abs(d-.066)*370.));
 }else if(style==6){
  float band=floor(uv.y*14.);
  float f=fract(uv.y*14.);
  float d=mix(uv.x,1.-uv.x,mod(band,2.))+abs(band-6.5)*.046-t*1.63+.1;
  c=mix(old,mapcol,1.-smoothstep(-.01,.01,d));
  c*=1.-fade*(.33*exp(-abs(d)*24.)+.33*pow(abs(2.*f-1.),8.));
  c+=cream*.72*exp(-abs(d)*180.);
 }else if(style==7){
  float d=uv.y+.073*sin(11.*p.x+t*12.)+.18*n+.1*m+1.75*t-1.45;
  c=mix(town,mapcol,smoothstep(-.03,.19,d));
  c=mix(c,vec3(.025,.42,.49)+.29*m,fade*(1.-smoothstep(.03,.22,abs(d))));
  c+=cream*fade*(1.-smoothstep(.0,.06,abs(d+.028)))*(.42+.57*m);
 }else if(style==8){
  vec2 v=vec2(p.x+p.y,p.y-p.x)*9.;
  vec2 cell=floor(v);
  vec2 tile=abs(fract(v)-.5);
  float s=smoothstep(.0,.26,t*1.47-.43*r-.4*grain(cell));
  float k=abs(2.*s-1.);
  c=mix(town,mapcol,step(.5,s));
  c=mix(vec3(.17,.083,.042),c,1.-smoothstep(k*.5,k*.5+.01,tile.x));
  c+=gold*(1.-k)*.66*exp(-abs(tile.x-k*.5)*110.);
 }else if(style==9){
  float night=smoothstep(.0,.41,t)*(1.-smoothstep(.54,1.,t));
  vec2 grid=p*55.;
  float star=step(.9,grain(grid))*pow(max(0.,1.-length(fract(grid)-.5)*2.),7.);
  c=mix(town,mapcol,smoothstep(.38,.55,t));
  c=mix(c,vec3(.018,.047,.13)+vec3(.07,.19,.26)*n+vec3(.25,.28,.47)*lum(c),night*.94);
  c+=night*(star*cream*2.6+gold*exp(-abs(r-1.3*t+.28)*22.)*.57);
 }else{
  float d=uv.x*.7+uv.y*.3+.42*(n-.5)+.16*(m-.5)+.33-1.69*t;
  c=mix(old,mapcol,1.-smoothstep(-.01,.01,d));
  c*=1.-.88*fade*exp(-abs(d)*17.);
  c+=fade*(vec3(1.,.24,.025)*1.56*exp(-abs(d)*44.)+cream*exp(-abs(d)*202.));
 }
 return mix(mix(town,c,smoothstep(.0,.07,t)),mapcol,smoothstep(.91,1.,t));
}
void fragment(){
 vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
 float dx=pixel.x-seam;
 float dy=(pixel.y-mid)/height;
 float inside=1.-smoothstep(.495,.5,abs(dy));
 float advance=smoothstep(.0,.76,progress);

 vec2 uv=SCREEN_UV;
 vec3 base=texture(city,uv).rgb;
 float l=lum(base);
 vec2 px=SCREEN_PIXEL_SIZE*1.4;
 float edge=abs(l-lum(texture(city,uv+vec2(px.x,0)).rgb))+abs(l-lum(texture(city,uv+vec2(0,px.y)).rgb));
 float fleck=grain(pixel);
 vec3 sand=mix(vec3(.21,.10,.04),vec3(1.,.845,.59),smoothstep(.01,.84,l));
 sand-=min(.46,edge*1.6)+(fleck-.5)*.07;
 vec3 land=mix(base,sand,advance*.94);
 float curl=style==0 ? clamp(1.+dx/(radius*3.),0.,1.) : 0.;
 vec2 chart=(pixel-sheet_origin)/sheet_size;
 chart.x-=curl*curl*radius*.56/sheet_size.x;
 vec3 paper=texture(atlas,chart).rgb;
 if(any(lessThan(chart,vec2(0.))) || any(greaterThan(chart,vec2(1.)))) paper=vec3(.063,.157,.153);
 paper*=1.-.29*curl;
 float reveal=(1.-smoothstep(-2.,2.,dx))*inside;
 float blend=smoothstep(.01,.56,progress+(.5-fleck)*.04);
 vec3 result=mix(land,paper,reveal*blend);
 result*=1.-.46*inside*exp(-abs(dx-radius*.49)/(radius*1.22));
 // Cylindrical paper roll, using the painted right edge of the same scroll.
 float u=dx/radius;
 float cover=(1.-smoothstep(.93,1.,abs(u)))*inside;
 vec2 cyl=vec2(.978+.012*asin(clamp(u,-1.,1.))+.002*sin(progress*38.),dy+.5);
 vec3 roll=texture(atlas,cyl).rgb;
 roll*=.70+.36*sqrt(max(0.,1.-u*u))-.21*u;
 roll+=vec3(.15,.11,.055)*exp(-15.*(u+.42)*(u+.42));
 result=mix(result,roll,cover);
 if(style>0) result=variation(uv,base,sand,paper,roll,progress);
 COLOR=vec4(result,1.);
}