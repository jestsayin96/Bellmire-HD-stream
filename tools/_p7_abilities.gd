extends SceneTree
## Phase 7: data/abilities.json against roster.gd, and every active fired once in a real floor.
## run: sh tools/test_run.sh --headless --fixed-fps 60 --script res://tools/_p7_abilities.gd
var _t: Node3D
var _f := 0
var _d: Node
var _bad: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _physics_process(_dt: float) -> bool:
	_f += 1
	if _f == 120:
		_t.call("chat_line", "p7", "Tester", "!enlist knight")
	if _f == 180:
		var R = load("res://scripts/roster.gd")
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/abilities.json"))
		if int(data["spec_levels"][0]) != R.SPEC_AT:
			_bad.append("spec level")
		for k in R.ABILITY_WORDS:
			if not data["passives"].has(k) or data["passives"][k]["name"] != R.ABILITY_WORDS[k][0] or data["passives"][k]["text"] != R.ABILITY_WORDS[k][1]:
				_bad.append("passive " + k)
		for c in R.CLASSES:
			if not data["classes"].has(c):
				_bad.append("class missing " + c)
				continue
			var row: Dictionary = data["classes"][c]
			for at in R.CLASS_UNLOCKS.get(c, {}):
				if String(row["unlocks"].get(str(at), "")) != String(R.CLASS_UNLOCKS[c][at]):
					_bad.append("unlock %s %s" % [c, str(at)])
			for p in row["paths"]:
				if not R.SPECS[c].has(p["id"]) or R.SPECS[c][p["id"]]["gifts"] != p["gifts"]:
					_bad.append("path %s %s" % [c, p["id"]])
		_d = load("res://scripts/delve.gd").new()
		_d.town = _t
		_d.roster = _t.get("roster")
		_d.lane = -40
		_t.add_child(_d)
		_d.start(["p7"])
	if _f > 200 and _d != null and _d.dun != null and _d.state != "building" and not _d.dun.monsters.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/abilities.json"))
		_d.set_physics_process(false)
		var m: Dictionary = _d.party[0]
		var fired := 0
		var total := 0
		var effect := 0
		for c in data["classes"]:
			m["h"]["class"] = c
			for a in data["classes"][c]["actives"]:
				total += 1
				var mon = _d.dun.monsters[0]
				mon.hp = 100000.0
				mon.max_hp = 100000.0
				mon.set_meta("cst", {})
				mon.global_position = m["body"].global_position + Vector3(1.5, 0, 0)
				m["hp"] = float(m["max"]) * 0.4
				m["st"] = {}
				m["ward_t"] = 0.0
				var hp0: float = mon.hp
				var me0: float = m["hp"]
				_d.combat._run(a, m, mon, [mon], [m])
				if int(_d.combat.used.get(a["id"], 0)) > 0:
					fired += 1
				var kind := String(a["kind"])
				var did: bool = (mon.hp < hp0) if kind in ["strike", "area", "volley", "leap", "retreat", "drain"] else (m["hp"] > me0 if kind in ["heal", "healall"] else (float(m["ward_t"]) > 0.0 if kind == "ward" else (m["st"] as Dictionary).has("haste")))
				if String(a["status"]) in ["stun", "slow", "burn", "bleed", "poison"]:
					did = did and (mon.get_meta("cst", {}) as Dictionary).has(a["status"])
				if did:
					effect += 1
				else:
					_bad.append("no effect: " + a["id"])
		# and the AI's own chooser gets to every one of them
		var picked := 0
		for c in data["classes"]:
			m["h"]["class"] = c
			m["h"]["level"] = 30
			m.erase("cd")
			var want: Array = data["classes"][c]["actives"]
			var seen := {}
			for i in 40:
				var mon = _d.dun.monsters[0]
				mon.hp = 100000.0
				mon.global_position = m["body"].global_position + Vector3(1.5, 0, 0)
				m["hp"] = float(m["max"]) * 0.4
				if m.has("cd"):
					for k in m["cd"]:
						if seen.has(k):
							m["cd"][k] = 99.0
						else:
							m["cd"][k] = 0.0
				m["gcd"] = 0.0
				var before: Dictionary = _d.combat.used.duplicate()
				_d.combat.try_ability(m, mon, [mon], [m], 0.0)
				for a in want:
					if int(_d.combat.used.get(a["id"], 0)) > int(before.get(a["id"], 0)):
						seen[a["id"]] = true
			picked += seen.size()
			if seen.size() != want.size():
				_bad.append("chooser skips on %s: %d of %d" % [c, seen.size(), want.size()])
		print("P7_PICKED %d of %d" % [picked, total])
		print("P7_RESULT actives=%d fired=%d with_effect=%d problems=%s" % [total, fired, effect, str(_bad)])
		return true
	return _f > 3000
