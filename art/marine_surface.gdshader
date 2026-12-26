shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,specular_disabled;
#include "res://art/wave.gdshaderinc"
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 eye=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	ALBEDO=waves(VIEW,INV_VIEW_MATRIX,vec3(.022,.345,.425),TIME);
	ROUGHNESS=.29;
	float a=.28+.14*(1.-abs(eye.y));
	ALPHA=a*(2.-a);
}
