extends RefCounted
## Phase D cosmetics built on the fitted bodies: the veteran tabard, a designed banner, the statue and pet outfits.
## Each worn one has a case in tools/_fit_test.gd and is offered only while data/fit_verified.json lists its shape.

const UB := preload("res://scripts/universal_body.gd")
const FIELDS := {"red": Color(0.62, 0.08, 0.08), "blue": Color(0.10, 0.22, 0.60), "green": Color(0.10, 0.42, 0.18), "black": Color(0.08, 0.08, 0.09),
		"white": Color(0.90, 0.89, 0.85), "purple": Color(0.34, 0.12, 0.48), "gold": Color(0.85, 0.66, 0.18), "teal": Color(0.08, 0.45, 0.45)}
const CHARGES := {"star": "★", "moon": "☾", "sun": "☀", "crown": "♛", "heart": "♥", "sword": "⚔", "flower": "✿", "skull": "☠", "cross": "✚", "note": "♪"}

static func _mat(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

static func _panel(at: Node3D, size: Vector3, pos: Vector3, col: Color, glow := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.subdivide_width = 3       # a flat cloth has a middle too: the fit test measures from points
	bm.subdivide_height = 3
	mi.mesh = bm
	mi.material_override = _mat(col, glow)
	mi.position = pos
	at.add_child(mi)

static func clear(body: Node3D, name: String) -> void:
	var sk := Gear.skeleton(body)
	if sk == null:
		return
	var old := sk.get_node_or_null(NodePath(name))
	if old != null:
		old.free()

## a tabard of the guild's cloth with one star for each month subscribed (up to twelve)
static func tabard(body: Node3D, months: int) -> void:
	var sk := Gear.skeleton(body)
	if sk == null or not body.has_meta("universal"):
		return
	clear(body, "eq_tabard")
	var y := sk.get_bone_global_rest(sk.find_bone("spine_02")).origin.y
	var z := 0.0
	for dy in [-0.10, 0.0, 0.10]:
		z = maxf(z, UB.surface_z(body, y + dy, true))
	var at := UB._on_bone(sk, "eq_tabard", "spine_02", Vector3(0, y, z + 0.008))
	_panel(at, Vector3(0.20, 0.30, 0.012), Vector3.ZERO, Color(0.45, 0.06, 0.09))
	_panel(at, Vector3(0.215, 0.024, 0.014), Vector3(0, 0.15, 0), Color(0.85, 0.66, 0.18))
	_panel(at, Vector3(0.215, 0.024, 0.014), Vector3(0, -0.15, 0), Color(0.85, 0.66, 0.18))
	for i in clampi(months, 1, 12):
		var star := Label3D.new()
		star.text = "★"
		star.font_size = 64
		star.pixel_size = 0.00085
		star.modulate = Color(1.0, 0.84, 0.3)
		star.outline_size = 0
		star.double_sided = false
		star.position = Vector3(-0.058 + 0.058 * float(i % 3), 0.095 - 0.062 * float(i / 3), 0.009)
		at.add_child(star)

## the viewer's own arms on a pole at their back: a field colour and a charge
static func heraldry(body: Node3D, field: String, charge: String) -> void:
	var sk := Gear.skeleton(body)
	if sk == null or not body.has_meta("universal"):
		return
	clear(body, "eq_heraldry")
	var y := sk.get_bone_global_rest(sk.find_bone("spine_03")).origin.y
	var z := UB.surface_z(body, y, false)
	var at := UB._on_bone(sk, "eq_heraldry", "spine_03", Vector3(0, y, z - 0.008))
	_panel(at, Vector3(0.025, 0.62, 0.025), Vector3(0, 0.38, 0), Color(0.30, 0.20, 0.10))
	var col: Color = FIELDS.get(field, FIELDS["red"])
	_panel(at, Vector3(0.36, 0.42, 0.012), Vector3(0, 0.70, 0), col)
	var ink := Color(0.1, 0.1, 0.1) if col.get_luminance() > 0.55 else Color(1.0, 0.95, 0.8)
	for side in [1.0, -1.0]:
		var lb := Label3D.new()
		lb.text = String(CHARGES.get(charge, CHARGES["star"]))
		lb.font_size = 96
		lb.pixel_size = 0.0028
		lb.modulate = ink
		lb.outline_size = 0
		lb.position = Vector3(0, 0.70, 0.008 * side)
		lb.rotation.y = 0.0 if side > 0.0 else PI
		lb.double_sided = false
		at.add_child(lb)

## "a blue moon" -> ["blue", "moon"]; anything unknown falls back to a red star
static func read_arms(words: String) -> Array:
	var w := words.to_lower()
	var field := "red"
	var charge := "star"
	for k in FIELDS:
		if w.contains(k):
			field = k
			break
	for k in CHARGES:
		if w.contains(k):
			charge = k
			break
	return [field, charge]

## a hat and a little cloak for a familiar. NOT offered yet: an animal's head has no fit test (shape "pet/hat")
static func pet_outfit(pet: Node3D, col: Color) -> void:
	var old := pet.get_node_or_null("outfit")
	if old != null:
		old.free()
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in pet.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = pet.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var n := Node3D.new()
	n.name = "outfit"
	pet.add_child(n)
	var head := Vector3(0, box.end.y, box.end.z * 0.6)
	_panel(n, Vector3(box.size.x * 0.7, 0.02, box.size.x * 0.7), head, col.darkened(0.3))
	_panel(n, Vector3(box.size.x * 0.4, box.size.y * 0.16, box.size.x * 0.4), head + Vector3(0, box.size.y * 0.09, 0), col)
	_panel(n, Vector3(box.size.x * 0.9, 0.02, box.size.z * 0.45), Vector3(0, box.end.y * 0.78, -box.size.z * 0.05), col)

## a likeness in stone on a plinth. Returns the root to place in the world.
static func statue(cls: String, female: bool, who: String) -> Node3D:
	var root := Node3D.new()
	var stone := _mat(Color(0.66, 0.64, 0.60))
	stone.cull_mode = BaseMaterial3D.CULL_BACK
	_panel(root, Vector3(1.5, 0.3, 1.5), Vector3(0, 0.15, 0), Color(0.42, 0.40, 0.37))
	_panel(root, Vector3(1.1, 0.8, 1.1), Vector3(0, 0.7, 0), Color(0.52, 0.50, 0.47))
	var body := UB.hero(cls, female, 1)
	if body != null:
		body.position = Vector3(0, 1.1, 0)
		root.add_child(body)
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = stone
		var ap := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null:
			# stand it as a person stands, then hold: without this it is raised in the model's arms-out pose
			body.tree_entered.connect(func() -> void:
				var still := func() -> void:
					if ap.has_animation("Idle"):
						ap.play("Idle")
						ap.advance(0.6)
						ap.pause()
				still.call_deferred())
	var lb := Label3D.new()
	lb.text = who
	lb.font_size = 40
	lb.pixel_size = 0.007
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(1.0, 0.9, 0.55)
	lb.outline_size = 10
	lb.position = Vector3(0, 3.75, 0)
	root.add_child(lb)
	return root
