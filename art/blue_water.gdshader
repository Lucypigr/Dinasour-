shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

// Behind the model in the two orthographic catalog viewports.
void fragment(){
	vec2 p=SCREEN_UV;
	float x=p.x+.24*p.y;
	float shafts=.5+.24*sin(34.*x+sin(7.*x))+.14*cos(57.*x)+.11*sin(91.*x);
	vec3 sea=mix(vec3(.018,.091,.129),vec3(.062,.296,.343),pow(1.-p.y,1.6));
	sea+=vec3(.078,.13,.128)*shafts*pow(1.-p.y,2.);
	float caustic=abs(sin(26.*x+5.*sin(7.*p.x+12.*p.y))+cos(70.*p.y+cos(17.*x)));
	sea+=vec3(.018,.066,.063)*exp(-caustic*6.)*smoothstep(.76,.98,p.y);
	ALBEDO=sea;
}
