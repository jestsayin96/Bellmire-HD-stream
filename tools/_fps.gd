extends RefCounted
## frame rate at town level 12 in the stream layout: two 10 s samples, one screenshot
var t: Node

func meas(h, label: String) -> void:
	var tree: SceneTree = h.get_tree()
	var times: Array = []
	var dc := 0.0
	var ph := 0.0
	var last := Time.get_ticks_usec()
	var t0 := last
	while Time.get_ticks_usec() - t0 < 10e6:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var sum := 0.0
	for x in times:
		sum += x
	times.sort()
	var n := times.size()
	print("[FPS] %s avg=%.0f low1pct=%.0f worst_ms=%.0f over50=%d draws=%.0f phys_ms=%.1f mem=%.0f people=%d" % [label, 1000.0 * n / sum, 1000.0 / times[int(n * 0.99)],
		times[n - 1], times.filter(func(x): return x > 50.0).size(), dc / n, ph / n * 1000.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, t.people.size()])

func run(h):
	t = h.town
	await h.wait(18.0)
	var cls := ["knight", "mage", "ranger", "cleric", "rogue", "barbarian", "bard", "monk", "druid", "warlock", "paladin", "sage", "duelist", "warden"]
	for i in 14:
		t.chat_line("s%d" % i, "Soaker%d" % i, "!enlist " + cls[i])
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	await h.wait(45.0)
	var gfx := OS.get_environment("GFX")
	if gfx != "":
		var G = load("res://scripts/graphics.gd")
		G.apply(t, gfx != "low")
		if gfx == "noblend":      # High's look with one shadow layer
			for sun: DirectionalLight3D in t.find_children("*", "DirectionalLight3D", false, false):
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				sun.directional_shadow_max_distance = 80.0
		await h.wait(6.0)
	await meas(h, "A")
	await meas(h, "B")
	await h.shot("fps_now", 0.2)
	h.get_tree().quit()
