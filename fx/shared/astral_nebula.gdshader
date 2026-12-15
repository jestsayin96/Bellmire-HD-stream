// Astral nebula: a soft cloud of noise in two colours, pink on one side and blue on the other, with a dark indigo
// side where it is thin. It swells a little, its noise drifts and it thins away with age. Additive. Many-particle layer;
// the particle angle turns each cloud and seeds its noise.
//   Cloud  (default) a QuadMesh facing the camera.
//   Shell  shell > 0: a ragged ring of cloud with an empty middle (supernova). With billboard = false on a PlaneMesh
//          it lies on the ground.
// Colours may go above white for HDR (the High scenes); Standard keeps them at 1 or less.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 pink : source_color = vec4(1.0, 0.42, 0.74, 1.0);
uniform vec4 blue : source_color = vec4(0.2, 0.3, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.1, 0.08, 0.42, 1.0); // the dark side: where the cloud is thin
uniform float opacity : hint_range(0.0, 1.0) = 0.6;
uniform float detail = 2.2; // lumps across the cloud
uniform float drift = 0.6; // how far the noise slides over the cloud's life
uniform float grow_from = 0.6; // size at birth, as a part of the full size (above 1: it gathers)
uniform float fade_in : hint_range(0.0, 1.0) = 0.15; // fraction of the life it takes to appear
uniform float thin = 1.5; // how soon it thins away: opacity runs with (1 - age) to this power
uniform float shell : hint_range(0.0, 0.9) = 0.0; // > 0: a ring of cloud: empty inside this part of the radius
uniform bool billboard = true; // false: a PlaneMesh lying in the layer's XZ plane

varying float age;
varying float seed;

void vertex() {
	age = FX_AGE;
	seed = INSTANCE_CUSTOM.x;
	float size = mix(grow_from, 1.0, 1.0 - (1.0 - age) * (1.0 - age));
	if (billboard) {
		VERTEX.xy *= size;
		FX_BILLBOARD
	} else {
		VERTEX.xz *= size;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = fx_fbm(p * detail + vec2(seed * 3.7, seed * 1.9) + vec2(age, -0.6 * age) * drift);
	float r = length(p) + (n - 0.5) * (shell > 0.0 ? 0.3 : 0.6); // a ragged outline
	float side = fx_noise(p * 0.9 + seed * 5.3 + 7.0) + 0.35 * p.x; // one side of the cloud is pink, the other blue
	vec3 c = mix(pink.rgb, blue.rgb, smoothstep(0.35, 0.75, side));
	float body = shell > 0.0 ? smoothstep(shell - 0.2, shell, r) * (1.0 - smoothstep(0.75, 1.0, r)) : 1.0 - smoothstep(0.25, 1.0, r);
	float a = body * smoothstep(0.2, 0.75, n + 0.25) * clamp(age / max(fade_in, 0.001), 0.0, 1.0) * pow(1.0 - age, thin);
	ALBEDO = mix(deep.rgb, c, smoothstep(0.3, 0.62, n));
	if (OUTPUT_IS_SRGB) { // Compatibility adds layers up after the sRGB curve, so pink and blue over anything went white: deeper colours there
		ALBEDO = pow(ALBEDO, vec3(1.6));
	}
	ALPHA = clamp(a * opacity, 0.0, 1.0) * FX_SOFT;
}
