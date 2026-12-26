extends RefCounted
## round five: every spell from a caster to a mark, photographed in flight; nothing may be left after
func run(h):
	var t = h.town
	await h.wait(14.0)
	await h.solo()
	t.chat_line("c1", "Caster", "!enlist mage")
	t.chat_line("m1", "Mark", "!enlist knight")
	await h.wait(5.0)
	var c = t.heroes["c1"]
	var m = t.heroes["m1"]
	var y := float(t.call("height_at", 0.0, 12.0))
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	for kind in Spells.ORDER:
		for p in [c, m]:
			p.set_physics_process(false)
		c.global_position = Vector3(-4, y, 12); m.global_position = Vector3(4, y, 12)
		c.rotation.y = PI / 2.0; m.rotation.y = -PI / 2.0
		cam.global_position = Vector3(0, y + 3.2, 24); cam.look_at(Vector3(0, y + 1.6, 12))
		var tgt = m
		Spells.cast(kind, c, tgt, false, [])
		var hand: Vector3 = Spells.last["hand"]
		print("[SPELL] %s hand_dx=%.2f hand_dy=%.2f" % [kind, hand.x - c.global_position.x, hand.y - y])
		await h.wait(0.22)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SPELL_OUT"), kind])
		await h.wait(1.0)
	# a looping effect given no time, far underground, as the delve did
	var mb := Spells.fx(t, "moonbeam", Vector3(30, -400, 10), 0.8)
	print("[SPELL] underground beam target=%s" % mb.get("target"))
	await h.wait(14.0)
	var left := 0
	for e in Spells._alive:
		if (e[0] as WeakRef).get_ref() != null:
			left += 1
			print("[SPELL] left %s age %.1f" % [e[3], (Time.get_ticks_msec() - int(e[1])) / 1000.0])
	var loops := 0
	for p in t.get_tree().root.find_children("Loop", "AudioStreamPlayer3D", true, false):
		if p.playing:
			loops += 1
	print("[SPELL] effects_left=%d loop_sounds_playing=%d" % [left, loops])
	h.get_tree().quit()
