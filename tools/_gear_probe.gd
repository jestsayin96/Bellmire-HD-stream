extends SceneTree
## Does a hero's held weapon, off-hand and armour actually attach to the body in the built town?
var _t: Node3D
var _f := 0
var _stage := 0
const CLASSES := ["knight", "mage", "ranger", "cleric"]

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _aabb_of(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.mesh.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out

func _process(_d: float) -> bool:
	_f += 1
	var nav = _t.get("nav")
	if _stage == 0:
		if _f < 60 or nav == null or not nav.ready_ok or not nav.synced():
			return false
		var i := 0
		for c in CLASSES:
			var u := str(2001 + i)
			_t.chat_line(u, "Probe" + u, "!enlist " + c)
			i += 1
		_stage = 1
		_f = 0
		return false
	if _stage == 1 and _f == 40:
		var ro = _t.get("roster")
		var hs: Dictionary = _t.get("heroes")
		var i := 0
		for c in CLASSES:
			var u := str(2001 + i)
			i += 1
			for tier in [0, 2, 4]:
				var h: Dictionary = ro.get_hero(u)
				h["weapon"] = tier
				h["armour"] = tier
				if not hs.has(u):
					print("G ", c, " NO BODY")
					continue
				var b = hs[u]
				b.refresh()
				var sk = Gear.skeleton(b._mdl)
				var w = sk.get_node_or_null("eq_weapon") if sk else null
				var o = sk.get_node_or_null("eq_offhand") if sk else null
				var wa := _aabb_of(w) if w else AABB()
				print("G %s tier=%d weapon_path=%s attached=%s size=%s offhand=%s handbone=%d" % [c, tier, ro.weapon_mesh(h), w != null, wa.size, o != null, sk.find_bone("handslot.r") if sk else -9])
		_stage = 2
	if _stage == 2:
		quit()
	return false
