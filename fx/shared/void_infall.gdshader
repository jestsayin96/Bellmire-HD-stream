// Void: things falling INTO a centre. Straight lines and round dots that start at the rim, run inward faster and
// faster and vanish in the middle. The particles themselves never move: emit them all at the layer's origin with
// a random angle and no velocity, and the shader puts each one on its own radius for its age (so none can overshoot
// the centre, and a stream of them is a steady inward flow). The particle angle is its direction.
// QuadMesh as wide as the fall (radii are in mesh half-widths): it faces the camera, so from every side the fall
// converges on the ball in the middle. With billboard off, on a PlaneMesh, it lies flat (use local_coords; its dots
// still face the camera).
// trail > 0: a line, as long as the way it came in the last `trail` of its life, so it stretches as it speeds up
// and is swallowed head first. trail = 0: a round dot. swirl winds the paths round the centre (things orbit in).
// slots > 0 makes a looping layer a PATTERN that stop() ends at once: give the layer `slots` particles (amount),
// explosiveness 0, one fixed angle and the pattern's length as its lifetime. Each particle is then drawn for only
// 1 / slots of its life, where the path has got to by then: together they are ONE dot that runs the path once per
// lifetime, in step with play() (radius_from = radius_to, ease = 1, swirl = TAU: a bead on an orbit).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"
#include "res://fx/shared/void_soft.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0); // the head
uniform vec4 tail : source_color = vec4(0.55, 0.57, 0.62, 0.0); // what a line fades to at its far end
uniform vec4 edge : source_color = vec4(0.0, 0.0, 0.0, 1.0); // colour of the outline (white round a black bead)
uniform float outline : hint_range(0.0, 0.45) = 0.0; // part of the width that is the edge colour, on each side (reads on light ground)
uniform float width = 0.02; // metres
uniform float radius_from : hint_range(0.0, 1.0) = 1.0;
uniform float radius_to : hint_range(0.0, 1.0) = 0.0;
uniform float scatter : hint_range(0.0, 1.0) = 0.3; // each one starts up to this part nearer the centre
uniform float ease = 2.2; // > 1: slow at the rim, fastest at the centre
uniform float trail : hint_range(0.0, 1.0) = 0.12;
uniform float swirl = 0.0; // radians it winds round the centre on the way in
uniform float fade_in : hint_range(0.0, 1.0) = 0.15; // fades in over this first part of its life
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // fades out from this part of its life (1 = never: it is swallowed)
uniform float slots = 0.0;
uniform bool billboard = true;
uniform float done : hint_range(0.1, 1.0) = 1.0; // it has finished by this part of its life (Godot ends a one-shot burst about 2 frames early: let one whose end must be seen live a little longer than what it shows)

varying float age;
varying vec2 shape; // length and width of the capsule, metres

vec2 path(float t, float a0, float r0) {
	float k = pow(t, ease);
	float a = a0 + swirl * k;
	return mix(r0, radius_to, k) * vec2(cos(a), sin(a));
}

void vertex() {
	age = min(FX_AGE / done, 1.0);
	VOID_GROWN
	float a0 = INSTANCE_CUSTOM.x;
	float h = fx_hash(vec2(a0 * 7.31, 1.7));
	float half_size = abs(VERTEX.x);
	float r0 = mix(radius_from, radius_to, scatter * h);
	float shown = 1.0;
	if (slots > 0.5) {
		shown = step(age * slots, 1.0);
		age = (float(INSTANCE_ID) + min(age * slots, 1.0)) / slots; // where the pattern is, not how old this particle is
	}
	float u = slots > 0.5 ? age : age * (1.0 + trail);
	vec2 head = path(min(u, 1.0), a0, r0) * half_size;
	vec2 back = path(clamp(u - trail, 0.0, 1.0), a0, r0) * half_size;
	vec2 along = head - back;
	float len = length(along);
	vec2 ay = len > 0.0001 ? along / len : -vec2(cos(a0), sin(a0));
	float w = slots > 0.5 ? width * shown : width * mix(0.7, 1.3, fx_hash(vec2(a0 * 3.17, 9.2))) * (1.0 - smoothstep(0.85, 1.0, age));
	float v = 1.0 - UV.y;
	vec2 pos = mix(back, head, v) + vec2(ay.y, -ay.x) * (UV.x - 0.5) * w + ay * (v - 0.5) * w;
	shape = vec2(len + w, w);
	if (billboard) {
		VERTEX = vec3(pos, 0.0);
		FX_BILLBOARD_ROT(0.0)
	} else if (trail > 0.0) {
		VERTEX = vec3(pos.x, 0.0, pos.y);
	} else { // a dot on a flat path is a ball: the path lies in the plane, the dot faces the camera
		VERTEX = vec3(pos - head, 0.0);
		FX_BILLBOARD_ROT(0.0)
		MODELVIEW_MATRIX[3].xyz += (VIEW_MATRIX * MODEL_MATRIX * vec4(head.x, 0.0, head.y, 0.0)).xyz;
	}
}

void fragment() {
	float v = 1.0 - UV.y;
	float m = v * shape.x;
	float d = length(vec2((UV.x - 0.5) * shape.y, m - clamp(m, shape.y * 0.5, shape.x - shape.y * 0.5))) / max(shape.y * 0.5, 0.00001);
	float aa = clamp(fwidth(d) * 1.5, 0.001, 1.0);
	vec4 c = mix(tail, color, shape.x > shape.y * 1.5 ? v : 1.0);
	ALBEDO = mix(c.rgb, edge.rgb, smoothstep(1.0 - 2.0 * outline - aa, 1.0 - 2.0 * outline, d) * step(0.001, outline));
	ALPHA = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * c.a * (fade_in > 0.0 ? smoothstep(0.0, fade_in, age) : 1.0)
			* (1.0 - smoothstep(fade_from, 1.0, age) * step(fade_from, 0.999)) * VOID_SOFT;
}
