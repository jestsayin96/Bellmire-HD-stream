extends RefCounted
## Ten minutes of play with every screen opened over and over: town, camps, the dungeon scar, a shop, the pause
## menu, the bags, the map. Run: JESTS_PLAY=1 CAP_T=700 sh tools/_cap.sh tools/_ui_session.gd ui_session
var t
var pl
var a
var counts := {"fight": 0, "camp": 0, "below": 0, "shop": 0, "menu": 0, "bags": 0, "map": 0}

func _wait(s: float) -> void:
	await t.get_tree().create_timer(s, true, false, true).timeout

func _go(at: Vector3) -> void:
	at.y = t.height_at(at.x, at.z)
	pl.body.global_position = at
	pl.body.reset_physics_interpolation()

func _fight(secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	var i := 0
	while Time.get_ticks_msec() < end:
		var near: Array = a.foes.filter(a.alive)
		if a.below.active():
			near = a.below._top_foes.filter(a.alive)
		if near.is_empty():
			return
		near.sort_custom(func(x, y): return pl.body.global_position.distance_to(x.global_position) < pl.body.global_position.distance_to(y.global_position))
		var f = near[0]
		if pl.body.global_position.distance_to(f.global_position) > 4.0 and not a.below.active():
			_go(f.global_position + Vector3(0.8, 0, -2.6))
		a.set_target(f)
		a.start_attack()
		a.use_slot(i % 7)
		a.me["hp"] = maxf(float(a.me["hp"]), float(a.me["max"]) * 0.4)
		i += 1
		counts["fight"] += 1
		await _wait(1.2)

func run(h):
	t = h.town
	await h.wait(22.0)
	pl = t.get_node("Player")
	pl.no_save = true
	a = pl.arena
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 565000:
		# the town and a shop
		_go(t._market_pos + Vector3(4, 0, 9))
		pl.test_move = Vector2(0.3, 1.0)
		await _wait(6.0)
		pl.test_move = Vector2.ZERO
		for p in a.services.places:
			if p[0] in ["store", "bank", "blacksmith", "jobs"]:
				_go(p[1] + Vector3(0, 0, 1.2))
				await _wait(0.5)
				a.services.interact()
				await _wait(1.0)
				if a.services.open != "":
					a.services.choose(0)
					counts["shop"] += 1
				await _wait(0.6)
				a.services.close()
		# every menu
		for page in ["pause", "settings", "keys", "pad", "coop"]:
			pl.menu.show_menu()
			pl.menu._page(page)
			await _wait(0.4)
			pl.menu.close()
			counts["menu"] += 1
		pl.sheet.show_sheet("character")
		await _wait(1.0)
		pl.sheet.show_sheet("bags")
		await _wait(1.0)
		pl.sheet.close()
		counts["bags"] += 1
		pl.map.toggle()
		await _wait(1.0)
		pl.map.toggle()
		counts["map"] += 1
		# a camp
		for name_ in ["south", "west"]:
			_go(t._post_clear(Vector3(a.zones.CAMPS[name_]["at"].x, 0, a.zones.CAMPS[name_]["at"].y), 0.8))
			await _wait(3.0)
			await _fight(20.0)
			counts["camp"] += 1
		# the scar
		a.below.go_down()
		await _wait(6.0)
		if a.below.active():
			counts["below"] += 1
			await _fight(35.0)
			if a.below.has_method("come_up"):
				a.below.come_up()
			elif a.below.has_method("leave"):
				a.below.leave()
			await _wait(3.0)
		print("[SESSION] at ", (Time.get_ticks_msec() - start) / 1000, " s ", counts, " fps ", Engine.get_frames_per_second())
	print("[SESSION] done ", counts)
	t.get_tree().quit()
