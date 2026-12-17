shader_type spatial;
uniform sampler2D plan_surface : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D pavement_detail : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D angular_aggregate : filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool aggregate_enabled = true;
uniform bool authored_surface_enabled = false;
uniform sampler2D authored_albedo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D authored_normal_rough : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 ground_xz;
void vertex() {
    ground_xz = VERTEX.xz;
}
void fragment() {
    vec3 base = texture(plan_surface,UV).rgb;
    vec3 chip = texture(pavement_detail,ground_xz / 4.8).rgb - vec3(0.5);
    float luma = dot(base,vec3(0.2126,0.7152,0.0722));
    float asphalt = 1.0 - smoothstep(0.071,0.122,luma);
    float paint = smoothstep(0.29,0.43,luma);
    float aggregate = mix(0.13,0.52,asphalt) * chip.r;
    float repairs = mix(0.075,0.29,asphalt) * chip.g + 0.22 * asphalt * chip.b;
    float weather = aggregate + repairs;
    vec3 late_weather = mix(vec3(.92,.97,1.01),vec3(1.),max(asphalt,paint));
    ALBEDO = clamp(base * late_weather * (1.0 + mix(weather, chip.g * 0.20 + chip.r * 0.13,paint)),vec3(0.0),vec3(1.0));
    float near_detail = aggregate_enabled ? asphalt * (1.0 - paint) * (1.0 - smoothstep(7.0, 25.0, length(VERTEX))) : 0.0;
    if (near_detail > 0.001) {
        vec2 wander = vec2(sin(ground_xz.y * .78 + ground_xz.x * .39),cos(ground_xz.x * .71 - ground_xz.y * .32));
        vec3 stone = texture(angular_aggregate, ground_xz / 2.37 + wander * .18).rgb;
        ALBEDO = clamp(ALBEDO * (1.0 + (stone.r - .42) * .64 * near_detail), vec3(0.0), vec3(1.0));
        NORMAL_MAP = vec3(.5 + (stone.gb - vec2(.5)) * near_detail, 1.0);
        NORMAL_MAP_DEPTH = .26;
    }
    ROUGHNESS = 0.94;
    SPECULAR = 0.17;
    if (authored_surface_enabled) {
        // The atlas still owns markings, shoulders, patches and path geometry.
        // Only neutral paving is graded; grass and rusty verge stay untouched.
        vec3 meter = OUTPUT_IS_SRGB ? base : pow(base,vec3(.454545));
        float mid = dot(meter,vec3(.2126,.7152,.0722));
        float neutral = 1.0 - smoothstep(.058,.118,max(meter.r - meter.b,meter.g - meter.b));
        float marking = smoothstep(.55,.72,mid);
        float paving = neutral * smoothstep(.085,.14,mid) * (1.0-marking);
        float road_zone = 1.0 - smoothstep(.29,.38,mid);
        vec2 q = ground_xz / 2.5;
        // Two world-aligned readings; their large blend field prevents obvious mirrored seams.
        vec2 broad_uv = -q * .91 + vec2(.38,.19);
        float shift = .5 + .5*sin(ground_xz.x*.137 + sin(ground_xz.y*.107)*2.0);
        float blend = mix(.23,.78,shift);
        vec3 a = texture(authored_albedo,q).rgb;
        vec3 b = texture(authored_albedo,broad_uv).rgb;
        vec3 photographic = mix(a,b,blend);
        float photo_luma = dot(photographic,vec3(.2126,.7152,.0722));
        float grain = clamp(OUTPUT_IS_SRGB ? .68+photo_luma*.86 : .68+photo_luma*2.9,.68,1.29);
        float macro = sin(ground_xz.x*.091+sin(ground_xz.y*.071)*1.6) * sin(ground_xz.y*.113);
        vec3 hardstand = ALBEDO * vec3(.59,.62,.66) * grain * (1.0+macro*.115);
        vec3 dark_road = ALBEDO * vec3(.84,.88,.90) * grain;
        ALBEDO = mix(ALBEDO, mix(hardstand,dark_road,road_zone),paving*.94);
        float close = paving * (1.0-smoothstep(19.,46.,length(VERTEX)));
        if (close > .001) {
            vec3 na = texture(authored_normal_rough,q).rgb;
            vec3 nb = texture(authored_normal_rough,broad_uv).rgb;
            vec2 signed_n = mix(na.rg-.5,.5-nb.rg,blend);
            NORMAL_MAP = vec3(.5 + signed_n*close,1.);
            NORMAL_MAP_DEPTH = .48;
            ROUGHNESS = mix(ROUGHNESS, mix(na.b,nb.b,blend),close*.66);
        }
    }
}
