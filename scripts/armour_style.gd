extends RefCounted
## Armour that looks like what it is (19 Dec). Each tier has its own surface - stitched leather,
## chain mail, steel plate, engraved plate, dragon scale - and its own silhouette: pieces fixed to
## the bones are added on top (gorget, layered pauldrons, chest gem, plume, shoulder blades).
## Textures are generated here, so there is nothing to licence.

static var _tex := {}

static func _height(kind: String, x: int, y: int, n: FastNoiseLite) -> float:
	match kind:
		"mail":       # rows of overlapping rings, every other row shifted
			var row := y / 8
			var px := float((x + (8 if row % 2 else 0)) % 16) - 7.5
			var py := float(y % 8) - 3.5
			var d := sqrt(px * px * 0.55 + py * py * 1.7)
			return clampf(1.0 - absf(d - 4.2) / 1.8, 0.0, 1.0)
		"scale":      # overlapping rounded scales
			var row := y / 16
			var px := float((x + (8 if row % 2 else 0)) % 16) - 7.5
			var py := float(y % 16)
			return clampf(1.0 - (px * px / 80.0 + py * py / 330.0), 0.0, 1.0)
		"leather":
			var seam := 0.0 if x % 64 > 2 and y % 64 > 2 else -0.5
			var stitch := 0.6 if (x % 64 == 6 and y % 8 < 4) or (y % 64 == 6 and x % 8 < 4) else 0.0
			return clampf(0.55 + n.get_noise_2d(x * 3.0, y * 3.0) * 0.5 + seam + stitch, 0.0, 1.0)
		"engraved":
			var v := sin(x * TAU / 32.0) * sin(y * TAU / 32.0)
			return clampf(0.8 - (0.45 if absf(absf(v) - 0.35) < 0.07 else 0.0) + n.get_noise_2d(x, y * 8.0) * 0.12, 0.0, 1.0)
		_:            # plate: brushed, a riveted band
			var rivet := 0.25 if Vector2(float(x % 32) - 16.0, float(y % 64) - 8.0).length() < 2.6 else 0.0
			return clampf(0.72 + n.get_noise_2d(x * 1.0, y * 9.0) * 0.18 + rivet, 0.0, 1.0)

static func _textures(kind: String) -> Array:
	if not _tex.has(kind):
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.08
		var h := Image.create(64, 128, false, Image.FORMAT_RGB8)
		var a := Image.create(64, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 64:
				var v := _height(kind, x, y, n)
				h.set_pixel(x, y, Color(v, v, v))
				var shade := 0.55 + 0.45 * v
				a.set_pixel(x, y, Color(shade, shade, shade))
		h.bump_map_to_normal_map(5.0)
		h.generate_mipmaps()
		a.generate_mipmaps()
		_tex[kind] = [ImageTexture.create_from_image(a), ImageTexture.create_from_image(h)]
	return _tex[kind]

static func surface(m: StandardMaterial3D, tier: int, robe: bool) -> void:
	var kind: String = ["leather", "leather", "mail", "plate", "engraved", "scale"][clampi(tier, 0, 5)]
	if robe:
		kind = "leather"
	var t := _textures(kind)
	m.albedo_texture = t[0]
	m.normal_enabled = true
	m.normal_texture = t[1]
	m.normal_scale = 0.55 if kind in ["mail", "leather"] else 0.75
	m.uv1_scale = Vector3.ONE * (10.0 if kind == "mail" else 6.0)
	m.albedo_color = m.albedo_color.lightened(0.18)          # the texture darkens it again
	if kind != "leather":
		m.metallic = minf(m.metallic, 0.75)
		m.roughness = 0.52

static func _mat(col: Color, metal: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = 0.38 if metal > 0.4 else 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

static func _bit(at: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = Transform3D(Basis.from_euler(rot) * Basis.from_scale(sc), pos)
	at.add_child(mi)

static func _ring(r: float, w: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - w
	t.outer_radius = r
	t.rings = 20
	t.ring_segments = 6
	return t

static func _dome(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r
	s.is_hemisphere = true
	s.radial_segments = 14
	s.rings = 6
	return s

static func _spike(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 6
	return c

## the small pieces that finish a tier: a gorget, a chest jewel, a plume, horns. `body` is the dressed UniversalBody.
static func trim(body: Node3D, sk: Skeleton3D, tier: int, robe: bool, metal: Material) -> void:
	if tier < 2 or sk.find_bone("neck_01") < 0:
		return
	var gold := _mat(Color(0.86, 0.66, 0.28), 0.8)
	var accent := _mat(Color(0.30, 0.52, 0.85) if tier == 4 else Color(0.72, 0.12, 0.08), 0.2, 0.35)
	var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin
	var chest := sk.get_bone_global_rest(sk.find_bone("spine_03")).origin
	var at: Node3D = UniversalBody._on_bone(sk, "eq_ov_gorget", "neck_01", neck + Vector3(0, -0.015, 0.0))
	_bit(at, _ring(0.085, 0.028), gold if tier >= 4 else metal, Vector3.ZERO, Vector3(0.22, 0, 0), Vector3(1.05, 1.0, 1.0))
	if tier < 4:
		return
	var y := chest.y + 0.07
	var z := UniversalBody.surface_z(body, y, true)
	if z < 0.02:
		z = chest.z + 0.13
	var g: Node3D = UniversalBody._on_bone(sk, "eq_ov_gem", "spine_03", Vector3(0, y, z + 0.008))
	_bit(g, _ring(0.040, 0.010), gold, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	var gem := SphereMesh.new()
	gem.radius = 0.028
	gem.height = 0.056
	gem.radial_segments = 6
	gem.rings = 3
	_bit(g, gem, accent, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.5))
	var helm := sk.get_node_or_null("eq_helm")
	# round five: the monk's straw cone is worn as eq_helm too - no plume grows out of a hat
	if helm != null and helm.visible and not robe and not (UniversalBody.HEROES.get(body.get_meta("class", ""), {}) as Dictionary).has("straw"):
		var head := sk.get_bone_global_rest(sk.find_bone("Head")).origin
		var c: Node3D = UniversalBody._on_bone(sk, "eq_ov_plume", "Head", head + Vector3(0, 0.27, -0.01))
		for k in 9:
			var a := lerpf(0.35, -1.9, k / 8.0)
			_bit(c, _spike(0.03, 0.13 if tier == 4 else 0.17), accent,
				Vector3(0, cos(a) * 0.045, sin(a) * 0.12), Vector3(a - 0.3, 0, 0), Vector3(0.45, 1, 1))
