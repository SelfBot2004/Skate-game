shader_type spatial;
uniform sampler2D brick_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_p;
varying vec3 world_n;
void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float box_band(vec2 p, vec2 c, vec2 h) {
	vec2 e = abs(p-c)-h;
	float d = max(e.x,e.y);
	return 1.-smoothstep(-max(.001,fwidth(d)),max(.001,fwidth(d)),d);
}
void fragment() {
	vec3 n = normalize(world_n);
	vec3 q = abs(n);
	vec2 uv = q.x > q.z ? world_p.zy : world_p.xy;
	vec3 src = texture(brick_albedo,uv*.64).rgb;
	if (OUTPUT_IS_SRGB) {src=pow(src,vec3(2.2));}
	float luminance = dot(src,vec3(.2126,.7152,.0722));
	float age = .935+.045*sin(uv.x*.41+sin(uv.y*2.1));
	vec3 brick = vec3(.308,.163,.11)*(age+clamp(luminance-.20,-.22,.31));
	float joints = smoothstep(.57,.86,luminance);
	brick = mix(brick,vec3(.287,.261,.229),joints*.39);
	float above = world_p.y-.874;
	vec3 col = mix(vec3(.206,.197,.172)*(.84+.26*luminance),brick,smoothstep(.20,.24,above));
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col,vec3(0.)),vec3(1./2.2)) : col;
	ROUGHNESS = .92;
	SPECULAR = .24;
}
