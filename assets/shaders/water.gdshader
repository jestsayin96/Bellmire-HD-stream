shader_type spatial;
render_mode cull_disabled;
// River surface. Mr E 16 Dec ("water texture"): it read as a flat sheet of plastic with a ruled edge.
// Now: ripples in three sizes that run downstream (the river runs along x), a clear shallow margin and a
// broken line of foam where the water meets the bank, found from the depth behind the surface.
uniform vec3 deep = vec3(0.025, 0.085, 0.105);
uniform vec3 shallow = vec3(0.10, 0.25, 0.23);
uniform vec3 foam : source_color = vec3(0.82, 0.88, 0.86);
uniform float speed = 0.35;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
               mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}
vec2 grad(vec2 p) {
    float e = 0.15;
    return vec2(vnoise(p + vec2(e,0)) - vnoise(p - vec2(e,0)),
                vnoise(p + vec2(0,e)) - vnoise(p - vec2(0,e)));
}
void fragment() {
    vec2 p = wpos.xz;
    float t = TIME * speed;
    // stretched along the flow, so the ripples read as current and not as frosted glass
    vec2 g = grad(vec2(p.x * 0.22 - t * 0.55, p.y * 0.55)) * 1.1
           + grad(vec2(p.x * 0.70 - t * 1.40, p.y * 1.30 + t * 0.20)) * 0.8
           + grad(vec2(p.x * 2.10 - t * 3.00, p.y * 2.60 - t * 0.35)) * 0.35;
    NORMAL_MAP = normalize(vec3(g * 0.85 + 0.5, 1.0));
    NORMAL_MAP_DEPTH = 1.15;

    // metres of water between the surface and the bed under this pixel
    float d = texture(depth_tex, SCREEN_UV).r;
    vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
    float thick = max(0.0, VERTEX.z - back.z / back.w);
    float edge = 1.0 - smoothstep(0.0, 2.4, thick);

    float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    vec3 body = mix(deep, shallow, clamp(edge + 0.45 * vnoise(p * 0.09) - 0.1, 0.0, 1.0));
    body *= 0.90 + 0.22 * vnoise(vec2(p.x * 0.5 - t * 1.1, p.y * 1.4));      // streaks on the current
    float churn = vnoise(vec2(p.x * 1.7 - t * 2.2, p.y * 1.7));
    float froth = (1.0 - smoothstep(0.15, 1.1, thick)) * smoothstep(0.22, 0.62, churn);
    ALBEDO = mix(body, foam, froth);
    ROUGHNESS = mix(0.08, 0.7, froth);
    METALLIC = 0.0;
    SPECULAR = 0.6;
    ALPHA = clamp(mix(0.55, 0.96, smoothstep(0.0, 1.2, thick)) + fres * 0.1 + froth * 0.4, 0.0, 1.0);
}
