extends RefCounted
## panes: frame rate, draws a second in each lane, and how often a lane had no view of its subject
func run(h):
	var t = h.town
	await h.wait(18.0)
	var cls := ["knight", "mage", "ranger", "cleric", "rogue", "barbarian"]
	for i in 6:
		t.chat_line("p%d" % i, "Panes%d" % i, "!enlist " + cls[i])
	await h.wait(5.0)
	var sp = null
	for c in t.find_children("*", "Spotlight", true, false):
		sp = c
	if sp == null:
		sp = t.get("spotlight")
	var lanes := ["bits", "subs", "points"]
	for i in 3:
		sp.lanes[lanes[i]]["cur"] = {"uid": "p%d" % i, "left": 600.0, "seconds": 600.0}
	sp._relayout()
	t.chat_line("p3", "Panes3", "!delve")
	t.chat_line("p0", "Panes0", "!delve")
	await h.wait(10.0)
	for per in [3]:
		sp.drawn.clear()
		var ms := PackedFloat32Array()
		var t0 := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 30000:
			await h.get_tree().process_frame
			var now := Time.get_ticks_usec()
			ms.append((now - last) / 1000.0)
			last = now
		var sum := 0.0
		for v in ms:
			sum += v
		ms.sort()
		var sec := sum / 1000.0
		print("[PANE] period=%d fps=%.1f 1pc_low=%.1f draws_per_s bits=%.1f subs=%.1f points=%.1f" % [per, ms.size() / sec,
			1000.0 / ms[int(ms.size() * 0.99)], sp.drawn.get("bits", 0) / sec, sp.drawn.get("subs", 0) / sec, sp.drawn.get("points", 0) / sec])
		await RenderingServer.frame_post_draw
		h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	print("[PANE] view changes=%d no_view=%s" % [sp.cuts, sp.bad_cuts])
	h.get_tree().quit()
