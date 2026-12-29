extends RefCounted
## Playable mode town checks. Run: JESTS_PLAY=1 CAP_T=200 sh tools/_cap.sh tools/_play_town_test.gd town

func _shot(h, name: String) -> void:
	await RenderingServer.frame_post_draw
	h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func _go(pl, at: Vector3) -> void:
	pl.body.global_position = at
	pl.body.reset_physics_interpolation()

func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	var a = pl.arena
	var s = a.services
	var me: Dictionary = a.me["h"]
	var fails := 0
	me["gold"] = 2000
	print("[TOWN] places=", s.places.map(func(p): return p[0]), " town_tier=", t.roster.town_tier)
	for p in s.places:
		if p[0] == "door":
			continue              # the tavern test goes through those
		s.close()
		_go(pl, p[1] + Vector3(0, 0, 1.2))
		await h.wait(0.3)
		var n: Array = s.near()
		s.interact()
		var labels: Array = s.options().map(func(o): return o[0])
		print("[TOWN] ", p[0], " near=", n[0] if not n.is_empty() else "-", " open=", s.open, " inside=", not t.solid_at(p[1], 0.1).is_empty(), " options=", labels)
		fails += int(s.open != p[0])
		if p[0] != "jobs" and s.open == p[0] and not labels.is_empty():
			var before := [int(me["gold"]), int(me.get("weapon", 0)), int(me.get("armour", 0))]
			s.choose(0)
			print("[TOWN]   chose 1: ", s._text.text.replace("\n", " | "), "  gold ", before[0], " -> ", me["gold"])
		if p[0] in ["blacksmith", "bank"]:
			await _shot(h, p[0])
	# talking
	s.close()
	var talked := false
	for v in t.people:
		if is_instance_valid(v) and v.is_visible_in_tree() and not s.TITLES.has(String(v.role)):
			_go(pl, v.global_position + Vector3(0, 0, 1.0))
			await h.wait(0.1)
			var n2: Array = s.near()
			if not n2.is_empty() and n2[0] == "talk":
				s.interact()
				print("[TOWN] talk: ", s._title.text, " : ", s._text.text)
				talked = s.open == "talk"
				await _shot(h, "talk")
				break
	fails += int(not talked)
	# a job
	s.close()
	for p in s.places:
		if p[0] == "jobs":
			_go(pl, p[1] + Vector3(0, 0, 1.2))
	await h.wait(0.3)
	s.interact()
	var gold0 := int(me["gold"])
	s.choose(0)
	await h.wait(0.5)
	print("[TOWN] job=", me.get("errand"), " kind=", me.get("errand_kind"), " spot=", s._work_at, " dist=", snappedf(s._flat(pl.body.global_position, s._work_at), 1))
	fails += int(String(me.get("errand", "")) == "")
	s.close()
	_go(pl, s._work_at)
	await h.wait(2.0)
	await _shot(h, "working")
	for i in range(8):
		await h.wait(4.0)
		print("[TOWN]   worked=", snappedf(float(me.get("errand_worked", 0.0)), 1), " d=", snappedf(s._flat(pl.body.global_position, s._work_at), 0.1), " still=", pl.still(), " down=", pl.frozen)
	print("[TOWN] job left='", me.get("errand"), "' gold ", gold0, " -> ", me["gold"])
	fails += int(String(me.get("errand", "")) != "")     # upkeep can take more than the pay
	# potion and a kill reward
	a.me["hp"] = 10.0
	me["potions"] = 2
	a.me["gcd"] = 0.0
	a.use_slot(6)          # the potion is the seventh slot
	print("[TOWN] potion hp 10 -> ", snappedf(a.me["hp"], 1), " left=", me["potions"])
	fails += int(float(a.me["hp"]) <= 10.0 or int(me["potions"]) != 1)
	var g := int(me["gold"])
	var k := int(me.get("kills", 0))
	a.foes[0].hurt(100000.0)
	await h.wait(1.0)
	print("[TOWN] kill: gold ", g, " -> ", me["gold"], " kills ", k, " -> ", me["kills"], " FAILS=", fails)
	t.get_tree().quit()
