// Toon Grass by Francisco Cidade | fcidade.itch.io. CC0, see LICENSE.txt.
// Stylized grass blades for a MultiMesh laid out by the ToonGrass node. Every blade is placed,
// sized, turned and
// coloured from a hash of its grid cell, so the field stays put on the ground while the grid
// follows the camera.
// Wind is a big noise that scrolls across the field (gusts you can see) plus a small sway. Light
// comes in flat toon
// steps over a tinted shade, with normals bent up so the field lights as one surface.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
#include "res://assets/toon_grass/toon_lib.gdshaderinc"

group_uniforms blade;
/** Height of a blade in metres, before variation. */
uniform float blade_height : hint_range(0.05, 3.0) = 0.55;
/** Blades differ in height by up to this share, either way. */
uniform float height_variation : hint_range(0.0, 0.9) = 0.4;
/** Width of a blade at its foot, in metres. */
uniform float blade_width : hint_range(0.005, 0.5) = 0.07;
/** How far a blade curves over on its own, without wind. 0 stands straight. */
uniform float blade_curve : hint_range(0.0, 1.5) = 0.35;
/**
 * Turns each blade part of the way toward the camera, so blades seen edge-on do not vanish into
 * lines.
 */
uniform float face_camera : hint_range(0.0, 1.0) = 0.5;

group_uniforms field;
/** Share of the cells that grow a blade. */
uniform float density : hint_range(0.0, 1.0) = 1.0;
/** 0 is an even lawn, 1 is clumps of grass with thin patches between. */
uniform float patchiness : hint_range(0.0, 1.0) = 0.25;
/** Size of the clumps: bigger numbers make smaller clumps. */
uniform float patch_scale : hint_range(0.005, 1.0) = 0.08;
/**
 * How far a blade may stray from the centre of its cell, as a share of the cell. 1 hides the grid.
 */
uniform float jitter : hint_range(0.0, 1.5) = 1.0;

group_uniforms color;
/** Colour at the foot of a blade. Match it to the ground so the field grows out of it. */
uniform vec4 base_color : source_color = vec4(0.16, 0.42, 0.2, 1.0);
/** Colour at the tip of a blade. */
uniform vec4 tip_color : source_color = vec4(0.62, 0.86, 0.36, 1.0);
/** How the colour climbs from foot to tip: 1 is even, higher keeps the foot colour further up. */
uniform float gradient_power : hint_range(0.2, 4.0) = 1.2;
/** Darkens the lowest part of every blade, as if in its own shade. */
uniform float root_shade : hint_range(0.0, 1.0) = 0.3;
/** Each blade leans lighter or darker than its neighbours by up to this much. */
uniform float color_variation : hint_range(0.0, 1.0) = 0.25;
/**
 * Big patches of the field lean toward this tip colour (dry grass, clover). Alpha is how much; 0
 * turns it off.
 */
uniform vec4 patch_color : source_color = vec4(0.86, 0.84, 0.4, 0.45);
/** Size of those colour patches: bigger numbers make smaller patches. */
uniform float patch_color_scale : hint_range(0.005, 1.0) = 0.035;

group_uniforms light;
/** What the colour is multiplied by where no light reaches. A cool tint reads as painted shade. */
uniform vec4 shadow_color : source_color = vec4(0.55, 0.64, 0.82, 1.0);
/** Lit steps above the shade: 1 is two-tone. */
uniform int bands : hint_range(1, 6) = 2;
/** 0 hard edges between the steps, 1 a smooth gradient. */
uniform float band_softness : hint_range(0.0, 1.0) = 0.2;
/** Lets the light reach round to the side facing away from it. */
uniform float light_wrap : hint_range(0.0, 1.0) = 0.35;
/**
 * 1 lights every blade as if it faced the sky, so the field shades as one surface. 0 lights each
 * blade by its own face.
 */
uniform float normal_up : hint_range(0.0, 1.0) = 0.8;
/** Glow of the tips when the sun stands behind them. */
uniform float translucency : hint_range(0.0, 2.0) = 0.6;
/** Colour of that glow. */
uniform vec4 translucency_color : source_color = vec4(1.0, 0.95, 0.55, 1.0);
/** Extra light on the upper half of the blades where the sun reaches. */
uniform float tip_highlight : hint_range(0.0, 1.0) = 0.2;

group_uniforms wind;
/** Direction the wind blows, in degrees on the ground (0 is +X, 90 is +Z). */
uniform float wind_direction = 30.0;
/** How far blades lean with the wind between gusts. */
uniform float wind_strength : hint_range(0.0, 1.5) = 0.25;
/** Extra lean under a gust. */
uniform float gust_strength : hint_range(0.0, 1.5) = 0.6;
/** Size of the gusts: bigger numbers make smaller gusts. */
uniform float gust_scale : hint_range(0.005, 0.5) = 0.06;
/** Speed the gusts travel across the field, in metres a second. */
uniform float gust_speed : hint_range(0.0, 20.0) = 4.0;
/** Tips under a gust lean toward the gust colour, which makes the gusts visible from far away. */
uniform float gust_tint : hint_range(0.0, 1.0) = 0.35;
/** Colour of the tips under a gust. */
uniform vec4 gust_color : source_color = vec4(0.88, 0.96, 0.62, 1.0);
/** Small back and forth of every blade. */
uniform float sway : hint_range(0.0, 0.6) = 0.1;
/** Swings a second of that back and forth. */
uniform float sway_speed : hint_range(0.0, 4.0) = 1.2;

/** Set per ToonGrass node. */
instance uniform float spacing = 0.1;
instance uniform vec2 field_center = vec2(0.0);
instance uniform float radius_outer = 20.0;
instance uniform float fade_width = 4.0;

// Bellmire HD additions (the free shader grows on flat ground only): blades follow the terrain through a
// baked height texture and are kept off the town's dirt, the scorched scar and the water.
group_uniforms bellmire;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float height_half = 380.0;
uniform sampler2D town_mask : filter_linear, repeat_disable;
uniform float mask_half = 200.0;
uniform vec2 town_r = vec2(172.0, 104.0);
uniform float town_fade = 0.22;
uniform float water_y = -0.9;
uniform vec3 scar_c = vec3(0.0, -9999.0, 0.0);
uniform float scar_r = 30.0;
// Bellmire: swamp pools (x, z, radius) - no blades standing in them
uniform vec3 pools[64];
uniform int pool_count = 0;
uniform bool use_height = false;
uniform vec4 snow_zone = vec4(0.0, -9999.0, 1.0, 1.0);
uniform vec4 rock_zone = vec4(0.0, -9999.0, 1.0, 1.0);

varying vec3 v_color;
varying vec3 v_normal;
varying float v_t;
varying float v_tip;

// 0 below the blade's own threshold `r`, 1 a little above it: blades drop out one at a time instead
// of in a line.
float appear(float x, float r) {
	return clamp((x - r * 0.88) / 0.12, 0.0, 1.0);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float t = UV.y;
	vec2 cell = round(origin.xz / spacing);
	float h1 = tg_hash12(cell + 0.37);
	float h2 = tg_hash12(cell + 11.31);
	float h3 = tg_hash12(cell + 23.17);
	float h4 = tg_hash12(cell + 41.73);
	float h5 = tg_hash12(cell + 57.11);
	float h6 = tg_hash12(cell + 73.97);
	vec2 root = origin.xz + (vec2(h1, h2) - 0.5) * spacing * jitter;

	float keep = density * mix(1.0, smoothstep(0.3, 0.7, tg_noise(root * patch_scale)), patchiness);
	float ground_h = origin.y;
	if (use_height) {
		vec2 huv = root / (height_half * 2.0) + 0.5;
		ground_h = textureLod(height_tex, huv, 0.0).r;
		// same dirt-vs-grass rule as assets/shaders/ground.gdshader
		float rn = length(root / town_r);
		float nn = tg_noise(root * 0.05) * 0.6 + tg_noise(root * 0.21) * 0.4;
		float gw = smoothstep(1.0, 1.0 + town_fade, rn + (nn - 0.5) * 0.25);
		vec2 muv = root / (mask_half * 2.0) + 0.5;
		if (muv.x > 0.0 && muv.x < 1.0 && muv.y > 0.0 && muv.y < 1.0) {
			float trod = textureLod(town_mask, muv, 0.0).r;
			trod = smoothstep(0.25, 0.75, trod + (nn - 0.5) * 0.35);
			gw = max(gw, 1.0 - trod);
			// Mr E 16 Dec: past the town edge the mask used to do nothing: valley roads and places grew blades through them
			gw *= 1.0 - trod * smoothstep(1.0, 1.0 + town_fade, rn);
		}
		float sd = length(root - scar_c.xz);
		gw *= smoothstep(scar_r * 0.55, scar_r * 1.25, sd + (nn - 0.5) * 12.0);
		gw *= smoothstep(water_y + 0.15, water_y + 0.6, ground_h);
		for (int i = 0; i < pool_count; i++) {
			gw *= smoothstep(pools[i].z, pools[i].z + 1.5, length(root - pools[i].xy));
		}
		gw *= smoothstep(snow_zone.z - 8.0, snow_zone.z + 6.0, length(root - snow_zone.xy) + (nn - 0.5) * 20.0);
		gw *= smoothstep(rock_zone.z - 14.0, rock_zone.z, length(root - rock_zone.xy) + (nn - 0.5) * 20.0);
		keep *= gw;
	}
	float dist = length(root - field_center);
	float edge = 1.0 - smoothstep(radius_outer - fade_width, radius_outer, dist);
	float grow = appear(keep, h3) * appear(edge, h6);
	float ground = ground_h;

	float height = blade_height * mix(1.0 - height_variation, 1.0 + height_variation, h4) * grow;
	float width = blade_width * mix(0.75, 1.25, h5) * grow;

	float turn = h1 * TAU + h2 * 3.0;
	vec2 side = vec2(cos(turn), sin(turn));
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 to_cam = normalize(cam.xz - root + vec2(0.0001));
	vec2 cam_side = vec2(-to_cam.y, to_cam.x);
	cam_side *= dot(cam_side, side) < 0.0 ? -1.0 : 1.0;
	side = normalize(mix(side, cam_side, face_camera) + vec2(0.0001));
	vec2 facing = vec2(side.y, -side.x) * (h6 < 0.5 ? 1.0 : -1.0);

	vec2 wdir = vec2(cos(radians(wind_direction)), sin(radians(wind_direction)));
	float gust = smoothstep(0.35, 0.85, tg_noise((root - wdir * TIME * gust_speed) * gust_scale));
	float wave = sin(TIME * sway_speed * TAU + h5 * TAU + dot(root, wdir) * 0.7);
	vec2 curve = facing * blade_curve * mix(0.6, 1.4, h2);
	vec2 blow = wdir * (wind_strength + gust * gust_strength);
	vec2 lean = curve + blow + (wdir * 0.6 + side * 0.4) * sway * wave;

	// The blade bends as an arc of constant length: its tip travels out and down, never stretches.
	float angle = min(length(lean), 1.55);
	vec2 dir = angle > 0.0001 ? lean / length(lean) : facing;
	float a = angle * t;
	float along = angle > 0.001 ? height * (1.0 - cos(a)) / angle : 0.0;
	float up = angle > 0.001 ? height * sin(a) / angle : height * t;
	vec3 side3 = vec3(side.x, 0.0, side.y);
	vec3 world = vec3(root.x, ground, root.y) + vec3(dir.x, 0.0, dir.y) * along;
	world += vec3(0.0, up, 0.0) + side3 * (VERTEX.x * width);
	// the MultiMesh node is top level and only moved, so model space is world space shifted
	VERTEX = world - origin;

	vec3 tangent = vec3(dir.x * sin(a), cos(a), dir.y * sin(a));
	vec3 n = normalize(cross(side3, tangent));
	n *= n.y < 0.0 ? -1.0 : 1.0;
	v_normal = normalize(mix(n, vec3(0.0, 1.0, 0.0), normal_up));
	NORMAL = v_normal;

	float tint = smoothstep(0.35, 0.75, tg_noise(root * patch_color_scale + 7.0)) * patch_color.a;
	vec3 tip = mix(tip_color.rgb, patch_color.rgb, tint);
	vec3 c = mix(base_color.rgb, tip, pow(t, gradient_power));
	c *= 1.0 + (h4 - 0.5) * color_variation;
	c = mix(c, gust_color.rgb, gust * gust_tint * t);
	c *= mix(1.0 - root_shade, 1.0, smoothstep(0.0, 0.45, t));
	v_color = c;
	v_t = t;
}

void fragment() {
	v_tip = v_t;  // light() reads what fragment() wrote, not what vertex() did
	ALBEDO = v_color;
	// The shade is a flat tint of the colour; the lights add the rest on top.
	EMISSION = v_color * shadow_color.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(v_normal, 0.0)).xyz);  // both faces light the same
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	float facing = (dot(NORMAL, LIGHT) + light_wrap) / (1.0 + light_wrap);
	float reach = ATTENUATION;
	float d = clamp(facing, 0.0, 1.0) * reach;
	vec3 energy = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += energy * tg_bands(d, bands, band_softness) * (vec3(1.0) - shadow_color.rgb);
	DIFFUSE_LIGHT += energy * tip_highlight * v_tip * v_tip * step(0.5, d);
	float behind = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += energy * translucency_color.rgb * behind * translucency * v_tip * reach;
}
