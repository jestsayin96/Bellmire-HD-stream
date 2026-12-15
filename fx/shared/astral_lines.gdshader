// The constellation shader: up to 8 four-point star points at fixed places (`points`, in metres), joined in order by
// thin straight lines that run from pink to blue. Additive. Everything is timed in seconds of the particle's life
// (set `life` to the layer's lifetime): the stars pop on one after another, the lines draw on and go out one after
// another, the stars wink out (a flare, then gone) one group after another, and the whole figure can fly apart.
// What it is drawn on:
//   Canvas  (default) a QuadMesh facing the camera, the figure on it.
//   Ground  billboard = false on a PlaneMesh: the figure lies in the layer's XZ plane (canvas y = away, -Z).
//   Ring    ring = radius, on a CylinderMesh with that radius and no caps: the canvas is wrapped round the layer's Y
//           axis (x = metres round the ring, y = height). The figure may cross the seam; `closed` joins it up.
//   Stars   place = true on a small QuadMesh, amount = count: no canvas, particle k is star k set on its place
//           (on the ground plane or the ring) facing the camera. With run_time > 0 particle k is a dot of light
//           that runs from star k to the next one instead (amount = count, explosiveness 0: one leaves every life / count).
// `spin` turns the figure (a ring, or a flat canvas about its middle) on TIME (every layer of an effect turns as one) and `turn` on the particle's age,
// so it starts with play(). A steady orbit: evenly spaced stars, turn = 1 / count, explosiveness 0 (3 stars, lifetime
// 1/3 s: one orbit a second). With steps = n and amount = count * n each star is handed on from particle to particle n
// times a life, so stop() ends the orbit within life / n (a ring canvas: amount = n). On a ring the stars fly out by the radius (fly_from).
// Colours may go above white for HDR (the High scenes); Standard keeps them at 1 or less.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://fx/shared/common.gdshaderinc"

uniform vec2 points[8]; // the stars' places on the canvas: metres from its middle
uniform int count = 5;
uniform vec4 pink : source_color = vec4(1.0, 0.42, 0.74, 1.0); // a line at its first star; the halo of every other star
uniform vec4 blue : source_color = vec4(0.2, 0.3, 1.0, 1.0); // a line at its second star; the halo of the other stars
uniform vec4 star : source_color = vec4(1.0, 0.96, 0.86, 1.0); // the star points
uniform float life = 1.0; // the layer's lifetime in seconds
uniform bool billboard = true;
uniform float ring = 0.0;
uniform bool place = false;
uniform bool closed = false; // the last star is joined to the first
uniform bool hub = false; // the lines join the middle of the canvas to each star instead
uniform float line_width = 0.014; // metres (0 = no lines)
uniform float star_size = 0.12; // metres from a star's middle to its tips (0 = no stars)
uniform float pop_at = 0.0; // star k pops on at pop_at + k * pop_gap
uniform float pop_gap = 0.0;
uniform float draw_at = 0.0; // line k (star k to the next) starts to draw at draw_at + k * draw_gap and takes draw_gap (0 = there at once)
uniform float draw_gap = 0.0;
uniform float erase_at = 99.0; // line k goes out from erase_at + k * erase_gap, in erase_time
uniform float erase_gap = 0.0;
uniform float erase_time = 0.08;
uniform float wink_at = 99.0; // the stars wink out, wink_group of them at a time: the first group at wink_at, the next wink_gap later...
uniform float wink_gap = 0.0;
uniform int wink_group = 1;
uniform float wink_time = 0.07; // a wink: the star flares (fullest on its time) and is gone, all in this long
uniform float fly_from = 1.0; // the places are scaled by this until fly_at, then the stars fly out to their places in fly_time
uniform float fly_at = 0.0;
uniform float fly_time = 0.0;
uniform float run_time = 0.0; // place: > 0 = the dots of light; each takes this long from one star to the next
uniform float spin = 0.0; // ring or flat canvas: turns a second
uniform float turn = 0.0; // ring: turns over one life
uniform int steps = 1; // ring, with turn: see above
uniform float twinkle = 0.0; // ring + place: how much bigger a star is as it passes the front (the layer's +Z)
uniform float streak : hint_range(0.0, 1.0) = 0.0; // > 0: only this last part of each line shows, fading back from its second star (a tail behind a turning star)
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // the whole figure fades out from this fraction of the life
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying vec3 local; // canvas metres (ring: the mesh's own vertex)
varying float seconds; // of the particle's life
varying float shift; // ring: radians the figure has turned
varying flat int id;

float wrapped(float x) { // ring: the short way round
	float round_ = TAU * ring;
	return ring > 0.0 ? x - round_ * floor(x / round_ + 0.5) : x;
}

float flown(float t) {
	float k = fly_time > 0.0 ? clamp((t - fly_at) / fly_time, 0.0, 1.0) : step(fly_at, t);
	return mix(fly_from, 1.0, 1.0 - (1.0 - k) * (1.0 - k));
}

vec3 star_at(int i, vec2 d, float size) { // d: metres from the star's middle
	vec2 q = abs(d) / max(size, 0.0001);
	float tips = pow(sqrt(q.x) + sqrt(q.y), 2.0); // 1 on the outline of a four-point star
	return star.rgb * (1.0 - smoothstep(0.55, 1.0, tips) + exp(-dot(q, q) * 18.0)) + (i % 2 == 0 ? pink.rgb : blue.rgb) * 0.6 * exp(-dot(q, q) * 3.0);
}

float star_size_at(int i, float t) {
	float born = t - pop_at - float(i) * pop_gap;
	float wink = clamp((t - wink_at - float(i / wink_group) * wink_gap) / max(wink_time, 0.001) + 0.4, 0.0, 1.0);
	return star_size * step(0.0, born) * mix(1.7, 1.0, clamp(born / 0.06, 0.0, 1.0)) * mix(1.0, 1.7, smoothstep(0.0, 0.4, wink)) * (1.0 - smoothstep(0.4, 1.0, wink));
}

void vertex() {
	float age = FX_AGE;
	float t = age * life;
	seconds = t;
	id = INSTANCE_ID % max(count, 1);
	shift = TAU * (spin * TIME + turn * (age + float(INSTANCE_ID) / float(max((place ? count : 1) * steps, 1))));
	if (place) {
		float reach = flown(t);
		vec2 c = points[id] * (ring > 0.0 ? 1.0 : reach);
		float big = length(MODEL_MATRIX[0].xyz) * step(age * float(steps), 1.0); // the node's scale times the particle's (as the places are); a particle that is not alive (scale 0), or has handed its star on, has no size
		if (run_time > 0.0) {
			vec2 to = points[(id + 1) % count] - c;
			c += vec2(wrapped(to.x), to.y) * clamp(t / run_time, 0.0, 1.0);
			big *= step(t, run_time); // arrived: gone
		}
		vec3 centre = billboard ? vec3(c, 0.0) : vec3(c.x, 0.0, -c.y);
		if (ring > 0.0) {
			float a = c.x / ring + shift;
			centre = vec3(ring * sin(a), c.y, ring * cos(a)) * reach;
			big *= 1.0 + twinkle * pow(max(cos(a), 0.0), 6.0);
		}
		local = vec3(VERTEX.xy, 0.0);
		VERTEX = (MODELVIEW_MATRIX * vec4(centre, 1.0)).xyz + vec3(VERTEX.xy * big, 0.0);
	} else if (ring > 0.0) {
		local = VERTEX;
		VERTEX = age * float(steps) > 1.0 ? vec3(0.0) : (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; // handed on: gone
	} else if (billboard) {
		local = vec3(VERTEX.xy, 0.0);
		VERTEX = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	} else {
		local = vec3(VERTEX.x, -VERTEX.z, 0.0);
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
}

void fragment() {
	float t = seconds;
	vec3 rgb = vec3(0.0);
	if (place) {
		float k = clamp(t / max(run_time, 0.001), 0.0, 1.0);
		rgb = run_time > 0.0 ? star_at(id, local.xy, star_size * mix(1.6, 0.8, k)) : star_at(id, local.xy, star_size_at(id, t));
	} else {
		vec2 p = ring > 0.0 ? vec2((atan(local.x, local.z) - shift) * ring, local.y) : local.xy;
		if (ring <= 0.0 && shift != 0.0) { // a flat figure turns too: on the ground it stays under a ring with the same spin
			p = vec2(p.x * cos(shift) + p.y * sin(shift), p.y * cos(shift) - p.x * sin(shift));
		}
		float scale = flown(t);
		float width = max(line_width, 1.5 * fwidth(p.y)); // never thinner than a pixel and a half
		for (int i = 0; i < 8; i++) {
			if (i >= count) {
				break;
			}
			vec2 a = points[i] * scale;
			if (star_size > 0.0) {
				rgb += star_at(i, vec2(wrapped(p.x - a.x), p.y - a.y), star_size_at(i, t));
			}
			if (line_width > 0.0 && (hub || closed || i < count - 1)) {
				vec2 ab = hub ? a : points[(i + 1) % count] * scale - a;
				vec2 q = hub ? p : p - a;
				ab.x = wrapped(ab.x);
				q.x = wrapped(q.x - 0.5 * ab.x) + 0.5 * ab.x;
				float h = clamp(dot(q, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
				float d = length(q - ab * h);
				float drawn = draw_gap > 0.0 ? clamp((t - draw_at - float(i) * draw_gap) / draw_gap, 0.0, 1.0) : step(draw_at, t);
				float left = 1.0 - clamp((t - erase_at - float(i) * erase_gap) / max(erase_time, 0.001), 0.0, 1.0);
				float part = streak > 0.0 ? smoothstep(1.0 - streak, 1.0, h) : 1.0;
				float l = (1.0 - smoothstep(0.5 * width, width, d)) + 0.3 * exp(-d * d / (width * width * 9.0)); // a thin line in a faint glow
				rgb += mix(pink.rgb, blue.rgb, h) * l * step(h, drawn) * step(0.0001, drawn) * left * part;
			}
		}
	}
	float top = clamp(max(rgb.r, max(rgb.g, rgb.b)), 0.0001, 1.0);
	ALBEDO = rgb / top;
	if (OUTPUT_IS_SRGB) { // Compatibility adds layers up after the sRGB curve, so pink and blue over anything went white: deeper colours there
		ALBEDO = pow(ALBEDO, vec3(1.6));
	}
	ALPHA = top * (fade_from < 1.0 ? 1.0 - smoothstep(fade_from, 1.0, t / life) : 1.0) * opacity * FX_SOFT;
}
