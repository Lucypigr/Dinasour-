shader_type spatial;
render_mode cull_disabled;
#include "res://art/wave.gdshaderinc"
uniform bool radial=false;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float edge=radial?COLOR.r:.62;
	float clear=smoothstep(.51,.99,edge);
	vec3 hue=mix(vec3(.045,.211,.205),vec3(.31,.39,.224),clear);
	ALBEDO=waves(VIEW,INV_VIEW_MATRIX,hue,TIME)*(1.-.31*smoothstep(.93,1.,edge));
	ROUGHNESS=.27;
}
