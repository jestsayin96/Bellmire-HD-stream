extends RefCounted
## every helm shape on a bare hero head, male and female: front, side, back
func run(h):
	await h.wait(8.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town, Vector2i(1600, 900))
	var UB = load("res://scripts/universal_body.gd")
	var HW = load("res://scripts/headwear.gd")
	var shapes := ["guard_helm", "open_helm", "plumed_helm", "great_helm", "horned_helm", "bell_coif"]
	for female in [false, true]:
		for c in shapes.size():
			for row in 3:
				var b: Node3D = UB.hero("rogue", female, 1)
				for mi in b.find_children("*", "MeshInstance3D", true, false):
					if String(mi.name).contains("Hood"):
						mi.visible = false
				var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
				HW.wear(b, sk, shapes[c], Color(0.62, 0.65, 0.70), "eq_helm")
				st.add(b, Vector3(c * 1.3, (2 - row) * 0.75 - 1.6, -row * 0.0 + (2 - row) * 0.0), [0.0, PI / 2.0, PI][row])
				if row == 0:
					st.label(b, shapes[c], 2.35)
		# rows are whole bodies stacked 2.1 m apart, framed on all three
		var i := 0
		for n: Node3D in st.stuff.get_children():
			var row := i % 3
			n.position.y = (2 - row) * 2.25
			i += 1
		st.frame(Vector3(3.2, 3.3, 0), 12.0, 0.0)
		await st.shot(h, "res://renders/audit/helms_%s.png" % ("f" if female else "m"))
		st.clear()
		await h.wait(0.2)
	h.get_tree().quit()
