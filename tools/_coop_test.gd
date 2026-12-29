extends RefCounted
## Two copies on one PC. Run both at once:
##   JESTS_PLAY=1 JESTS_COOP=host CAP_T=200 sh tools/_cap.sh tools/_coop_test.gd coophost
##   JESTS_PLAY=1 JESTS_COOP=join CAP_T=200 sh tools/_cap.sh tools/_coop_test.gd coopjoin
var t

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func run(h):
	t = h.town
	await h.wait(10.0)
	var pl = t.get_node("Player")
	pl.no_save = true
	var a = pl.arena
	var co = a.coop
	a.guide.step = 99
	var host := OS.get_environment("JESTS_COOP") == "host"
	var who := "host" if host else "guest"
	print("[COOP] ", who, " mode=", co.mode, " status=", co.status)
	var t0 := Time.get_ticks_msec()
	while co.others.is_empty() and Time.get_ticks_msec() - t0 < 90000:
		if not host and (co.mode == "" or co.status == "could not reach the host"):
			co.leave()
			await h.wait(3.0)
			co.join(co.make_code("127.0.0.1"))
		await h.wait(1.0)
	print("[COOP] ", who, " others=", co.others.size(), " after s=", (Time.get_ticks_msec() - t0) / 1000)
	if co.others.is_empty():
		t.get_tree().quit()
		return
	if host:
		# stand near the first creature, out of its notice, and watch the guest fight it
		var f = a.foes.filter(a.alive)[0]
		var p: Vector3 = f.global_position + Vector3(11.0, 0, 3.0)
		p.y = t.height_at(p.x, p.z)
		pl.body.global_position = p
		pl.body.reset_physics_interpolation()
		var d: Vector3 = f.global_position - p
		pl.yaw = atan2(-d.x, -d.z)
		var hp0: float = f.hp
		var seen: Vector3 = (co.others.values()[0]["body"] as Node3D).global_position
		var moved := 0.0
		var shot := false
		for i in 120:
			await h.wait(0.5)
			if co.others.is_empty():
				break
			var g: Node3D = co.others.values()[0]["body"]
			moved = maxf(moved, g.global_position.distance_to(seen))
			if co.hits_taken >= 2 and not shot:
				shot = true
				await _shot("host_view")
		print("[COOP] host: states=", co.states, " guest moved m=", snappedf(moved, 0.1), " hits taken=", co.hits_taken, " creature hp ", int(hp0), " -> ", (int(f.hp) if is_instance_valid(f) else 0), " creatures=", a.foes.size())
	else:
		await h.wait(3.0)
		print("[COOP] guest: mirrors=", co.mirrors.size(), " own creatures=", a.foes.filter(func(m): return not m.has_meta("mirror")).size())
		var far: Vector3 = pl.body.global_position
		var f = a.foes.filter(a.alive)[0]
		var p: Vector3 = f.global_position + Vector3(0, 0, -6.0)
		p.y = t.height_at(p.x, p.z)
		pl.body.global_position = p
		pl.body.reset_physics_interpolation()
		var hp0: float = float(a.me["hp"])
		var mhp: float = f.hp
		pl.yaw = atan2(0.0, -1.0)
		for i in 90:
			if not a.alive(f):
				break
			a.set_target(f)
			var gap: Vector3 = f.global_position - pl.body.global_position
			pl.body.rotation.y = atan2(gap.x, gap.z)
			pl.yaw = pl.body.rotation.y + PI
			if Vector2(gap.x, gap.z).length() > a.reach_of(f) * 0.8:
				pl.test_move = Vector2(0, 1)
			else:
				pl.test_move = Vector2.ZERO
				a.start_attack()
				a.use_slot(i % 3)
			if i == 14:
				await _shot("guest_view")
			await h.wait(0.5)
		pl.test_move = Vector2.ZERO
		print("[COOP] guest: states=", co.states, " hits sent=", co.hits_sent, " creature hp ", int(mhp), " -> ", (int(f.hp) if is_instance_valid(f) else 0), " dead=", not a.alive(f), " my hp ", int(hp0), " -> ", int(a.me["hp"]))
		await h.wait(8.0)
	t.get_tree().quit()
