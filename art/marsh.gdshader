shader_type spatial;
render_mode cull_disabled;
varying float tip;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tip = UV.y;
	float gust = sin(dot(p.xz,vec2(1.4,0.65)) + TIME * 1.9);
	VERTEX.xz += vec2(.16,.06) * gust * VERTEX.y * tip;
	// Blend facing directions within a tuft to keep backlit blades translucent.
	NORMAL = normalize(vec3(NORMAL.x * .24, 1., NORMAL.z * .24));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb * mix(.53,.89,tip);
	ROUGHNESS = .87;
}
