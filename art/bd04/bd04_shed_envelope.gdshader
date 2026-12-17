shader_type spatial;
uniform sampler2D exterior : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D real_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool steel_skin=false;
varying vec3 world_pos;
varying vec3 world_n;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 q=vec2(abs(world_n.x)>.5 ? world_pos.z : world_pos.x,world_pos.y);
	float meters=steel_skin ? 2.2 : 2.048;
	vec3 tile=texture(exterior,q/meters).rgb;
	vec3 tile2=texture(exterior,q/(meters*1.03)+vec2(.53,.13)).rgb;
	float macro=.5+.5*sin(q.x*.167+sin(q.y*.43));
	vec3 photo=mix(tile,tile2,.18+macro*.42);
	if (steel_skin) {
		float sheet=abs(fract(q.x/.73+.5)-.5)*.73;
		float aa=clamp(fwidth(q.x),.003,.07);
		float fold=(1.-smoothstep(.018,.044+aa,sheet))*.23;
		float grain=dot(photo,vec3(.2126,.7152,.0722));
		vec3 paint=vec3(.30,.38,.40)*(.77+grain*.55+macro*.12);
		float wash=.08*(1.-smoothstep(3.0,5.3,q.y))*macro;
		ALBEDO=paint*(1.-fold-wash);
		NORMAL_MAP=texture(real_normal,q/meters).rgb;
		NORMAL_MAP_DEPTH=.27;
		ROUGHNESS=.81;
	} else {
		float splash=(1.-smoothstep(.03,.97,q.y))*(.18+macro*.13);
		ALBEDO=photo*(1.-splash)*vec3(.93,.92,.90);
		ROUGHNESS=.96;
	}
}
