shader_type spatial;
render_mode cull_back;
#include "res://art/ground_blend.gdshaderinc"
uniform sampler2D surface_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color=vec4(1.0);
uniform sampler2D land_use : hint_default_black, filter_linear, repeat_disable;
uniform bool meadow=false;
uniform bool organic=false;
uniform float repeat_scale=.36;
varying vec2 ground;
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec3 tex=organic ? ground_blend(surface_tex,ground,repeat_scale) : texture(surface_tex,ground*repeat_scale).rgb;
	ALBEDO=mix(tex,tex*tint.rgb,.42);
	if(meadow){
		vec2 cover=texture(land_use,((ground-vec2(0.,1.2))*.5+32.)/128.).rg;
		float mottling=sin(ground.x*.38+sin(ground.y*.7))*cos(ground.y*.31+ground.x*.18);
		float clearing=smoothstep(-.73,.84,mottling*.63+sin(ground.y*.21-ground.x*.13)*.5);
		ALBEDO*=mix(vec3(.39,.56,.68),vec3(.93,.87,.69),clearing);
		ALBEDO*=1.-.54*smoothstep(.025,.95,cover.r);
		ALBEDO=mix(ALBEDO,vec3(.31,.225,.135)*(.72+.42*tex.g),smoothstep(.09,.54,cover.g)*.86);
	}
	ROUGHNESS=1.;
}
