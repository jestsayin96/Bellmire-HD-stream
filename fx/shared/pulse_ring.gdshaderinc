// The body of pulse_ring.gdshader and pulse_ring_beam.gdshader: each declares beam_length, then includes this.
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.22, 0.45, 1.0, 1.0);
uniform vec4 rim : source_color = vec4(0.08, 0.12, 0.7, 1.0);
uniform float radius_from = 0.1; // metres
uniform float radius_to = 0.5;
uniform float tube = 0.015; // half the thickness of the line, metres
uniform float ease = 2.5; // higher = faster start, slower finish
uniform float steps = 0.0; // > 0: the radius and the travel jump through this many positions instead of gliding
uniform float pulse : hint_range(0.0, 1.0) = 0.0; // 1 = out to radius_to by pulse_peak, then back in to radius_from
uniform float pulse_peak : hint_range(0.05, 0.95) = 0.3; // part of the life spent going out (with pulse)
uniform float travel = 0.0; // metres it moves along its axis over its life
uniform float along_from = 0.0;
uniform float along_to = 0.0;
uniform float thin : hint_range(0.0, 1.0) = 0.5; // how much of its thickness the line loses over its life
uniform float delay : hint_range(0.0, 0.95) = 0.0; // stays hidden for this fraction of the lifetime
uniform float fade_in : hint_range(0.0, 1.0) = 0.0; // fades in over this fraction of its life
uniform float fade_from : hint_range(0.0, 1.0) = 0.6; // fades out from this fraction of its life (1 = never)...
uniform float fade_steps = 0.0; // ...in this many jumps (0 = smoothly)
uniform float blink = 0.0; // > 0: it blinks off this many times over its life
uniform bool forward = false;
uniform bool billboard = false;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying float age;

void vertex() {
	age = FX_AGE;
	float t = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	float k = 1.0 - pow(1.0 - t, ease);
	if (pulse > 0.5) {
		k = t < pulse_peak ? t / pulse_peak : 1.0 - (t - pulse_peak) / (1.0 - pulse_peak);
	}
	if (steps > 0.5) {
		k = min(floor(k * steps + 1.0) / steps, 1.0); // on its first position at once: never a zero-size ring on frame 0
	}
	float len = length(VERTEX.xz);
	vec2 d = len > 0.00001 ? VERTEX.xz / len : vec2(1.0, 0.0);
	vec3 p = vec3(d.x, 0.0, d.y) * mix(radius_from, radius_to, k) + NORMAL * tube * (1.0 - thin * t);
	p.y += travel * k + beam_length * mix(along_from, along_to, t);
	p *= step(delay, age); // hidden: no size, so nothing to fill
	if (billboard || forward) { // local +Y becomes -Z
		p = vec3(p.x, p.z, -p.y);
		NORMAL = vec3(NORMAL.x, NORMAL.z, -NORMAL.y);
	}
	VERTEX = p;
	if (billboard) {
		FX_BILLBOARD
	}
}

void fragment() {
	float t = clamp((age - delay) / (1.0 - delay), 0.0, 1.0);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = mix(rim.rgb, body.rgb, smoothstep(0.4, 0.52, facing)); // seen from the front: the outer 13 % of the line on each side
	float a = opacity;
	if (fade_in > 0.0) {
		a *= clamp(age / fade_in, 0.0, 1.0);
	}
	float f = clamp((t - fade_from) / max(1.0 - fade_from, 0.001), 0.0, 1.0);
	if (fade_steps > 0.5) {
		f = floor(f * fade_steps) / fade_steps;
	}
	if (blink > 0.5) {
		a *= step(0.3, fract(t * blink + 0.3)); // on at first, then off for the last 30 % of each blink
	}
	ALBEDO = mix(c, core.rgb, smoothstep(0.9, 0.96, facing)); // the middle third
	ALPHA = a * (1.0 - f) * FX_SOFT;
}
