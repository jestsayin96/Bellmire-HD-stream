// Digital glitch on a camera-facing quad that stays upright: a grid of square blocks, each switched on or off by
// a hash of its cell and a STEPPED clock, plus horizontal scanline bars that jump sideways on every step.
// Nothing flows: the picture only changes `step_rate` times a second.
// burst_times: up to 8 moments (seconds after the particle is born; the first burst_count are used) when it
// shows, each for burst_length seconds: the fixed pattern a sound shares. burst_count = 0: on for its whole life.
// `life` must be the layer's lifetime in seconds (a particle only knows its age as 0..1).
// Give the particles a random angle: it is the per-particle seed (the quad is not turned by it).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.22, 0.45, 1.0, 1.0); // most blocks and bars
uniform vec4 hot : source_color = vec4(1.0, 1.0, 1.0, 1.0); // the brightest ones
uniform vec4 deep : source_color = vec4(0.08, 0.12, 0.7, 1.0); // the darkest ones
uniform float cells = 8.0; // blocks across the quad (0 = bars only)
uniform float density : hint_range(0.0, 1.0) = 0.3; // part of the blocks that are on in a step
uniform float bars = 3.0; // scanline bars per step, up to 6 (0 = none)
uniform float step_rate = 20.0; // steps a second
uniform float burst_times[8];
uniform int burst_count = 0;
uniform float burst_length = 0.05;
uniform float life = 0.3;
uniform float jump : hint_range(0.0, 1.0) = 0.25; // how far a step throws a row of blocks or a bar sideways, in quad widths
uniform float bar_height = 0.035; // the thickest bar, in quad heights
uniform float decay : hint_range(0.0, 1.0) = 0.0; // 1 = blocks and bars thin out over the life, in 4 steps
uniform float collapse : hint_range(0.0, 0.9) = 0.0; // over this last part of the life the picture is squeezed, in steps, into one horizontal line (a screen switching off)
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying float age;
varying flat float clock; // the step this particle is on: all the picture's randomness hangs on it
varying flat float shown;

void vertex() {
	age = FX_AGE;
	float sec = age * life;
	shown = burst_count > 0 ? 0.0 : 1.0;
	float burst = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i < burst_count && sec >= burst_times[i] && sec < burst_times[i] + burst_length) {
			shown = 1.0;
			burst = float(i) + 1.0;
		}
	}
	clock = floor(sec * step_rate) + floor(INSTANCE_CUSTOM.x * 57.0) + burst * 31.0;
	VERTEX *= shown; // between bursts: no size, so nothing to fill
	FX_BILLBOARD_ROT(0.0)
}

void fragment() {
	vec2 uv = UV;
	float line = 0.0;
	float last = 0.0; // 1 on the last step of a collapse: only the line is left
	if (collapse > 0.0) {
		float k = floor(clamp((age - (1.0 - collapse)) / collapse * 1.6, 0.0, 0.99) * 4.0) / 4.0; // 0, 0.25, 0.5, then 0.75 for the last half: the line stays long enough to see
		uv.y = (uv.y - 0.5) / (1.0 - k * 0.9) + 0.5;
		last = step(0.74, k);
		line = last * step(abs(UV.y - 0.5), 0.012);
	}
	float inside = step(0.0, uv.y) * step(uv.y, 1.0);
	float thin = 1.0 - decay * floor(age * 4.0) / 4.0;

	float block = 0.0;
	float level = 0.0;
	if (cells > 0.5) {
		float row = floor(uv.y * cells);
		float thrown = step(0.6, fx_hash(vec2(clock, row + 0.5))); // some rows of blocks are thrown sideways
		vec2 g = vec2(uv.x + (fx_hash(vec2(row, clock)) - 0.5) * jump * thrown, uv.y) * cells;
		vec2 cell = floor(g);
		vec2 f = fract(g);
		float rim = 1.0 - smoothstep(0.45, 1.05, length((cell + 0.5) / cells * 2.0 - 1.0)); // fewer toward the rim: a ragged cluster, not a filled square
		float gap = step(0.07, f.x) * step(f.x, 0.93) * step(0.07, f.y) * step(f.y, 0.93);
		block = step(1.0 - density * rim * thin, fx_hash(cell + clock * 7.0)) * gap;
		level = fx_hash(cell * 3.0 + clock);
	}
	float bar = 0.0;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		if (fi < bars * thin) {
			float y = fx_hash(vec2(clock, fi * 5.0 + 1.0));
			float h = bar_height * mix(0.3, 1.0, fx_hash(vec2(clock, fi * 5.0 + 2.0)));
			float w = mix(0.2, 0.75, fx_hash(vec2(clock, fi * 5.0 + 3.0)));
			float x = 0.5 + (fx_hash(vec2(clock, fi * 5.0 + 4.0)) - 0.5) * (jump * 2.0 + 0.2);
			if (abs(uv.y - y) < h * 0.5 && abs(uv.x - x) < w * 0.5) {
				bar = 1.0;
				level = fx_hash(vec2(clock, fi + 9.0));
			}
		}
	}
	vec3 c = mix(deep.rgb, color.rgb, step(0.3, level));
	c = mix(c, hot.rgb, max(step(0.78, level), line));
	ALBEDO = c;
	ALPHA = max(max(block, bar) * inside * (1.0 - last), line) * shown * opacity * color.a * FX_SOFT;
}
