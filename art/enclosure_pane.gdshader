shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	float border=1.-smoothstep(.006,.014,edge);
	// Ceramic dots make both surfaces visible to visitors and birds.
	vec2 p=UV*vec2(29.,24.);
	float dots=(1.-smoothstep(.08,.17,length(fract(p)-.5)))*step(.43,UV.y)*step(UV.y,.55);
	ALBEDO=mix(vec3(.15,.39,.37),vec3(.84,.98,.97),UV.y*.66+dots*.3);
	ROUGHNESS=.14;
	ALPHA=min(.88,.15+.11*UV.y+.54*rim+.34*border+dots*.6);
}
