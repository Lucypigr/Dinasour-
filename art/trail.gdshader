shader_type spatial;
uniform sampler2D surface_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D border_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform int finish;
varying vec2 ground;
varying vec2 tile;
varying vec4 edges;
varying vec3 trim;
varying float staff;
varying float turn;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	tile=VERTEX.xz+.5;
	float mask=floor(INSTANCE_CUSTOM.r*16.+.5);
	edges=mod(floor(vec4(mask)/vec4(1.,2.,4.,8.)),2.);
	staff=INSTANCE_CUSTOM.g;
	turn=INSTANCE_CUSTOM.a;
	trim=INSTANCE_CUSTOM.b>.75? vec3(.72,.48,.28) : (INSTANCE_CUSTOM.b>.25? vec3(.61,.69,.66):vec3(.63,.55,.42));
}
void fragment(){
	vec2 uv=mix(ground,ground.yx,turn);
	vec3 stone=texture(surface_tex,uv*.52).rgb;
	vec3 base=texture(border_tex,ground*.67).rgb;
	vec4 sides=vec4(tile.x,1.-tile.x,tile.y,1.-tile.y)+(1.-edges);
	float rim=min(min(sides.x,sides.y),min(sides.z,sides.w));
	float aa=clamp(fwidth(rim)*.62,.001,.04);
	float curb=1.-smoothstep(.057-aa,.057+aa,rim);
	float grout=1.-smoothstep(.004,.006+aa,abs(rim-.058));
	float joint=min(min(tile.x,tile.y),min(1.-tile.x,1.-tile.y));
	if(finish==1){
		// Deck boards meet the local travel direction at right angles.
		float phase=abs(fract((uv.y-.2)*5.)-.5);
		stone*=.94+.06*sin(floor(uv.y*5.)*2.4);
		stone*=1.-.27*smoothstep(.42,.5,phase)*(1.-smoothstep(.06,.16,aa));
	}
	if(finish==2) stone*=.74+.26*smoothstep(.001,.005+aa,joint);
	vec3 coping=trim*(.59+.78*base.r);
	vec3 color=mix(stone,coping,curb);
	color*=1.-.36*grout;
	if(staff>.5){
		float stripe=1.-smoothstep(.014,.017+aa,abs(rim-.104));
		color=mix(color,vec3(.95,.71,.27),stripe);
	}
	// Bevel light and contact along the exposed verge, never across adjoining tiles.
	float bevel=smoothstep(.001,.018+aa,rim);
	float worn=smoothstep(.064,.21,rim);
	color*=mix(.68,1.,bevel)*mix(.84,1.,worn);
	color*=mix(vec3(.91,.88,.79),vec3(1.,.97,.94),.5+.5*sin(ground.y*.66+ground.x*.54));
	ALBEDO=color;
	ROUGHNESS=.89;
}
