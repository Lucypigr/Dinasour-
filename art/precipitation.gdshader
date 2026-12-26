shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never;
uniform float seconds;
uniform int mode;
varying float opacity;
void vertex(){
	float key=fract(float(INSTANCE_ID)*.618034);
	bool rain=mode<2;
	vec3 pivot=MODEL_MATRIX[3].xyz;
	float speed=rain?mix(5.6,7.4,key):mix(.61,1.23,key);
	float height=mod(float(INSTANCE_ID)*1.91-seconds*speed,10.);
	pivot.y+=height;
	float gust=sin(seconds*1.07+key*54.);
	if(rain){
		pivot.x-=(mode==1?.297:.11)*height;
	}else{
		pivot.x+=gust*.63;
		pivot.z+=.47*sin(seconds*1.83+key*18.);
	}
	vec2 size=rain?vec2(.019,.345)*(.75+.55*key):vec2(.084,.079)*(.53+key*.78);
	vec2 pixel=VERTEX.xy*size;
	if(rain) pixel.x-=pixel.y*(mode==1?.297:.11);
	if(mode==3)pixel=mat2(vec2(cos(gust),sin(gust)),vec2(-sin(gust),cos(gust)))*pixel;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(pivot,1.)+vec4(pixel,0.,0.));
	opacity=(.72+.27*key)*smoothstep(0.,.45,height)*(1.-smoothstep(9.,10.,height));
}
void fragment(){
	vec2 uv=UV*2.-1.;
	float mask=1.-smoothstep(.18,1.,length(uv));
	if(mode<2){
		ALBEDO=vec3(.79,.898,.91);
		ALPHA=mask*opacity*.57;
	}else if(mode==2){
		ALBEDO=vec3(.94,.971,1.);
		ALPHA=mask*opacity*.91;
	}else{
		ALBEDO=mix(vec3(.51,.231,.067),vec3(.89,.677,.25),UV.y);
		ALPHA=opacity*(1.-smoothstep(.74,1.,abs(uv.x)*1.4+uv.y*uv.y));
	}
}
