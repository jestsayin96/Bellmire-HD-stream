// Straight thrust / tracer streak: a needle with a pointed head that lies along the
// layer's local -Z axis and turns around that axis to face the camera (1-particle
// layer, use local_coords). Use a tall thin QuadMesh: its height is the length of
// the path (centred on the layer), its width the thickness of the head.
// The streak fills the path from `head_start` to the end in `head_time`, then its
// tail runs up to the head. Flat colour bands, white-hot on the opening frames.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 body : source_color = vec4(1.0, 0.9, 0.45, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.55, 0.1, 1.0);
uniform float head_start : hint_range(0.0, 1.0) = 1.0; // how far along the path the head is on frame one
uniform float head_time : hint_range(0.01, 1.0) = 0.1; // fraction of the lifetime the head needs to reach the end
uniform float tail_start : hint_range(0.0, 0.95) = 0.1; // fraction of the lifetime before the tail lets go
uniform float point : hint_range(0.02, 0.5) = 0.16; // length of the pointed head, as a fraction of the streak

varying float age;

void vertex() {
	age = FX_AGE;
	vec3 on_axis = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -VERTEX.y, 1.0)).xyz;
	vec3 dir = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	vec3 side = cross(dir, on_axis);
	VERTEX = on_axis + side / max(length(side), 0.0001) * VERTEX.x;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float along = 1.0 - UV.y; // 0 at the start of the path, 1 at the end
	float k = clamp(age / head_time, 0.0, 1.0);
	float head = mix(head_start, 1.0, 1.0 - (1.0 - k) * (1.0 - k));
	float tail = head * smoothstep(tail_start, 1.0, age);
	float s = (along - tail) / max(head - tail, 0.001); // 0 at the tail, 1 at the tip
	float pop = 1.0 - smoothstep(0.0, 0.15, age); // opening frames: all white
	float w = pow(clamp(s, 0.0, 1.0), 1.3) * clamp((1.0 - s) / point, 0.0, 1.0) * (1.0 - 0.5 * age);
	float d = abs(UV.x * 2.0 - 1.0) / max(w, 0.0001);
	float aa = min(fwidth(d) * 1.5, 0.5);
	float a = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * step(0.0, s) * step(s, 1.0);
	float core_w = mix(1.5, 0.3, smoothstep(0.02, 0.3, age));
	vec3 c = mix(core.rgb, body.rgb, smoothstep(core_w - aa, core_w, d));
	c = mix(c, rim.rgb, smoothstep(0.68 - aa, 0.68, d) * (1.0 - pop));
	ALBEDO = c;
	ALPHA = a * FX_SOFT;
}
