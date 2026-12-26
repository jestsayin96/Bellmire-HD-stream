extends RefCounted
## Playable mode checks. Run: JESTS_PLAY=1 CAP_T=150 sh tools/_cap.sh tools/_play_test.gd play
## Walks the player body into things and takes three pictures into the test folder.

func _walk(pl: Node, from: Vector3, to: Vector3, steps := 4000) -> Vector3:
	var p := from
	for i in range(steps):
		var d := to - p
		d.y = 0.0
		if d.length() < 0.2:
			break
		p = pl.move_from(p, d.normalized() * 0.1)
	return p

func _shot(h, name: String) -> void:
	await RenderingServer.frame_post_draw
	h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node_or_null("Player")
	if pl == null:
		print("[PLAYTEST] FAIL no player")
		t.get_tree().quit()
		return
	var fails := 0
	var start: Vector3 = pl.body.global_position
	await _shot(h, "1_square")
	# into every third house from its street side: must end outside every footprint
	var tried := 0
	var inside := 0
	for i in range(0, t.plots.size(), 3):
		var plot: Dictionary = t.plots[i]
		var c: Vector3 = plot["pos"]
		var from: Vector3 = c + Vector3(sin(plot["yaw"]), 0, cos(plot["yaw"])) * 14.0
		if not t.solid_at(from, 0.3).is_empty() or t.in_river(from):
			continue
		tried += 1
		var end := _walk(pl, from, c, 300)
		if not t.solid_at(end, 0.28).is_empty():
			inside += 1
	print("[PLAYTEST] houses tried=", tried, " ended_inside=", inside)
	fails += inside
	# fence panels, straight through from either side
	var through := 0
	var fences := 0
	for f in t.fence_panels:
		var q: Vector3 = f[0]
		var n := Vector3(sin(f[1]), 0, cos(f[1]))
		var from := q - n * 1.5
		if not t.solid_at(from, 0.3).is_empty():
			continue
		fences += 1
		if (_walk(pl, from, q + n * 1.5, 40) - q).dot(n) > 0.0:
			through += 1
	print("[PLAYTEST] fences tried=", fences, " walked_through=", through)
	fails += through
	# the river, away from the bridge and the ford
	var wet := _walk(pl, Vector3(30, 0, 105), Vector3(30, 0, 160), 900)
	print("[PLAYTEST] river stop at z=", snappedf(wet.z, 0.1), " in_water=", t.in_river(wet))
	fails += int(t.in_river(wet))
	# out over the south bridge
	var br := _walk(pl, Vector3(0, 0, 100), Vector3(0, 0, 165), 900)
	print("[PLAYTEST] bridge walk end z=", snappedf(br.z, 0.1), " (want 165)")
	fails += int(br.z < 160.0)
	# real movement through the game's own loop
	start = Vector3(0, t.height_at(0, 100), 100)          # the open road south of the walls
	pl.body.global_position = start
	pl.body.reset_physics_interpolation()
	pl.yaw = PI
	pl.test_move = Vector2(0, 1)
	await h.wait(1.0)
	pl.test_move = Vector2.ZERO
	var moved: float = Vector2(pl.body.global_position.x - start.x, pl.body.global_position.z - start.z).length()
	print("[PLAYTEST] moved in 1s=", snappedf(moved, 0.01))
	fails += int(moved < 2.0)
	await _shot(h, "2_after_walk")
	# camera against a house wall: it must come in, not sit inside the house
	var plot: Dictionary = t.plots[0]
	var c: Vector3 = plot["pos"]
	var face := Vector3(sin(plot["yaw"]), 0, cos(plot["yaw"]))
	var at := _walk(pl, c + face * 14.0, c, 300)
	pl.body.global_position = at
	pl.body.reset_physics_interpolation()
	pl.yaw = atan2(-face.x, -face.z)      # camera on the house side, looking out
	await h.wait(1.0)
	var cp: Vector3 = pl.cam.global_position
	var cam_in: bool = not t.solid_at(cp, -0.2).is_empty() and cp.y < c.y + 6.0
	print("[PLAYTEST] camera inside house=", cam_in, " distance=", snappedf(pl._shown_d, 0.01))
	fails += int(cam_in)
	await _shot(h, "3_back_to_wall")
	print("[PLAYTEST] fps=", Engine.get_frames_per_second(), " FAILS=", fails)
	t.get_tree().quit()
