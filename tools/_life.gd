extends SceneTree
## what the town's people are doing, sampled every 2 s for two minutes of game time at level 12
var t: Node
var f := 0
var tally := {}
var by_role := {}
func _initialize() -> void:
	t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(t)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 60:
		t.economy.renown = 4000
		t.economy.town_level = 12
		t.show_level(12, true)
	if f < 900 or f % 60 != 0:
		return f > 900 + 3600
	for o in t.people:
		if not is_instance_valid(o) or o.get("user_id") != null:
			continue
		var what := "indoors"
		if o.visible and not o.inside:
			var clip := String(o._anim.current_animation) if o._anim != null else ""
			if not o._route.is_empty() or clip.begins_with("Walking") or clip.begins_with("Running"):
				what = "walking"
			elif o._sat or clip.begins_with("Sit"):
				what = "sitting"
			elif clip in ["Idle_Talk", "Arguing", "Cheer", "Waving", "Sit_Talk"]:
				what = "talking"
			elif clip in ["Idle", "Idle_B", "Idle_C", "Unarmed_Idle", ""]:
				what = "standing idle"
			else:
				what = "working or doing"
		tally[what] = int(tally.get(what, 0)) + 1
		if what == "standing idle":
			var k := "%s stay=%s job=%s" % [o.role, o.stay, o._at_job]
			by_role[k] = int(by_role.get(k, 0)) + 1
	if f >= 900 + 3600:
		var n := 0
		for k in tally:
			n += tally[k]
		var out := ""
		for k in tally:
			out += "%s=%d%% " % [k, int(round(100.0 * tally[k] / n))]
		print("[LIFE] ", out)
		var keys := by_role.keys()
		keys.sort_custom(func(a, b): return by_role[a] > by_role[b])
		for k in keys.slice(0, 8):
			print("[LIFE] idle: ", k, " = ", by_role[k])
		return true
	return false
