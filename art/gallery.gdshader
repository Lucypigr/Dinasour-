shader_type spatial;
render_mode cull_disabled,depth_draw_never,blend_mix,specular_disabled;
uniform bool laminated=false;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float edge=pow(1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.),4.);
	float light=.5+.5*cos(dot(world.xz,vec2(2.2,3.57))+world.y*4.+TIME*.38);
	ALBEDO=mix(vec3(.04,.45,.52),vec3(.6,.89,.92),edge*.7+light*.13);
	EMISSION=vec3(.013,.073,.099);
	float a=.17+.25*edge;
	ALPHA=laminated?a*(2.-a):a;
	ROUGHNESS=.22;
}
