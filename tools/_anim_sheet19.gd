extends RefCounted
## a row per clip, five moments across it, on one hero body in front of a plain wall
func run(h):
	var t = h.town
	await h.wait(10.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town)
	var UB = load("res://scripts/universal_body.gd")
	var sets := [["2H_Ranged_Shoot", "2H_Ranged_Aiming", "2H_Ranged_Reload", "2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "2H_Melee_Idle"],
		["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal", "Dual_Attack", "Blocking", "Spellcast_Shoot", "Spellcasting"],
		["Chopping", "Pickaxing", "Hammering", "Digging", "Carrying", "Fishing_Cast"],
		["Death_A", "Death_B", "Death_C", "Hit_A", "Hit_B", "Cheer"],
		["Arguing", "Idle_Talk", "Waving", "Sit_Chair_Down", "Sit_Chair_Idle", "Idle_C"]]
	var cls := ["ranger", "knight", "barbarian", "mage", "cleric"]
	for n in sets.size():
		for r in sets[n].size():
			for c in 5:
				var b: Node3D = UB.hero(cls[n], n % 2 == 1, r)
				st.add(b, Vector3(c * 2.2 + (r % 2) * 12.0, 0, -(r / 2) * 0.0) + Vector3(0, (2 - r / 2) * 2.9, -(2 - r / 2) * 0.0), 0.6)
				var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
				var nm: String = sets[n][r]
				if ap.has_animation(nm):
					ap.play(nm)
					ap.seek(ap.get_animation(nm).length * c / 4.3, true)
					ap.pause()
				else:
					print("[ANIM] missing ", nm)
				if c == 2:
					st.label(b, nm, 2.5)
		st.frame(Vector3(10.4, 3.9, 0), 23.0, 3.0)
		await st.shot(h, "res://renders/audit/anim_%d.png" % n)
		st.clear()
		await h.wait(0.3)
	h.get_tree().quit()
