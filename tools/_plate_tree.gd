extends SceneTree
func _initialize() -> void:
	for f in ["leather", "metal", "golden"]:
		var ps := load("res://assets/gear/armour/armor_%s.glb" % f) as PackedScene
		var n := ps.instantiate()
		var st: Array = [n]
		while not st.is_empty():
			var c: Node = st.pop_back()
			var extra := ""
			if c is MeshInstance3D:
				var mi := c as MeshInstance3D
				extra = " mesh=%s aabb=%s surfs=%d" % [mi.mesh, mi.mesh.get_aabb() if mi.mesh else "-", mi.mesh.get_surface_count() if mi.mesh else 0]
			print("T ", f, " ", c.get_path_to(n) if c != n else ".", " ", c.get_class(), extra, " xf=", (c as Node3D).transform if c is Node3D else "")
			for g in c.get_children():
				st.append(g)
	quit()
