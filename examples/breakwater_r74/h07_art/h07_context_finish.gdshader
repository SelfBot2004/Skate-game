shader_type spatial;
render_mode cull_back;

#include "res://examples/breakwater_r74/service_art/k316_apron.gdshaderinc"
uniform bool show_k316_service_apron = false;
varying vec2 k316_map_p;

// Render-only evidence of past yard repairs, not an operational access/signage layer.
uniform mat4 stage_from_world;
uniform vec3 formation : source_color = vec3(.4824, .5451, .5020);
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 service_rect;
uniform vec4 spur_rect;
uniform vec4 cover_rect;
varying vec2 stage_xz;

float area_rect(vec2 p, vec4 r, float feather) {
	vec2 d = max(r.xy - p, p - r.zw);
	return 1.0 - smoothstep(-feather, 0., max(d.x, d.y));
}
float abs_rect_edge(vec2 p, vec4 r) {
	vec2 d = max(r.xy - p, p - r.zw);
	return abs(max(d.x, d.y));
}
void vertex() {
	k316_map_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	stage_xz = (stage_from_world * MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	vec2 p = stage_xz;
	vec3 base = formation;
	if (OUTPUT_IS_SRGB) { base = pow(base, vec3(2.2)); }
	float repair = area_rect(p, service_rect, .34);
	float spur = area_rect(p, spur_rect, .15);
	float cover = area_rect(p, cover_rect, .015);
	float influence = max(max(repair, spur), cover);
	ALBEDO = formation;
	ROUGHNESS = .93;
	SPECULAR = .5;
	if (influence > .001) {
		vec3 scan = texture(aggregate, p / 1.84).rgb;
		if (OUTPUT_IS_SRGB) { scan = pow(scan, vec3(2.2)); }
		float grain = dot(scan, vec3(.2126, .7152, .0722));
		float abrasion = .75 + .25 * cos(p.x * 2.1 + sin(p.y * 6.1)) * sin(p.y * 10.8);
		float tire_zone = exp(-abs(p.y + 5.01) * 5.0) * .6 + exp(-abs(p.y + 5.75) * 6.0) * .4;
		vec3 asphalt = vec3(.17, .176, .166) * (.82 + grain * .91 + abrasion * .12 - tire_zone * .16);
		vec3 patched_tone = vec3(.125, .129, .121) * (.92 + grain * .74);
		float lid_joint = 1.0 - smoothstep(.005, .018 + length(fwidth(p)), abs_rect_edge(p, cover_rect));
		float lid_ribs = sin((p.x + p.y) * 55.) * .016 * (1.0 - smoothstep(.008, .05, length(fwidth(p))));
		vec3 metal = vec3(.237, .218, .174) * (1.0 - lid_joint * .40 + lid_ribs);
		vec3 color = mix(base, asphalt, repair);
		color = mix(color, patched_tone, spur);
		color = mix(color, metal, cover * .75);
		ALBEDO = OUTPUT_IS_SRGB ? pow(color, vec3(1.0 / 2.2)) : color;
		ROUGHNESS = mix(.93, .79, influence);
	}
	if (show_k316_service_apron) {
		vec4 f = k316_apron(k316_map_p, ALBEDO, ROUGHNESS, OUTPUT_IS_SRGB);
		ALBEDO = f.rgb;
		ROUGHNESS = f.a;
	}
}
