extends RefCounted
## A new player following only what the guide says: walk, look, go south, target, kill (first reward), talk,
## job, the scar. Times each step, then opens the menu (pictures), rebinds a key, saves and reports.
## FIRST_PHASE=load only boots and reports what came back from the save.
## Run: JESTS_PLAY=1 CAP_T=400 sh tools/_cap.sh tools/_first_five.gd first

const Store := preload("res://scripts/player/store.gd")
var t
var pl
var a

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

## walk toward a place with the player's own movement, round houses by trying headings either side
func _walk(goal: Vector3) -> void:
	var me: Vector3 = pl.body.global_position
	var want := atan2(-(goal.x - me.x), -(goal.z - me.z))
	var path: Array = t.route(me, goal) if t.has_method("route") else []
	for p: Vector3 in path:
		if Vector2(p.x - me.x, p.z - me.z).length() > 1.5:
			want = atan2(-(p.x - me.x), -(p.z - me.z))
			break
	pl.yaw = want
	pl.test_move = Vector2(0, 1)

func run(h):
	t = h.town
	var fresh := OS.get_environment("FIRST_PHASE") != "load"
	if fresh:
		Store.forget_save()
	await h.wait(25.0)
	pl = t.get_node("Player")
	a = pl.arena
	var g = a.guide
	var me: Dictionary = a.me["h"]
	print("[FIRST] start step=", g.step, " level=", me.get("level"), " gold=", me.get("gold"), " save=", FileAccess.file_exists(Store.SAVE), " key target=", Store.key_name("target"))
	if not fresh:
		t.get_tree().quit()
		return
	g.restart()
	await _shot("guide_start")
	var t0 := Time.get_ticks_msec()
	var seen := -1
	var slot := 0
	var shot_fight := false
	var mark := Vector3.ZERO
	var mark_at := Time.get_ticks_msec()
	var stuck := 0
	while g.guiding() and Time.get_ticks_msec() - t0 < 200000:
		await h.wait(0.2)
		var now := (Time.get_ticks_msec() - t0) / 1000.0
		if int(now * 5.0) % 25 == 0:
			print("[FIRST] .. have=", snappedf(g.have, 0.1), " at ", pl.body.global_position.snapped(Vector3.ONE * 0.1))
		if g.step != seen:
			seen = g.step
			print("[FIRST] t=", snappedf(now, 0.1), " step ", g.step + 1, " '", g._what.text, "' ", g._where.text if g._where.visible else "")
		var id := String(g.STEPS[g.step][0])
		var goal: Vector3 = g._goal()
		pl.test_move = Vector2.ZERO
		if pl.frozen:
			continue
		if id == "move":
			pl.yaw += 0.12
			pl.test_move = Vector2(0, 1)
		elif id == "look":
			pl.yaw += 0.5
		elif id == "go_fight":
			_walk(goal)
		elif id == "target":
			a.tab_target()
		elif id == "kill":
			var foes: Array = a.foes.filter(a.alive)
			if foes.is_empty():
				continue
			if not a.alive(a.target):
				a.tab_target()
			var f = a.target if a.alive(a.target) else foes[0]
			var gap: Vector3 = f.global_position - pl.body.global_position
			if Vector2(gap.x, gap.z).length() > a.reach_of(f) * 0.8:
				_walk(f.global_position)
			else:
				pl.body.rotation.y = atan2(gap.x, gap.z)
				a.set_target(f)
				a.start_attack()
				slot = (slot + 1) % 4
				a.use_slot(slot)
				if not shot_fight:
					shot_fight = true
					await _shot("guide_fight")
		elif id == "talk":
			var n: Array = a.services.near()
			if not n.is_empty() and n[0] == "talk":
				a.services.interact()
			else:
				var best := Vector3.ZERO
				var bd := 1.0e9
				for v in t.people:
					if is_instance_valid(v) and v != pl.body and (v as Node3D).is_visible_in_tree() and not a.services.TITLES.has(String(v.role)):
						var d: float = (v as Node3D).global_position.distance_to(pl.body.global_position)
						if d < bd:
							bd = d
							best = v.global_position
				_walk(best)
		elif id == "job":
			if a.services.open == "jobs":
				a.services.choose(0)
			elif a.services.open != "":
				a.services.close()
			else:
				var n2: Array = a.services.near()
				if not n2.is_empty() and n2[0] == "jobs":
					a.services.interact()
				elif goal != Vector3.INF:
					_walk(goal)
		elif id == "scar":
			if a.services.open != "":
				a.services.close()
			var n3: Array = a.services.near()
			if not n3.is_empty() and n3[0] == "scar":
				a.services.interact()
			elif goal != Vector3.INF:
				_walk(goal)
		elif id == "floor":
			break
		if pl.test_move == Vector2.ZERO or pl.body.global_position.distance_to(mark) > 1.5:
			mark = pl.body.global_position
			mark_at = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - mark_at > 5000 and goal != Vector3.INF:
			stuck += 1
			print("[FIRST] STUCK at ", pl.body.global_position, " going to ", goal)
			var p: Vector3 = t._post_clear(goal + Vector3(0, 0, 1.5), 0.6)
			p.y = t.height_at(p.x, p.z)
			pl.body.global_position = p
			pl.body.reset_physics_interpolation()
			mark_at = Time.get_ticks_msec()
	pl.test_move = Vector2.ZERO
	print("[FIRST] reached step ", g.step + 1, " of ", g.STEPS.size(), " at t=", int((Time.get_ticks_msec() - t0) / 1000.0), " stuck=", stuck, " gold=", a.me["h"].get("gold"))
	await h.wait(4.0)
	await _shot("guide_after")
	# the menu: Esc with nothing targeted, each page, a rebind, and back out
	a.services.close()
	a.set_target(null)
	pl._key(KEY_ESCAPE)
	await h.wait(0.6)
	print("[FIRST] menu open=", pl.menu.open, " paused=", t.get_tree().paused)
	await _shot("menu_pause")
	pl.menu._page("settings")
	await h.wait(0.4)
	await _shot("menu_settings")
	pl.menu._page("keys")
	await h.wait(0.4)
	pl.menu._wait_table = Store.keys
	pl.menu._wait_action = "target"
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_Q
	ev.pressed = true
	pl.menu._input(ev)
	await h.wait(0.3)
	await _shot("menu_keys")
	print("[FIRST] rebound target=", Store.key_name("target"))
	Store.bind(Store.keys, "target", KEY_TAB)
	pl.menu.close()
	await h.wait(0.5)
	print("[FIRST] menu closed, paused=", t.get_tree().paused)
	pl.save_play()
	print("[FIRST] saved: level=", a.me["h"].get("level"), " gold=", a.me["h"].get("gold"), " step=", g.step)
	t.get_tree().quit()
