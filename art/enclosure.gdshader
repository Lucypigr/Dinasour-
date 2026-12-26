shader_type spatial;
render_mode cull_disabled;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap, repeat_enable;
varying float finish;
varying float contact;
varying vec3 tint;
void vertex(){
	finish=UV2.x;
	contact=smoothstep(.0,.52,(MODEL_MATRIX*vec4(VERTEX,1.)).y-MODEL_MATRIX[3].y+.15);
	// Compatibility evaluates spatial shading in sRGB. Mesh paint is linear.
	tint=OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	// Palette code is per instance. Rail geometry remains shared across themes.
	if (UV2.y > .5){
		if (INSTANCE_CUSTOM.r > .75) tint=mix(tint,vec3(.62,.345,.167),.74);
		else if (INSTANCE_CUSTOM.r > .25) tint=mix(tint,vec3(.44,.55,.57),.76);
	}
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 tone=tint;
	ROUGHNESS=.66;
	METALLIC=.0;
	if (finish < .5){
		float grain=texture(timber,UV).g;
		tone*=OUTPUT_IS_SRGB ? .49+grain*.93 : .54+grain*2.0;
		ROUGHNESS=.79;
	} else if (finish < 1.5) {
		float grain=texture(cement,UV).r;
		tone*=OUTPUT_IS_SRGB ? .65+grain*.71 : .61+grain*1.5;
		ROUGHNESS=.91;
	} else {
		METALLIC=.32;
		ROUGHNESS=.38;
	}
	ALBEDO=tone*mix(vec3(.73,.76,.71),vec3(1.),contact);
}
