extends SceneTree
## Reachability audit after the v3 world remake: can a walker get from the square to every site the game sends people to?
## run: godot --headless --path . --script res://tools/_reach_audit.gd
var _t: Node3D
var _f := 0
var _done := false

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _gap(nav, from: Vector3, to: Vector3) -> Array:
	var p: PackedVector3Array = nav.path(from, to)
	if p.size() == 0:
		return [-1.0, 0, Vector3.ZERO]
	var last := p[p.size() - 1]
	var len := 0.0
	for i in range(1, p.size()):
		len += Vector2(p[i].x - p[i - 1].x, p[i].z - p[i - 1].z).length()
	return [Vector2(last.x - to.x, last.z - to.z).length(), len, last]

func _process(_d: float) -> bool:
	_f += 1
	if _done or _f < 60:
		return false
	var nav = _t.get("nav")
	if nav == null or not nav.ready_ok or not nav.synced():
		if _f % 60 == 0:
			print("waiting for nav... frame ", _f)
		if _f > 1800:
			print("AUDIT: nav never became ready")
			quit()
		return false
	_done = true
	var mp: Vector3 = _t.get("_market_pos")
	var v = _t.get("valley")
	print("AUDIT nav ok bake_ms=", nav.bake_ms, " market=", mp, " valley=", v != null)
	var bad := 0
	var rows: Array = []
	if v != null:
		var sites: Dictionary = v.get("sites")
		for k in sites.keys():
			var s: Dictionary = sites[k]
			var d: Vector3 = s["door"]
			var g := _gap(nav, mp, d)
			var tag := "ok"
			if g[0] < 0.0 or g[0] > 3.0:
				tag = "UNREACHABLE"
				bad += 1
			rows.append("%-24s kind=%-9s door=(%.0f,%.0f) gap=%.1f len=%.0f %s" % [k, s.get("kind", ""), d.x, d.z, g[0], g[1], tag])
		var a: Dictionary = v.get("arena")
		if not a.is_empty():
			for i in range(0, 12):
				var st: Vector3 = v.call("arena_stand", i)
				var g := _gap(nav, mp, st)
				var tag := "ok"
				if g[0] < 0.0 or g[0] > 2.5:
					tag = "UNREACHABLE"
					bad += 1
				rows.append("arena_stand[%d] (%.0f,%.0f) gap=%.1f len=%.0f %s" % [i, st.x, st.z, g[0], g[1], tag])
		var camps: Array = v.get("camps")
		for i in range(camps.size()):
			var c: Vector3 = camps[i]
			var g := _gap(nav, mp, c)
			var tag := "ok"
			if g[0] < 0.0 or g[0] > 4.0:
				tag = "UNREACHABLE"
				bad += 1
			rows.append("camp[%d] (%.0f,%.0f) gap=%.1f len=%.0f %s" % [i, c.x, c.z, g[0], g[1], tag])
	var sc: Vector3 = _t.get("_scar")
	var gs := _gap(nav, mp, sc)
	rows.append("scar (%.0f,%.0f) gap=%.1f len=%.0f" % [sc.x, sc.z, gs[0], gs[1]])
	for r in rows:
		print("AUDIT ", r)
	# can a hero body route to the arena the way rally.gd asks it to?
	var hs = _t.get("heroes")
	print("AUDIT heroes in town: ", (hs as Dictionary).size() if hs is Dictionary else -1)
	var rl = _t.get("rally")
	print("AUDIT rally node: ", rl != null, " arena_info: ", (rl.call("_arena_info") as Dictionary).size() if rl != null else -1)
	print("AUDIT bad=", bad)
	quit()
	return true
