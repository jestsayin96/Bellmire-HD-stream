extends RefCounted
## Close-up motion sheets at about the player camera's distance. Each sheet: clips across, front / side /
## back down. FIT_WHO = "me" (the played hero's own save) or class names; FIT_SEX = m,f; FIT_TIERS = 0..5;
## FIT_OUT = folder. Run: FIT_WHO=me CAP_T=200 sh tools/_cap.sh tools/_fit_close.gd close
const CLIPS := ["Idle", "Walking_A", "Running_A", "1H_Melee_Attack_Chop", "Spellcast_Shoot", "Block", "Sit_Chair_Idle", "Hit_A"]

func run(h):
	await h.wait(8.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(h.town, Vector2i(2000, 1200))
	var UB = load("res://scripts/universal_body.gd")
	var out := OS.get_environment("FIT_OUT")
	if out == "":
		out = "res://docs/fit_round_26dec"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var who := OS.get_environment("FIT_WHO").split(",", false)
	var sexes := OS.get_environment("FIT_SEX").split(",", false)
	if sexes.is_empty():
		sexes = PackedStringArray(["m", "f"])
	var tiers := OS.get_environment("FIT_TIERS").split(",", false)
	if tiers.is_empty():
		tiers = PackedStringArray(["3"])
	for cls in who:
		var jobs: Array = []
		if cls == "me":
			var r = h.town.roster
			r.load_all()
			for uid in r.heroes:
				if String(r.heroes[uid].get("name", "")) == "JestSayin96":
					var me: Dictionary = r.heroes[uid]
					print("[CLOSE] me class=", me["class"], " armour=", me.get("armour"), " acc=", me.get("acc"), " cos=", me.get("cos"), " weapon=", me.get("weapon"))
					jobs.append(["me", me, String(me.get("gender", "")) == "female"])
		else:
			for s in sexes:
				for tier in tiers:
					jobs.append(["%s_%s_t%s" % [cls, s, tier], {"class": cls, "armour": int(tier), "cos": {}, "weapon": int(tier)}, s == "f"])
		for j in jobs:
			var d: Dictionary = j[1]
			for i in CLIPS.size():
				for row in 3:
					var b: Node3D = UB.hero(String(d["class"]), bool(j[2]), 2)
					if b == null:
						continue
					UB.dress(b, d)
					Gear.dress_cosmetics(b, d)
					var fam := String(Roster.CLASSES[String(d["class"])].get("family", ""))
					var wp: String = h.town.roster.weapon_mesh(d)
					if wp != "":
						Gear.equip(b, wp if wp.begins_with("res://") else Gear.ADV + wp, "handslot.r", "weapon", 1.0)
					var off := String(Roster.CLASSES[String(d["class"])].get("offhand", ""))
					if off != "":
						off = off if off.begins_with("res://") else Gear.ADV + off
						Gear.equip(b, off, h.town.roster.offhand_bone(d), "offhand", Gear.offhand_scale(off))
					st.add(b, Vector3(i * 2.0, (2 - row) * 3.0, 0), [0.0, PI / 2.0, PI][row])
					var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
					var clip := _clip(UB, ap, CLIPS[i])
					if clip != "":
						ap.play(clip)
						ap.seek(ap.get_animation(clip).length * 0.45, true)
						ap.pause()
					if row == 0:
						st.label(b, CLIPS[i].left(14), 2.5)
			st.frame(Vector3(7.0, 4.0, 0), 16.4, 4.0)
			await st.shot(h, "%s/%s.png" % [out, j[0]])
			st.clear()
			await h.wait(0.2)
	h.get_tree().quit()

func _clip(UB, ap: AnimationPlayer, want: String) -> String:
	if ap.has_animation(want):
		return want
	var mapped := String(UB.CLIPS.get(want, ""))
	for n in ap.get_animation_list():
		if String(n).ends_with("/" + want) or (mapped != "" and (String(n) == mapped or String(n).ends_with("/" + mapped))):
			return n
	return ""
