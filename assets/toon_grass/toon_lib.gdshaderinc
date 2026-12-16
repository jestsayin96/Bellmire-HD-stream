// Toon Grass by Francisco Cidade | fcidade.itch.io. CC0, see LICENSE.txt.
// Helpers shared by toon_grass.gdshader and toon_surface.gdshader: hashing, value noise and the
// light steps.

float tg_hash12(vec2 p) {
	// the offset keeps small whole numbers (cells next to the world origin) from all hashing near 0
	vec3 q = fract(vec3(p.xyx + vec3(37.13, 91.71, 37.13)) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Smooth value noise, 0 to 1.
float tg_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = tg_hash12(i);
	float b = tg_hash12(i + vec2(1.0, 0.0));
	float c = tg_hash12(i + vec2(0.0, 1.0));
	float d = tg_hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// `d` is the light, 0 (shade) to 1 (full), cut into `n` steps; `soft` 0 hard edges, 1 a smooth
// ramp.
float tg_bands(float d, int n, float soft) {
	float k = float(n);
	float f = d * k;
	return clamp((floor(f) + smoothstep(0.0, max(soft, 0.001), fract(f))) / k, 0.0, 1.0);
}
