extends RefCounted
## who walks through a fence panel or stands inside a solid: every body, sampled for two minutes at 4x
func run(h):
	var t = h.town
	await h.wait(18.0)
	Engine.time_scale = 4.0
	var last := {}
	var crossed := 0
	var deep := {}
	var samples := 0
	var where := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 100000:
		for i in 3:
			await h.get_tree().physics_frame
		var who: Array = t.people.duplicate()
		who.append_array(t.heroes.values())
		for p in who:
			if not is_instance_valid(p) or p.inside or not p.visible:
				last.erase(p)
				continue
			var at: Vector3 = p.global_position
			samples += 1
			var r: Array = t.solid_at(at, -0.2)
			if not r.is_empty():
				if not deep.has(p):
					var c: Vector2 = r[0]
					print("[IN] role=%s hero=%s at=%s box=%s half=%s inside_by=%.2f route=%d" % [p.role, p is HeroBody, at.snappedf(0.1), c.snappedf(0.1), (r[3] as Vector2).snappedf(0.1),
						minf((r[3] as Vector2).x - absf((Vector2(at.x, at.z) - c).dot(r[1])), (r[3] as Vector2).y - absf((Vector2(at.x, at.z) - c).dot(r[2]))), p._route.size()])
				deep[p] = true
			if last.has(p):
				var a: Vector3 = last[p]
				if at.distance_to(a) < 3.0:
					for f in t.fence_panels:
						var c: Vector3 = f[0]
						if absf(c.x - at.x) > 3.0 or absf(c.z - at.z) > 3.0:
							continue
						var half := Vector2(cos(f[1]), -sin(f[1])) * 1.0
						if Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(at.x, at.z), Vector2(c.x, c.z) - half, Vector2(c.x, c.z) + half) != null:
							crossed += 1
							where[Vector2i(int(c.x), int(c.z))] = true
							break
			last[p] = at
	print("[WALK] samples=%d fence_panels=%d fence_crossings=%d bodies_seen_inside_a_solid=%d crossing_places=%d" % [samples, t.fence_panels.size(), crossed, deep.size(), where.size()])
	h.get_tree().quit()
