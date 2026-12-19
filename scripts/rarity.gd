extends RefCounted
## Rarity you can read on the item itself (master prompt 2, 18 Dec). The same five colours as the hub and the icons:
## uncommon white, rare blue, very rare purple, legendary tangerine, artifact bright red. A thin rim of light over the
## piece's own look; very rare and above glow and shed motes. Common and below are left exactly as they are.

const HUE := {"uncommon": Color(1.0, 1.0, 1.0), "rare": Color(0.30, 0.55, 1.0), "very rare": Color(0.70, 0.35, 1.0),
		"legendary": Color(1.0, 0.55, 0.12), "artifact": Color(1.0, 0.13, 0.10)}
const RIM := {"uncommon": 0.30, "rare": 0.55, "very rare": 0.75, "legendary": 0.95, "artifact": 1.20}
const FILL := {"uncommon": 0.05, "rare": 0.09, "very rare": 0.12, "legendary": 0.14, "artifact": 0.18}
const MOTES := {"very rare": 8, "legendary": 14, "artifact": 22}

const CODE := """shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;
uniform vec3 hue : source_color;
uniform float rim = 1.0;
uniform float fill = 0.1;
uniform float pulse = 0.0;
void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	float beat = 1.0 + pulse * 0.35 * sin(TIME * 3.0);
	ALBEDO = hue * (edge * rim + fill) * beat;
}
"""

static var _shader: Shader
static var _mats := {}
static var _mote: SphereMesh

static func material(rarity: String, worn := false) -> ShaderMaterial:
	var key := rarity + ("/worn" if worn else "")
	if not _mats.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CODE
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("hue", HUE[rarity])
		m.set_shader_parameter("rim", RIM[rarity] * (0.6 if worn else 1.0))
		m.set_shader_parameter("fill", FILL[rarity] * (0.1 if worn else 1.0))
		m.set_shader_parameter("pulse", 1.0 if MOTES.has(rarity) else 0.0)
		_mats[key] = m
	return _mats[key]

## put a rarity on everything drawn under `piece` (or take it off again)
static func dress(piece: Node, rarity: String) -> void:
	if piece == null or not is_instance_valid(piece):
		return
	var meshes: Array = piece.find_children("*", "MeshInstance3D", true, false)
	if piece is MeshInstance3D:
		meshes.append(piece)
	var old := piece.get_node_or_null("rarity_motes")
	if old != null:
		old.free()
	var on := HUE.has(rarity)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in meshes:
		mi.material_overlay = material(rarity) if on else null
		if on and mi.mesh != null and piece is Node3D and mi.is_inside_tree():
			var b: AABB = (piece as Node3D).global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if not on or not MOTES.has(rarity) or first or not (piece is Node3D):
		return
	if _mote == null:
		_mote = SphereMesh.new()
		_mote.radius = 0.5
		_mote.height = 1.0
		_mote.radial_segments = 4
		_mote.rings = 2
	var p := CPUParticles3D.new()
	p.name = "rarity_motes"
	p.mesh = _mote
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = HUE[rarity]
	p.material_override = sm
	p.amount = int(MOTES[rarity])
	p.lifetime = 1.1
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box.size * 0.5
	p.position = box.get_center()
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, 0.25, 0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.18
	var world: float = maxf(0.001, (piece as Node3D).global_transform.basis.get_scale().x) if piece.is_inside_tree() else 1.0
	p.scale_amount_min = 0.012 / world
	p.scale_amount_max = 0.028 / world
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	piece.add_child(p)

## what a hero's held weapon or worn armour is: the named piece's own rarity, else the tier's
static func of_piece(piece: Dictionary, tier: int) -> String:
	var r := String(piece.get("rarity", ""))
	if r != "":
		return r.to_lower()
	return String(["", "common", "uncommon", "rare", "very rare", "legendary"][clampi(tier, 0, 5)])
