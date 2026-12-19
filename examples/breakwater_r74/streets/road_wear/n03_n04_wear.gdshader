shader_type spatial;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed_normal_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float half_width = 3.65;
uniform float service_weather = 0.0;
uniform vec4 local_repairs[8];
uniform int repair_count = 0;
varying vec2 xz;
varying vec2 su;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+31.51);
	return fract((q.x+q.y)*q.z);
}

float noise21(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
	           mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}

float repairs(vec2 p) {
	float d=100.;
	for (int i=0;i<repair_count;i++) {
		vec4 shape=local_repairs[i];
		vec2 r=p-shape.xy;
		r.y+=r.x*mix(-.12,.17,hash21(shape.xy));
		float feather=noise21(p*12.+float(i));
		if (shape.z>0.) {
			float ss=(length(r/shape.zw)-1.)*shape.w+(feather-.5)*.091;
			d=min(d,ss);
		} else {
			vec2 q=abs(r)-abs(shape.zw)+.11;
			float ss=length(max(q,0.))+min(max(q.x,q.y),0.)-.11+(feather-.5)*.036;
			d=min(d,ss);
		}
	}
	return d;
}

void vertex() {
	xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	su=UV2;
}

void fragment() {
	vec2 a=xz/1.29;
	mat2 spin=mat2(vec2(.743,-.669),vec2(.669,.743));
	vec2 b=spin*xz/1.72+vec2(.71,.25);
	float pick=smoothstep(.18,.78,noise21(xz*.147+vec2(64.7,18.9)));
	vec3 stone=mix(texture(aggregate,a).rgb,texture(aggregate,b).rgb,pick);
	if (OUTPUT_IS_SRGB) { stone=pow(max(stone,vec3(0.)),vec3(2.2)); }
	float stark=dot(stone,vec3(.2126,.7152,.0722));
	float land=noise21(xz*.068);
	float undulate=noise21(xz*.334+vec2(6.2,-11.));
	float fine=noise21(xz*1.2);
	float lateral=abs(su.y);
	float dist_to_kerb=half_width-lateral;
	float wheel=max(1.-smoothstep(.17,.48,abs(lateral-half_width*.24)),
	              1.-smoothstep(.18,.48,abs(lateral-half_width*.66)));
	wheel*=mix(.29,.76,undulate);
	float verge=1.-smoothstep(.05,.84,dist_to_kerb+(.4*land-.24));
	float old_edge=verge*(.09+.45*undulate+.11*fine);
	float tide_wear=verge*mix(.21,.56,land)*smoothstep(.38,.8,fine);
	vec3 col=mix(vec3(.119,.110,.098),vec3(.101,.105,.103),service_weather);
	col*=mix(.82,clamp(stark/.082,.29,1.76),.44)*( .93+.12*land+.11*undulate+.06*fine );
	col*=1.-wheel*.092;
	col=mix(col,col*vec3(1.15,1.12,1.08),old_edge);
	col=mix(col,col*vec3(.76,.83,.80),tide_wear*service_weather*.58);
	float sd=repairs(su);
	float aa=clamp(fwidth(sd)*.70,.003,.14);
	float fill=1.-smoothstep(-aa,aa,sd);
	float seal=(1.-smoothstep(.006,.036+aa,abs(sd)))*(1.-smoothstep(.04,.14,aa));
	col*=mix(vec3(1.),mix(vec3(.68,.71,.73),vec3(.88,.86,.82),undulate),fill)*(1.-seal*.16);
	vec3 n1=texture(packed_normal_rough,a).rgb;
	vec3 n2=texture(packed_normal_rough,b).rgb;
	float close_detail=1.-smoothstep(8.,32.,length(VERTEX));
	vec2 relief=mix(n1.rg-vec2(.5),transpose(spin)*(n2.rg-vec2(.5)),pick);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(relief.x,0.,-relief.y)*close_detail*.29);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(col,vec3(0.)),vec3(1./2.2)):col;
	ROUGHNESS=clamp(mix(.918,mix(n1.b,n2.b,pick),close_detail*.39)-wheel*.03+fill*.033,.78,.99);
	SPECULAR=.21;
}
