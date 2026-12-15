// The body of astral_tail.gdshader and astral_tail_beam.gdshader: each declares beam_length, then includes this.
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 pink : source_color = vec4(1.0, 0.42, 0.74, 1.0); // the tail at the head (a shaft: at the origin)
uniform vec4 blue : source_color = vec4(0.2, 0.3, 1.0, 1.0); // the tail at its end (a shaft: at the far end)
uniform vec4 star : source_color = vec4(1.0, 0.96, 0.86, 1.0); // the star point at the head, and the middle of the tail near it
uniform float head : hint_range(0.0, 1.0) = 1.0; // size of the four-point star at the head (0 = no star)
uniform float tail_width : hint_range(0.0, 1.0) = 0.45; // width of the tail at the head, as a part of the quad's width
uniform float taper : hint_range(0.0, 1.0) = 1.0; // 1 = thins to a point at its end, 0 = the same width all the way
uniform float breaks : hint_range(0.0, 1.0) = 0.6; // how much the far part of the tail breaks up into sparkles
uniform float grow : hint_range(0.0, 1.0) = 0.0; // the tail (or shaft) reaches its full length over this fraction of the life (0 = at once)
uniform float by_age : hint_range(0.0, 1.0) = 0.0; // 1 = colour, width and fade follow the particle's age, not the place along the quad (trail pieces, dust)
uniform float tint : hint_range(0.0, 1.0) = 0.0; // 1 = each particle is all pink or all blue (dust)
uniform float wink : hint_range(0.0, 1.0) = 0.0; // > 0: the star flares and is gone over this last fraction of its life
uniform float wink_first : hint_range(0.0, 1.0) = 1.0; // with wink_groups > 1: the first group is gone at this fraction of the lifetime, the last at its end
uniform int wink_groups = 1; // the particles go out in this many groups one after another, by particle number
uniform bool shaft = false; // true: a soft beam of light along the layer's local -Z from its origin (see astral_tail.gdshader)
uniform int swell = 0; // shaft, > 0: a slow swell once a life: amount = swell, explosiveness 0 (see astral_tail.gdshader)
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying float age;
varying float seed;
varying float len; // metres along the quad
varying float wid; // metres across it
varying float level;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	float gone = wink_groups > 1 ? mix(wink_first, 1.0, float(INSTANCE_ID % wink_groups) / float(wink_groups - 1)) : 1.0;
	age = FX_AGE / gone;
	level = 1.0;
	wid = abs(VERTEX.x) * 2.0; // a QuadMesh only has its 4 corners
	float h = abs(VERTEX.y) * 2.0;
	float reach = grow > 0.0 ? clamp(age / grow, 0.0, 1.0) : 1.0;
	if (shaft) {
		if (swell > 0) { // particle k is a short bump of light, k / swell of the life after the last one; the bumps add up to one swell
			float part = 2.0 / float(swell);
			float u = age / part;
			float mid = float(INSTANCE_ID % swell) / float(swell) + 0.5 * part; // when this bump is fullest, as a fraction of the life
			level = u < 1.0 ? pow(sin(u * PI) * sin(mid * PI), 2.0) : 0.0;
		}
		float thick = length(MODEL_MATRIX[0].xyz); // the node's scale: a beam scaled up gets thicker, not longer (beam_scale.gd)
		wid *= thick; // so its soft ends grow with it
		len = h * beam_length * reach;
		vec3 on_axis = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -(1.0 - UV.y) * len, 1.0)).xyz;
		vec3 dir = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		vec3 side = cross(dir, on_axis);
		VERTEX = on_axis + side / max(length(side), 0.0001) * VERTEX.x * thick;
	} else {
		len = h;
		if (by_age < 0.5) { // the middle of the head sits on the particle, the tail lies behind it
			len = wid + (h - wid) * reach;
			VERTEX.y = VERTEX.y > 0.0 ? 0.5 * wid : 0.5 * wid - len;
		}
		FX_ALIGN_VELOCITY
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	if (age > 1.0 || level <= 0.0) {
		VERTEX = vec3(0.0); // gone: nothing to draw
	}
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float m = (shaft ? 1.0 - UV.y : UV.y) * len; // metres from the front of the head (a shaft: from the origin)
	float hw = 0.5 * wid;
	float s = shaft ? m / max(len, 0.0001) : mix(clamp((m - hw) / max(len - wid, 0.0001), 0.0, 1.0), age, by_age); // 0 at the head, 1 at the tail's end
	float old = shaft ? by_age * age : s; // what thins and fades it
	float k = wink > 0.0 ? clamp((age - 1.0 + wink) / wink, 0.0, 1.0) : 0.0;
	float d = x / max(tail_width * (1.0 - taper * old), 0.0001);
	float across = d < 1.0 ? (1.0 - d) * (1.0 - d) : 0.0;
	float ends = shaft || by_age > 0.5 ? smoothstep(0.0, 1.0, min(m, len - m) / max(hw, 0.0001)) : smoothstep(0.5 * hw, hw, m);
	float glints = mix(1.0, smoothstep(0.3, 0.6, fx_noise(vec2(m * 26.0 + seed * 40.0, seed * 9.0))) * 1.4, breaks * s);
	vec3 base = tint > 0.5 ? (fract(seed * 5.37) < 0.5 ? pink.rgb : blue.rgb) : mix(pink.rgb, blue.rgb, s);
	vec3 rgb = mix(base, star.rgb, across * across * (shaft ? 0.45 : (1.0 - s) * (1.0 - s))) * across * ends * (1.0 - old * old) * glints * (1.0 - k) * level;
	if (head > 0.0 && !shaft) { // the star: its tips reach 0.6 of the quad's half width, so the flare of a wink fits
		float size = 0.6 * hw * head * (wink > 0.0 ? mix(1.0, 1.6, smoothstep(0.0, 0.75, k)) * (1.0 - smoothstep(0.75, 1.0, k)) : 1.0);
		vec2 q = abs(vec2((UV.x - 0.5) * wid, m - hw)) / max(size, 0.0001);
		float tips = pow(sqrt(q.x) + sqrt(q.y), 2.0); // 1 on the outline of a four-point star
		rgb += star.rgb * (1.0 - smoothstep(0.55, 1.0, tips) + exp(-dot(q, q) * 18.0)) + base * 0.6 * exp(-dot(q, q) * 3.0);
	}
	float top = clamp(max(rgb.r, max(rgb.g, rgb.b)), 0.0001, 1.0);
	ALBEDO = rgb / top;
	if (OUTPUT_IS_SRGB) { // Compatibility adds layers up after the sRGB curve, so pink and blue over anything went white: deeper colours there
		ALBEDO = pow(ALBEDO, vec3(1.6));
	}
	ALPHA = top * opacity * FX_SOFT;
}
