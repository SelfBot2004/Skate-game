shader_type spatial;
render_mode cull_back;
uniform vec4 base : source_color = vec4(0.38,0.41,0.42,1.0);
uniform vec4 stripe : source_color = vec4(0.72,0.57,0.31,1.0);
uniform float edge_lo;
uniform float edge_hi;
uniform float facing;
uniform float chevron_a;
uniform float chevron_b;
varying vec2 deck_xz;

void vertex() {
	deck_xz = VERTEX.xz;
}

float band(float distance, float width, float blur) {
	return 1.0-smoothstep(width-blur,width+blur,abs(distance));
}

void fragment() {
	float x = deck_xz.x;
	float z = deck_xz.y;
	float side = min(abs(x-edge_lo-0.22),abs(edge_hi-x-0.22));
	float blur = clamp(max(fwidth(x),fwidth(z)) * 0.65,0.008,0.085);
	float strip = band(side,0.056,blur) * (1.0-smoothstep(1.32,1.51,mod(z,2.14)));
	float mid = (edge_lo+edge_hi)*0.5;
	float dx = abs(x-mid);
	float end_fade = 1.0 - smoothstep(0.46,0.56,dx);
	float arrow_1 = band((z-chevron_a)*facing+dx*0.80,0.085,blur);
	float arrow_2 = band((z-chevron_b)*facing+dx*0.80,0.085,blur);
	float brush = clamp(sin(z*21.0+x*32.0)*sin(x*8.9-z*2.2),0.0,1.0);
	float panel = 1.0 - smoothstep(0.016,0.055,min(mod(z,3.5),3.5-mod(z,3.5)));
	vec3 steel = base.rgb * (0.99 - 0.055 * panel + brush * 0.017);
	ALBEDO = mix(steel,stripe.rgb,max(strip,max(arrow_1,arrow_2)*end_fade)*0.81);
	ROUGHNESS = 0.91;
}
