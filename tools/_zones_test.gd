extends RefCounted
## Camps outside the walls and the field lord. Run: JESTS_PLAY=1 CAP_T=250 sh tools/_cap.sh tools/_zones_test.gd zones
var t
var pl
var a

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func _go(x: float, z: float, face: Vector2) -> void:
	pl.body.global_position = Vector3(x, t.height_at(x, z), z)
	pl.body.reset_physics_interpolation()
	pl.yaw = atan2(-(face.x - x), -(face.y - z))

func _kill(m) -> void:
	m.hurt(m.hp + 1.0)

func run(h):
	t = h.town
	await h.wait(20.0)
	pl = t.get_node("Player")
	a = pl.arena
	var z = a.zones
	a.guide.step = 99
	a.guide.quest = 3          # the West Fields bounty
	a.me["h"]["level"] = 6
	for key in ["west", "east"]:
		var c: Vector2 = z.CAMPS[key]["at"]
		_go(c.x + (18.0 if c.x < 0 else -18.0), c.y + 6.0, c)
		await h.wait(5.0)
		var mine: Array = z.live.get(key, {}).values()
		var spread := 0.0
		for m in mine:
			spread = maxf(spread, Vector2(m.global_position.x, m.global_position.z).distance_to(c))
		print("[ZONE] ", key, " creatures=", mine.size(), " of ", z.CAMPS[key]["kinds"].size(), " furthest from middle=", snappedf(spread, 0.1),
			" hp=", mine.map(func(m): return int(m.max_hp)), " fps=", Engine.get_frames_per_second())
		await _shot(key)
		var gold0 := int(a.me["h"].get("gold", 0))
		var q0: int = a.guide.done_count
		for m in mine:
			_kill(m)
		await h.wait(1.5)
		print("[ZONE] ", key, " kills=", z.kills[key], " gold +", int(a.me["h"].get("gold", 0)) - gold0, " bounties done +", a.guide.done_count - q0, " back in s=", z.fallen.values().map(func(v): return int(v)))
	# the goal marker points at a gate when the wall is in the way
	_go(0.0, 0.0, Vector2(-1, 0))
	a.guide.quest = 3
	await h.wait(0.5)
	print("[ZONE] from the square the west bounty points to ", a.guide._goal())
	# the lord
	var c: Vector2 = z.CAMPS["west"]["at"]
	_go(c.x + 14.0, c.y, c)
	await h.wait(1.0)
	z.call_lord("west")
	a.set_target(z.lord)
	await h.wait(1.0)
	print("[ZONE] lord=", z.lord.def["name"], " hp=", int(z.lord.max_hp), " banner=", a.feel._banner.text)
	await _shot("lord")
	var t0 := Time.get_ticks_msec()
	a.me["hp"] = a.me["max"]
	var low: float = a.me["max"]
	var i := 0
	while z.lord != null and a.alive(z.lord) and Time.get_ticks_msec() - t0 < 80000 and a._dead_t <= 0.0:
		a.set_target(z.lord)
		var gap: Vector3 = z.lord.global_position - pl.body.global_position
		pl.body.rotation.y = atan2(gap.x, gap.z)
		pl.yaw = pl.body.rotation.y + PI
		if Vector2(gap.x, gap.z).length() > a.reach_of(z.lord) * 0.8:
			pl.test_move = Vector2(0, 1)
		else:
			pl.test_move = Vector2.ZERO
			a.start_attack()
			a.use_slot([0, 1, 2, 4, 6][i % 5])
		i += 1
		low = minf(low, float(a.me["hp"]))
		await h.wait(0.4)
	pl.test_move = Vector2.ZERO
	print("[ZONE] honest fight: s=", (Time.get_ticks_msec() - t0) / 1000, " lord hp left=", int(z.lord.hp) if z.lord != null and is_instance_valid(z.lord) else 0, " my lowest hp=", int(low), "/", int(a.me["max"]), " knocked out=", a._dead_t > 0.0)
	var gear0 := [int(a.me["h"]["weapon"]), int(a.me["h"]["armour"])]
	if z.lord != null:
		_kill(z.lord)
	await h.wait(1.5)
	print("[ZONE] second banner waiting=", a.feel._queue)
	await h.wait(4.0)
	print("[ZONE] lord down kills=", z.kills["lord"], " weapon,armour ", gear0, " -> ", [int(a.me["h"]["weapon"]), int(a.me["h"]["armour"])], " banner=", a.feel._banner.text, " / ", a.feel._sub.text)
	await _shot("spoils")
	# walking away empties the camp
	_go(0.0, 0.0, Vector2(-1, 0))
	await h.wait(1.0)
	print("[ZONE] camps live after leaving: ", z.live.keys(), " foes=", a.foes.size())
	t.get_tree().quit()
