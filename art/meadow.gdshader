shader_type spatial;
render_mode cull_back;
varying vec2 ground;
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){
	float patch=noise2(ground*0.9)*0.7+noise2(ground*4.0)*0.3;
	float speck=noise2(ground*40.);
	float bank=length((ground-vec2(2.8,-1.7))/vec2(2.15,1.19))+patch*0.10;
	vec3 grass=mix(vec3(.17,.23,.095),vec3(.44,.48,.235),patch);
	vec3 mud=mix(vec3(.235,.155,.085),vec3(.46,.32,.18),speck);
	ALBEDO=mix(mud,grass,smoothstep(.97,1.21,bank))*(.92+.12*speck); ROUGHNESS=1.;
}
