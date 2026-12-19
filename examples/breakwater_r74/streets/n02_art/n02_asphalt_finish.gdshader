shader_type spatial;

uniform sampler2D aggregate_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate_packed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 repair_utility_su = vec2(92.2,1.75);
uniform vec2 repair_edge_su = vec2(123.8,-1.54);
// Paint schedule is optional and off unless the as-built chainage and
// visual rights for both closed-zone conflict windows are known.
uniform bool paint_verified_dashes = false;
uniform vec2 paint_station_limits = vec2(80.,136.352);
uniform vec2 hold_a = vec2(99.,103.);
uniform vec2 hold_b = vec2(124.352,128.352);
uniform float dash_width_m = .1;
varying vec3 world_vertex;
varying vec2 station_side;

float hash21(vec2 v) {
	vec3 q = fract(vec3(v.xyx) * .1031);
	q += dot(q,q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 g = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash21(g),hash21(g+vec2(1.,0.)),f.x),
	           mix(hash21(g+vec2(0.,1.)),hash21(g+vec2(1.)),f.x), f.y);
}
float rounded_box(vec2 p, vec2 h, float r) {
	vec2 q = abs(p)-h+r;
	return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}
float box_mask(vec2 p, vec2 lower, vec2 upper, float feather) {
	vec2 q = min(p-lower,upper-p);
	return smoothstep(-feather,feather,min(q.x,q.y));
}
float interval(float s,float a,float b,float aa) {
	// Stay strictly on the painted side of either physical hold endpoint.
	return smoothstep(a,a+aa,s)*(1.-smoothstep(b-aa,b,s));
}
vec3 linear_color(vec3 color) {
	return OUTPUT_IS_SRGB ? pow(max(color,vec3(0.)),vec3(2.2)) : color;
}
void vertex() {
	world_vertex = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	station_side = UV2;
}
void fragment() {
	vec2 w = world_vertex.xz;
	vec2 su = station_side;
	vec2 a = w / 1.24;
	mat2 spin = mat2(vec2(.82,-.572),vec2(.572,.82));
	vec2 b = spin * w / 1.63 + vec2(.41,.73);
	float large = cloud(w*.09);
	float broad = cloud(w*.29 + vec2(17.,9.7));
	float medium = cloud(w*.91 + vec2(2.6,-1.2));
	float st = smoothstep(.27,.74,cloud(w*.21 + vec2(-17.2,2.1)));
	vec3 scan_a = linear_color(texture(aggregate_albedo,a).rgb);
	vec3 scan_b = linear_color(texture(aggregate_albedo,b).rgb);
	float grit = dot(mix(scan_a,scan_b,st),vec3(.2126,.7152,.0722));
	float tone = mix(.86,clamp(grit/.082,.33,1.95),.45);
	// Faint compaction in paired wheel runs, not skidmarks or a racing line.
	float s = abs(su.y);
	float wear = max(1.-smoothstep(.23,.51,abs(s-.94)),1.-smoothstep(.25,.54,abs(s-2.48)));
	wear *= (.36+.64*broad)*(.70+.30*large);
	float curb_dust = smoothstep(2.76,3.50,s)*(0.13+0.37*medium)*(.68+.32*broad);
	vec3 col = vec3(.124,.116,.108)*(0.94+.13*large+.08*broad+.065*medium)*tone;
	col *= 1.-.061*wear;
	col = mix(col, col*vec3(1.15,1.13,1.11),curb_dust*.46);
	// Two discrete old interventions: saw-cut utility run and repaired edge.
	vec2 p = su - repair_utility_su;
	p.y += p.x*.035;
	float chipped = (cloud(w*12.)-.5)*.057;
	float d0 = rounded_box(p,vec2(1.06,.325),.089) + chipped*.38;
	vec2 q = su - repair_edge_su;
	q.y += q.x*q.x*.165;
	float d1 = (length(q/vec2(.82,.34))-1.)*.34 + chipped;
	float dist = min(d0,d1);
	float aa = clamp(fwidth(dist)*.71,.003,.11);
	float repair = 1.-smoothstep(-aa,aa,dist);
	float seam = (1.-smoothstep(.006,.038+aa,abs(dist)))*(1.-smoothstep(.03,.12,aa));
	vec3 relaid = mix(vec3(.78,.80,.83),vec3(.92,.89,.86),smoothstep(.2,.88,broad));
	col *= mix(vec3(1.),relaid,repair)*(1.-seam*.13);
	// Optional verified centreline only: no edge crossings, zebra, stop
	// bar, arrows, signs or clearance indication can be generated here.
	if (paint_verified_dashes) {
		float pa = clamp(fwidth(su.x),0.003,.35);
		float pb = clamp(fwidth(su.y),.003,.22);
		float contained = interval(su.x,paint_station_limits.x,paint_station_limits.y,pa);
		float unheld = (1.-box_mask(vec2(su.x,0.),vec2(hold_a.x,-1.),vec2(hold_a.y,1.),pa))
			*(1.-box_mask(vec2(su.x,0.),vec2(hold_b.x,-1.),vec2(hold_b.y,1.),pa));
		float dash = max(interval(su.x,80.,82.,pa),interval(su.x,86.,88.,pa));
		dash=max(dash,interval(su.x,92.,94.,pa));
		dash=max(dash,interval(su.x,103.,105.,pa));
		dash=max(dash,interval(su.x,109.,111.,pa));
		dash=max(dash,interval(su.x,115.,117.,pa));
		dash=max(dash,interval(su.x,121.,123.,pa));
		dash=max(dash,interval(su.x,128.352,130.352,pa));
		dash=max(dash,interval(su.x,134.352,136.352,pa));
		float strip = (1.-smoothstep(dash_width_m*.5-pb,dash_width_m*.5+pb,abs(su.y)));
		float erosions = smoothstep(.18,.62,cloud(su*vec2(7.2,38.)));
		float paint = dash*strip*unheld*contained*mix(.48,.79,erosions);
		col = mix(col,vec3(.63,.62,.56)*(0.86+.18*medium),paint);
	}
	vec3 pa = texture(aggregate_packed,a).rgb;
	vec3 pb = texture(aggregate_packed,b).rgb;
	vec2 detail = mix(pa.rg-vec2(.5),transpose(spin)*(pb.rg-vec2(.5)),st);
	float near_detail = 1.-smoothstep(9.,30.,length(VERTEX));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(detail.x,0.,-detail.y)*(near_detail*.29));
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col,vec3(0.)),vec3(1./2.2)) : col;
	ROUGHNESS = clamp(mix(.918,mix(pa.b,pb.b,st),near_detail*.38) - wear*.029 + repair*.012,.78,.99);
	SPECULAR = .23;
}
