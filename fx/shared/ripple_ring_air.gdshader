// ripple_ring for rings that hang in the air: same look, plus the soft depth fade
// where the ring comes close to scene geometry. NOT camera facing: the ring lies in
// the plane of its mesh (QuadMesh = local XY, PlaneMesh = local XZ), so tilt the layer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#define RIPPLE_SOFT
#include "res://fx/shared/ripple.gdshaderinc"
