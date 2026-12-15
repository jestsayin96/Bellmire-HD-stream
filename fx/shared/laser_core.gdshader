// Laser beam or bolt: a hard white core line inside a solid body, with a soft outer falloff to the rim colour.
// Lies along the layer's local -Z from its origin and turns round that axis to face the camera (the vertex
// trick of streak.gdshader, anchored at the origin like holy_beam.gdshader). QuadMesh: width = the whole
// width with the soft falloff, height = length in metres; local_coords; no particle angle.
//   Looping beam (beam.gd layer with metadata/beam = "length"): use laser_core_beam.gdshader; height = 1, amount = 2, set fade.
//   Bolt: taper = 1. The point is at the far end: put the layer's origin behind the node's centre.
//   One-shot (a strike from the sky, a sweeping line): set erupt, thin and thin_from; base_fade hides the sky end.
//   Other families: any colours; core_width = 0 leaves no core line; a low body_width makes a soft tube.
//   pulse_speed > 0 sends bright pulses from the origin to the far end, < 0 from the far end back to the origin.
//   One pulse passes a point every pulse_spacing / abs(pulse_speed) seconds.
//   wave > 0 bends the line from side to side (a heat line): the particle angle then seeds where its bends are.
//   Ring (tube > 0): on a TorusMesh (it lies in its local XZ plane) the same beam runs round the ring, as thick as the
//   torus's tube, and looks the same from every side (a flat ring seen edge-on is a hairline). tube = metres round the
//   ring; pulses and erupt run round it.
// The core colour may be brighter than white (High tier): it then blooms with Glow on.
// In this file beam_length is 1 for every layer (the mesh's own length). laser_core_beam.gdshader is the same
// shader with a beam_length of its own per beam (beam.gd sets it).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
const float beam_length = 1.0;
#include "res://fx/shared/laser_core.gdshaderinc"
