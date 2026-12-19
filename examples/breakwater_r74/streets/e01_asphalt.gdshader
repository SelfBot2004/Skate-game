shader_type spatial;
render_mode cull_disabled;

uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 repair_a = vec4(0.0);
uniform vec4 repair_b = vec4(0.0);

varying vec3 surface_world;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float surface_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

// Distance to an irregular filled pothole in metres, not merely a dark decal.
// Distinct shapes share the underlying road mesh, so the repair rides flush.
float repair_distance(vec2 p, vec4 rect, float skew, bool long_cut) {
	vec2 q = p - rect.xy;
	q = mat2(vec2(cos(skew), sin(skew)), vec2(-sin(skew), cos(skew))) * q;
	float edge = (surface_noise(q * 8.5 + vec2(13.4, 7.2)) - 0.5) * 0.060;
	edge += (surface_noise(q * 29.0 - vec2(5.2, 8.7)) - 0.5) * 0.018;
	if (long_cut) {
		// Rounded utility shoulder with one end broken back to sound asphalt.
		q.x += smoothstep(-0.38, 0.24, q.y) * 0.064;
		vec2 corners = abs(q) - rect.zw + vec2(0.145);
		return length(max(corners, 0.0)) + min(max(corners.x, corners.y), 0.0) - 0.145 + edge;
	}
	// Pothole patch: a broad asymmetric hand-cut outline, not a stamp of the first.
	q.x += 0.21 * q.y + 0.049;
	float shape = (length(q / rect.zw) - 0.89) * min(rect.z, rect.w);
	return shape + edge * 1.6;
}

void vertex() {
	surface_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = surface_world.xz;
	vec2 a = p / 2.5;
	vec2 b = vec2(a.y, -a.x) * 0.73 + vec2(0.12, 0.48);
	float broad = surface_noise(p * 0.13) * 2.0 - 1.0;
	float blend = smoothstep(-0.68, 0.63, broad);
	vec3 asphalt = mix(texture(asphalt_albedo, a).rgb, texture(asphalt_albedo, b).rgb, blend);
	float d = min(repair_distance(p, repair_a, 0.22, true), repair_distance(p, repair_b, -0.54, false));
	float aa = clamp(fwidth(d) * 0.58, 0.004, 0.080);
	float repair = 1.0 - smoothstep(-aa, aa, d);
	float seam = repair * smoothstep(-0.030-aa, -0.010+aa, d) * (1.0-smoothstep(0.025, 0.085, aa));
	float new_grit = surface_noise(p * 17.0 + vec2(31.8, 15.3));
	float mellow = surface_noise(p * 0.61 + vec2(4.3, 21.7));
	vec3 patched = vec3(0.72, 0.74, 0.74) * (0.94 + new_grit * 0.13 + mellow * 0.09);
	ALBEDO = asphalt * (0.97 + broad * 0.09) * mix(vec3(0.96, 0.99, 1.02), patched, repair);
	ALBEDO *= 1.0 - seam * 0.21;
	float fade = 1.0 - smoothstep(13.0, 33.0, length(VERTEX));
	vec3 an = texture(asphalt_detail, a).rgb;
	vec3 bn = texture(asphalt_detail, b).rgb;
	vec2 micro = mix(an.rg - 0.5, vec2(-(bn.g - 0.5), bn.r - 0.5), blend);
	// Godot's packed map is tangent-normal X/Y + roughness. The mesh UVs
	// track world XZ, so rotate the second sample into the first basis.
	vec3 micro_view = mat3(VIEW_MATRIX) * vec3(micro.x, 0.0, -micro.y);
	NORMAL = normalize(NORMAL + micro_view * fade * 0.42);
	ROUGHNESS = mix(mix(0.94, clamp(mix(an.b, bn.b, blend), 0.73, 0.99), fade * 0.66), 0.96, repair * 0.32);
	SPECULAR = 0.17;
}
