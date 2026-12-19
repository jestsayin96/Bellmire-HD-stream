extends RefCounted
## the worst poses for fit: walk, run, attack, sit, down — a row each; callings across, at tier 1, 3 and 5
func run(h):
	await h.wait(10.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town, Vector2i(1700, 1100))
	var UB = load("res://scripts/universal_body.gd")
	var poses := [["Walking_A", 0.28], ["Running_B", 0.2], ["1H_Melee_Attack_Slice_Diagonal", 0.5], ["Sit_Chair_Idle", 0.5], ["Death_A", 0.98]]
	var who := [["knight", false], ["knight", true], ["mage", false], ["cleric", true]]
	for tier in [1, 3, 5]:
		for r in poses.size():
			for c in who.size():
				for v in 2:
					var b: Node3D = UB.hero(who[c][0], who[c][1], 2)
					UB.dress(b, {"class": who[c][0], "armour": tier, "cos": {}})
					st.add(b, Vector3(c * 4.2 + v * 1.9, (4 - r) * 2.3, 0), [0.5, PI / 2.0][v])
					var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
					ap.play(poses[r][0])
					ap.seek(ap.get_animation(poses[r][0]).length * float(poses[r][1]), true)
					ap.pause()
		st.frame(Vector3(7.4, 5.6, 0), 18.0, 6.0)
		await st.shot(h, "res://docs/gear_round2/poses_tier%d.png" % tier)
		st.clear()
		await h.wait(0.2)
	h.get_tree().quit()
