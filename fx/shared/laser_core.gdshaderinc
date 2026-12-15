// The body of laser_core.gdshader and laser_core_beam.gdshader: each declares beam_length, then includes this.
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(1.0, 0.97, 0.92, 1.0); // the hard middle line
uniform vec4 body : source_color = vec4(1.0, 0.22, 0.14, 1.0); // solid colour round the core
uniform vec4 rim : source_color = vec4(0.75, 0.04, 0.06, 1.0); // what the soft outer falloff fades to
uniform float core_width : hint_range(0.0, 1.0) = 0.22; // half-width of the core line, as a part of the whole width (0 = no core)
uniform float body_width : hint_range(0.05, 1.0) = 0.5; // where the solid body ends and the soft falloff starts
uniform float flicker : hint_range(0.0, 1.0) = 0.0; // 0 = steady; 1 = the width shivers by up to 40 %, 30 times a second
uniform float pulse_speed = 0.0; // metres per second the bright pulses travel (0 = none; negative runs them backwards)
uniform float pulse_spacing = 1.0; // metres from one pulse to the next
uniform float pulse_length = 0.3; // metres each pulse is long
uniform float pulse_strength : hint_range(0.0, 1.0) = 0.6; // how much a pulse whitens and fattens the beam
uniform float pulse_curve = 0.0; // bends each pulse into an arc, like a ring round a tube (0 = straight band; the sign picks the side)
uniform float pulse_clock = 0.0; // 0 = pulses run on TIME. Else the layer's lifetime in seconds: they run on the particle's own age, so they start with play() (amount = 2: make lifetime / 2 a whole number of pulse periods)
uniform float taper : hint_range(0.0, 1.0) = 0.0; // 0 = beam with round ends, 1 = pointed bolt (thin tail at the origin, sharp point at the far end)
uniform float erupt : hint_range(0.0, 1.0) = 0.0; // fraction of the lifetime the far end needs to get there (0 = there at once)
uniform float head_start : hint_range(0.0, 1.0) = 0.3; // how far along the far end is on frame one (with erupt)
uniform float thin : hint_range(0.0, 1.0) = 0.0; // 1 = thins to nothing over its life (one-shots)
uniform float thin_from : hint_range(0.0, 1.0) = 0.0; // fraction of the lifetime where the thinning starts
uniform float base_fade : hint_range(0.0, 1.0) = 0.0; // > 0: the origin end fades in over this fraction of the length (a beam from the sky)
uniform float fade : hint_range(0.0, 0.5) = 0.0; // looping layers: thins in and out over this fraction of the lifetime (amount = 2 cross-fades)
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float wave : hint_range(0.0, 0.9) = 0.0; // > 0: the line snakes from side to side by this part of the whole width, and is that much thinner (0 = straight)
uniform float wave_length = 0.4; // metres from one bend to the next one on the same side
uniform float wave_speed = 0.0; // metres per second the bends run toward the far end
uniform float tube = 0.0; // > 0: the mesh is a TorusMesh, a ring of light this many metres round (taper, base_fade and wave are for lines only)

varying float age;
varying float len;
varying float half_w;
varying float seed;
varying vec3 along; // tube: the way the ring runs here, in view space

void vertex() {
	age = FX_AGE;
	seed = INSTANCE_CUSTOM.x;
	if (tube > 0.0) { // the mesh as it is
		len = tube;
		half_w = 1.0;
		along = (MODELVIEW_MATRIX * vec4(-VERTEX.z, 0.0, VERTEX.x, 0.0)).xyz;
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	} else {
		along = vec3(0.0, 0.0, 1.0); // not used
		len = abs(VERTEX.y) * 2.0 * beam_length; // a QuadMesh only has its 4 corners, all at half its height
		half_w = abs(VERTEX.x);
		vec3 on_axis = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -(1.0 - UV.y) * len, 1.0)).xyz;
		vec3 dir = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
		vec3 side = cross(dir, on_axis);
		VERTEX = on_axis + side / max(length(side), 0.0001) * VERTEX.x;
		NORMAL = vec3(0.0, 0.0, 1.0);
	}
}

void fragment() {
	bool ring = tube > 0.0;
	float m = (ring ? UV.x : 1.0 - UV.y) * len; // metres from the origin
	// tube: how far the line of sight passes from the tube's middle line, in tube radii (so the core shows all the way round)
	vec3 across = cross(VIEW, normalize(along));
	float x = ring ? abs(dot(normalize(NORMAL), across)) / max(length(across), 0.001) : abs(UV.x * 2.0 - 1.0 - wave * sin((m - TIME * wave_speed) * TAU / max(wave_length, 0.001) + seed));
	float end = len * (erupt > 0.0 ? mix(head_start, 1.0, clamp(age / erupt, 0.0, 1.0)) : 1.0); // where the far end is now
	float s = m / max(end, 0.0001);
	float cap = clamp(min(m, end - m) / max(half_w, 0.0001), 0.0, 1.0);
	float bolt = pow(clamp(s, 0.0, 1.0), 1.3) * clamp((1.0 - s) / 0.16, 0.0, 1.0);
	float w = (ring ? step(m, end) : mix(sqrt(cap * (2.0 - cap)), bolt, taper)) * (1.0 - thin * smoothstep(thin_from, 1.0, age));
	w *= 1.0 - flicker * 0.4 * fx_hash(vec2(floor(TIME * 30.0), 7.0));
	if (fade > 0.0) {
		w *= smoothstep(0.0, fade, age) * (1.0 - smoothstep(1.0 - fade, 1.0, age));
	}
	float bump = 0.0;
	if (pulse_speed != 0.0) {
		float arc = pulse_curve * half_w * (1.0 - sqrt(max(1.0 - x * x, 0.0)));
		float clock = pulse_clock > 0.0 ? age * pulse_clock : TIME;
		float phase = fract((m - arc - clock * pulse_speed) / max(pulse_spacing, 0.001));
		bump = (1.0 - smoothstep(0.0, 1.0, abs(phase - 0.5) * 2.0 * pulse_spacing / max(pulse_length, 0.001))) * pulse_strength;
		w *= 0.78 + 0.22 * bump / max(pulse_strength, 0.001); // the beam is a little thinner between pulses
	}
	float d = x / max(w * (1.0 - wave), 0.00001);
	float aa = clamp(fwidth(d) * 1.5, 0.001, 0.5); // never 0: smoothstep with equal edges is undefined
	float falloff = clamp((d - body_width) / max(1.0 - body_width, 0.001), 0.0, 1.0);
	vec3 c = mix(mix(body.rgb, core.rgb, bump * 0.6), rim.rgb, falloff);
	float core_w = core_width * (1.0 + bump);
	ALBEDO = mix(core.rgb, c, smoothstep(core_w - aa, core_w, d));
	float a = (1.0 - falloff) * (1.0 - falloff) * (1.0 - smoothstep(1.0 - aa, 1.0, d)) * opacity;
	a *= 1.0 - thin * smoothstep(0.85, 1.0, age);
	if (ring && !FRONT_FACING) {
		a = 0.0; // the tube's far wall would draw the same line again
	}
	if (base_fade > 0.0) {
		a *= smoothstep(0.0, base_fade, s);
	}
	ALPHA = a * FX_SOFT;
}
