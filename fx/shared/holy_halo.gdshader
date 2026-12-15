// Halo: a clean ring of light in three flat bands (white line in the middle, gold edges). 1-2
// particle layer. Camera-facing QuadMesh by default: `tilt` squashes it into the ellipse of a halo
// seen from the side. billboard = false and a horizontal PlaneMesh a few cm above the floor makes a
// seal of light on the ground (use local_coords; no depth fade then).
// Keep radius + thickness / 2 + 0.03 + tick_len below 0.97, or the quad's edge clips it.
//   draw      the ring draws itself round from the bottom, both ways (a cast's charge)
//   ticks     short rays standing on the ring like a crown, long and short in turn; they turn with spin
//   beads     bright swellings that run round the ring with spin
//   Looping: amount = 2 and fade cross-fade the respawns. One-shot: fade_from.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 1.0, 0.94, 1.0); // its alpha fades the whole ring
uniform vec4 body : source_color = vec4(1.0, 0.93, 0.58, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.78, 0.24, 1.0);
uniform float radius = 0.8; // of the ring's middle line, in quad half-widths
uniform float thickness = 0.14;
uniform float tilt : hint_range(0.05, 1.0) = 1.0; // billboard only: 1 = a circle, 0.3 = a halo seen from the side
uniform float draw : hint_range(0.0, 1.0) = 0.0; // fraction of the lifetime the ring needs to draw itself round (0 = whole at once)
uniform float ticks = 0.0; // rays on the ring (a whole number; 0 = none)
uniform float tick_len = 0.15;
uniform float beads = 0.0; // bright swellings on the ring (a whole number; 0 = none)
uniform float spin = 0.0; // turns per second of the beads; the ticks turn the other way at half the speed
uniform float fade : hint_range(0.0, 0.5) = 0.0; // fades in and out over this fraction of the lifetime (looping layers cross-fade)
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // one-shots: fraction of the lifetime where it starts to fade (1 = never)
uniform bool billboard = true;

varying float age;

void vertex() {
	age = FX_AGE;
	if (billboard) {
		VERTEX.y *= tilt;
		FX_BILLBOARD_ROT(0.0)
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float bead = beads > 0.5 ? pow(0.5 + 0.5 * cos((a - spin * TIME) * TAU * beads), 8.0) : 0.0;
	float d = abs(r - radius) / max(thickness * 0.5 * (1.0 + 0.9 * bead), 0.0001);
	if (ticks > 0.5) {
		float n = fract(a + spin * 0.5 * TIME) * ticks;
		float out_r = (r - radius - thickness * 0.5 - 0.03) / (tick_len * mix(1.0, 0.55, mod(floor(n), 2.0))); // 0 at the foot, 1 at the tip
		float lateral = abs(fract(n) - 0.5) * TAU / ticks * r;
		if (out_r >= 0.0 && out_r <= 1.0) {
			d = min(d, lateral / max(0.035 * (1.0 - out_r), 0.00001));
		}
	}
	float aa = clamp(fwidth(d) * 1.5, 0.001, 0.5); // never 0: smoothstep with equal edges is undefined
	vec3 col = mix(core.rgb, body.rgb, smoothstep(0.4 - aa, 0.4, d));
	ALBEDO = mix(col, rim.rgb, smoothstep(0.72 - aa, 0.72, d));
	float alpha = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * core.a;
	if (draw > 0.0) {
		float done = clamp(age / draw, 0.0, 1.0);
		float pos = acos(clamp(p.y / max(r, 0.0001), -1.0, 1.0)) / PI; // 0 at the bottom, 1 at the top
		alpha *= done >= 1.0 ? 1.0 : 1.0 - smoothstep(done - 0.03, done, pos);
	}
	if (fade > 0.0) {
		alpha *= smoothstep(0.0, fade, age) * (1.0 - smoothstep(1.0 - fade, 1.0, age));
	}
	if (fade_from < 1.0) {
		alpha *= 1.0 - smoothstep(fade_from, 1.0, age);
	}
	if (billboard) {
		alpha *= FX_SOFT;
	}
	ALPHA = alpha;
}
