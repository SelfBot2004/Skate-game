shader_type spatial;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed_normal_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 repair_a = vec4(-1000., 2.08, .8, .34);
uniform vec4 repair_b = vec4(-1000., -2.78, 1.65, .50);
uniform vec4 repair_c = vec4(-1000., -1.02, .53, .29);
uniform vec4 repair_d = vec4(-1000., 3.06, .45, .31);
varying vec2 xz;
varying vec2 su;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
	           mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
float rect_curve(vec2 t,vec2 h,float r) {
	vec2 q=abs(t)-h+r;
	return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}
float pothole(vec2 p, vec4 spec,float tilt,float salt) {
	vec2 r=p-spec.xy;
	r.y+=r.x*tilt;
	return (length(r/spec.zw)-1.)*spec.w+(grain(p*19.+salt)-.5)*.059;
}
void vertex() {
	xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	su=UV2;
}
void fragment() {
	vec2 a=xz/1.33;
	mat2 spin=mat2(vec2(.863,-.505),vec2(.505,.863));
	vec2 b=spin*xz/1.72+vec2(.27,.81);
	float blend=smoothstep(.19,.79,grain(xz*.17+vec2(8.,70.)));
	vec3 rgb=mix(texture(aggregate,a).rgb,texture(aggregate,b).rgb,blend);
	if (OUTPUT_IS_SRGB) { rgb=pow(max(rgb,vec3(0.)),vec3(2.2)); }
	float grey=dot(rgb,vec3(.2126,.7152,.0722));
	float wide=grain(xz*.096);
	float middle=grain(xz*.36+vec2(1.7,-4.2));
	float widthwise=abs(su.y);
	float wear=max(1.-smoothstep(.15,.40,abs(widthwise-.93)),
	               1.-smoothstep(.16,.48,abs(widthwise-2.43)))*(.25+.75*middle);
	float grit=smoothstep(2.58,3.61,widthwise)*(.2+middle*.8);
	vec3 col=vec3(.107,.102,.095)*(1.+wide*.17+middle*.095);
	col*=mix(.8,clamp(grey/.082,.35,1.65),.43);
	col*=1.-wear*.072;
	col=mix(col,col*vec3(1.16,1.13,1.10),grit*.54);
	vec2 h=su-repair_b.xy;
	h.y += h.x*.082;
	float saw=rect_curve(h,repair_b.zw,.078)+(grain(su*11.)-.5)*.021;
	float d=min(min(pothole(su,repair_a,-.17,3.),pothole(su,repair_c,.34,7.)),
	         min(saw,pothole(su,repair_d,.08,93.)));
	float antialias=clamp(fwidth(d)*.72,.003,.14);
	float refill=1.-smoothstep(-antialias,antialias,d);
	float tar=(1.-smoothstep(.007,.035+antialias,abs(d)))*(1.-smoothstep(.018,.11,antialias));
	col*=mix(vec3(1.),mix(vec3(.67,.70,.73),vec3(.89,.88,.86),middle),refill)*(1.-tar*.17);
	vec3 p1=texture(packed_normal_rough,a).rgb;
	vec3 p2=texture(packed_normal_rough,b).rgb;
	vec2 detail=mix(p1.rg-vec2(.5),transpose(spin)*(p2.rg-vec2(.5)),blend);
	float near_detail=1.-smoothstep(7.,27.,length(VERTEX));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(detail.x,0.,-detail.y)*near_detail*.28);
	ALBEDO=OUTPUT_IS_SRGB?pow(max(col,vec3(0.)),vec3(1./2.2)):col;
	SPECULAR=.21;
	ROUGHNESS=clamp(mix(.92,mix(p1.b,p2.b,blend),near_detail*.36)-wear*.022+refill*.035,.79,.995);
}
