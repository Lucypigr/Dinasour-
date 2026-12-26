shader_type spatial;
render_mode cull_back;
#include "res://art/ground_blend.gdshaderinc"
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D land_use : hint_default_black, filter_linear, repeat_disable;
uniform vec3 season_tint = vec3(1.0);
uniform float wetness = 0.0;
uniform float snow_cover = 0.0;
varying vec2 ground;
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),f.x),f.y);
}
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){
	float patch=noise2(ground*0.9)*0.7+noise2(ground*4.0)*0.3;
	float detail=1.0-smoothstep(.012,.065,length(fwidth(ground)));
	float speck=mix(.5,noise2(ground*40.),detail);
	float bank=length((ground-vec2(2.8,-1.7))/vec2(2.15,1.19))+patch*0.10;
	float field=noise2(ground*.13);
	vec3 grass=mix(vec3(.19,.30,.105),vec3(.46,.52,.25),patch*.65+field*.35);
	grass=mix(grass,vec3(.35,.37,.18),smoothstep(.72,.92,noise2(ground*.4))*.30);
	vec3 mud=mix(vec3(.235,.155,.085),vec3(.46,.32,.18),speck);
	ALBEDO=mix(mix(mud,texture(mud_tex,ground*.48).rgb,.78),mix(grass,ground_blend(grass_tex,ground,.34),.67),smoothstep(.97,1.21,bank))*(.87+.13*speck);
	float sun_patch=smoothstep(.21,.77,field*.65+patch*.35);
	ALBEDO *= mix(vec3(.58,.77,.78),vec3(1.07,1.0,.84),sun_patch);
	vec2 cover=texture(land_use,((ground-vec2(0.,1.2))*.5+32.)/128.).rg;
	float grove=smoothstep(.06,.93,cover.r+patch*.13);
	float shoulder=smoothstep(.06,.55,cover.g+patch*.06);
	float swale=smoothstep(.23,.73,field*.68+noise2(ground*.045)*.32);
	ALBEDO*=mix(vec3(.48,.66,.73),vec3(.91,.94,.79),swale);
	ALBEDO=mix(ALBEDO,vec3(.20,.28,.135)*(.68+.49*patch),grove*.86);
	ALBEDO=mix(ALBEDO,mud*.71,shoulder*.82);
	ALBEDO *= season_tint * mix(1.0,.74,wetness);
	ALBEDO = mix(ALBEDO,vec3(.88,.92,.94),smoothstep(.1,.9,snow_cover)*smoothstep(.2,.6,patch));
	ROUGHNESS=mix(1.,.56,wetness);
}
