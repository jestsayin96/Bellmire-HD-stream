extends RefCounted
## a five-hero party on floor 10, photographed close while it fights: grips, chargers, shields, the fallen
func run(h):
	var t = h.town
	await h.wait(18.0)
	var uids: Array = []
	var cls := ["knight", "barbarian", "ranger", "rogue", "mage"]
	for i in cls.size():
		var uid := "fs%d" % i
		t.chat_line(uid, "Fighter%d" % i, "!enlist " + cls[i])
		var hero: Dictionary = t.roster.get_hero(uid)
		hero["level"] = 12
		hero["armour"] = 3
		hero["weapon"] = 3
		uids.append(uid)
	await h.wait(4.0)
	await h.solo()
	var d = load("res://scripts/delve.gd").new()
	d.town = t
	d.roster = t.roster
	d.lane = -5
	d.start_floor = 10
	t.add_child(d)
	d.start(uids)
	await h.wait(7.0)
	var cam := Camera3D.new()
	cam.fov = 42.0
	t.add_child(cam)
	cam.current = true
	var lamp := OmniLight3D.new()
	lamp.omni_range = 14.0
	lamp.light_energy = 2.0
	t.add_child(lamp)
	for i in 10:
		var alive: Array = d.party.filter(func(m): return float(m["hp"]) > 0.0 and is_instance_valid(m["body"]))
		if alive.is_empty():
			break
		var b: Node3D = alive[i % alive.size()]["body"]
		var at: Vector3 = b.global_position + Vector3(0, 1.1, 0)
		var fwd := b.global_transform.basis.z.normalized()
		cam.global_position = at + fwd.rotated(Vector3.UP, 0.8) * 3.4 + Vector3(0, 1.1, 0)
		cam.look_at(at)
		cam.current = true
		lamp.global_position = at + Vector3(0, 2.5, 1.0)
		await h.wait(0.4)
		cam.look_at(b.global_position + Vector3(0, 1.1, 0))
		await h.shot("fight_%d" % i, 0.05)
		await h.wait(1.3)
	print("[FIGHT] charges=", d.combat.charges, " hero_charges=", d.combat.hero_charges, " guards=", d.combat.guards, " rescues=", d.combat.rescues)
	h.get_tree().quit()
