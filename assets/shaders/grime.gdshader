shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_back, shadows_disabled;
// weathering over the kit buildings (round two): rising damp at the foot of the walls, rain streaks under
// ledges and blotches of age, so no two walls read the same. Multiplies over whatever is underneath.
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float along = wpos.x + wpos.z;
	float wall = 1.0 - smoothstep(0.3, 0.7, abs(wnrm.y));
	float damp = (1.0 - smoothstep(0.1, 1.5 + noise(vec2(along * 0.7, 0.0)) * 1.3, wpos.y)) * wall;
	float streak = smoothstep(0.55, 0.85, noise(vec2(along * 3.1, wpos.y * 0.25))) * noise(vec2(along * 0.5, wpos.y * 0.9)) * wall;
	float blotch = smoothstep(0.45, 0.85, noise(wpos.xz * 0.45 + wpos.y * 0.37) * 0.65 + noise(wpos.xz * 2.3 + wpos.y * 1.9) * 0.35);
	vec3 dirt = vec3(1.0);
	dirt = mix(dirt, vec3(0.52, 0.47, 0.38), damp * 0.6);
	dirt = mix(dirt, vec3(0.66, 0.66, 0.62), streak * 0.4);
	// moss and soot on what faces the sky, age on the rest
	dirt = mix(dirt, mix(vec3(0.80, 0.76, 0.68), vec3(0.62, 0.74, 0.50), smoothstep(0.35, 0.8, wnrm.y)), blotch * 0.3);
	ALBEDO = dirt;
}
