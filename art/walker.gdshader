shader_type spatial;
// UV2.x identifies limbs in a single distant mesh. No motion from elapsed
// shader time, so pausing, changing speed and standing in line preserve pose.
uniform vec2 stride;
void vertex(){
	float limb = UV2.x;
	if(abs(limb) > .5){
		float swing = sign(limb)*stride.x;
		if(abs(limb)<1.5){
			float influence=1.-smoothstep(.08,.88,VERTEX.y);
			VERTEX.z+=swing*influence;
			VERTEX.y+=max(0.,sign(limb)*stride.y)*influence;
		}else{
			VERTEX.z-=swing*.62*(1.-smoothstep(.75,1.35,VERTEX.y));
		}
	}
}
void fragment(){
	ALBEDO=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ROUGHNESS=.94;
}
