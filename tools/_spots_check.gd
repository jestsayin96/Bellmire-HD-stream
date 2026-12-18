extends RefCounted
func run(h) -> void:
	var t = h.town
	await h.wait(10.0)
	var bad: Array = t.standing_spot_check()
	for pp in t.people:
		if pp is Townsfolk and pp.role in ["crier", "bard", "priest", "beggar"]:
			var spot: Vector3 = pp.stops[0][0] if not pp.stops.is_empty() else pp.global_position
			var nearest := 1e9
			for o in t._objs:
				var op: Vector3 = o[0]
				nearest = minf(nearest, Vector2(op.x - spot.x, op.z - spot.z).length() - float(o[1]))
			print("[PROBE] ", pp.role, " spot=", spot, " nearest solid gap=", snappedf(nearest, 0.1))
	print("[PROBE] violations=", bad.size())
