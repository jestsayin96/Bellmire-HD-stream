extends RefCounted
## Colour for the flat-material bodies (19 Dec). The purpose-built creatures and the minibosses
## carry four named slots - body, bone, dark, glow - all in muted near-greys, so they read grey
## and alike on stream. Each gets its own palette here: a strong body colour, a pale second, a
## tinted dark and lit eyes/accents. Fixed per name, so a creature always looks the same.

## [body, bone, dark, glow] for the everyday creatures; anything else gets its own hue below
const BOOK := {
	"bowman": ["2f6b3a", "d9c9a0", "3a2a18", "ffd23a"],
	"cutthroat": ["5b2a86", "c9b8d8", "17101f", "ff2bd0"],
	"gloombat": ["4b2f8f", "a893d8", "120c22", "ff3d3d"],
	"gravecaller": ["1f8f6a", "d8e8c8", "0e2a22", "4dffb0"],
	"hewer": ["9a5a24", "e4d2ac", "2e2016", "ff8a1f"],
	"lurker": ["3f7d22", "b7c96a", "14240c", "eaff3a"],
	"pitwyrm": ["a8361f", "e0b48a", "2c100a", "ffb000"],
	"scarrat": ["7d3b52", "e3a0a8", "2a1018", "ff4d6d"],
	"sentinel": ["2c4f8c", "c9ccd6", "141c2e", "5ad1ff"],
	"silkmother": ["2a2438", "d8d2e8", "0d0a14", "c04dff"],
	"slimeling": ["3fbf4a", "b6ff9a", "12401a", "eaff6a"],
	"spiderling": ["6a1f1f", "d8c0a0", "1c0a0a", "ff5a2a"],
}
const BY_FILE_TINT := {"gelp": Color(0.55, 1.35, 1.6), "glub": Color(1.6, 0.8, 0.45), "goleling": Color(0.75, 1.0, 1.7),
	"alpaking": Color(1.7, 1.05, 0.55), "hywirl": Color(1.35, 0.6, 1.7), "pinkblob": Color(1.7, 0.7, 1.05),
	"greenblob": Color(1.0, 1.9, 0.6), "greenspiky": Color(1.7, 1.7, 0.5), "ghost": Color(1.9, 2.6, 3.0),
	"wraith": Color(1.3, 0.8, 2.4), "wizard": Color(0.9, 0.9, 2.3), "squidle": Color(0.9, 1.3, 2.0)}

static var _cache := {}

static func _mat(col: Color, glow: float, rim: bool) -> StandardMaterial3D:
	var key := "%s/%s" % [col.to_html(), glow]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.75
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		if rim:
			m.rim_enabled = true
			m.rim = 0.35
			m.rim_tint = 0.6
		_cache[key] = m
	return _cache[key]

static func palette(key: String) -> Array:
	if BOOK.has(key):
		var b: Array = BOOK[key]
		return [Color(b[0]), Color(b[1]), Color(b[2]), Color(b[3])]
	# the golden ratio walks the hue wheel, so neighbours in the list never match
	var n: int = absi(hash(key))
	var h := fposmod(float(n % 997) * 0.618034, 1.0)
	var second := fposmod(h + [0.08, 0.5, -0.1, 0.33][n % 4], 1.0)
	return [Color.from_hsv(h, 0.68, 0.58 if n % 3 else 0.42), Color.from_hsv(second, 0.32, 0.86),
		Color.from_hsv(h, 0.55, 0.16), Color.from_hsv(fposmod(h + 0.5, 1.0), 0.85, 1.0)]

## paint a body by its model path; returns true when it did anything
static func paint(body: Node, path: String) -> bool:
	var file := path.get_file().get_basename()
	if path.contains("/monsters/creatures/") or path.contains("/monsters/minibosses/"):
		var pal := palette(file.trim_suffix("_chibi"))
		for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m == null:
					continue
				var nm := m.resource_name.to_lower()
				var slot := -1
				for s in ["body", "bone", "dark", "glow"]:
					if nm.contains("_" + s):
						slot = ["body", "bone", "dark", "glow"].find(s)
				if slot < 0 and nm.ends_with("ov"):
					slot = i % 3
				if slot >= 0:
					mi.set_surface_override_material(i, _mat(pal[slot], 2.6 if slot == 3 else 0.0, slot < 2))
		return true
	var lower := file.to_lower()
	for k: String in BY_FILE_TINT:
		if lower.contains(k):
			for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var m := mi.get_active_material(i) as BaseMaterial3D
					if m != null:
						var d: BaseMaterial3D = m.duplicate()
						d.albedo_color = d.albedo_color * (BY_FILE_TINT[k] as Color)
						mi.set_surface_override_material(i, d)
			return true
	return false

## the pet drake's model has no colours at all
static func drake(body: Node) -> void:
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			var nm := m.resource_name.to_lower() if m != null else ""
			var col := Color("c23b2a")
			if nm.contains("belly") or nm.contains("light") or i == 1:
				col = Color("f0b24a")
			elif nm.contains("eye") or nm.contains("black") or i >= 3:
				col = Color("2a1410")
			elif i == 2:
				col = Color("7a1f1a")
			mi.set_surface_override_material(i, _mat(col, 0.0, true))
