// Void's FX_SOFT (include it after common.gdshaderinc): the same fade into scene geometry, over soft_distance metres at
// scale 1 and that many times further on a scaled layer. common's FX_SOFT fades over soft_distance metres whatever the
// scale, so a layer close to the ground came out more solid on an effect that was scaled up.
//   VOID_GROWN  vertex(): reads the layer's scale (before or after FX_BILLBOARD)
//   VOID_SOFT   fragment(): use it where FX_SOFT stood
varying flat float grown; // the layer's scale

float void_soft(float depth, vec2 screen_uv, mat4 inv_proj, float frag_view_z) { // fx_soft() with the scale in it
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(screen_uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, depth);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return clamp((frag_view_z - v.z / v.w) / max(soft_distance * grown, 0.001), 0.0, 1.0);
}

#define VOID_GROWN grown = length(MODEL_MATRIX[0].xyz);
#define VOID_SOFT void_soft(texture(fx_depth, SCREEN_UV).r, SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z)
