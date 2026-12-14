extends Node
## retreat.gd — System 24 foundation
## S286 — Viewer-requested retreat: a viewer whose hero is underground can ask
##         the party to turn back after the current floor. The retreat node
##         tracks pending requests, enforces cooldown and cost, and feeds the
##         hub's Retreat panel through hero_snapshot().
##
##         The DELVE reads pending retreats in _floor_decision() and honours
##         the first valid one before its usual oil / HP / max-floor checks.
##         A retreat costs gold per floor already descended: deep retreats are
##         expensive, discouraging trivial use while keeping the escape real.
##
##         Hub fields (paintRetreat reads these from snapshot):
##           retreat_in_scar   — bool  (hero is underground right now)
##           retreat_ready     — bool  (retreat can be requested)
##           retreat_cooldown  — int   (seconds until next request allowed)
##           retreat_cost      — int   (gold cost to retreat from current floor)
##           retreat_party     — str   (party members, comma-separated names)
##           retreat_pending   — bool  (a retreat has been requested)

var town: Node

# ── constants ──────────────────────────────────────────────
const COOLDOWN := 300.0          # 5 minutes between retreat requests per hero
const COST_PER_FLOOR := 5        # gold per floor descended (floor 6 = 30g)
const MIN_FLOOR := 2             # can't retreat on floor 1 (you just got there)

# ── per-hero state ─────────────────────────────────────────
# uid -> {pending: bool, last_request: float, floor_at: int}
var _state: Dictionary = {}

# ── E2: retreat_lines from data/lore_lines.json (C-362 content) ──
var _rl: Dictionary = {}
var _rl_tried := false

func setup(t: Node) -> void:
	town = t

# ── E2: lazy-load retreat_lines from lore_lines.json ──────
func _rl_ready() -> bool:
	if not _rl.is_empty():
		return true
	if _rl_tried:
		return false
	_rl_tried = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			var rl = (d as Dictionary).get("retreat_lines")
			if rl is Dictionary:
				_rl = rl as Dictionary
	return not _rl.is_empty()

## E2: pick a random line from base + alt pools, replace tokens.
func _rl_pick(key: String, tokens: Dictionary = {}) -> String:
	if not _rl_ready():
		return ""
	var pool: Array = []
	var base = _rl.get(key)
	if base is Array:
		pool.append_array(base as Array)
	for suffix in ["_alt", "_alt2", "_alt3", "_alt4"]:
		var alt = _rl.get(key + suffix)
		if alt is Array:
			pool.append_array(alt as Array)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

## E2: pick a reply string from replies + replies_alt dicts.
func _rl_reply(key: String, tokens: Dictionary = {}) -> String:
	if not _rl_ready():
		return ""
	var pool: Array = []
	for suffix in ["", "_alt", "_alt2", "_alt3", "_alt4"]:
		var rd = _rl.get("replies" + suffix)
		if rd is Dictionary:
			var val = (rd as Dictionary).get(key, "")
			if val is String and String(val) != "":
				pool.append(val)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

# ── public API (called by hub_actions.gd decide) ──────────

## Request a retreat for the viewer's hero.
func request(uid: String) -> String:
	var r: Roster = town.get("roster") if town else null
	if r == null:
		return "No roster."
	var h := r.get_hero(uid)
	if h.is_empty():
		return ""
	# must be in a delve
	if not _is_in_scar(uid):
		var line := _rl_reply("not_in_scar")
		return line if line != "" else "Your hero is not in the scar right now."
	# cooldown check
	var now := Time.get_unix_time_from_system()
	var s := _hero_state(uid)
	if now - float(s.get("last_request", 0.0)) < COOLDOWN:
		var left := int(COOLDOWN - (now - float(s.get("last_request", 0.0))))
		var line := _rl_reply("cooldown", {"secs": str(left)})
		return line if line != "" else "Retreat on cooldown — %d seconds left." % left
	# floor check
	var fl := _current_floor(uid)
	if fl < MIN_FLOOR:
		var line := _rl_reply("too_early")
		return line if line != "" else "The party just entered — too early to turn back."
	# cost check
	var cost := fl * COST_PER_FLOOR
	var gold := int(h.get("gold", 0))
	if gold < cost:
		var line := _rl_reply("broke", {"gold": str(cost), "n": str(fl)})
		return line if line != "" else "Not enough gold — retreat costs %dg from floor %d (you have %dg)." % [cost, fl, gold]
	# deduct gold and mark pending
	r.add_gold(uid, -cost)
	if r.gold_sinks != null:      # FX-38
		r.gold_sinks.spend(uid, "retreat", cost)
	s["pending"] = true
	s["last_request"] = now
	s["floor_at"] = fl
	_state[uid] = s
	var hname := String(h.get("name", uid))
	# crier announcement: paid
	var crier := _rl_pick("paid", {"name": hname, "gold": str(cost)})
	if crier != "":
		_say(crier)
	# reply to the viewer
	var line := _rl_reply("paid_ok", {"name": hname, "gold": str(cost)})
	return line if line != "" else "%s paid %dg — the party will turn back after this floor." % [hname, cost]

## Cancel a pending retreat (viewer changed their mind).
func cancel(uid: String) -> String:
	var s := _hero_state(uid)
	if not s.get("pending", false):
		var line := _rl_reply("none_pending")
		return line if line != "" else "No retreat pending."
	s["pending"] = false
	_state[uid] = s
	# crier announcement: cancelled
	var r: Roster = town.get("roster") if town else null
	if r:
		var h := r.get_hero(uid)
		var hname := String(h.get("name", uid)) if not h.is_empty() else uid
		var crier := _rl_pick("cancelled", {"name": hname})
		if crier != "":
			_say(crier)
	var line := _rl_reply("cancel_ok")
	return line if line != "" else "Retreat cancelled (gold is not refunded)."

## Check retreat status for a viewer.
func status(uid: String) -> String:
	if not _is_in_scar(uid):
		var line := _rl_reply("not_in_scar")
		return line if line != "" else "Your hero is not underground."
	var s := _hero_state(uid)
	if s.get("pending", false):
		var line := _rl_reply("pending")
		return line if line != "" else "Retreat is pending — the party will turn back after this floor."
	var fl := _current_floor(uid)
	if fl < MIN_FLOOR:
		return "Floor %d — too early to retreat." % fl
	var cost := fl * COST_PER_FLOOR
	var now := Time.get_unix_time_from_system()
	var cd_secs: float = COOLDOWN - (now - float(s.get("last_request", 0.0)))
	if cd_secs > 0:
		var line := _rl_reply("cost_line", {"gold": str(cost), "n": str(fl), "secs": str(int(cd_secs))})
		return line if line != "" else "Retreat costs %dg from floor %d — cooldown %ds." % [cost, fl, int(cd_secs)]
	var line := _rl_reply("ready", {"gold": str(cost), "n": str(fl)})
	return line if line != "" else "Retreat costs %dg from floor %d — ready." % [cost, fl]

# ── delve integration (called by delve._floor_decision) ───

## Returns the uid of the first party member with a pending retreat, or "".
func pop_pending(party_uids: Array) -> String:
	for uid in party_uids:
		var ps := _hero_state(uid)
		if ps.get("pending", false):
			ps["pending"] = false
			_state[uid] = ps
			return uid
	return ""

# ── snapshot (called by snapshot_pub.gd per hero) ─────────

func hero_snapshot(uid: String) -> Dictionary:
	var in_scar := _is_in_scar(uid)
	var s := _hero_state(uid)
	var now := Time.get_unix_time_from_system()
	var cd_left := 0
	if s.has("last_request"):
		cd_left = maxi(0, int(COOLDOWN - (now - float(s.get("last_request", 0.0)))))
	var fl := _current_floor(uid) if in_scar else 0
	var cost := fl * COST_PER_FLOOR if fl >= MIN_FLOOR else 0
	var party_names := _party_names(uid) if in_scar else ""
	return {
		"retreat_in_scar": in_scar,
		"retreat_ready": in_scar and fl >= MIN_FLOOR and cd_left == 0,
		"retreat_cooldown": cd_left,
		"retreat_cost": cost,
		"retreat_party": party_names,
		"retreat_pending": s.get("pending", false),
	}

# ── internals ─────────────────────────────────────────────

func _hero_state(uid: String) -> Dictionary:
	if _state.has(uid):
		return _state[uid].duplicate()
	return {"pending": false, "last_request": 0.0, "floor_at": 0}

func _is_in_scar(uid: String) -> bool:
	if not town:
		return false
	var chat = town.get("chat")
	if chat == null:
		return false
	var away = chat.get("away")
	if typeof(away) != TYPE_DICTIONARY:
		return false
	var val := String(away.get(uid, ""))
	return val.contains("scar")

func _current_floor(uid: String) -> int:
	if not town:
		return 0
	var delve = town.get("delve")
	if delve == null or not is_instance_valid(delve):
		return 0
	if not delve.has_method("get"):
		return int(delve.get("floor_no")) if "floor_no" in delve else 0
	return int(delve.get("floor_no"))

func _party_names(uid: String) -> String:
	if not town:
		return ""
	var delve = town.get("delve")
	if delve == null or not is_instance_valid(delve):
		return ""
	var party = delve.get("party")
	if typeof(party) != TYPE_ARRAY:
		return ""
	var names := PackedStringArray()
	for m in party:
		if typeof(m) == TYPE_DICTIONARY and m.has("h"):
			names.append(String(m["h"].get("name", "")))
	return ", ".join(names)

func _say(line: String) -> void:
	if town and town.has_method("feed_line"):
		town.feed_line(line)
	print("RETREAT: " + line)
