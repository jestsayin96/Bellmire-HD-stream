// A clean ring of light as real 3D geometry: a hoop that reads as a ring from the front, a bar from the side and
// an ellipse from anywhere between (a flat ring on a quad vanishes edge-on). Put it on a TorusMesh of any radii:
// the shader rebuilds the hoop from each vertex's direction and normal. rings = 48 gives a circle, rings = 6 a
// hexagon; ring_segments = 6 is plenty.
// The hoop lies in the layer's local XZ plane (its axis is local +Y): use local_coords with a particle angle
// of 0. `forward` lays it round local -Z instead (a muzzle's rings, hoops round a beam). With `billboard` it
// faces the camera and the particle angle turns it (small ones then work as flying hexagon shards).
// It grows or shrinks from radius_from to radius_to, in `steps` jumps if steps > 0, can travel along its axis,
// blink, and wait out a `delay`. Flat colour bands: core down the middle of the line, rim at its edges.
// Along a beam: put pulse_ring_beam.gdshader (the same shader with a beam_length of its own per beam) on a beam.gd
// layer with metadata/beam = "length". The hoop then runs from along_from to along_to of the beam's length over
// its life (1 = the far end, 0 = the source), at a steady speed. In this file beam_length is 1 for every layer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
const float beam_length = 1.0;
#include "res://fx/shared/pulse_ring.gdshaderinc"
