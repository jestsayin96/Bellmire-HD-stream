// A ring that spreads from the middle of the screen and bends the picture as it goes. The project's own,
// so a raid's shockwave works without any add-on pack. Drive `progress` 0 -> 1.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    vec2 d = (SCREEN_UV - vec2(0.5)) * aspect;
    float dist = length(d);
    float x = (dist - progress * 1.1) / 0.07;
    float ring = exp(-x * x) * (1.0 - smoothstep(0.55, 1.0, progress));
    vec2 push = d / max(dist, 0.0001) / aspect * ring * 0.022;
    vec3 c = textureLod(screen_tex, SCREEN_UV - push, 0.0).rgb;
    COLOR = vec4(c + vec3(1.0, 0.95, 0.85) * ring * 0.14, 1.0);
}
