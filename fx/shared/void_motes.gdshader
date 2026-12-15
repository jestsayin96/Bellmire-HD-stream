// Void: dust that hangs. Round grey motes, each at its own fixed place in a ball round the layer's origin, bobbing.
// The particles never move: emit them all at the origin with no velocity. A mote's place comes from its number in
// the layer (INSTANCE_ID) and `field`, so layers with the same amount, field and spread draw the SAME motes:
// one layer lifts them into place (lift), a looping one holds them there (lifetime 0.1 s, explosiveness 0: on
// stop() they are gone at once), and a last one drops them all at the same moment (drop) onto `floor_y`.
// QuadMesh as wide as the field (it only sets the layer's bounds; a mote is `size` metres across).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"
#include "res://fx/shared/void_soft.gdshaderinc"

uniform vec4 color : source_color = vec4(0.55, 0.57, 0.62, 1.0);
uniform vec4 rim : source_color = vec4(0.0, 0.0, 0.0, 1.0); // the mote's edge (black: it reads on grey and light ground; white round a black mote: a bead)
uniform float rim_from : hint_range(0.0, 1.0) = 0.6; // where the edge starts, as a part of the mote's radius (a bead's thin rim: 0.8)
uniform float size = 0.04; // metres across; each mote is 0.6 to 1.3 of it
uniform vec3 spread = vec3(0.5, 0.8, 0.5); // half the field's width, height and depth, metres (they hang in its outer half)
uniform float field = 0.0;
uniform float lift = 0.0; // metres below its place a mote starts; it rises there over the layer's life, fast first
uniform float drift = 0.0; // metres it floats up over the layer's life (negative: it sinks)
uniform float drop = 0.0; // metres it falls over the layer's life, faster and faster, down to floor_y, where it stays
uniform float floor_y = 0.0; // metres from the layer's origin
uniform float bob = 0.02; // metres up and down, each mote in its own time
uniform float bob_speed = 2.0;
uniform float fade_in : hint_range(0.0, 1.0) = 0.0; // fades in over this first part of its life
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // fades out from this part of its life (1 = never)
uniform float done : hint_range(0.1, 1.0) = 1.0; // it has finished by this part of its life (Godot ends a one-shot burst about 2 frames early: let one whose end must be seen live a little longer than what it shows)

varying float age;
varying float dim;

void vertex() {
	age = min(FX_AGE / done, 1.0);
	VOID_GROWN
	float id = float(INSTANCE_ID) + field * 37.0;
	vec4 h = vec4(fx_hash(vec2(id, 1.3)), fx_hash(vec2(id, 5.7)), fx_hash(vec2(id, 9.1)), fx_hash(vec2(id, 3.3)));
	float y = h.y * 2.0 - 1.0;
	vec3 place = vec3(cos(h.x * TAU), 0.0, sin(h.x * TAU)) * sqrt(1.0 - y * y) + vec3(0.0, y, 0.0);
	place *= spread * mix(0.5, 1.0, sqrt(h.z));
	place.y += drift * age * mix(0.6, 1.4, h.w) - lift * pow(1.0 - age, 2.0) - drop * age * age * mix(0.8, 1.25, h.w)
			+ bob * sin(TIME * bob_speed * mix(0.7, 1.3, h.w) + h.w * 40.0);
	if (drop > 0.0) {
		place.y = max(place.y, floor_y);
	}
	dim = mix(0.55, 1.0, h.z);
	VERTEX.xy = sign(VERTEX.xy) * size * 0.5 * mix(0.6, 1.3, h.w);
	FX_BILLBOARD_ROT(0.0)
	MODELVIEW_MATRIX[3].xyz += (VIEW_MATRIX * MODEL_MATRIX * vec4(place, 0.0)).xyz;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float aa = clamp(fwidth(d) * 1.5, 0.001, 1.0);
	ALBEDO = mix(color.rgb, rim.rgb, smoothstep(rim_from - aa, rim_from, d));
	ALPHA = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * color.a * dim * (fade_in > 0.0 ? clamp(age / fade_in, 0.0, 1.0) : 1.0)
			* (1.0 - smoothstep(fade_from, 1.0, age) * step(fade_from, 0.999)) * VOID_SOFT;
}
