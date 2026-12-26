shader_type spatial;
render_mode cull_disabled;
// Applied only during animal observation. Dissolve the segment between
// the camera and swimmer, retaining the surrounding gallery structure.
uniform float subject_depth;
varying vec3 tone;
void vertex(){
	tone=OUTPUT_IS_SRGB?sqrt(COLOR.rgb):COLOR.rgb;
}
void fragment(){
	if(-VERTEX.z < subject_depth){
		vec2 radius=(SCREEN_UV-.5)/vec2(.37,.30);
		float coverage=smoothstep(.68,1.16,length(radius));
		float threshold=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(coverage<=threshold) discard;
	}
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=tone;
	ROUGHNESS=.38;
	METALLIC=.32;
}
