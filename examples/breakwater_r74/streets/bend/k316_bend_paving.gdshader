shader_type spatial;

uniform vec4 old_paving : source_color = vec4(0.467, 0.498, 0.506, 1.0);
uniform sampler2D aggregate_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate_packed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weld_z = 168.0;
uniform vec2 trench_centre = vec2(-221.5, 160.15);
uniform vec2 shoulder_centre = vec2(-216.6, 158.72);
varying vec3 p_world;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), t.x),
		mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1)), t.x), t.y);
}

float rounded_box(vec2 p, vec2 bound, float radius) {
	vec2 q = abs(p) - bound + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void vertex() {
	p_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = p_world.xz;
	float fade = smoothstep(0.12, 2.40, weld_z - p.y);
	vec2 uv_a = p / 1.18;
	vec2 uv_b = vec2(0.64 * p.x - 0.77 * p.y, 0.77 * p.x + 0.64 * p.y) / 1.57 + vec2(0.23, -0.78);
	float broad = noise2(p * 0.11);
	float fine = noise2(p * 0.37 + vec2(5.6, -1.8));
	float stagger = smoothstep(0.28, 0.73, noise2(p * 0.24 + vec2(9.7, -19.1)));
	vec3 aggregate = mix(texture(aggregate_albedo, uv_a).rgb,
		texture(aggregate_albedo, uv_b).rgb, stagger);
	// Luminance of the scanned grit modulates colour, not the base profile.
	float relative_grit = clamp(dot(aggregate, vec3(0.2126, 0.7152, 0.0722)) / 0.091, 0.34, 2.3);
	vec3 colour = old_paving.rgb * ((0.89 + 0.17*broad + 0.10*fine) * mix(0.83, relative_grit, 0.37));

	// One repaired utility saw cut, one irregular shoulder pothole fill.
	mat2 alignment = mat2(vec2(0.928, -0.372), vec2(0.372, 0.928));
	vec2 a = transpose(alignment) * (p - trench_centre);
	vec2 b = transpose(alignment) * (p - shoulder_centre);
	float ripped = (noise2(p * 16.0) - 0.5) * 0.033;
	float trench_d = rounded_box(a + vec2(0.035*a.y, 0.0), vec2(0.28, 1.18), 0.042) + ripped * 0.43;
	b.y += b.x*b.x*0.25;
	float patch_d = (length(b / vec2(0.54, 0.29)) - 1.0) * 0.29 + ripped;
	float d = min(trench_d, patch_d);
	float aa = clamp(fwidth(d)*0.7, 0.003, 0.09);
	float fill = 1.0-smoothstep(-aa, aa, d);
	float seam = (1.0 - smoothstep(0.008, 0.040+aa, abs(d))) * (1.0 - smoothstep(0.025, 0.09, aa));
	colour *= mix(vec3(1.0), vec3(0.81, 0.83, 0.85), fill) * (1.0 - seam*0.10);

	vec3 packed_a = texture(aggregate_packed, uv_a).rgb;
	vec3 packed_b = texture(aggregate_packed, uv_b).rgb;
	vec2 n = packed_b.rg - vec2(0.5);
	n = vec2(0.64*n.x + 0.77*n.y, -0.77*n.x + 0.64*n.y);
	n = mix(packed_a.rg - vec2(0.5), n, stagger);
	float micro = (1.0 - smoothstep(9.0, 24.0, length(VERTEX))) * fade;
	vec3 normal_detail = mat3(VIEW_MATRIX) * vec3(n.x, 0.0, -n.y);
	NORMAL = normalize(NORMAL + normal_detail * micro * 0.30);
	ALBEDO = mix(old_paving.rgb, colour, fade);
	ROUGHNESS = mix(0.93, clamp(mix(packed_a.b, packed_b.b, stagger), 0.74, 0.99), micro * 0.58);
	SPECULAR = mix(0.5, 0.21, fade);
}
