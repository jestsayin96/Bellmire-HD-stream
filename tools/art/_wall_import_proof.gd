# ART lane. Proof that the committed town_wall_t1..t3 .glb files actually IMPORT and LOAD in
# engine, and that each one's aggregate mesh AABB lands inside the unit cube [-0.5,0.5] so
# _build_wall's MultiMesh scaling draws it at the right size.
# A PASS WITH THE SUBJECT ABSENT IS IMPOSSIBLE HERE: zero MeshInstance3D nodes, or zero
# surfaces, or a zero-volume AABB is reported as a FAIL, not skipped.
extends SceneTree

# NOTE, 29 Nov: do NOT use global_transform here. These nodes are instantiated and never added
# to the scene tree, and Node3D.global_transform returns IDENTITY off-tree ("Condition
# !is_inside_tree() is true. Returning: Transform3D()"). That silently dropped every node's
# authored scale and reported the metre-space envelope as if it were unit space - a RED that
# described my harness, not the meshes. The parent transform is threaded through by hand instead.
func _aabb(n: Node, parent_xf: Transform3D, acc: Dictionary) -> void:
	var here: Transform3D = parent_xf
	if n is Node3D:
		here = parent_xf * (n as Node3D).transform
	if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0:
		var a: AABB = n.mesh.get_aabb()
		var xf: Transform3D = here
		for i in range(8):
			var c: Vector3 = xf * a.get_endpoint(i)
			if acc["n"] == 0:
				acc["lo"] = c
				acc["hi"] = c
			else:
				acc["lo"] = Vector3(min(acc["lo"].x,c.x), min(acc["lo"].y,c.y), min(acc["lo"].z,c.z))
				acc["hi"] = Vector3(max(acc["hi"].x,c.x), max(acc["hi"].y,c.y), max(acc["hi"].z,c.z))
			acc["n"] += 1
		acc["meshes"] += 1
		acc["surfaces"] += n.mesh.get_surface_count()
	for c in n.get_children():
		_aabb(c, here, acc)

func _init() -> void:
	var ok_all := true
	var out := []
	for t in ["t1", "t2", "t3"]:
		var p := "res://assets/buildings/town_wall_%s.glb" % t
		var row := {"tier": t, "path": p}
		if not ResourceLoader.exists(p):
			row["load"] = "MISSING"
			ok_all = false
			out.append(row)
			continue
		var packed = load(p)
		if packed == null:
			row["load"] = "LOAD_RETURNED_NULL"
			ok_all = false
			out.append(row)
			continue
		var inst: Node = packed.instantiate()
		var acc := {"n": 0, "meshes": 0, "surfaces": 0, "lo": Vector3.ZERO, "hi": Vector3.ZERO}
		_aabb(inst, Transform3D.IDENTITY, acc)
		row["meshes"] = acc["meshes"]
		row["surfaces"] = acc["surfaces"]
		row["lo"] = [snappedf(acc["lo"].x,0.0001), snappedf(acc["lo"].y,0.0001), snappedf(acc["lo"].z,0.0001)]
		row["hi"] = [snappedf(acc["hi"].x,0.0001), snappedf(acc["hi"].y,0.0001), snappedf(acc["hi"].z,0.0001)]
		var size: Vector3 = acc["hi"] - acc["lo"]
		row["size"] = [snappedf(size.x,0.0001), snappedf(size.y,0.0001), snappedf(size.z,0.0001)]
		# RED ON EMPTY: nothing loaded, or a flat/zero box, is a FAIL.
		var subject_present: bool = acc["meshes"] > 0 and acc["surfaces"] > 0 \
			and size.x > 0.001 and size.y > 0.001 and size.z > 0.001
		row["subject_present"] = subject_present
		var eps := 0.0015
		var in_unit: bool = acc["lo"].x >= -0.5-eps and acc["lo"].y >= -0.5-eps and acc["lo"].z >= -0.5-eps \
			and acc["hi"].x <= 0.5+eps and acc["hi"].y <= 0.5+eps and acc["hi"].z <= 0.5+eps
		row["in_unit_cube"] = in_unit
		row["load"] = "OK"
		row["pass"] = subject_present and in_unit
		if not row["pass"]:
			ok_all = false
		out.append(row)
		inst.free()
	var payload := {"verdict": ("GREEN" if ok_all else "RED"), "rows": out,
		"written_by": "tools/art/_wall_import_proof.gd", "written_at_unix": int(Time.get_unix_time_from_system())}
	print("WALL_IMPORT_PROOF ", JSON.stringify(payload))
	# *** THE SCRIPT WRITES ITS OWN RECORD. ***
	# Until 29 Nov 13:58 CT it only PRINTED, and renders/art/wall/_engine_import_proof.json
	# was transcribed by hand from that stdout. The hand copy then sat on disk for two
	# passes saying `meshes: 2/3/1` - the exact MultiMesh defect the join had already
	# fixed - while the live script printed 1/1/1. A proof whose record is copied by hand
	# goes stale SILENTLY and then contradicts the thing it is supposed to evidence.
	# A reader who trusted that file would have concluded a closed defect was still live.
	var f := FileAccess.open("res://renders/art/wall/_engine_import_proof.json", FileAccess.WRITE)
	if f == null:
		print("WALL_IMPORT_PROOF_WRITE_FAILED ", FileAccess.get_open_error())
		quit(1)
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	quit(0 if ok_all else 1)
