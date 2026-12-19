shader_type spatial;
render_mode cull_disabled;
// leaves that move in the wind (round two): the crown sways more the higher the leaf, and each leaf flutters
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float cut = 0.5;
uniform float sway = 0.022;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y * 0.35, 0.0, 2.5);
	float gust = sin(TIME * 0.9 + w.x * 0.07 + w.z * 0.05) * 0.6 + 0.6;
	VERTEX.x += (sin(TIME * 1.7 + w.x * 0.31) * sway * h) * (0.5 + gust);
	VERTEX.z += (cos(TIME * 1.3 + w.z * 0.27) * sway * h * 0.7) * (0.5 + gust);
	VERTEX.y += sin(TIME * 4.3 + w.x * 2.1 + w.z * 1.7) * 0.012 * h;
}
void fragment() {
	vec4 c = texture(tex, UV) * tint;
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.95;
	BACKLIGHT = c.rgb * 0.25;
}
