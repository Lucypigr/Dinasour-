shader_type spatial;
render_mode cull_back;
uniform vec4 base : source_color = vec4(.6,.6,.4,1.);
varying vec2 ground;
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	float patch=noise2(ground*.8)*.65+noise2(ground*5.)*.35;
	float fleck=hash2(floor(ground*38.));
	ALBEDO=base.rgb*(.73+.42*patch+.10*fleck);
	ROUGHNESS=1.;
}
