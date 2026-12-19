shader_type spatial;
render_mode diffuse_burley;

uniform bool kerb = false;
uniform float origin_m = 0.0;
uniform vec4 concrete : source_color = vec4(.54,.53,.49,1.);
uniform vec4 joint_tint : source_color = vec4(.26,.25,.22,1.);

varying vec2 coord;
varying vec2 world_xz;

float hash21(vec2 v) {
	vec3 p = fract(vec3(v.xyx)*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float noise21(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}

float joint_station(float i,float pitch) {
	return i*pitch + (hash21(vec2(i,origin_m))-.5)*pitch*.24;
}

void vertex() {
	coord = UV2;
	world_xz = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}

void fragment() {
	float s = coord.x-origin_m;
	float pitch = kerb ? .93 : 1.68;
	float k = floor(s / pitch);
	float a = joint_station(k,pitch);
	float b = joint_station(k+1.,pitch);
	float d = min(abs(s-a),abs(s-b));
	float id = s<a ? k-1. : (s>=b ? k+1. : k);
	float dx = max(fwidth(s),.0001);
	float keep = 1.-smoothstep(.025,.14,dx);
	float gap = (1.-smoothstep(.004,.010+dx,d))*keep;
	float chamfer = (1.-smoothstep(.009,.022+dx,d))*keep-gap;
	float granule = noise21(world_xz*155.);
	float grain_visible = 1.-smoothstep(.004,.025,length(fwidth(world_xz)));
	float weather = .95+.10*noise21(world_xz*3.8);
	float patched_tone = mix(.94,1.06,hash21(vec2(id,origin_m)))*weather;
	vec3 face = concrete.rgb*patched_tone*(.98+.04*(granule-.5)*grain_visible);
	ALBEDO = mix(face,joint_tint.rgb,gap*.78) * (1.0-.12*chamfer);
	ROUGHNESS = clamp(.84 + .09*gap + .055*(noise21(world_xz*7.)-.5),.70,.99);
	SPECULAR = .27;
}
