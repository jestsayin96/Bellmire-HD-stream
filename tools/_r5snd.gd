extends RefCounted
## sound: every new file loads, panes listen, effect sounds are on the bus and outlive themselves
func run(h):
	var t = h.town
	await h.wait(16.0)
	t.chat_line("s1", "Sounder", "!enlist mage")
	await h.wait(3.0)
	var s: Sfx = Sfx.live()
	var bad := []
	for k in Sfx.NEW:
		for p in Sfx.NEW[k]:
			if s._load(String(p)) == null:
				bad.append(p)
	print("[SND] new kinds=%d unloadable=%d %s" % [Sfx.NEW.size(), bad.size(), bad.slice(0, 4)])
	for c in h.get_tree().get_nodes_in_group("ear_cams"):
		var vp := (c as Camera3D).get_viewport()
		print("[SND] pane %s listening=%s drawing=%s" % [c.get_parent().get_parent().get_parent().name, vp.audio_listener_enable_3d, (vp as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS])
	var n := Spells.fx(t, "fireball", Vector3(0, 2, 0), 1.0, 0.3)
	for a in n.find_children("*", "AudioStreamPlayer3D", true, false):
		print("[SND] fx %s bus=%s max=%.0f len=%.2f" % [a.name, a.bus, a.max_distance, n._length(a.stream)])
	Sfx.play("horn")
	for i in 30:
		Sfx.play("coin")
		await h.wait(0.2)
		if i == 4:
			var on := s._flat.filter(func(f): return f.playing and f.stream != null and f.stream.resource_path.ends_with("raid_horn.ogg"))
			print("[SND] horn still playing after a second of coins: %s" % (on.size() == 1))
	print("[SND] plays=%s missing=%s" % [s.plays.keys(), s.missing])
	h.get_tree().quit()
