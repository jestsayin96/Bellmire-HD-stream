extends Node
## bounty.gd — System 28 foundation
## S281 — Bounty Board: rotating bounties the town posts each day.
##         One active bounty per hero. Progress tracked against hero
##         stats. Claiming awards gold. Per-hero stats: bounty_active,
##         bounty_at, bounty_target, bounty_progress, bounty_total,
##         bounty_last_claim.

var town: Node

# ── constants ──────────────────────────────────────────────
const MAX_BOARD := 4            # bounties on the board at once
const COOLDOWN := 300.0         # 5 minutes between claims
const BOARD_SEED := "bellmire"  # hashed with the day for rotation

# ── bounty catalogue ──────────────────────────────────────
# stat     — hero-dict key whose int value is compared to target.
# target   — value the stat must reach (cumulative, not per-bounty).
# tier     — difficulty 1-3 (scales gold).
const CATALOGUE: Array[Dictionary] = [
	# ── combat ──
	{"id": "slay_ten",       "name": "Pest Control",        "desc": "Slay 10 creatures in the dungeon.",
	 "stat": "kills",        "target": 10,  "tier": 1, "gold": 15},
	{"id": "slay_fifty",     "name": "Dungeon Sweep",       "desc": "Slay 50 creatures total.",
	 "stat": "kills",        "target": 50,  "tier": 2, "gold": 40},
	{"id": "slay_hundred",   "name": "Beast Breaker",       "desc": "Slay 100 creatures total.",
	 "stat": "kills",        "target": 100, "tier": 3, "gold": 80},
	# ── delving ──
	{"id": "clear_three",    "name": "Shallow Diver",       "desc": "Clear 3 dungeon floors.",
	 "stat": "floors",       "target": 3,   "tier": 1, "gold": 12},
	{"id": "clear_ten",      "name": "Depths Walker",       "desc": "Clear 10 dungeon floors.",
	 "stat": "floors",       "target": 10,  "tier": 2, "gold": 35},
	{"id": "clear_thirty",   "name": "Underking",           "desc": "Clear 30 dungeon floors.",
	 "stat": "floors",       "target": 30,  "tier": 3, "gold": 75},
	# ── errands ──
	{"id": "errand_five",    "name": "Willing Worker",      "desc": "Complete 5 errands.",
	 "stat": "errand_total", "target": 5,   "tier": 1, "gold": 10},
	{"id": "errand_twenty",  "name": "Town Hand",           "desc": "Complete 20 errands.",
	 "stat": "errand_total", "target": 20,  "tier": 2, "gold": 30},
	# ── crafting ──
	{"id": "craft_five",     "name": "Forge Starter",       "desc": "Craft 5 items at any counter.",
	 "stat": "craft_total",  "target": 5,   "tier": 1, "gold": 10},
	{"id": "craft_twenty",   "name": "Workshop Regular",    "desc": "Craft 20 items total.",
	 "stat": "craft_total",  "target": 20,  "tier": 2, "gold": 25},
	# ── scouting ──
	{"id": "scout_three",    "name": "Wide Eyes",           "desc": "Complete 3 scouts.",
	 "stat": "scout_total",  "target": 3,   "tier": 1, "gold": 10},
	{"id": "scout_ten",      "name": "Trailblazer",         "desc": "Complete 10 scouts.",
	 "stat": "scout_total",  "target": 10,  "tier": 2, "gold": 30},
	# ── daily ──
	{"id": "streak_five",    "name": "Faithful",            "desc": "Reach a 5-day check-in streak.",
	 "stat": "daily_best",   "target": 5,   "tier": 1, "gold": 15},
]

# ── lookup ────────────────────────────────────────────────
var _by_id: Dictionary = {}  # id -> index in CATALOGUE

func setup(t: Node) -> void:
	town = t
	for i in CATALOGUE.size():
		_by_id[CATALOGUE[i]["id"]] = i
	print("BOUNTY BOARD on: System 28 (bounties) — %d in catalogue, %d on board" % [CATALOGUE.size(), MAX_BOARD])

# ── helpers ───────────────────────────────────────────────
func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

# ── board: today's bounties ──────────────────────────────
func _day_seed() -> int:
	var d := Time.get_date_dict_from_system()
	return hash("%s:%d:%d:%d" % [BOARD_SEED, d["year"], d["month"], d["day"]])

func board() -> Array[Dictionary]:
	"""Return today's bounty board (MAX_BOARD entries from the catalogue)."""
	var rng := RandomNumberGenerator.new()
	rng.seed = _day_seed()
	var pool: Array[int] = []
	for i in CATALOGUE.size():
		pool.append(i)
	# Fisher-Yates with the day seed
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[Dictionary] = []
	for k in mini(MAX_BOARD, pool.size()):
		out.append(CATALOGUE[pool[k]])
	return out

func board_ids() -> Array[String]:
	"""Today's bounty ids for validation."""
	var ids: Array[String] = []
	for b: Dictionary in board():
		ids.append(String(b["id"]))
	return ids

# ── accept ────────────────────────────────────────────────

## Accept a bounty by id. Returns the town's answer.
func accept(user_id: String, bounty_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system():
		return "%s is in jail and cannot work bounties." % String(h.get("name", "Someone"))
	if not _roster().is_alive(user_id):
		return "Dead heroes cannot take bounties."
	# already have an active bounty?
	var active := String(h.get("bounty_active", ""))
	if active != "":
		if active == bounty_id:
			return "You already have that bounty. Check your progress."
		return "You already have a bounty (%s). Finish or abandon it first." % _name_for(active)
	# on the board today?
	# FIX-BOUNTY (Dec 14 live): the hub's snapshot can be a few seconds older than the
	# board (day rollover / reload), so any real catalogue bounty is accepted.
	if not _by_id.has(bounty_id):
		return "Unknown bounty."
	var def_dict: Dictionary = CATALOGUE[_by_id[bounty_id]]
	# snapshot the hero's current stat so progress is relative
	var base := int(h.get(def_dict["stat"], 0))
	h["bounty_active"] = bounty_id
	h["bounty_at"] = Time.get_unix_time_from_system()
	h["bounty_base"] = base
	h["bounty_target"] = int(def_dict["target"])
	h["bounty_progress"] = 0
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _tname := String(def_dict["name"])
		var _line := LorePool.pick("bounty_lines", "take",
			{"name": _hname, "target": _tname},
			"%s takes the bounty on %s." % [_hname, _tname])
		town.chronicle_line(_line, "bounty")
	return "Bounty accepted: %s — %s" % [def_dict["name"], def_dict["desc"]]

# ── check progress ────────────────────────────────────────

func check(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	var active := String(h.get("bounty_active", ""))
	if active == "":
		return "No active bounty. Visit the board to accept one."
	if not _by_id.has(active):
		# stale bounty from an older catalogue version — clear it
		_clear_bounty(h, user_id)
		return "Your bounty expired. Visit the board for a new one."
	var def_dict: Dictionary = CATALOGUE[_by_id[active]]
	var base := int(h.get("bounty_base", 0))
	var current := int(h.get(def_dict["stat"], 0))
	var progress := maxi(0, current - base)
	var target := int(def_dict["target"])
	h["bounty_progress"] = mini(progress, target)
	# FIX-B14: a bounty stands for 3 in-game days (3 x 1200 s). Finished work still pays; unfinished work lapses.
	if progress < target and float(h.get("bounty_at", 0.0)) > 0.0 \
			and Time.get_unix_time_from_system() - float(h.get("bounty_at", 0.0)) > 3600.0:
		_log_history(h, active, 0, "lapsed")
		_clear_bounty(h, user_id)
		return "Your bounty ran out its three days. Visit the board for a new one."
	if progress >= target:
		return "%s — COMPLETE. Claim your reward." % def_dict["name"]
	return "%s — %d / %d %s." % [def_dict["name"], progress, target, def_dict["stat"]]

# ── claim ─────────────────────────────────────────────────

func claim(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system():
		return "%s is in jail and cannot work bounties." % String(h.get("name", "Someone"))
	var active := String(h.get("bounty_active", ""))
	if active == "":
		return "No bounty to claim."
	if not _by_id.has(active):
		_log_history(h, active, 0, "lapsed")
		_clear_bounty(h, user_id)
		return "Your bounty expired. Visit the board for a new one."
	var def_dict: Dictionary = CATALOGUE[_by_id[active]]
	var base := int(h.get("bounty_base", 0))
	var current := int(h.get(def_dict["stat"], 0))
	var progress := maxi(0, current - base)
	var target := int(def_dict["target"])
	if progress < target:
		return "%s — not done yet (%d / %d)." % [def_dict["name"], progress, target]
	# award gold
	var gold := int(def_dict["gold"])
	h["gold"] = int(h.get("gold", 0)) + gold
	h["bounty_total"] = int(h.get("bounty_total", 0)) + 1
	h["bounty_last_claim"] = Time.get_unix_time_from_system()
	_log_history(h, active, gold, "claimed")
	if town and town.morality != null:
		town.morality.shift(user_id, 1, "bounty_claim")   # FX-6 G
	if town and town.reputation != null:
		town.reputation.shift(user_id, "bellmire", 3)   # FX-37
	_clear_bounty(h, user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _tname := String(def_dict["name"])
		var _line := LorePool.pick("bounty_lines", "complete",
			{"name": _hname, "target": _tname, "gold": gold},
			"%s collects the bounty on %s (+%d gold)." % [_hname, _tname, gold])
		town.chronicle_line(_line, "bounty")
	# S300: notification_lines wiring
	if town and town.has_node("Notifications"):
		town.notifications.push_line(h, "bounty_done", {"name": h.get("name", ""), "item": def_dict["name"], "gold": str(gold)})
	return "Bounty complete: %s — +%d gold." % [def_dict["name"], gold]

# ── abandon ───────────────────────────────────────────────

func abandon(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	var active := String(h.get("bounty_active", ""))
	if active == "":
		return "No bounty to abandon."
	var name := _name_for(active)
	_log_history(h, active, 0, "lapsed")
	_clear_bounty(h, user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _line := LorePool.pick("bounty_lines", "abandon",
			{"name": _hname, "target": name},
			"%s abandons the bounty on %s." % [_hname, name])
		town.chronicle_line(_line, "bounty")
	# S300: notification_lines wiring
	if town and town.has_node("Notifications"):
		town.notifications.push_line(h, "bounty_failed", {"name": h.get("name", ""), "item": name})
	return "Bounty abandoned: %s." % name

# ── internals ─────────────────────────────────────────────

## FX-53: the hero's bounty history, newest first, capped. Lives on the hero dict, so it saves with the roster.
const HISTORY_CAP := 12

func _log_history(h: Dictionary, bounty_id: String, reward: int, status: String) -> void:
	var hist: Array = h.get("bounty_history", [])
	hist.push_front({"target": _name_for(bounty_id), "reward": reward, "status": status, "at": int(Time.get_unix_time_from_system())})
	if hist.size() > HISTORY_CAP:
		hist.resize(HISTORY_CAP)
	h["bounty_history"] = hist

func history_snapshot(user_id: String) -> Array:
	var out: Array = []
	var hist: Variant = _hero(user_id).get("bounty_history", [])
	if hist is Array:
		for e in hist:
			if e is Dictionary:
				out.append({"target": String(e.get("target", "")), "reward": int(e.get("reward", 0)),
					"status": String(e.get("status", "lapsed")), "at": int(e.get("at", 0))})
	return out

func _clear_bounty(h: Dictionary, user_id: String) -> void:
	h["bounty_active"] = ""
	h["bounty_at"] = 0.0
	h["bounty_base"] = 0
	h["bounty_target"] = 0
	h["bounty_progress"] = 0
	var r := _roster()
	if r:
		r.changed.emit(user_id)

func _name_for(bounty_id: String) -> String:
	if _by_id.has(bounty_id):
		return String(CATALOGUE[_by_id[bounty_id]]["name"])
	return bounty_id

# ── snapshot output ───────────────────────────────────────

func hero_snapshot(user_id: String) -> Dictionary:
	var h := _hero(user_id)
	var active := String(h.get("bounty_active", ""))
	var out := {
		"bounty_total": int(h.get("bounty_total", 0)),
		"bounty_active": active,
		"bounty_progress": int(h.get("bounty_progress", 0)),
		"bounty_target": int(h.get("bounty_target", 0)),
	}
	# refresh progress from live stat
	if active != "" and _by_id.has(active):
		var def_dict: Dictionary = CATALOGUE[_by_id[active]]
		var base := int(h.get("bounty_base", 0))
		var current := int(h.get(def_dict["stat"], 0))
		out["bounty_progress"] = mini(maxi(0, current - base), int(def_dict["target"]))
		out["bounty_target"] = int(def_dict["target"])
		out["bounty_name"] = String(def_dict["name"])
		out["bounty_done"] = out["bounty_progress"] >= out["bounty_target"]
	else:
		out["bounty_name"] = ""
		out["bounty_done"] = false
	return out

func board_snapshot() -> Array[Dictionary]:
	"""Today's board for the hub display."""
	var out: Array[Dictionary] = []
	for b: Dictionary in board():
		out.append({
			"id": String(b["id"]),
			"name": String(b["name"]),
			"desc": String(b["desc"]),
			"tier": int(b["tier"]),
			"gold": int(b["gold"]),
		})
	return out
