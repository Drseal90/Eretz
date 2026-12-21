// GLSL 450 helper functions. Include in your own shader after #version.
// No engine-specific bindings. Texture data is linear except baked color (sRGB).
const float WATER_PERIOD=6.4;
const float WATER_TILE=8.0;
const float WATER_FRAMES=64.0;
// Atlas is 8x8 row-major with top-left origin. Input UV axes follow PNG X right,Y down.
// Manual bilinear within a periodic frame, avoiding atlas neighbor bleed.
vec4 seaFrame(sampler2D tex, vec2 uv, int frame) {
    ivec2 tile=ivec2(frame%8,frame/8)*256;
    vec2 p=fract(uv)*256.0-0.5;
    ivec2 a=ivec2(floor(p)); vec2 f=fract(p);
    ivec2 i0=(a+ivec2(256))%256;
    ivec2 i1=(a+ivec2(257))%256;
    return mix(mix(texelFetch(tex,tile+i0,0),texelFetch(tex,tile+ivec2(i1.x,i0.y),0),f.x),
               mix(texelFetch(tex,tile+ivec2(i0.x,i1.y),0),texelFetch(tex,tile+i1,0),f.x),f.y);
}
vec4 seaAnim(sampler2D tex, vec2 uv, float t) {
    float f=fract(t/WATER_PERIOD)*WATER_FRAMES;
    int a=int(floor(f)); return mix(seaFrame(tex,uv,a),seaFrame(tex,uv,(a+1)%64),fract(f));
}
vec3 seaNormal(sampler2D tex, vec2 uv, float t) {
    return normalize(seaAnim(tex,uv,t).rgb*2.0-1.0);
}
float seaHeight(sampler2D tex,vec2 uv,float t) {return (seaAnim(tex,uv,t).r-0.5)*0.60;}
vec3 srgbLinear(vec3 s) {return mix(s/12.92,pow((s+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),s));}
// Inputs are actual depth in meters, bottom color in linear RGB and caustic intensity [0,1].
// This is an artistic Beer-Lambert-inspired starting point, not measured Red Sea optics.
vec3 seaTransmission(float depth,vec3 bottom,float caustic) {
    float d=max(depth,0.0);
    vec3 shallow=srgbLinear(vec3(103,200,200)/255.0);
    vec3 deep=srgbLinear(vec3(16,75,112)/255.0);
    vec3 scatter=mix(shallow,deep,1.0-exp(-d/3.0));
    vec3 tr=exp(-vec3(.70,.24,.16)*d);
    return bottom*tr*(1.0+0.55*caustic*exp(-d/2.8))+scatter*(1.0-tr);
}
float seaFresnel(vec3 n,vec3 viewDir) {float c=clamp(dot(n,viewDir),0.0,1.0);return 0.0204+0.9796*pow(1.0-c,5.0);}
// Compose with environment reflection, shadowing, sun specular and depth-aware refraction in your renderer.
// For distant water, use mipmapped texture arrays instead of texelFetch atlases to avoid aliasing.
