shader_type canvas_item;
render_mode unshaded,blend_disabled;
// The scene buffer has the actual animated silhouettes, procedural materials and weather.
// The tracer sends both the lit frame and the primary material used by its integrator.
uniform sampler2D world : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D guide : filter_linear,repeat_disable;
uniform vec2 shift;
uniform vec2 projection_scale=vec2(1.);
uniform float strength=1.;
uniform float storm;
uniform bool inspect_paths=false;
vec3 tone(vec3 x) {
 x=max(vec3(0.),x*.43);
 return sqrt(clamp(x*(2.51*x+.03)/(x*(2.43*x+.59)+.14),vec3(0.),vec3(1.)));
}
float luma(vec3 c){return dot(c,vec3(.24,.64,.12));}
vec3 response(sampler2D paths,vec2 uv){
 vec3 c=textureLod(paths,uv,0.).rgb;
 vec3 albedo=textureLod(guide,uv,0.).rgb;
 // Divide by the same material under neutral illumination, in the tracer's tone curve.
 vec3 neutral=tone(albedo*1.43);
 vec3 ratio=(c+.106)/(neutral+.106);
 return clamp(ratio,vec3(.54),vec3(1.53));
}
void fragment(){
 vec3 material_color=textureLod(world,SCREEN_UV,0.).rgb;
 vec2 coord=(UV-.5)*projection_scale+.5+shift;
 vec2 tap=vec2(1.3/960.,1.3/540.);
 vec3 illumination=.44*response(TEXTURE,coord);
 illumination+=.14*(response(TEXTURE,coord+tap)+response(TEXTURE,coord-tap)+response(TEXTURE,coord+vec2(tap.x,-tap.y))+response(TEXTURE,coord+vec2(-tap.x,tap.y)));
 float energy=luma(illumination);
 vec3 transport=mix(vec3(energy),illumination,.56);
 vec2 edge=min(coord,1.-coord);
 float coverage=smoothstep(.0,.025,min(edge.x,edge.y));
 // Preserve narrow backlit blades and flashes in water. Never shade the HUD.
 float weight=strength*coverage*(1.-.64*storm)*(1.-.55*smoothstep(.75,1.,luma(material_color)));
 vec3 gain=clamp(transport*1.058,vec3(.73),vec3(1.28));
 // Roll the bright end off per channel, so broad sunlit sand retains its grain.
 vec3 headroom=1.-smoothstep(vec3(.43),vec3(.99),material_color);
 vec3 lit=material_color*(min(gain,vec3(1.))+max(gain-1.,vec3(0.))*headroom);
 COLOR=vec4(inspect_paths?texture(TEXTURE,UV).rgb:mix(material_color,lit,weight),1.);
}