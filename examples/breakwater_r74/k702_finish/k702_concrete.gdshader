shader_type spatial;
render_mode cull_disabled;

// Texture and release constraints live in the existing CC0 practice-bank credits.
uniform sampler2D concrete_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float surface_kind = 0.0; // E01 walkway 0; kerb 1; K3 continuation 2
uniform vec4 fill_tint : source_color = vec4(1.0);
varying vec3 p_local;
varying vec3 n_local;
varying vec2 survey_uv;

float seam(float value, float repeat_m, float half_width) {
	float d = abs(fract(value / repeat_m + 0.5) - 0.5) * repeat_m;
	float aa = max(fwidth(value), 0.001);
	return (1.0 - smoothstep(half_width, half_width + aa, d)) * (1.0 - smoothstep(0.035, 0.14, aa));
}

void vertex() {
	p_local = VERTEX;
	n_local = NORMAL;
	survey_uv = UV2;
}

void fragment() {
	float s = survey_uv.x - 164.0;
	float u = survey_uv.y;
	float face = smoothstep(0.30, 0.82, abs(normalize(n_local).y));
	// The kerb's upright face samples height rather than stretching X/Z to a single line.
	vec2 scan_uv = vec2(s, mix(p_local.y, u, face)) / 1.25;
	vec3 scan = texture(concrete_albedo, scan_uv).rgb;
	if (OUTPUT_IS_SRGB) { scan = pow(scan, vec3(2.2)); }
	float grain = dot(scan, vec3(0.2126, 0.7152, 0.0722));
	float wash = sin(p_local.x * 1.182 + sin(p_local.z * 0.814)) * cos(p_local.z * 1.114);
	// Mild phased spacing breaks the visual grid while remaining monotone.
	float poured_s = s + 0.18 * sin(s * 0.34) + 0.10 * sin(s * 0.83);
	float slab = floor((poured_s - 1.375) / 2.75);
	float panel_tone = fract(sin(slab * 41.7 + 3.1) * 137.96) - 0.5;
	float joint = 0.0;
	if (surface_kind < 0.5) {
		joint = seam(poured_s - 1.375, 2.75, 0.006) * 0.28;
	} else if (surface_kind < 1.5) {
		joint = seam(s + 0.173, 0.914, 0.004) * 0.33;
	} else {
		// Keep the angled K3 tie continuous without a decorative false line across it.
		panel_tone = 0.0;
	}
	vec3 matrix_tone = mix(vec3(0.84, 0.85, 0.86), vec3(0.97), face);
	// This scan is brown in its native grade. Lift and neutralize the aggregate for
	// pedestrian concrete without discarding the finer mottling.
	vec3 worn_gray = vec3(0.21 + grain * 1.35) + (scan - vec3(grain)) * 0.27;
	vec3 tint_linear = fill_tint.rgb;
	if (OUTPUT_IS_SRGB) { tint_linear = pow(tint_linear, vec3(2.2)); }
	float edge = smoothstep(1.35, 1.74, abs(u));
	float sheltered = surface_kind < 0.5 ? edge * (0.025 + 0.032 * (0.5 + 0.5 * sin(s * 0.52))) : 0.0;
	vec3 surface = max(vec3(0.0), worn_gray * tint_linear * matrix_tone * (0.93 + wash * 0.066 + panel_tone * 0.075 - joint - sheltered));
	ALBEDO = OUTPUT_IS_SRGB ? pow(surface, vec3(1.0 / 2.2)) : surface;
	ROUGHNESS = clamp(0.91 + grain * 0.03 + joint * 0.10, 0.0, 1.0);
	SPECULAR = 0.17;
}
