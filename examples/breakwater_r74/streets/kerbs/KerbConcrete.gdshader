shader_type spatial;
render_mode diffuse_burley;

uniform vec4 cement : source_color = vec4(.47,.46,.42,1.);
uniform vec4 grain : source_color = vec4(.26,.25,.22,1.);
uniform float roughness = .84;
uniform float aggregate_scale = 175.;
uniform float tonal_scale = 4.;

varying vec3 world;

float h(vec3 p) {
	p = fract(p * vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float field(vec3 p) {
	vec3 a = floor(p);
	vec3 f = fract(p);
	f = f * f * (3. - 2. * f);
	float xy0 = mix(mix(h(a),h(a+vec3(1,0,0)),f.x),mix(h(a+vec3(0,1,0)),h(a+vec3(1,1,0)),f.x),f.y);
	float xy1 = mix(mix(h(a+vec3(0,0,1)),h(a+vec3(1,0,1)),f.x),mix(h(a+vec3(0,1,1)),h(a+vec3(1,1,1)),f.x),f.y);
	return mix(xy0,xy1,f.z);
}

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 micro_pos = world*aggregate_scale;
	float px = max(length(dFdx(micro_pos)),length(dFdy(micro_pos)));
	float granule = 1.-smoothstep(.45,1.8,px);
	float macro_mix = field(world*tonal_scale);
	float speckle = field(micro_pos);
	float weathered = field(world*vec3(21.,17.,23.));
	ALBEDO = mix(cement.rgb,grain.rgb,.09+.16*macro_mix+.17*granule*smoothstep(.53,.87,speckle)) * mix(.93,1.07,weathered);
	ROUGHNESS = roughness + .045*(macro_mix-.5);
	SPECULAR = .26;
}
