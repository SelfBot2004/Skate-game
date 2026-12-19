shader_type spatial;
render_mode cull_back;
uniform vec2 anchor = vec2(-183.,194.);
varying vec2 world_xz;
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	vec2 p = world_xz-anchor;
	float r = length(p);
	if (r>.421) discard;
	float aa = clamp(fwidth(r)*.62,.0008,.025);
	vec3 metal = vec3(.105,.109,.102);
	vec3 edge = vec3(.205,.195,.161);
	float outer_ring = smoothstep(.332-aa,.346+aa,r);
	float border = smoothstep(.381-aa,.392+aa,r);
	float fillet = smoothstep(.414-aa,.419+aa,r);
	vec3 rgb = mix(metal,edge,outer_ring*.83);
	rgb = mix(rgb,vec3(.061,.061,.049),border*.49);
	rgb *= 1.0-fillet*.31;
	vec2 grate = vec2(.94*p.x-.342*p.y,.342*p.x+.94*p.y);
	float bar = abs(fract(grate.x/.054+.5)-.5)*.054;
	float slit = 1.-smoothstep(.014-aa,.018+aa,bar);
	float centre = (1.-smoothstep(.316,.33,r))*smoothstep(.027,.032,abs(grate.y));
	rgb = mix(rgb,vec3(.019,.021,.021),slit*centre*.87);
	float az = atan(p.y,p.x);
	float screw = (1.-smoothstep(.008,.018,abs(sin(az*4.))*.37)) * (1.-smoothstep(.005,.014,abs(r-.370)));
	ALBEDO = mix(rgb,vec3(.258,.237,.185),screw*.7);
	METALLIC = .51;
	ROUGHNESS = .79;
}
