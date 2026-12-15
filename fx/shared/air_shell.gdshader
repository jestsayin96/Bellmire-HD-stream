// Expanding pressure bubble (1-particle, camera-facing layer): a sphere of air seen
// as a thin bright rim, a faint haze that thickens towards the rim, a dark "lens"
// band just inside it and a few broken refraction arcs. The distortion look is
// shading only, there is no screen read. Opens as a solid white disc.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 rim : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 haze : source_color = vec4(0.72, 0.88, 1.0, 0.3); // alpha = density at the rim
uniform vec4 lens : source_color = vec4(0.02, 0.04, 0.1, 0.45); // dark refraction band; alpha = strength
uniform float thickness = 0.07; // rim width at the start, as a fraction of the radius
uniform float start_radius = 0.22;
uniform float delay : hint_range(0.0, 0.9) = 0.0;
uniform float arcs : hint_range(0.0, 1.0) = 0.55; // opacity of the refraction arcs
uniform float grow : hint_range(0.1, 1.0) = 1.0; // share of the lifetime it takes to reach full size
uniform float fade_start : hint_range(0.0, 1.0) = 0.5; // share of the lifetime when the fade-out begins

varying float age;
varying flat float seed;

void vertex() {
	age = FX_AGE;
	seed = INSTANCE_CUSTOM.x * 5.0;
	FX_BILLBOARD_ROT(0.0)
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float life = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	float t = clamp(life / grow, 0.0, 1.0);
	float r = length(p);
	vec2 dir = p / max(r, 0.001);
	float radius = mix(start_radius, 0.96, 1.0 - pow(1.0 - t, 3.0));
	float x = r / radius * (1.0 + (fx_fbm(dir * 2.5 + seed + t * 3.0) - 0.5) * 0.05 * t); // the edge wobbles a little as it thins
	float aa = min(fwidth(x) * 1.5, 0.5);
	float inside = 1.0 - smoothstep(1.0 - aa, 1.0, x);
	float w = thickness * (1.0 - 0.6 * t);
	float edge = smoothstep(1.0 - w - aa, 1.0 - w, x);
	float lw = 0.16; // lens band: darkest against the rim, gone lw further in
	float dark = lens.a * (1.0 - edge) * smoothstep(1.0 - w - lw, 1.0 - w, x);
	float fog = haze.a * pow(clamp(x, 0.0, 1.0), 3.0);
	// two rings of broken arcs inside the bubble
	float n = fx_noise(vec2(atan(p.y, p.x) * 2.2 + seed, 3.0));
	float n2 = fx_noise(vec2(atan(p.y, p.x) * 3.1 - seed, 9.0));
	float arc = (1.0 - smoothstep(0.012, 0.012 + aa, abs(x - 0.6))) * step(0.52, n)
			+ (1.0 - smoothstep(0.008, 0.008 + aa, abs(x - 0.34))) * step(0.58, n2);
	arc = clamp(arc, 0.0, 1.0) * arcs * smoothstep(0.1, 0.3, t);
	float open = 1.0 - smoothstep(0.04, 0.12, t); // first frames: solid disc
	float light = max(max(edge, open), max(arc, fog));
	float a = light + dark * (1.0 - light);
	ALBEDO = mix(lens.rgb, mix(haze.rgb, rim.rgb, max(max(edge, open), arc)), light / max(a, 0.0001));
	ALPHA = a * inside * step(delay, age) * (1.0 - smoothstep(fade_start, 1.0, life)) * rim.a * FX_SOFT;
}
