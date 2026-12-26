shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,specular_disabled;
#include "res://art/wave.gdshaderinc"
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float deep=smoothstep(.0,.78,COLOR.r);
	vec3 hue=mix(vec3(.22,.405,.29),vec3(.023,.204,.23),deep);
	ALBEDO=waves(VIEW,INV_VIEW_MATRIX,hue,TIME);
	ROUGHNESS=.32;
	ALPHA=mix(.49,.63,deep);
}
