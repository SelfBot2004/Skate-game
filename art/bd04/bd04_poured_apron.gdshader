shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 site;
varying float face_up;
void vertex() { site = VERTEX; face_up = NORMAL.y; }
void fragment() {
    float top = smoothstep(.25,.76,face_up);
    vec2 grain_uv = mix(vec2(site.z,site.y)*.38,site.xz*.32,top);
    vec3 grain = texture(detail, grain_uv).rgb - .5;
    float center = site.x < 77. ? 69. : 86.3;
    float tire = 1. - smoothstep(.06,.25, abs(abs(site.x-center)-.49));
    float seam_u = site.z*.371;
    float seam = (1. - smoothstep(.007,.026, abs(fract(seam_u)-.5))) * (1.-smoothstep(.055,.20,fwidth(seam_u)));
    float wear = clamp(grain.r*.21 + grain.g*.29 -.12*tire*top*(.57+grain.b) -.12*top*seam,-.29,.25);
    ALBEDO = mix(vec3(.22,.23,.224), vec3(.35,.355,.32),top)*(1.+wear);
    ROUGHNESS = .94;
}
