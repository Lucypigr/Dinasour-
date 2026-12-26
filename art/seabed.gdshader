shader_type spatial;
uniform sampler2D sand : source_color,filter_linear_mipmap,repeat_enable;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 s=pos*1.57;
	float t=TIME*.49;
	vec2 tide=s+sin(s.yx*1.2+t)*.41+sin(s*.67-t)*.55;
	vec2 light=abs(sin(tide*2.8+sin(tide.yx*2.42-t)));
	float caustic=pow(max(light.x,light.y),12.)*.13;
	vec3 tex=texture(sand,pos*.39).rgb;
	ALBEDO=mix(tex,vec3(.38,.68,.65),.56)*vec3(.69,.91,.94)+vec3(.71,1.,.95)*caustic;
	ROUGHNESS=.88;
}
