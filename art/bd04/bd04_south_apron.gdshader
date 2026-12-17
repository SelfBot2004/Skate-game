shader_type spatial;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float grain21(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 q=UV*vec2(24.,7.);
	float n=grain21(q*18.), broad=grain21(q*.98);
	vec3 value=vec3(.40,.399,.366)*(.84+.20*n+.18*broad);
	float t=clamp(q.y/7.,0.,1.);
	float bay=min(min(abs(q.x-(4.43+.61*(1.-t))),abs(q.x-(12.28-.37*(1.-t)))),abs(q.x-(20.24-.52*(1.-t))));
	float tyre=(1.-smoothstep(.09,.24,abs(bay-.86)))*smoothstep(1.,2.4,q.y)*(.43+.57*broad);
	float joint=(1.-smoothstep(.009,.025,abs(mod(q.x+2.3,4.1)-2.05)))*.16;
	value*=1.-.30*tyre-joint;
	float run=smoothstep(.7,.82,q.x)*(1.-smoothstep(23.18,23.3,q.x));
	float row=abs(q.y-.78);
	float wet=(1.-smoothstep(.15,.48,row))*run;
	float grate=(1.-smoothstep(.105,.129,row))*run;
	float slot=(1.-smoothstep(.012,.024,abs(fract(q.x/.109)-.5)*.109))*(1.-smoothstep(.060,.076,row));
	ALBEDO=mix(value*(1.-.20*wet),vec3(.23,.227,.202)*(.85+.3*n)*(1.-.70*slot),grate);
	ROUGHNESS=mix(.95,.75,grate);
}
