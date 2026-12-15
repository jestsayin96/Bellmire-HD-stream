// Void: a thin pure white ring with a red fringe on one side and a cyan one on the other, between two hairlines of
// black (so it also reads on light ground). It shrinks inward from radius_from to radius_to, faster and faster
// (ease > 1), and ends in a point; with ease < 1 and radius_to > radius_from it is the one ring that pops outward.
// `shade` fills the inside with see-through black (a dark shell closing in). 1-particle layer; radii and
// thickness are in mesh half-widths. Faces the camera on a QuadMesh; with billboard off it lies in the plane of
// its mesh (PlaneMesh = on the ground; use local_coords). `color` may be brighter than white (High tier).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"
#include "res://fx/shared/void_soft.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float radius_from : hint_range(0.0, 1.0) = 0.95;
uniform float radius_to : hint_range(0.0, 1.0) = 0.0;
uniform float ease = 2.5;
uniform float thickness = 0.03; // of the whole line
uniform float outline : hint_range(0.0, 0.45) = 0.22; // part of the thickness that is black, on each side
uniform float fringe : hint_range(0.0, 0.15) = 0.15; // red / cyan fringe, as a part of the thickness
uniform float shade : hint_range(0.0, 1.0) = 0.0; // opacity of the black fill inside the ring
uniform float fade_in : hint_range(0.0, 1.0) = 0.0; // fades in over this first part of its life
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // fades out from this part of its life (1 = never: it ends in a point)
uniform bool billboard = true;
uniform float done : hint_range(0.1, 1.0) = 1.0; // it has finished by this part of its life (Godot ends a one-shot burst about 2 frames early: let one whose end must be seen live a little longer than what it shows)

varying float age;

void vertex() {
	age = min(FX_AGE / done, 1.0);
	VOID_GROWN
	if (billboard) {
		FX_BILLBOARD_ROT(0.0)
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float radius = mix(radius_from, radius_to, pow(age, ease));
	float half_t = thickness * 0.5 * min(1.0, radius / max(thickness, 0.0001) + 0.35); // thins as it closes on the point
	float d = (r - radius) / max(half_t, 0.0001); // -1 inner edge .. 1 outer edge
	float aa = clamp(fwidth(d), 0.001, 0.5);
	float line = 1.0 - smoothstep(1.0 - aa, 1.0, abs(d));
	float core = 1.0 - 2.0 * outline; // where the white ends
	float white = 1.0 - smoothstep(core - aa, core, abs(d));
	float side = p.x * 0.8 + p.y * 0.6;
	float fw = 2.0 * fringe * abs(side) / max(r, 0.0001);
	vec3 lit = mix(color.rgb, side > 0.0 ? vec3(1.0, 0.25, 0.2) : vec3(0.2, 0.9, 1.0),
			clamp((d - core + fw) / max(fw, aa), 0.0, 1.0) * min(1.0, fw / aa)); // thinner than a pixel: that much fainter, never wider
	float fade = (fade_in > 0.0 ? clamp(age / fade_in, 0.0, 1.0) : 1.0) * (1.0 - smoothstep(fade_from, 1.0, age) * step(fade_from, 0.999));
	ALBEDO = lit * white;
	ALPHA = max(line, shade * (1.0 - step(radius, r))) * fade * color.a * (billboard ? VOID_SOFT : 1.0);
}
