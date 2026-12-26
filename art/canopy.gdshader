shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D spray:source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 season_target : source_color = vec4(0.0);
uniform sampler2D skyline:source_color,filter_linear_mipmap,repeat_disable;
void vertex(){
	if(UV.x>1.5){
		// Undo instance yaw for the overview silhouette. Preserve its centre,
		// scale and world-space wind phase, including during rotated views.
		float scale=max(.0001,length(MODEL_MATRIX[0].xyz));
		vec3 delta=MAIN_CAM_INV_VIEW_MATRIX[0].xyz*UV2.x+MAIN_CAM_INV_VIEW_MATRIX[1].xyz*UV2.y;
		VERTEX+=transpose(mat3(MODEL_MATRIX))*delta/scale-vec3(UV2,0.);
	}
	vec3 p=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float t=TIME*1.37+p.x*.84+p.z*.62;
	VERTEX.x+=sin(t)*VERTEX.y*.005;
	if(UV.x>=0. && UV.x<1.5) VERTEX.z+=sin(t*2.+p.y)*.024*(1.-UV.y);
}
void fragment(){
	vec3 base=COLOR.rgb;
	if(UV.x>1.5){
		vec4 cluster=texture(skyline,UV-vec2(2.,0.));
		if(cluster.a<.48)discard;
		NORMAL=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
		base=cluster.rgb*.87;
		if(base.g>base.r || base.r>base.b*2.) base=mix(base,season_target.rgb,season_target.a);
	}else if(UV.x>=0.){
		vec4 leaf=texture(spray,UV);
		if(leaf.a<.36)discard;
		// The back of a thin leaf receives diffuse light from the sky.
		NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz,.67));
		base=mix(base,season_target.rgb,season_target.a);
		base=min(vec3(.94),base*(.52+.61*leaf.rgb));
	}
	ALBEDO=base;
	ROUGHNESS=.96;
}
