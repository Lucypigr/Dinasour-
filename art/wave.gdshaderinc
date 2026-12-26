// Analytic ripples use world space to stay continuous across built tiles.
uniform float rainfall=0.;
varying vec3 world;
float drop_ring(vec2 p,float t){
	vec2 cell=floor(p);
	float key=fract(sin(dot(cell,vec2(15.17,32.03)))*3714.51);
	vec2 d=fract(p)-vec2(.35+.3*key,.35+.3*fract(key*12.73));
	float age=fract(t+key);
	float r=length(d)-age*.33;
	return (1.-smoothstep(.003,.022+fwidth(r),abs(r)))*(1.-age);
}
vec3 waves(vec3 view,mat4 inverse_view,vec3 base,float time){
	vec2 p=world.xz;
	vec2 a=vec2(dot(p,vec2(6.5,13.7)),dot(p,vec2(11.8,-8.2)));
	vec2 b=sin(p.yx*vec2(4.2,2.45)+time*vec2(.94,-.72));
	vec2 eddy=sin(a.yx*.325+b+time*.48);
	vec2 rough=cos(a+b*2.6+vec2(1.33,-1.39)*time+eddy*1.71);
	float micro=sin(2.31*a.x+b.x*3.7+rough.y*1.4+time*2.28);
	vec3 n=normalize(vec3(.041*rough.x+.035*b.y,1.,.077*rough.y+.038*micro));
	vec3 eye=normalize((inverse_view*vec4(view,0.)).xyz);
	float sheen=pow(1.-clamp(abs(dot(n,eye)),0.,1.),3.);
	float sky=smoothstep(.1,.95,rough.x*.36+rough.y*.4+b.y*.26);
	float glint=pow(max(0.,dot(n,normalize(vec3(.055,1.,-.117)))),390.);
	vec2 ripple=p*.89+rough*.093;
	float opening=smoothstep(-.6,.72,sin(ripple.x+sin(ripple.y*1.7))+.54*cos(ripple.y*.92));
	vec3 reflected=mix(vec3(.057,.182,.136),vec3(.65,.83,.91),sky*.55+opening*.45);
	vec3 col=mix(base,reflected,.13+sheen*.61)+vec3(.025,.038,.046)*sky+.097*glint;
	if(rainfall>.01)col+=rainfall*.32*drop_ring(p*2.1,time*1.55);
	return col;
}
