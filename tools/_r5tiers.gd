extends RefCounted
## every building model, every tier: a row per family, plus how far its lowest point sits from the pivot
func run(h):
	await h.wait(10.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town, Vector2i(1600, 1000))
	var fam := {}
	for f in DirAccess.get_files_at("res://assets/buildings"):
		if f.ends_with(".glb.import"):
			var n := f.trim_suffix(".glb.import")
			var i := n.rfind("_t")
			var key := n.substr(0, i) if i > 0 and n.substr(i + 2).is_valid_int() else ""
			if key != "":
				if not fam.has(key):
					fam[key] = []
				fam[key].append(n)
	var keys := fam.keys()
	keys.sort()
	var page := 0
	var row := 0
	var bad := 0
	var total := 0
	for k in keys:
		var list: Array = fam[k]
		list.sort()
		var x := 0.0
		for n in list:
			var m: Node3D = load("res://assets/buildings/%s.glb" % n).instantiate()
			st.add(m, Vector3.ZERO, 0.0)
			var b: AABB = h.town._mesh_box(m)
			var low := b.position.y - m.global_position.y
			var w := maxf(b.size.x, b.size.z)
			var s := minf(1.0, 7.0 / maxf(w, 0.1))
			m.scale = Vector3.ONE * s
			m.position = Vector3(x, (2 - row) * 8.0, 0)
			m.rotation.y = 0.5
			st.label(m, n.trim_prefix("town_"), 0.2)
			x += 8.0
			total += 1
			if low > 0.15 or low < -0.8:
				bad += 1
				print("[TIER] %s lowest=%.2f size=%s" % [n, low, b.size.snappedf(0.1)])
		row += 1
		if row == 3 or k == keys[-1]:
			st.frame(Vector3(16, 11, 0), 27.0, 8.0)
			await st.shot(h, "%s/p%02d.png" % [OS.get_environment("SHOT_DIR"), page])
			st.clear()
			page += 1
			row = 0
			await h.wait(0.3)
	print("[TIER] families=%d models=%d off_ground=%d pages=%d" % [keys.size(), total, bad, page])
	h.get_tree().quit()
