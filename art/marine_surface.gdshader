shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,unshaded;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float wave=sin(world_pos.x*2.4+world_pos.z*1.5+TIME*.72)*cos(world_pos.z*2.0-world_pos.x*.9-TIME*.56);
 float glint=smoothstep(.77,.99,wave);
 ALBEDO=mix(vec3(.12,.51,.67),vec3(.48,.83,.89),glint*.55);
 ALPHA=.25+glint*.12;
}
