extends SceneTree
## Measures the chest plate against the hero body so PLATE_SCALE / PLATE_POS are fitted, not guessed.
var _t: Node3D
var _f := 0
var _stage := 0
func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
func _aabb(nodes: Array) -> AABB:
	var out := AABB()
	var first := true
	for mi in nodes:
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.mesh.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out
func _body(root_n: Node) -> AABB:
	var l: Array = []
	for c in root_n.find_children("*", "MeshInstance3D", true, false):
		var nm := String(c.name)
		if nm.contains("Body") and not String(c.get_parent().name).begins_with("eq_"):
			l.append(c)
	return _aabb(l)
func _process(_d: float) -> bool:
	_f += 1
	var nav = _t.get("nav")
	if _stage == 0:
		if _f < 60 or nav == null or not nav.ready_ok or not nav.synced():
			return false
		var i := 0
		for c in ["knight", "mage", "ranger", "cleric"]:
			_t.chat_line(str(3001 + i), "Plate" + str(i), "!enlist " + c)
			i += 1
		_stage = 1
		_f = 0
		return false
	if _stage == 1 and _f == 40:
		var ro = _t.get("roster")
		var hs: Dictionary = _t.get("heroes")
		for i in range(4):
			var u := str(3001 + i)
			if not hs.has(u):
				continue
			var h: Dictionary = ro.get_hero(u)
			for tier in [1, 2, 4, 5]:
				h["armour"] = tier
				var b = hs[u]
				b.refresh()
				var sk = Gear.skeleton(b._mdl)
				var pl = sk.get_node_or_null("eq_plate")
				var pa := AABB()
				if pl:
					pa = _aabb(pl.find_children("*", "MeshInstance3D", true, false))
				if pl:
					var hol = pl.get_child(0)
					var mm = hol.get_child(0)
					print("X att_scale=", pl.global_transform.basis.get_scale(), " hol_scale=", hol.global_transform.basis.get_scale(), " m_scale=", mm.global_transform.basis.get_scale(), " mesh_children=", mm.get_child_count(), " cls=", mm.get_class())
				var ba := _body(b._mdl)
				print("P hero=%d tier=%d plate=%s body=%s" % [i, tier, pl != null, ""], " plate_pos=", pa.position, " plate_size=", pa.size, " body_pos=", ba.position, " body_size=", ba.size)
		_stage = 2
	if _stage == 2:
		quit()
	return false
