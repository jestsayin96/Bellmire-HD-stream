extends RefCounted
## What stands at each trouble spot, and which road runs there. WALK_AT="x,z;x,z"  Run like _walk_audit.
func run(h):
	await h.wait(22.0)
	var t = h.town
	for s in OS.get_environment("WALK_AT").split(";", false):
		var a := s.split(",")
		var p := Vector2(float(a[0]), float(a[1]))
		var who: Array = []
		for c in t.find_children("*", "Node3D", true, false):
			var f: String = c.scene_file_path.get_file()
			if f != "" and c.visible:
				var d := Vector2(c.global_position.x, c.global_position.z).distance_to(p)
				if d < 3.2:
					who.append("%s@%.1f,%.1f" % [f.get_basename(), c.global_position.x, c.global_position.z])
		var roads: Array = []
		for sg in t._road_segs:
			var a2 := Vector2(sg[0].x, sg[0].z)
			var b2 := Vector2(sg[1].x, sg[1].z)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a2, b2)) < 2.5:
				roads.append("%s>%s w%.1f" % [a2.snapped(Vector2(0.1, 0.1)), b2.snapped(Vector2(0.1, 0.1)), float(sg[2])])
		var near: Array = []
		for r in t._solid_footprints():
			var d: Vector2 = p - (r[0] as Vector2)
			var he: Vector2 = r[3]
			var gap := Vector2(maxf(absf(d.dot(r[1])) - he.x, 0.0), maxf(absf(d.dot(r[2])) - he.y, 0.0)).length()
			if gap < 1.0:
				near.append("%s/%s %.1f" % [(r[0] as Vector2).snapped(Vector2(0.1, 0.1)), he.snapped(Vector2(0.1, 0.1)), gap])
		print("[DIAG] ", p, " | rects ", "; ".join(near.slice(0, 7)), " | things ", ", ".join(who.slice(0, 10)), " | roads ", "; ".join(roads.slice(0, 3)), " | owners ", _owners(t, p))
	t.get_tree().quit()
# (names of what owns each footprint near the points)
func _owners(t, p: Vector2) -> String:
	var out: Array = []
	for e in t._solid_nodes:
		if (e[1][0] as Vector2).distance_to(p) < 3.0:
			out.append("%s@%s" % [e[0].scene_file_path.get_file().get_basename(), (e[1][0] as Vector2).snapped(Vector2(0.1, 0.1))])
	return ", ".join(out)
