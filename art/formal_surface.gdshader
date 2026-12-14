shader_type spatial;
render_mode cull_back;
uniform sampler2D surface_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color=vec4(1.0);
uniform float repeat_scale=.36;
varying vec2 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec3 tex=texture(surface_tex,ground*repeat_scale).rgb;
	ALBEDO=mix(tex,tex*tint.rgb,.42);
	ROUGHNESS=1.;
}
