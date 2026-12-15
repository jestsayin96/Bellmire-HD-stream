// Void: a perfect black disc that always faces the camera, so it reads as a sphere, inside a thin pure white rim.
// The rim carries a thin red fringe on one side and a cyan one on the other. No colour, no ragged edge, no glow:
// black on white, alpha-blended, so it reads on a dark scene by its rim and on a light one by its body.
// 1-particle layer on a QuadMesh; sizes are in quad half-widths. `grow` opens it from a point, `shrink` closes it to
// a point at the end of its life. A looping layer (short lifetime, no grow or shrink) is a steady ball.
// rim_wobble > 0: the rim is a flat ring round the ball that keeps tilting (seen as an ellipse, in front of the ball
// on one side and behind it on the other); give the ball an `edge` then, or it has no outline on a dark scene.
// `rim` may be brighter than white (High tier): it blooms with Glow on.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"
#include "res://fx/shared/void_soft.gdshaderinc"

uniform vec4 body : source_color = vec4(0.0, 0.0, 0.0, 1.0); // alpha < 1: a see-through dark shell
uniform vec4 rim : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float size : hint_range(0.0, 1.0) = 0.9; // radius of the rim's outer edge at full size
uniform float ball : hint_range(0.0, 1.0) = 0.9; // radius of the black ball against the rim's (below 1 - rim_width leaves a gap)
uniform float rim_width : hint_range(0.0, 0.5) = 0.1; // as a part of the rim's radius
uniform float fringe : hint_range(0.0, 0.15) = 0.15; // red / cyan fringe on the rim's outer edge, as a part of the rim's width
uniform float edge : hint_range(0.0, 0.3) = 0.0; // a dim hairline round the ball itself, as a part of its radius
uniform float grow : hint_range(0.0, 1.0) = 0.0; // opens from a point over this first part of its life
uniform float shrink : hint_range(0.0, 1.0) = 0.0; // shrinks to a point over this last part
uniform float ease = 2.0; // of both: fast open, and a shrink that speeds up
uniform float rim_wobble : hint_range(0.0, 1.3) = 0.0; // how far the ring tilts, radians (0 = it is the ball's edge)
uniform float wobble_speed = 1.6;
uniform float flicker : hint_range(0.0, 1.0) = 0.0; // the rim dims in steps, 24 a second
uniform float done : hint_range(0.1, 1.0) = 1.0; // it has finished by this part of its life (Godot ends a one-shot burst about 2 frames early: let one whose end must be seen live a little longer than what it shows)

varying float age;
varying flat float seed;

void vertex() {
	age = min(FX_AGE / done, 1.0);
	VOID_GROWN
	seed = INSTANCE_CUSTOM.x;
	FX_BILLBOARD_ROT(0.0)
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float s = size;
	if (grow > 0.0) {
		s *= 1.0 - pow(1.0 - clamp(age / grow, 0.0, 1.0), ease);
	}
	if (shrink > 0.0) {
		s *= 1.0 - pow(clamp((age - 1.0 + shrink) / shrink, 0.0, 1.0), ease);
	}
	float shown = step(0.002, s);
	s = max(s, 0.002);
	float d = length(p) / s;
	float aa = clamp(fwidth(d), 0.001, 0.5);
	// the ring in its own plane: turned by `turn`, squeezed by the tilt
	float tilt = rim_wobble * (0.7 + 0.3 * sin(TIME * wobble_speed + seed));
	float turn = rim_wobble > 0.0 ? TIME * wobble_speed * 0.37 + seed : 0.5;
	vec2 q = vec2(p.x * cos(turn) + p.y * sin(turn), (p.y * cos(turn) - p.x * sin(turn)) / cos(tilt)) / s;
	float dq = length(q);
	float aq = clamp(fwidth(dq), 0.001, 0.5);
	float ball_a = 1.0 - smoothstep(ball - aa, ball, d);
	float ring = smoothstep(1.0 - rim_width - aq, 1.0 - rim_width, dq) * (1.0 - smoothstep(1.0 - aq, 1.0, dq));
	ring *= mix(1.0 - ball_a, 1.0, rim_wobble > 0.0 ? smoothstep(-0.03, 0.03, -q.y) : 1.0); // its far half passes behind the ball
	float side = q.x / max(dq, 0.0001);
	float fw = fringe * rim_width * abs(side);
	vec3 lit = mix(rim.rgb, side > 0.0 ? vec3(1.0, 0.25, 0.2) : vec3(0.2, 0.9, 1.0),
			clamp((dq - 1.0 + fw) / max(fw, aq), 0.0, 1.0) * min(1.0, fw / aq)); // thinner than a pixel: that much fainter, never wider
	lit *= 1.0 - flicker * 0.55 * fx_hash(vec2(floor(TIME * 24.0), seed));
	vec3 c = mix(body.rgb, rim.rgb * 0.55, edge > 0.0 ? smoothstep(ball - edge - aa, ball - edge, d) : 0.0);
	ALBEDO = mix(c, lit, ring);
	ALPHA = max(ball_a * mix(body.a, 1.0, edge > 0.0 ? smoothstep(ball - edge - aa, ball - edge, d) : 0.0), ring) * shown * VOID_SOFT;
}
