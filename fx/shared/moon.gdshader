// A moon: a crescent or a full disc of pale light with a soft edge and a weak halo. Additive, camera-facing; the
// particle angle turns it (0 = the lit side on the left). It grows from size_from to full size at peak_at of its
// life, then to size_to: a glint pops and shrinks away, a star swells and shrinks to a pinprick (supernova), a
// steady glow breathes (fade = 1 on a looping layer).
// Colours may go above white for HDR (the High scenes); Standard keeps them at 1 or less.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 1.0, 1.0, 1.0); // the lit face
uniform vec4 edge : source_color = vec4(0.62, 0.74, 1.0, 1.0); // its soft edge and the halo
uniform float phase : hint_range(0.05, 1.0) = 0.3; // 1 = a full disc; less = a thinner crescent
uniform float softness : hint_range(0.01, 1.0) = 0.15; // width of the soft edge, as a part of the radius
uniform float halo : hint_range(0.0, 1.0) = 0.3; // the weak round glow behind it
uniform float size_from = 1.0; // size at birth, as a part of the full size
uniform float peak_at : hint_range(0.01, 0.99) = 0.2; // fraction of the life where it is full size
uniform float size_to = 1.0; // size at the end of its life
uniform float fade : hint_range(0.0, 1.0) = 0.0; // 1 = it fades in and out over its life (looping layers)
uniform float spin = 0.0; // radians it turns over its life
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

varying float age;

void vertex() {
	age = FX_AGE;
	float k = age < peak_at ? age / peak_at : (age - peak_at) / (1.0 - peak_at);
	VERTEX.xy *= age < peak_at ? mix(size_from, 1.0, 1.0 - (1.0 - k) * (1.0 - k)) : mix(1.0, size_to, k * k);
	FX_BILLBOARD_ROT(INSTANCE_CUSTOM.x + spin * age)
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / 0.8; // the disc's radius is 0.8 of the quad's: room for the halo
	float r = length(p);
	float lit = (1.0 - smoothstep(1.0 - softness, 1.0, r)) * smoothstep(1.0 - softness, 1.0, length(p - vec2(2.0 * phase, 0.0))); // the shadow slides off to the right
	float glow = halo * exp(-r * r * 2.0) * (1.0 - smoothstep(1.0, 1.25, r));
	ALBEDO = mix(edge.rgb, core.rgb, lit * lit);
	if (OUTPUT_IS_SRGB) { // Compatibility adds layers up after the sRGB curve, so pink and blue over anything went white: deeper colours there
		ALBEDO = pow(ALBEDO, vec3(1.6));
	}
	ALPHA = clamp(lit + glow, 0.0, 1.0) * mix(1.0, sin(age * PI), fade) * opacity * FX_SOFT;
}
