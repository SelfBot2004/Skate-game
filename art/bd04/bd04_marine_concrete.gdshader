shader_type spatial;
uniform bool protection_barrier=false;
uniform sampler2D exterior:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D concrete_normal:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world_pos;
varying vec3 world_normal;
float hash22(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float grit(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash22(i),hash22(i+vec2(1,0)),f.x),mix(hash22(i+vec2(0,1)),hash22(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	bool top=abs(world_normal.y)>.65;
	vec2 q=top ? world_pos.zx : world_pos.zy;
	float grain=grit(q*38.);
	float patch=grit(q*vec2(1.5,2.7));
	float d=(q.x+100.0)/4.6;
	float seam_m=abs(fract(d+.5)-.5)*4.6;
	float aa=clamp(fwidth(q.x),.001,.08);
	float seam=1.0-smoothstep(.014,.028+aa,seam_m);
	float age=hash22(vec2(floor(d+.5),7.));
	float joints=top ? seam*.32 : seam*.55;
	float y=world_pos.y;
	float tide=protection_barrier ? 0. : 1.0-smoothstep(-1.47,-.82,y+patch*.37-.14);
	float salt=protection_barrier ? 0. : smoothstep(.38,.74,patch)*(1.0-smoothstep(.06,.28,abs(y+.89)));
	float drip=smoothstep(.64,.86,grit(vec2(q.x*10., y*.7)))*(1.-smoothstep(.2,.8,y));
	float footing=protection_barrier ? (1.-smoothstep(.02,.34,y))*patch : 0.;
	float edge=protection_barrier ? smoothstep(1.09,1.18,y) : smoothstep(-.16,-.08,y);
	vec3 dry=vec3(.48,.487,.465)*(.83+.18*patch+.11*grain+.08*age);
	vec3 surface=mix(dry,vec3(.18,.23,.19)*(.80+.34*patch),tide*.82);
	surface+=vec3(.080,.083,.072)*salt*(1.-tide*.72);
	surface*=1.-.21*drip-.22*footing-joints;
	surface=mix(surface,dry*1.075,edge*.43);
	vec2 sample_uv=q/4.;
	vec3 scan=texture(exterior,sample_uv).rgb;
	vec3 scan2=texture(exterior,-sample_uv*.937+vec2(.37,.71)).rgb;
	float blend=.25+patch*.50;
	float scan_value=dot(mix(scan,scan2,blend),vec3(.21,.72,.07));
	float response=OUTPUT_IS_SRGB ? .70+scan_value*.55 : .74+scan_value*.83;
	ALBEDO=surface*response;
	NORMAL_MAP=texture(concrete_normal,sample_uv).rgb;
	NORMAL_MAP_DEPTH=.17;
	ROUGHNESS=mix(.90,.69,tide);
}
