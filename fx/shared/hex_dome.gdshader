// A geodesic dome of hexagon cells (energy_shield, emp_blast). The cells are laid out on the faces of an
// icosahedron, so they are close to the same size and shape all over the dome and meet without a seam (the 12
// at its corners are pentagons). hex_shield.gdshader is a flat plate that takes one hit: it cannot wrap a dome.
// Put it on a whole SphereMesh (radius 1, height 2), local_coords. `radius` sizes it. `centre` lifts the middle
// of the sphere above the layer's origin, as a part of the radius, and nothing below the origin is drawn:
// 0 = a half dome standing on the ground, 0.7 = a bubble round a character.
// Thin bright cell edges, a faint fill, a brighter silhouette. Everything changes cell by cell and in steps:
//   rise       a one-shot: the cells switch on from the ground up over this part of the life, a third at a time
//   strobe     the whole dome blinks off this many times over its life (a switch-on flicker)
//   band       0 or more: only the cells at this height are drawn, lit (0 = the base, 1 = the top). A ripple is
//              one such layer per jump: lifetime = the ripple's period, metadata/delay = when its jump comes,
//              `show` = the part of the life it is seen for. stop() then ends the ripple at once.
//   grow_from  the dome swells from this part of its size over grow_time (emp_blast)
//   drop_from  from this part of the life the cells drop out in drop_steps jumps, with a blink on each
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://fx/shared/common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.22, 0.45, 1.0, 1.0); // cell edges and fill
uniform vec4 hot : source_color = vec4(1.0, 1.0, 1.0, 1.0); // a band, and the edges of the brightest cells
uniform float radius = 1.0; // metres
uniform float centre : hint_range(0.0, 0.95) = 0.0;
uniform float cells = 4.0; // along one edge of the icosahedron (a whole number): 4 = 0.28 x radius from cell to cell
uniform float line_width : hint_range(0.01, 0.5) = 0.1; // of a cell edge, as a part of the cell
uniform float fill : hint_range(0.0, 1.0) = 0.1; // opacity of a cell's inside
uniform float edge : hint_range(0.0, 1.0) = 0.9; // opacity of the cell edges
uniform float silhouette : hint_range(0.0, 1.0) = 0.35; // extra opacity toward the dome's outline
uniform float back : hint_range(0.0, 1.0) = 0.45; // how much of the far wall shows through
uniform float rise : hint_range(0.0, 1.0) = 0.0;
uniform float strobe = 0.0;
uniform float band = -1.0;
uniform float band_width : hint_range(0.02, 0.5) = 0.17; // height of the band, as a part of the dome
uniform float show : hint_range(0.0, 1.0) = 1.0;
uniform float grow_from : hint_range(0.0, 1.0) = 1.0;
uniform float grow_time : hint_range(0.01, 1.0) = 0.6;
uniform float drop_from : hint_range(0.0, 1.0) = 1.0;
uniform float drop_steps = 3.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

const vec3 ICO[12] = { // the corners of an icosahedron with one at the top
	vec3(0.0, 1.0, 0.0), vec3(0.0, -1.0, 0.0),
	vec3(0.894427, 0.447214, 0.0), vec3(0.276393, 0.447214, 0.850651), vec3(-0.723607, 0.447214, 0.525731),
	vec3(-0.723607, 0.447214, -0.525731), vec3(0.276393, 0.447214, -0.850651),
	vec3(0.723607, -0.447214, 0.525731), vec3(-0.276393, -0.447214, 0.850651), vec3(-0.894427, -0.447214, 0.0),
	vec3(-0.276393, -0.447214, -0.850651), vec3(0.723607, -0.447214, -0.525731)
};

varying float age;
varying vec3 dir;

void vertex() {
	age = FX_AGE;
	dir = normalize(VERTEX);
	float k = clamp(age / grow_time, 0.0, 1.0);
	float size = radius * mix(grow_from, 1.0, 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k));
	VERTEX = (dir + vec3(0.0, centre, 0.0)) * size * step(age, show); // hidden: no size, so nothing to fill
	NORMAL = dir;
}

void fragment() {
	vec3 n = normalize(dir);
	// The face of the icosahedron this point is on: its three nearest corners.
	vec3 a = ICO[0];
	vec3 b = ICO[0];
	vec3 c = ICO[0];
	float da = -2.0;
	float db = -2.0;
	float dc = -2.0;
	for (int i = 0; i < 12; i++) {
		float d = dot(n, ICO[i]);
		if (d > da) {
			dc = db; c = b; db = da; b = a; da = d; a = ICO[i];
		} else if (d > db) {
			dc = db; c = b; db = d; b = ICO[i];
		} else if (d > dc) {
			dc = d; c = ICO[i];
		}
	}
	// Where it is on that face, counted in cells from each corner (the three add up to `cells`), and the nearest cell.
	float m = floor(cells + 0.5);
	vec3 w = vec3(dot(n, cross(b, c)), dot(n, cross(c, a)), dot(n, cross(a, b)));
	w *= m / (w.x + w.y + w.z);
	vec3 r = floor(w + 0.5);
	vec3 off = abs(r - w);
	if (off.x > off.y && off.x > off.z) {
		r.x = m - r.y - r.z;
	} else if (off.y > off.z) {
		r.y = m - r.x - r.z;
	} else {
		r.z = m - r.x - r.y;
	}
	vec3 d = w - r;
	float hd = max(abs(d.x - d.y), max(abs(d.y - d.z), abs(d.z - d.x))); // 0 in the middle of a cell, 1 on its edge
	vec3 mid = normalize(a * r.x + b * r.y + c * r.z); // the same from every face that shares the cell
	float cell = fx_hash(floor(mid.xz * 40.0 + 0.5) + floor(mid.y * 40.0 + 0.5) * 7.0);
	float cell_height = clamp((mid.y + centre) / (1.0 + centre), 0.0, 1.0); // 0 at the ground, 1 at the top
	float aa = clamp(fwidth(hd) * 1.5, 0.001, 0.3);
	float line = smoothstep(1.0 - line_width - aa, 1.0 - line_width, hd);

	float alive = step(0.0, n.y + centre); // nothing below the layer's origin
	if (rise > 0.0) {
		alive *= step(cell_height, floor(clamp(age / rise, 0.0, 1.0) * 3.0 + 1.0) / 3.0);
	}
	if (strobe > 0.5) {
		alive *= step(0.3, fract(age * strobe + 0.3)); // on at first, off for the last 30 % of each blink
	}
	if (drop_from < 1.0 && age >= drop_from) {
		float phase = (age - drop_from) / (1.0 - drop_from) * drop_steps;
		alive *= step((floor(phase) + 1.0) / (drop_steps + 1.0), cell) * step(0.25, fract(phase));
	}
	float lit = 0.0;
	float a_out;
	if (band >= 0.0) {
		lit = 1.0;
		a_out = step(abs(cell_height - band), band_width * 0.5) * max(line, 0.35);
	} else {
		lit = line * step(0.86, cell);
		float outline = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
		a_out = max(line * edge, fill + outline * silhouette);
	}
	ALBEDO = mix(color.rgb, hot.rgb, lit);
	ALPHA = a_out * alive * (FRONT_FACING ? 1.0 : back) * opacity * color.a * FX_SOFT;
}
