shader_type spatial;

uniform sampler2D concrete_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 original_color : source_color;
uniform float original_roughness = .93;
varying vec2 map_xz;

float inside_fade(vec2 p, vec4 bounds, float feather) {
	vec2 d = max(bounds.xy-p,p-bounds.zw);
	return 1.-smoothstep(-feather,0.,max(d.x,d.y));
}
float seam(float x,float repeat_m,float width) {
	float d = abs(fract(x/repeat_m+.5)-.5)*repeat_m;
	float aa = max(.001,fwidth(x));
	return (1.-smoothstep(width,width+aa,d))*(1.-smoothstep(.022,.14,aa));
}

void vertex() {
	map_xz = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 p = map_xz;
	// Existing terrain outside the envelope remains at original color and roughness.
	ALBEDO = original_color;
	ROUGHNESS = original_roughness;
	SPECULAR = .5;
	float edge_noise = .08 + .13 * (.5 + .5 * sin(p.y*2.3 + sin(p.y*4.7)));
	float apron = inside_fade(p,vec4(-262.65,14.5,-259.55,23.4),edge_noise);
	if (apron>.001) {
		vec2 local = vec2(p.x+262.65,p.y-14.5);
		vec3 concrete = texture(concrete_scan, local / 1.78).rgb;
		vec3 brick = texture(brick_scan, local / 1.56).rgb;
		vec3 original = original_color;
		if (OUTPUT_IS_SRGB) {
			concrete = pow(concrete,vec3(2.2));
			brick = pow(brick,vec3(2.2));
			original = pow(original,vec3(2.2));
		}
		float g = dot(concrete, vec3(.2126,.7152,.0722));
		float q = dot(brick,vec3(.2126,.7152,.0722));
		float slabs = max(seam(local.x,.61,.006),seam(local.y,.91,.006));
		float wall_damp = (1.0 - smoothstep(.08,.65,local.x)) * (.75+.25*sin(local.y*5.3));
		float mottled = sin(local.y*.84 + local.x * 2.3) * cos(local.x * 1.4 - local.y*.42);
		vec3 flagstone = vec3(.248,.258,.242) * (.93 + g*.73 + mottled*.08 - slabs*.22 - wall_damp*.26);
		float border = inside_fade(local,vec4(.07,.38,.29,8.52),.018);
		vec3 edge = mix(vec3(.230,.121,.066),vec3(.338,.183,.114),q) * (1. -.22 * seam(local.y,.22,.006));
		float raised_bed_graphic = max(inside_fade(local,vec4(.30,.80,1.26,2.72),.06),inside_fade(local,vec4(.30,6.17,1.26,8.12),.06));
		float bark = (.5+.5*sin(local.x*29.0+sin(local.y*36.0))*sin(local.y*45.0 + local.x*22.0))*(1.0-smoothstep(.008,.043,length(fwidth(local))));
		vec3 topsoil = mix(vec3(.092,.074,.052),vec3(.159,.130,.089),.38+g*.41+bark*.26);
		vec3 target = mix(mix(flagstone,edge,border),topsoil,raised_bed_graphic);
		vec3 value = mix(original,target,apron);
		ALBEDO = OUTPUT_IS_SRGB ? pow(value,vec3(1./2.2)) : value;
		ROUGHNESS = mix(original_roughness,.89,apron);
	}
}
