extends SceneTree
## S203: the wall's tier-up is cried. Walks town levels 0..12 through town_tiers.changes() and
## checks the wall row appears EXACTLY at the wall's own tier steps (read off tier_of on the entry
## town.gd draws), carries content's upgrade_events.wall.to_<t> crier, founding is silent, and the
## chat line (chatcmd.town_rise_line) actually READS it. Prints one verdict line; red if any fails.
func _init() -> void:
	var tt = preload("res://scripts/town_tiers.gd").new()
	var bad: Array = []
	if not tt.setup():
		print("S203_WALLCRY FAIL setup")
		quit(1)
		return
	var ue: Dictionary = tt.tb.get("upgrade_events", {}).get("wall", {})
	var we := {"family": "wall", "level": 1}
	var seen: Array = []
	for lv in range(0, 12):
		var rows: Array = tt.changes(lv, lv + 1)
		var walls := rows.filter(func(r): return String(r.get("kind", "")) == "wall")
		var ta: int = tt.tier_of(we, lv)
		var tb2: int = tt.tier_of(we, lv + 1)
		if tb2 > ta:
			if walls.size() != 1:
				bad.append("missing_%d_%d" % [lv, lv + 1])
				continue
			var w: Dictionary = walls[0]
			seen.append("%d>%d:t%d" % [lv, lv + 1, int(w["tier"])])
			if ta == 0:
				if String(w["crier"]) != "":
					bad.append("founding_cried")
				continue
			var want := String(ue.get("to_%d" % tb2, {}).get("crier", ""))
			if want == "" or String(w["crier"]) != want:
				bad.append("wrong_cry_t%d" % tb2)
			if String(w["mesh"]) == "":
				bad.append("no_mesh_t%d" % tb2)
			var line := String(preload("res://scripts/chatcmd.gd").town_rise_line(rows, lv + 1))
			if line.find(want) < 0:
				bad.append("chat_unread_t%d" % tb2)
			print("S203 ", lv, "->", lv + 1, " rows=", rows.size(), " chat: ", line)
		elif walls.size() != 0:
			bad.append("spurious_%d_%d" % [lv, lv + 1])
	if seen.size() != 3:
		bad.append("steps=%d" % seen.size())
	print("S203_WALLCRY %s steps=%s bad=%s" % ["OK" if bad.is_empty() else "FAIL", str(seen), str(bad)])
	quit(0 if bad.is_empty() else 1)
