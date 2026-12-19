uniform sampler2D k316_concrete : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float silhouette(vec2 p,vec4 limits,float feather) {
	vec2 d = max(limits.xy-p,p-limits.zw);
	return 1. - smoothstep(-feather, 0., max(d.x,d.y));
}

float joint(float at,float period,float width) {
	float d = abs(fract(at/period+.5)-.5)*period;
	float aa = max(.001,fwidth(at));
	return (1.-smoothstep(width,width+aa,d))*(1.-smoothstep(.015,.06,aa));
}

vec4 k316_apron(vec2 p, vec3 base_color, float base_roughness, bool srgb_output) {
	// Broken edge falls INSIDE the screened bounds. No marked path or implied drainage route.
	float aa = smoothstep(-.75,.85, sin(p.y*.86)*cos(p.y*.34+1.));
	float boundary = silhouette(p, vec4(-237.,184.,-233.55,208.), .10 + aa*.34);
	if (boundary > .001) {
		vec3 scan = texture(k316_concrete, p/2.6).rgb;
		vec3 terra = base_color;
		if (srgb_output) {
			scan = pow(scan,vec3(2.2));
			terra = pow(terra,vec3(2.2));
		}
		float grain = dot(scan,vec3(.2126,.7152,.0722));
		float repair = silhouette(p,vec4(-236.75,196.34,-235.45,203.0),.09);
		float longitudinal = silhouette(p,vec4(-234.59,185.4,-234.26,206.6),.018);
		float cross_sections = joint(p.y+.70,3.15,.0075);
		float scuff = exp(-abs(p.x+235.90)*3.3) * (.55 + .45*cos(p.y *.52));
		float panel = fract(sin(floor((p.y+.70)/3.15)*13.7)*41.1)-.5;
		vec3 base = vec3(.218,.223,.207)*(1.0+grain*.62 + panel*.125 - scuff*.22 - cross_sections*.28);
		base=mix(base,vec3(.179,.186,.176)*(1.0+grain*.70),repair*.95);
		base=mix(base,vec3(.115,.129,.115)*(1.0+grain*.54 - joint(p.y,.64,.004)*.12),longitudinal*.89);
		// Distinct paired pull-box caps are rendered only, no collision, plumbing, or route claim.
		float cap = max(silhouette(p,vec4(-234.74,190.4,-234.13,191.0),.01),silhouette(p,vec4(-234.74,203.3,-234.13,203.9),.01));
		float rib = (.04*cos((p.x+p.y)*54.0))*(1.-smoothstep(.01,.035,length(fwidth(p))));
		base = mix(base, vec3(.264,.248,.212)*(1.0+rib), cap);
		vec3 target = mix(terra, base,boundary);
		return vec4(srgb_output ? pow(target,vec3(1./2.2)) : target, mix(base_roughness,.86,boundary));
	}
	return vec4(base_color, base_roughness);
}
