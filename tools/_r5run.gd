extends RefCounted
## walk and run speeds as seen: ground speed, clip and playback rate
func run(h):
	var t = h.town
	await h.wait(16.0)
	t.chat_line("r1", "Runner", "!enlist knight")
	await h.wait(5.0)
	var seen := {}
	var far := [Vector3(30, 0, 30), Vector3(-30, 0, -20)]
	for i in 160:
		await h.wait(0.25)
		var r = t.heroes["r1"]
		if i % 40 == 0:
			r.visible = true
			r.inside = false
			r.go(far[(i / 40) % 2], "test")
		var who: Array = t.people.duplicate()
		who.append_array(t.heroes.values())
		for p in who:
			if not is_instance_valid(p) or p.inside or not p.visible or p._anim == null or p._vs < 0.6:
				continue
			var c := String(p._anim.current_animation)
			if not (c.begins_with("Walking") or c.begins_with("Running")):
				continue
			var key := "%s %s" % ["hero" if p is HeroBody else "folk", c]
			var e: Array = seen.get(key, [0, 0.0, 0.0])
			e[0] += 1; e[1] += p._vs; e[2] += p._anim.speed_scale
			seen[key] = e
	for k in seen:
		var e: Array = seen[k]
		print("[RUN] %s samples=%d mps=%.2f playback=%.2f" % [k, e[0], e[1] / e[0], e[2] / e[0]])
	h.get_tree().quit()
