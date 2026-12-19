shader_type sky;

// Static, world-oriented cloud cover. No textures, time-based animation or
// particles, so the closed review also has stable lighting between captures.
uniform vec4 zenith : source_color = vec4(.31, .48, .66, 1.);
uniform vec4 horizon : source_color = vec4(.73, .78, .80, 1.);
uniform vec4 undersky : source_color = vec4(.42, .48, .55, 1.);
uniform vec4 sun_tint : source_color = vec4(1., .83, .64, 1.);
uniform vec4 marine_cloud : source_color = vec4(.81, .82, .81, 1.);
uniform vec4 deep_cloud : source_color = vec4(.43, .51, .62, 1.);
uniform vec3 sun_direction = vec3(-.4545, .5540, -.6974);
uniform vec2 wind_offset = vec2(2.40, -6.80);

float randomness(vec2 v) {
	vec3 p = fract(v.xyx * .1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float migration(vec2 v) {
	vec2 o = floor(v);
	vec2 f = fract(v);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(randomness(o), randomness(o + vec2(1.,0.)), f.x),
		mix(randomness(o + vec2(0.,1.)), randomness(o + vec2(1.,1.)), f.x),f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elev = max(0.0,d.y);
	float glare = clamp(dot(d,normalize(sun_direction)),0.0,1.0);
	float sunlight = pow(glare,14.0);
	vec3 backdrop = mix(horizon.rgb,zenith.rgb,smoothstep(0.0,.96,sqrt(elev)));
	backdrop = mix(backdrop,undersky.rgb,smoothstep(.02,.26,-d.y));
	backdrop += sun_tint.rgb * sunlight * .12;

	// A flattened horizon projection suggests bands of stratocumulus rather
	// than isolated bubbles. The close haze is kept independent of texture.
	vec2 P = vec2(d.x + d.z*.35,d.z) / (.33+elev);
	vec2 uv = P*vec2(2.40,3.62)+wind_offset;
	float wide = migration(uv);
	float mid = migration(uv*2.11 + vec2(5.3,-1.7));
	float wisps = migration(uv*4.78 - vec2(2.6,5.7));
	float falloff = smoothstep(.005,.29,elev);
	float cover = smoothstep(.34,.70,.65*wide+.28*mid+.07*wisps);
	vec3 cloud = mix(deep_cloud.rgb,marine_cloud.rgb,smoothstep(.30,.71,.62*mid+.38*wide));
	cloud = mix(cloud,sun_tint.rgb,.22*sunlight);
	COLOR = mix(backdrop,cloud,cover*falloff*.82);
}
