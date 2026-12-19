shader_type spatial;

#include "res://examples/breakwater_r74/service_art/k316_apron.gdshaderinc"

uniform vec3 terrain_color : source_color;
uniform float terrain_roughness = .93;
varying vec2 map_p;

void vertex() {
	map_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	vec4 f = k316_apron(map_p,terrain_color,terrain_roughness,OUTPUT_IS_SRGB);
	ALBEDO = f.rgb;
	ROUGHNESS = f.a;
	SPECULAR = .5;
}
