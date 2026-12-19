shader_type spatial;
render_mode diffuse_burley;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(123.4, 457.21))) * 45376.543);
}

void fragment() {
	// 600 mm staggered concrete slabs, subtle edge weather and anti-aliased joints.
	float row = floor(UV.y / .60);
	vec2 plate = vec2(UV.x + mod(row, 2.0) * .30, UV.y) / .60;
	vec2 d = min(fract(plate), 1.0 - fract(plate));
	float gap = min(d.x, d.y);
	float aa = max(fwidth(gap), .002);
	float joint = 1.0 - smoothstep(.004, .004 + aa, gap);
	float tone = (hash2(floor(plate)) - .5) * .06;
	float grit = (hash2(floor(UV * 545.0)) - .5) * .025;
	float edge = smoothstep(.77, 1., abs(UV.x)) * .035;
	ALBEDO = vec3(.38, .37, .34) + tone + grit - edge - joint * .067;
	ROUGHNESS = .87;
}
