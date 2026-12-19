shader_type spatial;
render_mode cull_disabled;
uniform mat4 stage_from_world;
uniform float finish_kind = 0.0;
uniform sampler2D scan_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 formation : source_color = vec3(0.4824, 0.5451, 0.5020);
varying vec3 stage;
varying vec3 stage_normal;

float hash_p(float a) {
	return fract(sin(a * 127.1 + 31.7) * 43758.55);
}
float join_line(float coordinate, float period, float half_w) {
	float distance_to_joint = abs(fract(coordinate / period + .5) - .5) * period;
	float aa = clamp(fwidth(coordinate), .001, .1);
	return (1. - smoothstep(half_w, half_w + aa, distance_to_joint)) * (1. - smoothstep(.022, .07, aa));
}

void vertex() {
	stage = (stage_from_world * MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	stage_normal = normalize(mat3(stage_from_world) * MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = stage.xz;
	vec3 out_color;
	float out_rough = 0.89;
	if (finish_kind < 0.5) {
		// Crosswise skate planks with long grain across the deck; fascia reads darker.
		float top = smoothstep(.30, .80, abs(normalize(stage_normal).y));
		float plank_x = p.x;
		float plank = floor(plank_x / .215 + .5);
		float stain = hash_p(plank) - .5;
		float ripple = sin(p.y * 9. + plank * .5) * .004 + sin(p.y * 19. - plank * .39) * .006;
		float fiber = sin((plank_x + ripple) * 304. + sin(p.y * 21.)) * .014 *
			(1. - smoothstep(.002, .014, fwidth(plank_x)));
		float fleck = sin(p.y * 87. + plank_x * 74.) * .017 * (1. - smoothstep(.004, .032, length(fwidth(p))));
		float seam = join_line(plank_x, .215, .0021);
		float edge = smoothstep(1.26, 1.48, abs(p.y));
		float wear = exp(-abs(p.y) * 2.0) * (.65 + .35 * sin(p.x * 6.));
		float fastener = 0.;
		if (edge > .01) {
			vec2 bolt_d = vec2(abs(fract(plank_x / .215) - .5) * .215, abs(abs(p.y) - 1.38));
			fastener = (1. - smoothstep(.006, .014, length(bolt_d))) *
				(1. - smoothstep(.012, .03, length(fwidth(p))));
		}
		out_color = mix(vec3(.165, .091, .047), vec3(.32, .204, .104), top) *
			(1.0 + stain * .30 + fiber + fleck + wear * .08 - seam * .37 - edge * .07);
		out_color = mix(out_color, vec3(.075, .073, .062), fastener * .79);
	} else if (finish_kind < 1.5) {
		// Blue-grey edge flashing and gentle weather bands; no protruding trim.
		float rib = join_line(p.y, .28, .006);
		float oxidation = .5 + .5 * sin(p.y * 18.7 + stage.y * 3.2) * cos(p.y * 2.1 - stage.y * 21.);
		float base_dirt = 1. - smoothstep(.018, .12, stage.y);
		out_color = mix(vec3(.111, .161, .158), vec3(.192, .132, .081), oxidation * base_dirt * .45);
		out_color *= 1. + .10 * sin(p.y * 16.3) - rib * .26;
		out_rough = .81;
	} else {
		vec3 scan = texture(scan_albedo, p / 2.6).rgb;
		if (OUTPUT_IS_SRGB) { scan = pow(scan, vec3(2.2)); }
		float grain = dot(scan, vec3(.2126,.7152,.0722));
		float wash = sin(p.x * .81 + sin(p.y * 1.1)) * cos(p.y * .93);
		float recovery = smoothstep(3.05, 4.6, p.x) * (1. - smoothstep(7.2, 8.0, p.x));
		float roll = (exp(-abs(p.y - .50) * 3.6) + exp(-abs(p.y + .50) * 3.6)) * .36;
		float joint = join_line(p.x + .30, 3.7, .0055) * .18;
		vec3 pad = vec3(.202, .213, .208) * (.90 + grain * .71 + wash * .08 - recovery * roll * .22 - joint);
		out_color = pad;
		if (finish_kind > 2.5) {
			// Blend at exactly the surveyed rectangular bounds. At the outer edge
			// the value equals the macro formation rather than leaving a hard color lip.
			vec2 ext = max(max(vec2(-4., -1.5) - p, p - vec2(8., 3.5)), vec2(0.));
			float to_land = smoothstep(0., 1.5, max(ext.x, ext.y));
			vec3 ground = formation;
			if (OUTPUT_IS_SRGB) { ground = pow(ground, vec3(2.2)); }
			out_color = mix(pad, ground, to_land);
			out_rough = mix(out_rough, 1.0, to_land);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(vec3(0.),out_color), vec3(1./2.2)) : max(vec3(0.),out_color);
	ROUGHNESS = out_rough;
	SPECULAR = .17;
}
