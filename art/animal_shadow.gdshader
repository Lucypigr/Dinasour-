shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float d = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.065, 0.095, 0.06);
	ALPHA = (1.0 - smoothstep(0.18, 0.98, d)) * 0.34;
}
