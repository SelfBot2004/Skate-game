shader_type spatial;
uniform sampler2D aggregate : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p=world_pos.xz;
	vec3 grain=texture(aggregate,p*.36).rgb;
	// Longitudinal modular joints follow the existing route; the narrow
	// shadow sits in the material rather than raising a trip strip.
	float slot=step(.014,abs(fract((p.y+.073)/1.24)-.5));
	float center=step(.011,abs(p.x+150.0));
	float shade=sin(floor(p.y/1.24)*3.6828)*.021;
	ALBEDO=vec3(.57,.563,.536)*(0.83+.31*grain)*(0.75+.25*slot*center)+shade;
	ROUGHNESS=.94;
}
