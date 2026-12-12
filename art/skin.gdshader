shader_type spatial;
uniform vec4 base : source_color = vec4(.5,.4,.3,1.);
uniform int pattern = 0;
varying vec3 local_pos;
void vertex(){local_pos=VERTEX;}
void fragment(){
	vec3 p=local_pos;
	float fleck=fract(sin(dot(floor(p*75.),vec3(12.9898,78.233,37.719)))*43758.5453);
	vec3 color=base.rgb*(.87+.15*fleck+.12*abs(p.y));
	if(pattern==1){
		float band=sin(p.x*29.+sin(p.y*13.)*1.7+sin(p.z*12.)*.8);
		color=mix(color,vec3(.095,.074,.043),smoothstep(.72,.92,band));
		color=mix(color,vec3(.78,.67,.46),smoothstep(.07,.46,-p.y)*.55);
	}else if(pattern==2){
		color*=.91+.09*sin(p.x*35.+p.y*42.);
	}else if(pattern==3){
		color*=.84+.18*sin(p.x*16.+sin(p.z*20.)*.8);
	}
	ALBEDO=color;
	ROUGHNESS=.91;
}
