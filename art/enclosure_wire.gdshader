shader_type spatial;
render_mode cull_disabled;
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec2 v=(UV-.5)*vec2(1.9,1.35);
	vec2 p=vec2(v.x+v.y,v.x-v.y)*8.;
	vec2 pitch=fwidth(p);
	vec2 d=abs(fract(p)-.5);
	float footprint=max(pitch.x,pitch.y);
	float wire=1.-smoothstep(.023,.04+min(footprint*.44,.21),min(d.x,d.y));
	// Filter to a subdued veil before the weave falls below one screen pixel.
	float coverage=mix(wire,.15,smoothstep(.35,1.,footprint));
	ALBEDO=vec3(.06,.097,.088);
	ROUGHNESS=.5;
	METALLIC=.4;
	ALPHA=coverage*.9;
}
