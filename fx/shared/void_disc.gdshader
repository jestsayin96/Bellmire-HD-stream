// Void: a flat spiral disc (an accretion disc). Grey streaks wind into the middle and turn white as they get
// close, over a see-through black fill; the whole disc turns, so every streak keeps running inward.
// 1-particle layer on a PlaneMesh with local_coords (flat on the ground, or tilt the layer); radii are in mesh
// half-widths. `grow` spreads it from the middle out, `shrink` winds it back in at the end of its life.
// hole > 0 (metres at scale 1: it grows with the layer's scale): a ball of that radius sits at the disc's centre (void_hole.gdshader, drawn BEFORE this
// layer: give the disc the higher render_priority). The half of the disc behind the ball is then hidden and the
// near half passes in front of it, from every camera angle.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.55, 0.57, 0.62, 1.0); // the streaks at the rim
uniform vec4 hot : source_color = vec4(1.0, 1.0, 1.0, 1.0); // and near the middle
uniform vec4 dark : source_color = vec4(0.0, 0.0, 0.0, 0.5); // the fill under them (alpha 0 = none)
uniform float arms = 3.0; // spiral arms (a whole number)
uniform float twist = 4.0; // how tightly they wind
uniform float spin = 4.0; // radians a second
uniform float inner : hint_range(0.0, 0.9) = 0.2; // radius of the empty middle
uniform float grow : hint_range(0.0, 1.0) = 0.0; // spreads out over this first part of its life
uniform float shrink : hint_range(0.0, 1.0) = 0.0; // winds back in over this last part
uniform float fade : hint_range(0.0, 0.5) = 0.0; // looping layers: fades in and out over this part of its life (amount = 2 cross-fades)
uniform float hole = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float done : hint_range(0.1, 1.0) = 1.0; // it has finished by this part of its life (Godot ends a one-shot burst about 2 frames early: let one whose end must be seen live a little longer than what it shows)

varying float age;
varying flat float seed;
varying vec3 centre; // of the disc, view space
varying flat float grown; // the layer's scale

void vertex() {
	age = min(FX_AGE / done, 1.0);
	seed = INSTANCE_CUSTOM.x;
	centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	grown = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float size = 1.0;
	if (grow > 0.0) {
		size *= mix(inner, 1.0, 1.0 - pow(1.0 - clamp(age / grow, 0.0, 1.0), 2.0));
	}
	if (shrink > 0.0) {
		size = mix(size, inner, pow(clamp((age - 1.0 + shrink) / shrink, 0.0, 1.0), 2.0));
	}
	float d = (r - inner) / max(size - inner, 0.0001); // 0 at the inner edge .. 1 at the rim
	float w = atan(p.y, p.x) + twist * log(max(r, 0.02)) + TIME * spin + seed;
	float arm = pow(0.5 + 0.5 * cos(w * arms), 2.0);
	float fine = pow(0.5 + 0.5 * cos(w * (arms * 3.0 + 1.0) + 2.0 * sin(w + r * 9.0)), 4.0);
	float streak = clamp(arm * 0.75 + fine * 0.6, 0.0, 1.0) * (1.0 - 0.6 * d);
	float band = smoothstep(0.0, 0.08, d) * (1.0 - smoothstep(0.55, 1.0, d));
	float a = max(streak, dark.a) * band * opacity;
	if (fade > 0.0) {
		a *= smoothstep(0.0, fade, age) * (1.0 - smoothstep(1.0 - fade, 1.0, age));
	}
	if (hole > 0.0) { // behind the ball: the line of sight passes within `hole` of the centre before it gets here
		vec3 dir = normalize(VERTEX);
		float along = dot(centre, dir);
		float miss = sqrt(max(dot(centre, centre) - along * along, 0.0));
		a *= 1.0 - (1.0 - smoothstep(hole * grown * 0.94, hole * grown, miss)) * step(along, length(VERTEX));
	}
	ALBEDO = mix(dark.rgb, mix(color.rgb, hot.rgb, 1.0 - smoothstep(0.0, 0.5, d)), streak / max(max(streak, dark.a), 0.0001));
	ALPHA = a;
}
