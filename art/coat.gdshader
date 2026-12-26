shader_type spatial;
varying vec3 coat_tint;
uniform float shade = 1.0;
void vertex(){
	coat_tint = COLOR.rgb;
}
float grain(vec2 p) {
	vec3 x=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	x+=dot(x,x.yzx+19.19);
	return fract((x.x+x.y)*x.z);
}
float fiber(vec2 p){
	p.x+=grain(vec2(floor(p.y),7.));
	vec2 local=fract(p);
	float taper=4.*local.x*(1.-local.x);
	float edge=abs(local.y-.5+.19*(local.x-.5));
	return (grain(floor(p))-.47)*taper*(1.-smoothstep(.03,.45,edge));
}
void fragment(){
	vec3 tint=coat_tint;
	if(OUTPUT_IS_SRGB){tint=pow(max(tint,vec3(.0001)),vec3(.4545));}
	vec2 under=UV*vec2(36.,154.);
	float detail=1.-smoothstep(.3,1.6,length(fwidth(under)));
	float guard=fiber(under)+.58*fiber(under*1.57+vec2(.36,.44));
	float mantle=sin(UV.x*17.+UV.y*6.)*sin(UV.y*28.-UV.x*4.);
	float fur=smoothstep(.19,.41,tint.r);
	ALBEDO=tint*shade*(.96+fur*(.33*guard*detail+.047*mantle));
	ROUGHNESS=mix(.38,.93,fur);
}
