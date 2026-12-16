shader_type spatial;
render_mode cull_disabled;
// a band (sash, chain, cuff) painted on a copy of the wearer's own mesh, so it fits and moves with it.
// UV2.x = distance from the band's middle line, UV2.y = 1 where it must not show
uniform vec4 col : source_color = vec4(1.0);
uniform float half_width = 0.04;
uniform float metal = 0.0;
uniform float rough = 0.8;
uniform float glow = 0.0;

void fragment() {
	if (abs(UV2.x) > half_width || UV2.y > 0.5) {
		discard;
	}
	ALBEDO = col.rgb;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = col.rgb * glow;
}
