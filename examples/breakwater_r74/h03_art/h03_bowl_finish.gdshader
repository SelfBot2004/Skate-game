shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D aggregate_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weathered_metal_scan : source_color, filter_linear_mipmap, repeat_enable;

// Both uniforms default off on the ride surface. Never infer a rail from
// world height or slope: only author-approved render faces get coping.
uniform bool finish_class_coping = false;
uniform bool enable_vertex_coping = false;
// Explicitly placed far-east datum. Pigment only, not steel, coping or rail.
// Its surveyed segment is nowhere near either west exit/guard.
uniform bool paint_east_inspection_datum = false;
uniform vec4 east_datum_bounds = vec4(-164.181, 189.0, -164.119, 199.0);
varying vec3 dock;
varying vec3 formation_n;
varying float approved_coping;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * .1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float cloud(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(a), hash21(a + vec2(1.,0.)), f.x),
	           mix(hash21(a + vec2(0.,1.)), hash21(a + vec2(1.)), f.x), f.y);
}
vec3 srgb_in(vec3 color) {
	return OUTPUT_IS_SRGB ? pow(max(color,vec3(0.)),vec3(2.2)) : color;
}

void vertex() {
	dock = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	formation_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	approved_coping = COLOR.r;
}

void fragment() {
	vec3 normal_local = normalize(formation_n);
	vec3 t = abs(normal_local);
	vec3 weights = t*t*t;
	weights /= max(dot(weights,vec3(1.)),.0001);
	float grain_scale = .63;
	vec3 px = srgb_in(texture(aggregate_scan, dock.zy*grain_scale + vec2(.31,.47)).rgb);
	vec3 py = srgb_in(texture(aggregate_scan, dock.xz*grain_scale + vec2(.17,.91)).rgb);
	vec3 pz = srgb_in(texture(aggregate_scan, dock.xy*grain_scale + vec2(.61,.37)).rgb);
	vec3 scan = px*weights.x + py*weights.y + pz*weights.z;
	float grain = dot(scan,vec3(.2126,.7152,.0722));
	float broad = cloud(dock.xz*.28 + dock.y*vec2(.22,.37));
	float medium = cloud(dock.xz*1.1 + dock.y*vec2(-.76,.87));
	float depth = clamp((.709-dock.y)/6.,0.,1.);
	float incline = 1.0-t.y;
	// Slight darkening on the floor where spray and fines settle. Not water,
	// leaked fluids, holes, or functional drainage.
	float damp = smoothstep(.60,.98,depth) * smoothstep(.52,.89,broad);
	float wax = smoothstep(.17,.62,incline) * smoothstep(.57,.86,medium);
	float lower_films = (1.-smoothstep(.11,.53,abs(dock.y+1.26))) * (.32+.68*broad) * .048;
	// Poured cold joints: finish lines measured in metres, with derivative
	// antialiasing; only a pigment change, with no displacement.
	float course = abs(fract((dock.x + dock.z*.13 + .72)/5.6+.5)-.5)*5.6;
	float edge = 1.-smoothstep(.008,.012 + max(.001,fwidth(course)),course);
	float joints = edge * (1.-smoothstep(.05,.13,fwidth(course))) * smoothstep(.54,.95,t.y)*.068;
	vec3 mat = vec3(.333,.322,.300)
	         * (.79 + grain*.40 + .085*broad + .054*medium - .19*damp - .11*wax - lower_films - joints);
	float r = clamp(.87 - .15*damp - .23*wax + (medium-.5)*.10,.56,.95);
	if (paint_east_inspection_datum) {
		vec2 midline = vec2((east_datum_bounds.x + east_datum_bounds.z)*.5,
		                   (east_datum_bounds.y + east_datum_bounds.w)*.5);
		vec2 extents = (east_datum_bounds.zw-east_datum_bounds.xy)*.5;
		vec2 missing = abs(dock.xz-midline)-extents;
		float outside = max(missing.x,missing.y);
		float paint = 1.0 - smoothstep(-max(.002,fwidth(outside)),max(.002,fwidth(outside)),outside);
		vec3 pigment = vec3(.385,.302,.153) * (.79 + .21*medium + .10*grain);
		mat = mix(mat,pigment,paint * (.53 + .21*broad));
		r = mix(r,.83,paint*.43);
	}
	float coping = finish_class_coping ? 1.0 : (enable_vertex_coping ? smoothstep(.64,.96,approved_coping) : 0.0);
	if (coping > 0.0) {
		vec3 steel_scan = srgb_in(texture(weathered_metal_scan,dock.xz*.76 + vec2(.4,.7)).rgb);
		float weather = clamp(dot(steel_scan,vec3(.2126,.7152,.0722)),0.,1.);
		float bruise = smoothstep(.67,.92,medium)*smoothstep(.4,.81,broad);
		vec3 steel = mix(vec3(.25,.278,.276),vec3(.25,.142,.079),bruise*.35) *(.68+.36*weather);
		mat = mix(mat,steel,coping);
		r = mix(r,.54+.24*bruise,coping);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(mat,vec3(0.)),vec3(1./2.2)) : mat;
	ROUGHNESS = r;
	METALLIC = coping*.62;
	SPECULAR = mix(.27,.48,coping);
}
