shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool paving = false;
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
}
float hash12(vec2 p) {
	return fract(sin(dot(p,vec2(41.57,73.13))) * 43758.5453);
}
float fleck(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash12(i),hash12(i+vec2(1,0)),f.x),
	mix(hash12(i+vec2(0,1)),hash12(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 uv=local_pos.xz+local_pos.yy*vec2(.31,.57);
	float grain=fleck(uv*13.0)*.14+fleck(uv*2.5)*.10;
	float wide=fleck(uv*.82)*.05;
	float joints=0.0;
	if(paving) {
		float across=abs(fract((local_pos.z+.6)/1.20+.5)-.5);
		joints=(1.0-smoothstep(.004,.024,across))*.19;
	}
	ALBEDO = COLOR.rgb*(.88+grain+wide-joints);
	ROUGHNESS=.94;
	SPECULAR=.22;
}
