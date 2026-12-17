shader_type spatial;
varying vec3 p;
varying vec4 paint;
float cell(vec3 v){return fract(sin(dot(v,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 v){
	vec3 i=floor(v),f=fract(v);f=f*f*(3.-2.*f);
	return mix(
		mix(mix(cell(i),cell(i+vec3(1,0,0)),f.x),mix(cell(i+vec3(0,1,0)),cell(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(cell(i+vec3(0,0,1)),cell(i+vec3(1,0,1)),f.x),mix(cell(i+vec3(0,1,1)),cell(i+vec3(1,1,1)),f.x),f.y),
		f.z);
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;paint=COLOR;}
void fragment(){
	float tool_wear=noise3(p*vec3(22.,30.,20.));
	float age=noise3(p*vec3(6.,2.,6.));
	float splash=(1.-smoothstep(.02,.48,p.y))*(.07+age*.13);
	ALBEDO=paint.rgb*(.86+.19*tool_wear+.10*age-splash);
	ROUGHNESS=.73+age*.19;
	SPECULAR=.22;
}
