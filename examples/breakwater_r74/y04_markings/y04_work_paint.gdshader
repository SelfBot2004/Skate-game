shader_type spatial;
render_mode cull_disabled;
varying vec2 pad_xz;

float speck(vec2 sample_at) {
	vec3 p = fract(sample_at.xyx * .1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	pad_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Stable distant colour, close flecking. Hides the idea of freshly
	// painted parking lines in a high-wear service work zone.
	float avg = speck(floor(pad_xz*256.0));
	float distance_fade = 1.0 - smoothstep(4.0,14.0,length(VERTEX));
	ALBEDO = COLOR.rgb * mix(.84, .68 + .27*avg, distance_fade);
	ROUGHNESS = .95;
	SPECULAR = .17;
}
