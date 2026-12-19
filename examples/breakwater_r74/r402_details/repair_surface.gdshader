shader_type spatial;

void fragment() {
	vec2 stone = floor(UV * 145.0);
	float fleck = fract(sin(dot(stone, vec2(12.9898, 78.233))) * 43758.5453);
	float shade = smoothstep(0.09, 0.87, fleck);
	float zones = sin(UV.x * 38.0 + cos(UV.y * 22.0)) * 0.009;
	ALBEDO = vec3(0.067, 0.064, 0.060) + shade * vec3(0.077, 0.071, 0.059) + zones;
	ROUGHNESS = 0.93 - shade * 0.12;
}
