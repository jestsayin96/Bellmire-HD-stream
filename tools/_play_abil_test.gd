extends RefCounted
## Every class's hotbar in play mode: each of the four abilities is used on a creature and must run.
## Run: JESTS_PLAY=1 CAP_T=300 sh tools/_cap.sh tools/_play_abil_test.gd abil
func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	var a = pl.arena
	var used := 0
	var total := 0
	var bad: Array = []
	for c: String in a.Combat.data()["classes"]:
		a.me["h"]["class"] = c
		a.me["h"]["level"] = 30
		await h.wait(0.6)
		var list: Array = a.slots()
		for i in 4:
			total += 1
			var m = a.foes.filter(a.alive)[0]
			m.hp = m.max_hp
			var gap := 2.0
			var from: Vector3 = m.global_position + Vector3(0, 0, -gap)
			from.y = t.height_at(from.x, from.z)
			pl.body.global_position = from
			pl.body.reset_physics_interpolation()
			pl.body.rotation.y = 0.0
			a.set_target(m)
			a.me["hp"] = float(a.me["max"]) * 0.5
			a.me["cd"] = {}
			a.me["gcd"] = 0.0
			var before := int(a.combat.used.get(list[i]["id"], 0))
			a.use_slot(i)
			await h.wait(0.45)
			if int(a.combat.used.get(list[i]["id"], 0)) > before:
				used += 1
			else:
				bad.append(list[i]["id"])
	print("[ABIL] used=", used, " of ", total, " failed=", bad)
	t.get_tree().quit()
