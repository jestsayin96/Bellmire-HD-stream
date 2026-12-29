extends RefCounted
## Playable mode tavern checks. Run: JESTS_PLAY=1 CAP_T=150 sh tools/_cap.sh tools/_play_tavern_test.gd tavern

func _shot(h, name: String) -> void:
	await h.wait(0.6)
	await RenderingServer.frame_post_draw
	h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func _go(pl, at: Vector3, yaw: float) -> void:
	pl.body.global_position = at
	pl.body.rotation.y = yaw + PI
	pl.yaw = yaw
	pl.body.reset_physics_interpolation()

func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	var s = pl.arena.services
	var fails := 0
	var doors: Array = s.places.filter(func(p): return p[0] == "door")
	doors.sort_custom(func(a_, b_): return String(a_[2]) == "tavern" and String(b_[2]) != "tavern")     # the tavern first
	print("[INN] doors=", doors.size())
	for i in range(doors.size()):
		var d: Vector3 = doors[i][1]
		_go(pl, t._post_clear(d, 0.4), 0.0)
		await h.wait(0.5)
		var n: Array = s.near()
		print("[INN] door ", i, " near=", n[0] if not n.is_empty() else "-", " prompt='", s._prompt.text, "'")
		if i == 0:
			await _shot(h, "0_outside")
		var first := i == 0
		s.interact()
		await h.wait(0.3)
		print("[INN]   inside=", pl.room != null, " pos=", pl.body.global_position)
		fails += int(pl.room == null)
		if pl.room == null:
			continue
		if first:
			pl.dist = 4.5
			await _shot(h, "1_entry")
			_go(pl, pl.room.AT + Vector3(2.5, 0, 3.0), 0.9)
			await _shot(h, "2_hearth")
			_go(pl, pl.room.AT + Vector3(-1.0, 0, 1.5), -0.8)
			await _shot(h, "3_right")
			_go(pl, pl.room.bar_spot(), 0.0)
			await _shot(h, "4_bar")
			# nothing walks through the walls, the bar or the tables
			var through := 0
			for k in range(48):
				var p: Vector3 = pl.room.entry()
				var a := TAU * float(k) / 48.0
				for step in range(150):
					p = pl.move_from(p, Vector3(cos(a), 0, sin(a)) * 0.15)
					var q: Vector3 = p - pl.room.AT
					if absf(q.x) > 8.0 or absf(q.z) > 6.0 or (absf(q.x + 1.5) < 3.0 and q.z < -3.3):
						through += 1
						break
			print("[INN] walked through walls or bar: ", through)
			fails += int(through > 0)
			_go(pl, pl.room.bar_spot(), 0.0)
			await h.wait(0.3)
			s.interact()
			print("[INN] at the bar open=", s.open, " options=", s.options().map(func(o): return o[0]))
			fails += int(s.open != "tavern")
			s.close()
		_go(pl, pl.room.door_spot(), PI)
		await h.wait(0.3)
		s.interact()
		await h.wait(0.3)
		var back: float = Vector2(pl.body.global_position.x - d.x, pl.body.global_position.z - d.z).length()
		print("[INN]   out=", pl.room == null, " from the door=", snappedf(back, 0.1), " room freed=", t.find_children("*", "", false, false).filter(func(c): return c.get_script() != null and String(c.get_script().resource_path).ends_with("interiors.gd")).is_empty())
		fails += int(pl.room != null or back > 3.0)
	print("[INN] FAILS=", fails)
	t.get_tree().quit()
