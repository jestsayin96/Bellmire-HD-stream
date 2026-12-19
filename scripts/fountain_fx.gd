extends RefCounted
## Moving water for the square's fountain: the models' water mesh was a frozen shape. It now
## flows (scrolling streaks), the basin ripples, a centre jet rises and eight arcs fall back.

const FLOW := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.10, 0.38, 0.62, 0.75);
uniform vec4 foam : source_color = vec4(0.85, 0.95, 1.0, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = atan(wp.z, wp.x);
	float s = sin(wp.y * 14.0 + TIME * 11.0 + sin(wp.x * 23.0 + wp.z * 19.0) * 2.0);
	float s2 = sin(wp.y * 29.0 + TIME * 17.0 + a * 3.0 + wp.x * 31.0);
	float f = smoothstep(0.55, 1.0, s * 0.6 + s2 * 0.4);
	ALBEDO = mix(deep.rgb, foam.rgb, f);
	ALPHA = mix(deep.a, 1.0, f);
	ROUGHNESS = 0.08;
	EMISSION = foam.rgb * f * 0.18;
}
"""

const BASIN := """
shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.07, 0.30, 0.48, 0.88);
uniform vec4 crest : source_color = vec4(0.75, 0.92, 1.0, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float w = sin(r * 26.0 - TIME * 5.0) * 0.5 + sin(r * 41.0 - TIME * 7.3 + atan(p.y, p.x) * 5.0) * 0.3
		+ sin((p.x + p.y) * 17.0 + TIME * 2.1) * 0.2;
	float c = smoothstep(0.45, 0.95, w);
	float splash = smoothstep(0.16, 0.0, abs(r - 0.66)) * (0.6 + 0.4 * sin(TIME * 13.0 + atan(p.y, p.x) * 24.0));
	float k = clamp(c * 0.7 + splash * 0.6, 0.0, 1.0);
	ALBEDO = mix(deep.rgb, crest.rgb, k);
	ALPHA = mix(deep.a, 1.0, k);
	ROUGHNESS = 0.04;
	METALLIC = 0.15;
	EMISSION = crest.rgb * k * 0.15;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(p.x, 0.0, p.y, 0.0)).xyz * cos(r * 26.0 - TIME * 5.0) * 0.22);
}
"""

static func _mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

static func _drops(at: Vector3, dir: Vector3, spread: float, v: float, n: int, life: float, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = v * 0.92
	pm.initial_velocity_max = v * 1.08
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 1.6)
	var sm := StandardMaterial3D.new()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.78, 0.92, 1.0, 0.8)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 16
	g.height = 16
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	sm.albedo_texture = g
	q.material = sm
	p.draw_pass_1 = q
	p.amount = n
	p.lifetime = life
	p.position = at
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	return p

## put moving water on a fountain model standing at `node`'s origin
static func dress(node: Node3D) -> void:
	var box := AABB()
	var water: Array = []
	var flow := _mat(FLOW)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m != null and m.resource_name.to_lower().contains("water"):
				mi.set_surface_override_material(i, flow)
				var b: AABB = node.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
				box = b if water.is_empty() else box.merge(b)
				water.append(mi)
	if water.is_empty():
		return
	var all := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = node.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
		all = b if first else all.merge(b)
		first = false
	var r := minf(all.size.x, all.size.z) * 0.5
	if r < 1.8:
		return                       # a plain well: its bucket water only needed to move
	var top := box.end.y
	var holder := Node3D.new()
	holder.name = "FountainWater"
	node.add_child(holder)
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * r * 1.74
	disc.mesh = pm
	disc.material_override = _mat(BASIN)
	disc.position = Vector3(0, 0.92, 0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(disc)
	# the centre jet, from the top of the model, and eight arcs that land in the basin
	holder.add_child(_drops(Vector3(0, top, 0), Vector3.UP, 7.0, 4.2, 160, 0.95, 0.16))
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		holder.add_child(_drops(Vector3(0, top - 0.35, 0) + out * 0.3, (out * 0.55 + Vector3.UP).normalized(), 3.0, 2.7, 40, 0.75, 0.13))
		holder.add_child(_drops(Vector3(0, 0.98, 0) + out * r * 0.57, Vector3.UP, 38.0, 1.3, 10, 0.3, 0.09))
