shader_type spatial;
uniform sampler2D scan_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 world_xz;
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	float lr = smoothstep(0., .31, 1.5 - abs(world_xz.x + 255.828));
	float ends = smoothstep(0., .38, 5.0 - abs(world_xz.y - 21.172));
	vec3 scan = texture(scan_albedo, UV).rgb;
	if (OUTPUT_IS_SRGB) { scan = pow(scan, vec3(2.2)); }
	float grain = dot(scan,vec3(.2126,.7152,.0722));
	float faint_wash = sin(world_xz.x * 2.1 + sin(world_xz.y * .7)) * .019;
	float line_dist = abs(fract((world_xz.y - 16.172) / 2.5 + .5) - .5) * 2.5;
	float joint = (1.0 - smoothstep(.003, .003 + max(.001,fwidth(world_xz.y)), line_dist)) *
		(1.0 - smoothstep(.024,.08,fwidth(world_xz.y))) * 0.12;
	vec3 ground = vec3(.4824,.5451,.5020);
	ground = pow(ground,vec3(2.2));
	vec3 paving = vec3(.23, .245, .24) * (.91 + grain * .60 + faint_wash - joint);
	vec3 final_tone = mix(ground, paving, lr * ends);
	ALBEDO = OUTPUT_IS_SRGB ? pow(final_tone, vec3(1./2.2)) : final_tone;
	ROUGHNESS = mix(1.0, .90, lr * ends);
	SPECULAR = .17;
}
