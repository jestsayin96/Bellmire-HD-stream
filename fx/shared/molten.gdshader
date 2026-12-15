// Molten plasma: an ADDITIVE blob drawn the way the packs draw everything, in flat bands with firm borders: a solid
// white-hot core, a saturated body and a thin rim, inside an outline that wobbles (the noise moves the OUTLINE and the
// borders between the bands, it never blurs them). A weak soft halo sits outside the outline only. With age it cools,
// band by band: the white core shrinks away, then the body shrinks inward and leaves the rim colour, dark crust
// patches break it up and it dims. Many-particle, camera-facing layer; give the particles a random angle, it is only
// used as a seed (no angle: every blob is the same, so a looping layer of 2 with fade_in = fade_from = 0.5 stands in
// for one steady blob). What it can be:
//   Blob     (default) a wobbling ball. heat_from / heat_to set how hot it starts and ends (1 -> 1 = it never cools,
//            0.3 -> 1 = it brightens as it swells); grow swells it in, shrink / fade_from end it.
//   Drop     along_velocity = true: a fat teardrop, white head first along its flight (CPUParticles3D with
//            particle_flag_align_y, like spark.gdshader). Use a tall QuadMesh: width = the head, height = the length.
//   Splat    billboard = false on a PlaneMesh: it lies on the ground (no depth fade). More wobble and fewer lobes
//            make it a sticky, uneven splat; grow spreads it.
//   Glow     soft = 1: no outline: the body and rim bands fade out softly (a breathing light). Keep wobble at 0.
//   Orbit    orbit_radius > 0: the blob circles the layer's origin (local_coords layers; give the mesh a custom_aabb
//            that holds the circle). orbit_life = the layer's lifetime: the particle stays where the orbit was when it
//            was born (drops shed by an orbiting blob).
// Colours may go above white for HDR (the High scenes); Standard keeps them at 1 or less.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 core : source_color = vec4(0.95, 1.0, 0.98, 1.0); // white-hot heart
uniform vec4 body : source_color = vec4(0.15, 1.0, 0.72, 1.0);
uniform vec4 rim : source_color = vec4(0.0, 0.45, 0.42, 1.0); // the thin band at the edge, and all of it once it has cooled
uniform float core_size : hint_range(0.0, 1.0) = 0.6; // the white heart while hot, as a part of the radius
uniform float rim_size : hint_range(0.0, 1.0) = 0.16; // the rim band while hot, as a part of the radius
uniform float wobble = 0.14; // how much the outline wobbles
uniform float lobes = 1.6; // bumps round the outline (higher = more, smaller)
uniform float churn = 2.0; // how fast the outline and the bands move
uniform float glow : hint_range(0.0, 1.0) = 0.5; // the weak soft halo outside the outline
uniform float soft : hint_range(0.0, 1.0) = 0.0; // 1 = no outline: the bands fade out softly
uniform float heat_from : hint_range(0.0, 1.0) = 1.0; // 1 = white-hot, 0 = cold (dark rim colour)
uniform float heat_to : hint_range(0.0, 1.0) = 0.0;
uniform float cool_from : hint_range(0.0, 1.0) = 0.1; // it goes from heat_from to heat_to between these fractions of its life
uniform float cool_to : hint_range(0.0, 1.0) = 0.85;
uniform float crust : hint_range(0.0, 1.0) = 0.6; // how much dark crust breaks it up as it cools
uniform float grow : hint_range(0.0, 1.0) = 0.0; // swells in over this fraction of its life (0 = full size at once)
uniform float shrink = 1.0; // size at the end of life
uniform float vary : hint_range(0.0, 1.0) = 0.0; // each particle is up to this much smaller (by its seed)
uniform float fade_in : hint_range(0.0, 1.0) = 0.0; // fades in over this fraction of the lifetime
uniform float fade_from : hint_range(0.0, 1.0) = 1.0; // fades out from this fraction of the lifetime (1 = no fade)
uniform float delay : hint_range(0.0, 0.9) = 0.0; // stays hidden for this fraction of the lifetime
uniform float opacity = 1.0;
uniform bool along_velocity = false;
uniform bool billboard = true;
uniform float orbit_radius = 0.0; // metres (it scales with the node); 0 = no orbit
uniform float orbit_speed = 0.5; // turns a second, round the world's Y axis
uniform float orbit_phase : hint_range(0.0, 1.0) = 0.0; // where on the circle, 0..1
uniform float orbit_count = 1.0; // > 1: each particle picks one of this many evenly spaced places (by its seed)
uniform float orbit_bob = 0.0; // metres up and down
uniform float orbit_life = 0.0; // the layer's lifetime in seconds: the particle stays where the orbit was at its birth

varying float age;
varying float live;
varying flat float seed;
varying float aspect;

void vertex() {
	live = step(delay, FX_AGE);
	age = clamp((FX_AGE - delay) / (1.0 - delay), 0.0, 1.0);
	seed = INSTANCE_CUSTOM.x * 13.0;
	aspect = abs(VERTEX.y) / max(abs(VERTEX.x), 0.0001);
	if (along_velocity) {
		FX_ALIGN_VELOCITY
	} else if (billboard) {
		FX_BILLBOARD_ROT(0.0)
	} else {
		aspect = 1.0; // a PlaneMesh lies in XZ
	}
	if (orbit_radius > 0.0) {
		float t = TIME - INSTANCE_CUSTOM.y * orbit_life;
		float place = orbit_phase + (orbit_count > 1.0 ? floor(fx_hash(vec2(INSTANCE_CUSTOM.x * 7.0, 3.0)) * orbit_count) / orbit_count : 0.0);
		float a = TAU * (t * orbit_speed + place);
		vec3 off = vec3(cos(a) * orbit_radius, sin(TAU * (t * 0.8 + place * 2.0)) * orbit_bob, sin(a) * orbit_radius);
		MODELVIEW_MATRIX[3].xyz += (VIEW_MATRIX * vec4(off * length(MODEL_MATRIX[0].xyz), 0.0)).xyz;
	}
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, (1.0 - UV.y * 2.0) * aspect); // x = -1..1 over the width; +y = up, or the heading
	float heat = mix(heat_from, heat_to, smoothstep(cool_from, max(cool_to, cool_from + 0.001), age));
	float size = (grow > 0.0 ? mix(0.25, 1.0, 1.0 - pow(1.0 - clamp(age / grow, 0.0, 1.0), 2.0)) : 1.0) * mix(1.0, shrink, age);
	float radius = 0.7 * size * (1.0 - vary * fx_hash(vec2(seed, 5.0))); // the rest of the quad is room for the wobble and the halo
	vec2 c = along_velocity ? vec2(0.0, aspect - 1.0) : vec2(0.0);
	vec2 q = p - c;
	if (along_velocity && q.y < 0.0) { // behind the head: a short heavy tail that tapers to a point
		float tail = clamp(-q.y / max(2.0 * aspect - 1.05, 0.001), 0.0, 1.0);
		q = vec2(q.x / max(pow(1.0 - tail, 1.5), 0.001), 0.0);
	}
	float r = length(q);
	vec2 dir = q / max(r, 0.001);
	float n = fx_noise(dir * lobes + seed + TIME * churn) - 0.5;
	float d = r / max(radius * (1.0 + wobble * 2.0 * n), 0.001); // 0 at the middle, 1 on the wobbling outline
	float aa = clamp(fwidth(d) * 1.5, 0.001, 0.4); // never 0: smoothstep(e, e, x) is undefined
	float inside = 1.0 - smoothstep(1.0 - aa, 1.0, d); // a firm outline

	// flat bands, firm borders: white core | body | thin rim. The borders wobble on a noise of their own, so the bands churn.
	float n2 = fx_noise(dir * lobes * 1.9 - seed * 1.7 - TIME * churn * 0.7) - 0.5;
	float hot = smoothstep(0.35, 1.0, heat);
	float warm = smoothstep(0.0, 0.6, heat);
	float core_edge = core_size * hot * (1.0 + 0.5 * n2);
	float body_edge = (1.0 - rim_size) * warm * (1.0 + 0.1 * n2); // cooling: the body band shrinks inward and leaves the rim colour
	vec3 col = mix(body.rgb, rim.rgb, smoothstep(body_edge - aa, body_edge, d));
	col = mix(core.rgb, col, smoothstep(core_edge - aa, core_edge, d));
	float lit = mix(0.45, 1.0, warm); // a cold blob is dim, not gone
	float patches = fx_noise((p - c) / max(radius, 0.001) * 2.2 + vec2(seed * 1.7, seed - TIME * churn * 0.6)); // 0..1
	lit *= 1.0 - crust * (1.0 - smoothstep(0.1, 0.7, heat)) * (1.0 - smoothstep(0.42, 0.47, patches)); // crust: dark patches with a firm edge, glowing seams between
	float room = 1.0 - smoothstep(0.75, 1.0, length(UV * 2.0 - 1.0)); // nothing reaches the quad's border (round, or the halo shows as a square)
	float halo = glow * 0.45 * mix(0.25, 1.0, hot) * exp(-max(d - 1.0, 0.0) * 7.0) * room; // outside the outline only, and weak
	float window = (fade_in > 0.0 ? smoothstep(0.0, fade_in, age) : 1.0) * (fade_from < 1.0 ? 1.0 - smoothstep(fade_from, 1.0, age) : 1.0);
	ALBEDO = mix(body.rgb, col, max(inside, soft));
	ALPHA = clamp(mix(mix(halo, lit, inside), lit * exp(-d * d * 1.8) * room, soft), 0.0, 1.0) * window * opacity * live
			* (billboard || along_velocity ? FX_SOFT : 1.0);
}
