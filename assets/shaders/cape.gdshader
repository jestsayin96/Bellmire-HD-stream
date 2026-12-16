shader_type spatial;
render_mode cull_disabled;
// a cloak that hangs: down the back over the shoulder blades and hips, then straight down under its
// own weight, kept clear of the legs. The mesh holds (across -1..1, metres down from the neck, 0);
// scripts/cape.gd feeds the bones' places every frame, all in skeleton space.
uniform vec4 col : source_color = vec4(0.5, 0.05, 0.05, 1.0);
uniform vec3 top_at;
uniform vec3 chest_at;
uniform vec3 hip_at;
uniform vec3 back_dir = vec3(0.0, 0.0, -1.0);
uniform vec3 flat_back = vec3(0.0, 0.0, -1.0);
uniform vec3 legs[20];
uniform float leg_r = 0.09;
uniform float length = 1.1;
uniform float trail = 0.0;
uniform float slope = 0.14;          // how fast it stands off below the hips (more over a robe)

vec3 spine(float s) {
	float a = distance(top_at, chest_at);
	float b = distance(chest_at, hip_at);
	if (s < a) {
		return mix(top_at, chest_at, s / a);
	}
	if (s < a + b) {
		return mix(chest_at, hip_at, (s - a) / b);
	}
	float d = s - a - b;
	return hip_at + vec3(0.0, -d, 0.0) + flat_back * d * (slope + trail);
}

vec3 place(float u, float s) {
	float t = clamp(s / length, 0.0, 1.0);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), flat_back));
	vec3 p = spine(s);
	p += right * u * (0.20 + 0.10 * t);
	p -= back_dir * u * u * 0.075 * (1.0 - t);                          // wraps round the shoulders
	p += flat_back * (0.022 * sin(u * 8.0) * t + 0.025 * t * t * sin(TIME * 2.1 + u * 3.0));
	for (int i = 0; i < 20; i++) {
		vec3 d = p - legs[i];
		if (abs(dot(d, right)) < leg_r + 0.04 && abs(d.y) < leg_r + 0.07) {
			float behind = dot(d, flat_back);
			p += flat_back * max(0.0, leg_r + 0.02 - behind);
		}
	}
	if (p.y < 0.035) {                                                  // lies along the floor
		p += flat_back * (0.035 - p.y);
		p.y = 0.035;
	}
	return p;
}

void vertex() {
	float u = VERTEX.x;
	float s = VERTEX.y;
	vec3 p = place(u, s);
	// the front face of this winding is the one seen from behind the wearer
	NORMAL = normalize(cross(place(u, s + 0.05) - p, place(u + 0.08, s) - p));
	VERTEX = p;
}

void fragment() {
	ALBEDO = col.rgb;
	ROUGHNESS = 0.9;
}
