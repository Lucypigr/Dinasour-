shader_type spatial;
varying vec3 coat_pos;
varying vec3 coat_tint;
uniform float shade = 1.0;
void vertex(){
	coat_pos = VERTEX;
	coat_tint = COLOR.rgb;
}
float hash2(vec2 p){return fract(sin(dot(p,vec2(51.3,127.1)))*32758.54);}
void fragment(){
	vec2 uv=vec2(coat_pos.z*65.0+coat_pos.y*18.0,coat_pos.y*175.0+coat_pos.x*31.0);
	vec2 f=fract(uv);
	float grain=hash2(floor(uv));
	float hair=smoothstep(.05,.40,f.x)*(1.0-smoothstep(.40,.96,f.x))*sin(f.y*3.14159);
	vec3 tint=coat_tint;
	if(OUTPUT_IS_SRGB){tint=pow(max(tint,vec3(.0001)),vec3(.4545));}
	ALBEDO=tint*shade*(.93+.17*(grain-.45)*hair);
	ROUGHNESS=.92;
}
