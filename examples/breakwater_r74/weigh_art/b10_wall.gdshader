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
	float reveal = 0.;
	float sill = 0.;
	float frame = 0.;
	float glass = 0.;
	float mullion = 0.;
	// Painted, closed transaction panel on the east masonry jamb. It cannot
	// be entered, has no open hatch and adds no opaque blocker.
	if (n.x > .91 && abs(world_p.x+185.) < .022) {
		vec2 panel = vec2(160.1,1.46);
		vec2 front = vec2(world_p.z,above);
		reveal = box_band(front,panel,vec2(1.16,.565));
		frame = box_band(front,panel,vec2(1.12,.525));
		glass = box_band(front,panel+vec2(0.,.03),vec2(1.032,.416));
		mullion = box_band(front,panel+vec2(.26,.03),vec2(.022,.416))*glass;
		sill = box_band(front,panel-vec2(0.,.58),vec2(1.21,.043));
		vec3 glass_look = mix(vec3(.062,.090,.101),vec3(.112,.150,.158),clamp(above-.97,0.,1.));
		col = mix(col,vec3(.109,.092,.074),reveal);
		col = mix(col,vec3(.69,.663,.592),frame);
		col = mix(col,glass_look,glass);
		col = mix(col,vec3(.69,.663,.592),mullion);
		col = mix(col,vec3(.32,.288,.24),sill);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col,vec3(0.)),vec3(1./2.2)) : col;
	ROUGHNESS = mix(.92,.54,glass*(1.-mullion));
	SPECULAR = mix(.24,.36,glass);
}
