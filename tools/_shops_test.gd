extends RefCounted
## Walk into each kind of shop through its door, stand at the counter, open the menu, leave.
## Run: JESTS_PLAY=1 CAP_T=200 sh tools/_cap.sh tools/_shops_test.gd shops
func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	pl.no_save = true
	var a = pl.arena
	var s = a.services
	a.guide.step = 99
	var seen := {}
	for p in s.places:
		if p[0] != "door" or seen.has(p[2]):
			continue
		var kind := String(p[2])
		seen[kind] = true
		pl.body.global_position = p[1]
		pl.body.reset_physics_interpolation()
		await h.wait(0.5)
		var n: Array = s.near()
		var prompt: String = s._prompt.text
		if n.is_empty() or n[0] != "door":
			print("[SHOP] ", kind, " NO DOOR at the door: ", n)
			continue
		pl.enter(t._post_clear(n[1], 0.4), String(n[3]))
		await h.wait(1.0)
		# walk from the door to the counter with the real movement rules
		var at: Vector3 = pl.body.global_position
		var goal: Vector3 = pl.room.bar_spot()
		for i in 200:
			var d: Vector3 = goal - at
			d.y = 0.0
			if d.length() < 0.3:
				break
			at = pl.room.move(at, d.normalized() * 0.15, 0.35)
		var short := Vector2(at.x - goal.x, at.z - goal.z).length()
		pl.body.global_position = at
		pl.body.reset_physics_interpolation()
		pl.body.rotation.y = PI
		await h.wait(0.8)
		var c: Array = s.near()
		var opts := 0
		if not c.is_empty() and c[0] == kind:
			s.open = kind
			opts = s._options_for_test() if s.has_method("_options_for_test") else s._offers().size() if s.has_method("_offers") else -1
			s.open = ""
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + kind + ".png")
		print("[SHOP] ", kind, " prompt='", prompt, "' short of counter=", snappedf(short, 0.01), " counter gives ", c[0] if not c.is_empty() else "nothing", " fps=", Engine.get_frames_per_second())
		pl.leave()
		await h.wait(0.5)
		print("[SHOP] ", kind, " left, back at door=", pl.body.global_position.distance_to(p[1]) < 4.0)
	t.get_tree().quit()
