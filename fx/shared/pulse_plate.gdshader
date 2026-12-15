// A solid plate of light in three flat bands: white middle, blue body, dark blue edge. A hexagon (sides = 6),
// a square (4), any polygon, or a circle (0). The bold shape of the pulse effects: flashes, the mine's disc.
// Camera-facing, turned by the particle angle (0 = a corner at the top and bottom); billboard = false leaves it
// in the plane of its mesh (a horizontal PlaneMesh: a plate on the ground).
// It jumps from size_from to size_to of its quad in `steps` positions, then goes out digitally: from
// hollow_from of its life it empties from the middle, in jumps, until only the edge band is left.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.22, 0.45, 1.0, 1.0);
uniform vec4 rim : source_color = vec4(0.08, 0.12, 0.7, 1.0);
uniform float sides = 6.0;
uniform float size_from : hint_range(0.0, 1.0) = 0.5; // of the quad, corner to corner
uniform float size_to : hint_range(0.0, 1.0) = 1.0;
uniform float steps = 3.0; // positions the size jumps through (0 = it glides)
uniform float core_part : hint_range(0.0, 1.0) = 0.55; // the white middle, as a part of the plate
uniform float rim_part : hint_range(0.0, 1.0) = 0.12; // the dark edge band
uniform float hollow_from : hint_range(0.0, 1.0) = 0.4; // 1 = it stays solid
uniform float hollow_steps = 3.0;
uniform bool billboard = true;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying flat float size;
varying flat float hole;

void vertex() {
	float age = FX_AGE;
	float k = 1.0 - (1.0 - age) * (1.0 - age);
	if (steps > 0.5) {
		k = min(floor(age * steps + 1.0) / steps, 1.0); // full size for the last step, never zero on frame 0
	}
	size = mix(size_from, size_to, k);
	float h = clamp((age - hollow_from) / max(1.0 - hollow_from, 0.001), 0.0, 1.0);
	hole = floor(h * hollow_steps + step(0.0001, h)) / (hollow_steps + 1.0) * (1.0 - rim_part) * 1.25; // the last jump leaves the edge band
	if (billboard) {
		FX_BILLBOARD
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (sides > 2.5) {
		float seg = TAU / sides;
		float a = atan(p.y, p.x);
		d *= cos(floor(0.5 + a / seg) * seg - a) / cos(0.5 * seg); // size 1 = its corners touch the quad's edge
	}
	d /= max(size, 0.001);
	float aa = fwidth(d) * 1.2;
	vec3 c = mix(core.rgb, body.rgb, smoothstep(core_part - aa, core_part, d));
	ALBEDO = mix(c, rim.rgb, smoothstep(1.0 - rim_part - aa, 1.0 - rim_part, d));
	ALPHA = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * smoothstep(hole - aa, hole, d + step(hole, 0.0)) * opacity * FX_SOFT;
}
