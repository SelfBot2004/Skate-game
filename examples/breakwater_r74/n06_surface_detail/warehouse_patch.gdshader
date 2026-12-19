shader_type spatial;

void fragment() {
	vec2 aggregate = floor(UV * 170.0);
	float stone = fract(sin(dot(aggregate,vec2(37.1, 97.9))) * 43758.5453);
	float frit = smoothstep(0.4, 0.9, stone);
	float roller = sin(UV.y*14.0 + sin(UV.x*26.0))*0.012;
	ALBEDO = vec3(.037,.036,.032) + vec3(.08,.076,.067)*frit + roller;
	ROUGHNESS = .97 - frit*.13;
}
