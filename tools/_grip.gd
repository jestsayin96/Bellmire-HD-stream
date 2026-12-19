extends RefCounted
## the game's own hero bodies, armed, at four moments of their attack: do the hands meet the weapon?
func run(h):
	var t = h.town
	await h.wait(14.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(t, Vector2i(1600, 1100))
	var rows := [["knight", "1H_Melee_Attack_Chop"], ["barbarian", "2H_Melee_Attack_Chop"], ["ranger", "2H_Ranged_Aiming"],
		["rogue", "Dual_Attack"], ["mage", "Spellcast_Shoot"]]
	for r in rows.size():
		var uid := "gr%d" % r
		t.chat_line(uid, "Grip%d" % r, "!enlist " + rows[r][0])
		var hero: Dictionary = t.roster.get_hero(uid)
		hero["armour"] = 2
		hero["weapon"] = 3
		for c in 4:
			var b = load("res://scripts/hero_body.gd").new()
			b.setup(t.roster, uid)
			b.town = t
			b.stay = true
			st.add(b, Vector3(c * 2.6, (rows.size() - 1 - r) * 2.4, 0), 0.7)
			await t.get_tree().process_frame
			await t.get_tree().process_frame
			b.set_process(false)
			b.set_physics_process(false)
			b.position = Vector3(c * 2.6, (rows.size() - 1 - r) * 2.4, 0)
			b.rotation.y = 0.7
			for n in b.find_children("*", "Label3D", true, false):
				n.visible = false
			var ap: AnimationPlayer = b._anim
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			var nm: String = rows[r][1]
			if ap.has_animation(nm):
				ap.playback_default_blend_time = 0.0
				ap.play(nm, 0.0)
				ap.seek(ap.get_animation(nm).length * (0.15 + 0.22 * c), true)
				ap.advance(0.02)
				ap.advance(0.0)
			if c == 0:
				st.label(b, "%s %s" % [rows[r][0], nm], 2.2)
	st.frame(Vector3(3.9, 5.8, 0), 17.0, 4.0)
	await h.wait(1.0)
	await st.shot(h, "res://renders/audit/grip.png")
	h.get_tree().quit()
