extends RefCounted
## every sound the game can ask for, played through its own bus with the rest stopped; the bus level is read.
## Then the M panel is opened with the key and photographed.
func peak(h, bus: String, secs: float) -> float:
	var i := AudioServer.get_bus_index(bus)
	var best := -200.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await h.get_tree().process_frame
		best = maxf(best, maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0)))
	return best

func quiet(t: Node) -> void:
	for p in t.get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		p.stop()
	for p in t.get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false):
		p.stop()

func report(name: String, list: Array) -> void:
	var silent: Array = list.filter(func(r): return r[1] < -50.0)
	var hot: Array = list.filter(func(r): return r[1] > -0.1)
	var lv: Array = list.map(func(r): return r[1])
	lv.sort()
	print("[AUDIO] %s: played=%d silent=%s at_or_over_0dB=%s quietest=%.0f loudest=%.0f dB" % [name, list.size(), silent.map(func(r): return r[0]), hot.map(func(r): return r[0]),
		lv[0] if not lv.is_empty() else 0.0, lv[-1] if not lv.is_empty() else 0.0])

func run(h):
	var t = h.town
	await h.wait(16.0)
	await h.solo()
	var S = load("res://scripts/sfx.gd")
	var out: Array = []
	for kind: String in S.SETS:
		quiet(t)
		await h.wait(0.3)
		S.play(kind, 0.0)
		out.append([kind, await peak(h, "Sfx", 0.9)])
	report("effects (by kind)", out)
	for group in [["Music", "res://assets/audio/music/", "music"], ["Ambience", "res://assets/audio/ambience/", "weather"], ["Beds", "res://assets/audio/amb/", "town beds"],
			["Voice", "res://assets/audio/voice/", "voices"], ["Ambience", "res://assets/audio/ambient/", "dungeon ambience"], ["Sfx", "res://assets/audio/jestiny/", "jestiny"], ["Sfx", "res://assets/audio/rpg/", "rpg"]]:
		if AudioServer.get_bus_index(group[0]) < 0:
			print("[AUDIO] no bus ", group[0])
			continue
		out = []
		var names := {}
		for f: String in ResourceLoader.list_directory(group[1]):
			if f.get_extension() in ["ogg", "wav", "mp3"]:
				names[f] = true
		quiet(t)
		for f: String in names:
			var p := AudioStreamPlayer.new()
			p.stream = load(group[1] + f)
			p.bus = group[0]
			t.add_child(p)
			p.play(3.0 if group[2] == "music" else 0.0)
			out.append([f, await peak(h, group[0], 0.5)])
			p.stop()
			p.queue_free()
		if not out.is_empty():
			report(group[2], out)
	var ev := InputEventKey.new()
	ev.keycode = KEY_M
	ev.pressed = true
	Input.parse_input_event(ev)
	await h.wait(1.5)
	await h.shot("m_panel", 0.3)
	h.get_tree().quit()
