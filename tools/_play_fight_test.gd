extends RefCounted
## Playable mode fighting checks. Run: JESTS_PLAY=1 CAP_T=170 sh tools/_cap.sh tools/_play_fight_test.gd fight

func _shot(h, name: String) -> void:
	await RenderingServer.frame_post_draw
	h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func _stand(pl, m, gap: float) -> void:
	var from: Vector3 = m.global_position + Vector3(0, 0, -gap)
	from.y = pl.town.height_at(from.x, from.z)
	pl.body.global_position = from
	pl.body.reset_physics_interpolation()
	pl.body.rotation.y = 0.0
	pl.yaw = PI

func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	var a = pl.arena
	var fails := 0
	print("[FIGHT] creatures=", a.foes.size(), " class=", a.me["h"]["class"], " level=", a.me["h"].get("level"), " slots=", a.slots().map(func(s): return s["name"]))
	fails += int(a.foes.size() != 4)
	a.tab_target()
	print("[FIGHT] tab from the square: target=", a.target, " (none expected: too far)")
	var m = a.foes[0]
	_stand(pl, m, 5.5)
	a.set_target(null)
	a.tab_target()
	fails += int(a.target == null)
	await h.wait(2.5)
	m = a.target
	var closed: float = Vector2(m.global_position.x - pl.body.global_position.x, m.global_position.z - pl.body.global_position.z).length()
	print("[FIGHT] chased to ", snappedf(closed, 0.1), " m, mood=", m.get_meta("mood"))
	fails += int(closed > 3.0)
	m.global_position = m.home                # out in the open, seen from the south, looking back at town
	var open: Vector3 = m.home + Vector3(0, 0, 2.2)
	pl.body.global_position = open
	pl.body.reset_physics_interpolation()
	pl.body.rotation.y = PI
	pl.yaw = 0.0
	pl.dist = 7.0
	await h.wait(0.5)
	a.set_target(m)
	a.start_attack()
	var hp0: float = m.hp
	a.use_slot(0)
	await h.wait(1.0)
	await _shot(h, "1_fight")
	print("[FIGHT] after slot 1: creature hp ", snappedf(hp0, 1), " -> ", snappedf(m.hp, 1), " cooldown=", snappedf(a.me["cd"].get(a.slots()[0]["id"], 0.0), 0.1))
	fails += int(m.hp >= hp0) + int(float(a.me["cd"].get(a.slots()[0]["id"], 0.0)) <= 0.0)
	var secs := 0.0
	while a.alive(m) and secs < 90.0:
		a.me["hp"] = a.me["max"]
		if a.ranged() or a.why_not() == "":
			a.use_slot(1)
		else:
			_stand(pl, m, 2.0)
		await h.wait(1.0)
		secs += 1.0
	print("[FIGHT] creature down=", not a.alive(m), " after ", secs, " s; hero hp ", snappedf(a.me["hp"], 1), "/", a.me["max"])
	fails += int(a.alive(m))
	fails += int(a.target != null)
	# potion
	a.me["hp"] = float(a.me["max"]) * 0.4
	a.me["gcd"] = 0.0
	a.use_slot(2)
	print("[FIGHT] second wind -> hp ", snappedf(a.me["hp"], 1))
	fails += int(float(a.me["hp"]) <= float(a.me["max"]) * 0.6)
	# knocked out, then wake by the square
	var foe = a.foes[0]
	_stand(pl, foe, 1.5)
	a.me["hp"] = 1.0
	var waited := 0.0
	while not pl.frozen and waited < 25.0:
		await h.wait(0.5)
		waited += 0.5
	print("[FIGHT] knocked out=", pl.frozen, " after ", waited, " s")
	fails += int(not pl.frozen)
	await h.wait(1.0)
	await _shot(h, "2_down")
	await h.wait(7.0)
	var home: float = Vector2(pl.body.global_position.x - t._market_pos.x, pl.body.global_position.z - t._market_pos.z).length()
	print("[FIGHT] awake=", not pl.frozen, " from square=", snappedf(home, 0.1), " hp=", snappedf(a.me["hp"], 1))
	fails += int(pl.frozen or home > 20.0)
	await h.wait(14.0)
	print("[FIGHT] creatures again=", a.foes.size(), " FAILS=", fails)
	await _shot(h, "3_square")
	t.get_tree().quit()
