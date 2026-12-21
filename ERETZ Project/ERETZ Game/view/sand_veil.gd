extends MeshInstance3D
# Integrate airborne sand up to the opaque surface. The front stays anchored
# to the map when the camera moves. No TIME uniform, so pause freezes the dust.
const CODE="""
shader_type spatial;
render_mode unshaded,fog_disabled,depth_draw_never,depth_test_disabled,cull_disabled;
uniform sampler2D z_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec2 flow;
uniform vec2 center;
uniform float radius;
uniform float edge;
uniform float amount;
uniform float run;
uniform sampler2D coast81 : filter_linear, repeat_disable;
uniform bool has_coast81=false;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float field(vec2 uv){ return textureLod(grain,uv,0.).r; }
void fragment(){
	float z=textureLod(z_map,SCREEN_UV,0.).r;
	vec2 ndc=SCREEN_UV*2.-1.;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 q=INV_PROJECTION_MATRIX*vec4(ndc,z,1.);
	vec3 finish=(INV_VIEW_MATRIX*vec4(q.xyz/q.w,1.)).xyz;
	vec3 eye=CAMERA_POSITION_WORLD;
	if(PROJECTION_MATRIX[3][3]>.5) eye=finish+INV_VIEW_MATRIX[2].xyz*40.;
	vec3 ray=finish-eye;
	float dist=max(length(ray),.001);
	float span=min(40.,dist);
	vec2 right=vec2(-flow.y,flow.x);
	float fill=0.;
	float sunlit=0.;
	float seed=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	for(int j=0;j<8;j++){
		vec3 p=finish-ray/dist*((float(j)+.25+.5*seed)*span*.125);
		float x=dot(p.xz-center,flow);
		float y=dot(p.xz-center,right);
		vec2 adv=vec2(x-run,y);
		float base=field(adv*vec2(.036,.045)+p.y*vec2(.013,-.018));
		float rolls=field(vec2((x-run*.81)*.061+p.y*.058,y*.083+base*.21));
		float reach=edge*radius-x+10.*(base-.5)+4.*(rolls-.5);
		float wall=smoothstep(-3.,2.,reach);
		float rim=1.-smoothstep(.0,9.,abs(reach));
		float high=2.+base*4.+rolls*2.+rim*3.;
		float low=1.-smoothstep(.0,1.55,p.y);
		float filaments=field(adv*vec2(.045,.51)+vec2(0.,p.y*.36));
		float source81=1.;
		if(has_coast81){
			float beach81=textureLod(coast81,(p.xz-flow*1.8)/(center*2.),0.).r;
			source81=1.-.82*smoothstep(-.6,1.4,beach81);
		}
		float density=wall*(.11+.89*(1.-smoothstep(high*.2,high,p.y)));
		density*=.17+.71*base+.6*rolls+low*filaments*1.72*source81+rim*1.55;
		fill+=density;
		sunlit+=density*clamp(.13+.065*p.y+.41*rolls,0.,1.);
	}
	float depth=amount*fill*span*.014;
	// Resolve rolling clouds close to the ground separately from high dust.
	vec2 ground=vec2(dot(finish.xz-center,flow),dot(finish.xz-center,right));
	vec2 moving=ground-vec2(run,0.);
	float billow=field(moving*vec2(.042,.085));
	float fold=field(moving*vec2(.14,.18)+billow*.28);
	float crest=field(moving*vec2(.18,.36)+vec2(fold*.45,billow*.27));
	float belt=smoothstep(.28,.74,billow*.53+fold*.32+crest*.15);
	float front=smoothstep(-4.,2.,edge*radius-ground.x+12.*(billow-.5));
	depth+=amount*front*(.12+1.18*belt)*smoothstep(2.,12.,dist);
	vec3 tint=mix(vec3(.46,.235,.086),vec3(.99,.73,.395),sunlit/max(.001,fill));
	ALBEDO=tint*mix(.77,1.16,belt)*(.92+.15*crest);
	ALPHA=clamp(1.-exp(-depth),0.,.89);
}
"""
var dust_mat:=ShaderMaterial.new()
func _init():
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	mesh=quad
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=4096.
	var shader=Shader.new()
	shader.code=CODE
	dust_mat.shader=shader
	dust_mat.render_priority=120
	material_override=dust_mat
	visible=false

func sync(storm:RefCounted,wind:RefCounted,size:Vector2,dust:float,coast=null):
	visible=dust>.003
	if not visible: return
	dust_mat.set_shader_parameter("has_coast81",coast!=null)
	if coast!=null: dust_mat.set_shader_parameter("coast81",coast)
	dust_mat.set_shader_parameter("grain",wind.noise_texture())
	dust_mat.set_shader_parameter("flow",storm.direction)
	dust_mat.set_shader_parameter("center",size*.5)
	dust_mat.set_shader_parameter("radius",size.dot(storm.direction.abs())*.5)
	dust_mat.set_shader_parameter("edge",storm.front)
	dust_mat.set_shader_parameter("run",storm.travel)
	dust_mat.set_shader_parameter("amount",dust)
