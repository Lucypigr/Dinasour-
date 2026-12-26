// World-space patches blend two non-aligned samples without repeating a grid.
// Continuous UV derivatives retain mip selection during camera zoom.
vec3 ground_blend(sampler2D surface_map, vec2 world, float scale) {
	vec2 uv = world * scale;
	vec2 rotated = mat2(vec2(.8,.6),vec2(-.6,.8)) * uv;
	float cell = sin(world.x*.47 + world.y*.19) * cos(world.y*.71 - world.x*.24);
	float weight = smoothstep(-.54,.54,cell + .26*sin(world.y*1.43+world.x*.37));
	vec3 a = texture(surface_map,uv).rgb;
	vec3 b = texture(surface_map,rotated*.723+vec2(.31,.19)).rgb;
	return mix(a,b,weight);
}
