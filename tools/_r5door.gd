extends SceneTree
## every building model: each door leaf against its frame, before and after town.gd's alignment
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 2:
		return false
	var town = load("res://scripts/town.gd").new()
	var worst := 0.0
	var bad := []
	var doors := 0
	var files := 0
	for f in DirAccess.get_files_at("res://assets/buildings"):
		if not f.ends_with(".glb"):
			continue
		var n: Node3D = load("res://assets/buildings/" + f).instantiate()
		root.add_child(n)
		town._align_doors(n)
		files += 1
		var all: Array = n.find_children("*", "Node3D", true, false)
		for d in all:
			if not String(d.name).begins_with("Door_") or String(d.name).begins_with("DoorFrame"):
				continue
			var db: AABB = town._mesh_box(d)
			if db.size == Vector3.ZERO:
				continue
			doors += 1
			var best := 1e9
			for fr in all:
				if String(fr.name).begins_with("DoorFrame"):
					var fb: AABB = town._mesh_box(fr)
					var off: Vector3 = fb.get_center() - db.get_center()
					off.y = 0.0
					best = minf(best, off.length())
			if best > 0.12:
				bad.append("%s:%s off=%s" % [f, d.name, "no frame" if best > 1e8 else "%.2f" % best])
			else:
				worst = maxf(worst, best)
		n.free()
	print("[DOOR] models=%d doors=%d moved=%d off_frame=%d worst_ok=%.2f" % [files, doors, town._doors_moved, bad.size(), worst])
	for b in bad.slice(0, 40):
		print("[DOOR] ", b)
	town.free()
	quit()
	return true
