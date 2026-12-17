shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D surface_grain : repeat_enable, filter_linear_mipmap;
uniform float kind = 0.0;
uniform float centre = -11.5;
uniform float pour_offset = 0.0;
varying vec3 site;
varying float face_up;
void vertex() { site=VERTEX; face_up=NORMAL.y; }
void fragment() {
	float top=smoothstep(.26,.68,face_up);
	float x=site.x-centre;
	vec2 uv=mix(vec2(site.x*.34+site.z*.17,site.y*.38),site.xz*.18,top);
	float grain=texture(surface_grain,uv).r;
	float coarse=texture(surface_grain,uv*.39+vec2(.25,.63)).g;
	float pour=(site.z+pour_offset)/3.48;
	float seam=(1.-smoothstep(.005,.017,abs(fract(pour)-.5)))*(1.-smoothstep(.045,.15,fwidth(pour)));
	float wheel=(1.-smoothstep(.16,.68,abs(abs(x)-(kind<.5 ? 1.27 : 1.85))))*top;
	float stain=(kind<1.5 ? .13 : .062)*wheel*smoothstep(.18,.72,coarse);
	float edge=smoothstep(3.40,4.49,abs(x))*top;
	float runoff=smoothstep(.38,.74,coarse)*edge;
	float worn=.925+(grain-.49)*.19+(coarse-.49)*.15-stain-seam*top*.055;
	vec3 base=COLOR.rgb*worn;
	base*=mix(vec3(1.),vec3(.76,.84,.82),runoff*(kind>2.5 && kind<3.5 ? .68 : .36));
	float coping=(kind>1.5 && kind<2.5)?top*smoothstep(-10.20,-10.03,site.z):0.;
	base=mix(base,vec3(.27,.31,.30)*(.82+grain*.30),coping*.92);
	float catch_zone=(kind>2.5 && kind<3.5)?(1.-smoothstep(-6.57,-6.26,site.z))*smoothstep(2.84,3.04,abs(x))*smoothstep(.15,.54,grain)*top:0.;
	float stripe_v=(site.x+site.z*.72)*1.28;
	float stripe=1.-smoothstep(.27,.32,abs(fract(stripe_v)-.5));
	catch_zone*=1.-smoothstep(.045,.20,fwidth(stripe_v));
	base=mix(base,mix(vec3(.15,.17,.16),vec3(.55,.39,.17),stripe),catch_zone*.53);
	ALBEDO=max(vec3(0.),base);
	ROUGHNESS=mix(.86+grain*.10,.48,coping);
	METALLIC=coping*.32;
}
