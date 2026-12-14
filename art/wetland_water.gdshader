shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_disabled;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float wave=sin(world_pos.x*3.0+world_pos.z*1.4+TIME*1.3)*sin(world_pos.z*3.6-TIME*.9);
 float ripple=pow(max(0.0,sin(world_pos.x*5.8+world_pos.z*2.1+TIME*.8)*sin(world_pos.z*5.2-TIME*.7)),8.0);
 float depth=COLOR.r;
 ALBEDO=mix(vec3(.15,.65,.68),vec3(.025,.34,.46),depth)+wave*.025+ripple*.045;
 ROUGHNESS=.30;
 ALPHA=mix(.25,.43,depth)+ripple*.035;
}
