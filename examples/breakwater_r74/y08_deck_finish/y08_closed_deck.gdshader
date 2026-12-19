shader_type spatial;

// Authored closed-showcase surface. All shapes are paint/material relief only,
// never overlays, colliders or operational lane markings. Coordinates are metres.
varying vec2 deck_m;
void vertex() {
	deck_m = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz - vec2(-178.5,157.1);
}
float rounded_box(vec2 p, vec2 c, vec2 r, float radius) {
	vec2 d = abs(p-c)-r+radius;
	return length(max(d,vec2(0.))) + min(max(d.x,d.y),0.)-radius;
}
float mask(float d) {
	float aa=max(fwidth(d),.001);
	return 1.-smoothstep(-aa,aa,d);
}
float speckle(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float hd(vec2 p) {
	vec2 q=abs(p);
	return max(q.x*.866025+q.y*.50,q.y);
}
void fragment() {
	vec2 p=deck_m;
	float age=.94+.055*sin(p.x*.6+p.y*.6)+.025*sin(dot(p,vec2(1.7,2.3)));
	float grain=(speckle(floor(p*144.))-.5)*.055*(1.-smoothstep(.007,.023,length(fwidth(p))));
	float rim=min(min(p.x,18.-p.x),min(p.y,3.-p.y));
	float skirt=1.-mask(.105-rim);
	float slot=mask(abs(rim-.092)-.012);
	float brushed=sin(p.x*218.+sin(p.y*9.3))* .008*(1.-smoothstep(.008,.024,length(fwidth(p))));
	vec3 col=vec3(.293,.321,.320)*age+grain+brushed;
	col=mix(col,vec3(.272,.278,.258)*age+grain,skirt);
	col=mix(col,vec3(.112,.124,.115),slot*.85);

	// Three module joints, lightly oxidized. Stop at the inner seam.
	for (int i=1;i<=3;i++) {
		float seam=4.5*float(i);
		float joint=mask(abs(p.x-seam)-.011)*(1.-skirt);
		float lip=mask(abs(p.x-seam-.016)-.006)*(1.-skirt);
		col=mix(col,vec3(.124,.137,.129),joint*.88);
		col=mix(col,vec3(.390,.399,.368),lip*.49);
	}

	// Six flush modules, each retaining local edge patina, access-panel
	// gasket and four embossed bolt heads. No apparent opening underneath.
	for (int i=0;i<6;i++) {
		vec2 c=vec2(i<3 ? 1.1+float(i)*6.7 : 2.3+float(i-3)*6.65, i<3 ? .385 : 2.615);
		vec2 q=p-c;
		float d=rounded_box(q,vec2(0.),vec2(.355,.194),.038);
		float plate=mask(d+.012);
		float gasket=mask(d-.007);
		float new_metal=mask(abs(d+.026)-.006);
		col=mix(col,vec3(.128,.138,.134),gasket*.83);
		col=mix(col,vec3(.365,.388,.385)*age+grain,plate);
		col=mix(col,vec3(.457,.475,.458),new_metal*.60);
		vec2 bolt=abs(q)-vec2(.245,.104);
		float core=hd(bolt);
		col=mix(col,vec3(.175,.186,.176),mask(core-.033));
		col=mix(col,vec3(.493,.496,.461),mask(hd(bolt-vec2(-.002,.003))-.022));
		col=mix(col,vec3(.22,.24,.235),mask(abs(bolt.x+bolt.y*.25)-.002)*mask(length(bolt)-.012));
		// Aged inspection dots, not route directions.
		float daub=mask(length(q-vec2(.231,i<3 ? .234 : -.239))-.048);
		daub *= .84+.12*sin(dot(q,vec2(93.2,62.8)));
		col=mix(col,vec3(.62,.45,.251),daub*.70);
	}
	// Isolated, understated legacy reseals. Deliberately irregular rather
	// than repeated or placed in a continuous strip.
	vec2 w=p-vec2(6.23,1.98);
	w.x+=sin(w.y*10.)*.04;
	w.y+=sin(w.x*9.2)*.03;
	float seal=mask(rounded_box(w,vec2(0.),vec2(.45,.132),.082));
	w=p-vec2(15.37,.98);
	w.y+=sin(w.x*11.1)*.034;
	seal=max(seal,mask(rounded_box(w,vec2(0.),vec2(.35,.142),.073)));
	col=mix(col,vec3(.228,.244,.233)+grain,seal*.78);
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(col,vec3(0.)),vec3(1./2.2)) : col;
	METALLIC=.29*(1.-seal*.62);
	ROUGHNESS=.79+.10*max(slot,seal);
	SPECULAR=.25;
}
