// astral_tail.gdshader for a looping beam's "length" layers (see that file for the uniforms): beam.gd sets beam_length per beam.
// Only these layers use a per-instance value: the Compatibility renderer has room for 256 such layers at a time.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
instance uniform float beam_length = 1.0; // beam.gd stretches the beam with this
#include "res://fx/shared/astral_tail.gdshaderinc"
