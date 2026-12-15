// A ghost copy that lags behind in steps: of a tick ring, of a clock-hand needle, or (on a sphere) of a dome. Give
// it the teal echo colours and a start a moment after the real thing (metadata/delay, or a world-space particle
// left where the real one was). With the gold colours the same shapes are the real ring and needle.
//   shape 0  a tick ring: a thin ring with `ticks` marks inside it, from radius_from to radius_to of its quad in
//            `steps` jumps. Camera-facing, or with billboard = false in the plane of its mesh (a horizontal
//            PlaneMesh: on the ground); `travel` then lifts it that many metres as it grows (minus = it sinks).
//   shape 1  a clock hand: a long kite-shaped blade with an eye ring and a short tail, point first along the
//            particle's flight (tall QuadMesh, particle_flag_align_y, a small velocity). It starts `travel`
//            metres behind and catches up in `steps` jumps.
//   shape 2  a dome: on a SphereMesh of radius 1 (is_hemisphere), swelling from radius_from to radius_to METRES:
//            a see-through skin with a bright edge, `ticks` meridian lines and a faint shimmer.
// The growth and the travel take the first `grow` of its course: it is there, full size, exactly then.
// It goes out in fade_steps jumps from fade_from. span < 1: it runs its whole course in that first part of its
// life and is hidden after it (a looping layer whose particles are the events of a loop's pattern).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(0.82, 1.0, 0.97, 1.0);
uniform vec4 body : source_color = vec4(0.35, 0.92, 0.85, 1.0);
uniform vec4 rim : source_color = vec4(0.08, 0.42, 0.42, 1.0);
uniform int shape : hint_range(0, 2) = 0;
uniform float radius_from = 0.6;
uniform float radius_to = 1.0;
uniform float grow : hint_range(0.01, 1.0) = 1.0;
uniform float ease = 2.5; // higher = faster start, slower finish
uniform float steps = 3.0; // jumps of the radius and the travel (0 = it glides)
uniform float line = 0.03; // half the thickness of the ring's line, as a part of the quad's half-size
uniform float ticks = 12.0;
uniform float travel = 0.0; // metres
uniform float span : hint_range(0.01, 1.0) = 1.0;
uniform float show_from : hint_range(0.0, 1.0) = 0.0; // hidden before this part of its course (a ghost that takes over from an earlier one)
uniform float fade_from : hint_range(0.0, 1.0) = 0.4; // 1 = never
uniform float fade_steps = 3.0; // 0 = smoothly
uniform bool billboard = true;
uniform float opacity : hint_range(0.0, 1.0) = 0.8;

varying float age;
varying flat float k;
varying flat float aspect;

void vertex() {
	age = FX_AGE;
	k = 1.0 - pow(1.0 - clamp(age / span / grow, 0.0, 1.0), ease);
	if (steps > 0.5) {
		k = floor(k * steps + 0.0001) / steps;
	}
	aspect = abs(VERTEX.y) / max(abs(VERTEX.x), 0.0001);
	if (shape == 1) {
		VERTEX.y -= travel * (1.0 - k);
		FX_ALIGN_VELOCITY
	} else if (shape == 2) {
		VERTEX *= mix(radius_from, radius_to, k);
	} else if (billboard) {
		FX_BILLBOARD
	} else {
		VERTEX.y += travel * k;
	}
	if (age > span || age < show_from * span) {
		VERTEX = vec3(0.0); // its course is run, or not begun: nothing to draw
	}
}

void fragment() {
	float t = clamp(age / span, 0.0, 1.0);
	float d = 2.0; // distance to the nearest line over its half-width: 0 = its middle, 1 = its edge
	float a = opacity;
	float aa = 0.2;
	if (shape == 0) {
		vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
		float radius = max(mix(radius_from, radius_to, k) * 0.96, 0.0001);
		float r = length(q) / radius;
		float w = line / radius;
		aa = fwidth(r) * 1.2 / w;
		d = abs(r - 1.0) / w;
		if (ticks > 0.5) {
			float mark = fract(atan(q.x, q.y) / TAU + 1.0) * ticks;
			float arc = abs(mark - floor(mark + 0.5)) / ticks * TAU * r;
			d = min(d, length(vec2(arc, max(max(0.78 - r, r - 1.0), 0.0))) / (w * 0.8));
		}
	} else if (shape == 1) {
		float s = 1.0 - UV.y; // 0 = the tail, 1 = the point
		float x = abs(UV.x * 2.0 - 1.0);
		float blade = s > 0.36 ? 0.55 * (1.0 - s) / 0.64 : 0.55 * smoothstep(0.27, 0.36, s);
		d = x / max(max(blade, 0.14 * step(0.02, s) * step(s, 0.3)), 0.0001);
		d = min(d, abs(length(vec2(x, (s - 0.16) * 2.0 * aspect)) - 0.6) / 0.24); // the eye
		aa = fwidth(d) * 1.2;
	} else {
		float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		float mer = 1.0 - smoothstep(0.0, 0.04, abs(fract(UV.x * ticks + 0.5) - 0.5));
		float shimmer = fx_noise(UV * vec2(40.0, 20.0) + vec2(TIME * 0.6, TIME * 0.2));
		d = 1.0 - max(pow(edge, 2.5), mer * 0.35); // the edge and the meridians are its lines
		a *= 0.12 + 0.88 * pow(edge, 2.5) + mer * 0.3 + (shimmer - 0.5) * 0.08;
	}
	float f = clamp((t - fade_from) / max(1.0 - fade_from, 0.001), 0.0, 1.0);
	if (fade_steps > 0.5) {
		f = floor(f * fade_steps) / fade_steps;
	}
	if (shape != 2) {
		a *= 1.0 - smoothstep(1.0 - clamp(aa, 0.001, 1.0), 1.0, d);
	}
	ALBEDO = mix(mix(core.rgb, body.rgb, smoothstep(0.3, 0.45, d)), rim.rgb, smoothstep(0.7, 0.85, d));
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - f) * FX_SOFT;
}
