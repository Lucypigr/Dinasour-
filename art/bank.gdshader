shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color,filter_linear_mipmap,repeat_enable;
varying vec2 pos;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pos=w.xz+vec2(.37,.57)*w.y;
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float gravel=texture(rock,pos*1.43).r;
	ALBEDO=COLOR.rgb*(.63+.79*gravel);
	ROUGHNESS=.86;
}
