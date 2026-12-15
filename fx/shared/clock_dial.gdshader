// A clock dial as line art: a ring, 12 tick marks (every third one longer), a long and a short hand on a pin, over a
// faint face. Lines are three flat bands (core down the middle, body, rim at the edges), so they read on dark and
// light ground. Camera-facing on a QuadMesh (the particle angle turns it; 0 = 12 o'clock at the top), or with
// billboard = false in the plane of its mesh (a horizontal PlaneMesh: a dial on the ground, 12 o'clock toward -Z).
// The hands move in STEPS: the long hand makes `turns` turns (negative = backward) in `steps` jumps over the first
// `wind` of the layer's life, then rests; step_ease > 0 makes each jump a short heavy move. From hold_from to
// hold_to of its life the hands stand still (time stops) and then go on from where they were.
// sweep: a tick mark lights up as the long hand reaches it and stays lit (sweep_keep = 0: only the one under the hand).
// hands = false leaves the ring and its marks: a tick ring. size_from / size_to grow it, in grow_steps jumps.
// A dial that runs until stop(): a looping layer, lifetime = one pattern (2 s), explosiveness 0, amount = relay.
// Its particles are born one after another and each shows the dial for its own 1 / relay of the pattern, so the
// hands step in time with play() and the dial is gone 2 / relay seconds after stop(). Whole turns: no seam.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 0.97, 0.86, 1.0);
uniform vec4 body : source_color = vec4(1.0, 0.76, 0.22, 1.0);
uniform vec4 rim : source_color = vec4(0.5, 0.28, 0.06, 1.0);
uniform float face : hint_range(0.0, 1.0) = 0.12; // how solid the face behind the lines is (rim colour)
uniform float line = 0.03; // half the thickness of the ring's line, as a part of the dial's radius
uniform bool hands = true;
uniform float turns = 1.0; // of the long hand, clockwise
uniform float steps = 12.0; // jumps the long hand makes (0 = it glides)
uniform float step_ease : hint_range(0.0, 1.0) = 0.0; // part of each step the hand spends moving (0 = it jumps)
uniform float start = 0.0; // where the long hand starts, in turns clockwise from 12
uniform float short_start = 0.67; // the short hand
uniform float short_turns = 0.0;
uniform float wind : hint_range(0.01, 1.0) = 1.0; // part of its life the hands take for their turns
uniform float hold_from : hint_range(0.0, 1.0) = 1.0; // the hands stand still from here...
uniform float hold_to : hint_range(0.0, 1.0) = 1.0; // ...to here (parts of its life; wind counts only the time they move)
uniform float relay = 0.0; // a looping dial: the layer's amount (see above); 0 = one particle, one life
uniform float sweep : hint_range(0.0, 1.0) = 0.0; // 1 = the tick marks light up as the hand passes
uniform float sweep_keep : hint_range(0.0, 1.0) = 1.0; // 1 = they stay lit, 0 = only the mark under the hand
uniform float size_from : hint_range(0.0, 1.0) = 1.0; // of the quad
uniform float size_to : hint_range(0.0, 1.0) = 1.0;
uniform float grow : hint_range(0.01, 1.0) = 1.0; // part of its life the growth takes
uniform float grow_steps = 0.0; // > 0: it grows in this many jumps
uniform float shut : hint_range(0.0, 1.0) = 0.0; // > 0: over this last part of its life it snaps shut, in 3 jumps
uniform float fade_from : hint_range(0.0, 1.0) = 0.8; // fades out from this part of its life (1 = never)...
uniform float fade_steps = 0.0; // ...in this many jumps (0 = smoothly)
uniform bool billboard = true;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying float age;
varying flat float size;
varying flat float born; // relay: where in the pattern this particle's turn starts

void vertex() {
	age = FX_AGE;
	born = relay > 0.5 ? float(INSTANCE_ID) / relay : 0.0;
	float g = clamp(age / grow, 0.0, 1.0);
	if (grow_steps > 0.5) {
		g = floor(g * grow_steps + 0.0001) / grow_steps;
	}
	size = mix(size_from, size_to, g);
	if (shut > 0.0) {
		size *= 1.0 - floor(clamp((age - 1.0 + shut) / shut, 0.0, 1.0) * 3.0) / 3.0;
	}
	if (billboard) {
		FX_BILLBOARD
	}
	if (relay > 0.5 && age * relay > 1.0) {
		VERTEX = vec3(0.0); // its turn is over: nothing to draw
	}
}

float seg(vec2 p, vec2 dir, float from, float to) { // distance to the stretch of the ray `dir` between from and to
	return length(p - dir * clamp(dot(p, dir), from, to));
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) / max(size * 0.94, 0.0001); // 1 = the ring
	float r = length(q);
	float aa = fwidth(r) * 1.2;
	// the hands' clock
	float t = born + age;
	if (hold_to > hold_from) {
		t = t < hold_from ? t : (t < hold_to ? hold_from : t - (hold_to - hold_from));
	}
	float k = clamp(t / wind, 0.0, 1.0);
	float pos = k;
	if (steps > 0.5) {
		float s = k * steps;
		pos = (step_ease > 0.0 && k < 1.0 ? floor(s) - 1.0 + smoothstep(0.0, step_ease, fract(s)) : floor(s + 0.0001)) / steps;
	}
	// every line's distance over its own half-width: 0 = its middle, 1 = its edge
	float d = abs(r - 1.0) / line;
	float mark = fract(atan(q.x, q.y) / TAU + 1.0) * 12.0; // 0..12 clockwise from 12 o'clock
	float ti = floor(mark + 0.5);
	float arc = abs(mark - ti) / 12.0 * TAU * r;
	ti = mod(ti, 12.0);
	bool lit = false;
	if (sweep > 0.5) {
		float gone = abs(turns) * pos * 12.0; // marks the hand has passed since its start
		float rel = mod((turns < 0.0 ? -1.0 : 1.0) * (ti - start * 12.0) + 144.0, 12.0);
		float off = abs(mod(gone, 12.0) - rel);
		lit = sweep_keep > 0.5 ? rel <= gone + 0.01 : min(off, 12.0 - off) < 0.5;
	}
	float inner = lit ? 0.6 : (mod(ti, 3.0) < 0.5 ? 0.7 : 0.8);
	float dt = length(vec2(arc, max(max(inner - r, r - 0.95), 0.0))) / (line * (lit ? 1.6 : 0.8));
	bool hot = lit && dt < d;
	d = min(d, dt);
	if (hands) {
		float la = TAU * (start + turns * pos), sa = TAU * (short_start + short_turns * pos);
		float dh = min(seg(q, vec2(sin(la), cos(la)), -0.12, 0.76) / (line * 0.9), seg(q, vec2(sin(sa), cos(sa)), -0.08, 0.46) / (line * 1.4));
		dh = min(dh, r / (line * 2.4)); // the pin
		if (dh < d) {
			d = dh;
			hot = false;
		}
	}
	float cover = 1.0 - smoothstep(1.0 - clamp(aa / line, 0.001, 1.0), 1.0, d);
	vec3 c = mix(mix(core.rgb, body.rgb, smoothstep(0.3, 0.45, d)), rim.rgb, smoothstep(0.7, 0.85, d));
	float f = clamp((age - fade_from) / max(1.0 - fade_from, 0.001), 0.0, 1.0);
	if (fade_steps > 0.5) {
		f = floor(f * fade_steps) / fade_steps;
	}
	ALBEDO = mix(rim.rgb, hot ? core.rgb : c, cover);
	ALPHA = max(cover, face * (1.0 - smoothstep(1.0 - aa, 1.0, r))) * (1.0 - f) * opacity * step(0.001, size) * FX_SOFT;
}
