shader_type spatial;
// Survey-local staff court markings. Each retained bay is shown with the
// nominal 5 m length above the 2 m walk strip; no accessibility inference.
float ring(float t,float at,float halfwidth) {
	float a = max(fwidth(t),.002);
	return 1.-smoothstep(halfwidth-a,halfwidth+a,abs(t-at));
}
float gate(float t,float lo,float hi) {
	float a = max(fwidth(t),.002);
	return smoothstep(lo-a,lo+a,t)*(1.-smoothstep(hi-a,hi+a,t));
}
void fragment() {
	vec2 p=UV2;
	float n=fract(sin(dot(floor(p*vec2(135.3,111.1)),vec2(12.9898,78.233)))*43758.5453)-.5;
	float fade=sin(p.x*.68+p.y*.35)*.046+sin(p.x*1.01+p.y*1.44)*.018;
	float heel=exp(-pow((p.y-9.4)*.85,2.))*0.019;
	vec3 base=vec3(.103,.107,.102)*(1.+fade)+n*.026-heel;
	float rails=max(max(ring(p.x,.8,.040),ring(p.x,4.4,.040)),max(ring(p.x,6.9,.040),ring(p.x,9.4,.040)));
	rails=max(rails,max(ring(p.x,11.9,.040),ring(p.x,14.4,.040)))*gate(p.y,2.0,7.);
	float tails=ring(p.y,2.056,.036)*gate(p.x,.8,14.4);
	float transfer=gate(p.x,.88,2.02)*gate(p.y,2.12,6.96)*ring(fract((p.x+p.y)*2.),.51,.076);
	float wear=.78+sin(p.x*21.+p.y*17.)*.09+n*.12;
	base=mix(base,vec3(.72,.68,.57),clamp(max(rails,tails)*wear,0.,1.));
	base=mix(base,vec3(.49,.385,.19),transfer*.72*wear);
	ALBEDO=base;
	ROUGHNESS=.88+n*.05;
}
