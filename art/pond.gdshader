shader_type spatial;
varying vec2 water_pos;
void vertex(){water_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 p=water_pos-vec2(2.8,-1.7);
	float bank=clamp(length(p/vec2(2.,1.05)),0.,1.);
	float ripple=sin(p.y*30.+sin(p.x*5.+TIME)*1.4+TIME*2.)*.5+.5;
	float streak=smoothstep(.86,1.,ripple)*(.5+.5*sin(p.x*9.+p.y*2.+TIME));
	ALBEDO=mix(vec3(.055,.19,.17),vec3(.26,.39,.26),bank*bank)+streak*.055;
	ROUGHNESS=.36;
}
