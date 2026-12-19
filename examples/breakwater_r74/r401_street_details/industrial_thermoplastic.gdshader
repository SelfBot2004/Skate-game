shader_type spatial;

void fragment() {
	vec2 grains = floor(UV * 195.0);
	float serial = fract(sin(dot(grains, vec2(97.37, 39.14))) * 41358.29);
	float edge = smoothstep(0.031, 0.0505, abs(UV.y));
	float wear = smoothstep(0.18, 0.81, serial);
	vec3 pigmented = mix(vec3(0.48, 0.458, 0.39), vec3(0.79, 0.779, 0.708), wear);
	ALBEDO = pigmented * (1.0 - 0.15 * edge);
	ROUGHNESS = mix(0.93, 0.67, wear * 0.65);
}
