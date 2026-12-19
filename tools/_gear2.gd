extends RefCounted
## armour contact sheets: tiers 0..5 across, front / side / back down, for a calling, male and female.
## GEAR_CLASSES=knight,mage  GEAR_OUT=res://docs/gear_round2
func run(h):
	await h.wait(10.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town, Vector2i(1500, 1100))
	var UB = load("res://scripts/universal_body.gd")
	var out := OS.get_environment("GEAR_OUT")
	if out == "":
		out = "res://docs/gear_round2"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var classes := OS.get_environment("GEAR_CLASSES")
	if classes == "":
		classes = "knight,ranger,mage,rogue,cleric,barbarian"
	for cls in classes.split(","):
		for female in [false, true]:
			for tier in 6:
				for row in 3:
					var b: Node3D = UB.hero(cls, female, 2)
					if b == null:
						continue
					UB.dress(b, {"class": cls, "armour": tier, "cos": {}})
					st.add(b, Vector3(tier * 1.9, (2 - row) * 2.9, 0), [0.0, PI / 2.0, PI][row])
					var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
					ap.play("Idle")
					ap.seek(0.3, true)
					ap.pause()
					if row == 0:
						st.label(b, "tier %d" % tier, 2.35)
			st.frame(Vector3(4.75, 3.9, 0), 11.6, 2.0)
			await st.shot(h, "%s/%s_%s.png" % [out, cls, "f" if female else "m"])
			st.clear()
			await h.wait(0.2)
	h.get_tree().quit()
