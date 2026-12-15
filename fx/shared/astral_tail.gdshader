// Astral tail: a star point with a long tapering tail behind it, pink at the head to blue at the end, the far part
// broken up into sparkles. Additive. Use it on a tall QuadMesh with CPUParticles3D particle_flag_align_y on (like
// spark.gdshader): width = the star's box, height = that + the tail's length. The middle of the head sits on the
// particle and the tail lies behind it along its flight.
//   Flung stars  wink > 0: the star flares and is gone at the end of its life. wink_groups: they go out in groups, by
//                particle number (supernova: 15 stars, 3 at a time).
//   Trail piece  by_age = 1, head = 0: a soft piece of a world-space trail (comet): pink when new, blue and thin when
//                old. Fire the particles slowly backward so they lie along the path.
//   Dust         by_age = 1, head = 0, tint = 1 on a small quad: motes that are all pink or all blue.
//   Shaft        shaft = true (moonbeam): a soft-edged beam of light along the layer's local -Z from its origin, with no
//                core line. QuadMesh: width, height = length in metres; local_coords. grow = 1: its far end runs out
//                over its life. by_age = 1: it thins and fades over its life. swell = n: a slow swell once a life as n
//                bumps of light (amount = n, explosiveness 0), so stop() ends it within 2 / n of the life.
//                Looping beam (beam.gd layer with metadata/beam = "length"): use astral_tail_beam.gdshader; height = 1.
// Colours may go above white for HDR (the High scenes); Standard keeps them at 1 or less.
// In this file beam_length is 1 for every layer (the mesh's own length). astral_tail_beam.gdshader is the same shader
// with a beam_length of its own per beam (beam.gd sets it).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
const float beam_length = 1.0;
#include "res://fx/shared/astral_tail.gdshaderinc"
