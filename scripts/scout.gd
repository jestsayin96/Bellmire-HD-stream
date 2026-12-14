extends Node
## scout.gd — System 27 foundation
## S280 — Scouting: a hero sends a scout ahead into the wild.
##         One scout at a time per viewer. Auto-returns after DURATION
##         seconds. Reports danger, findings, tracks. Rewards gold.
##         Per-hero stats: scout_out, scout_at, scout_region,
##         scout_total, scout_last_return.

var town: Node

# ── constants ──────────────────────────────────────────────
const DURATION := 600.0         # 10 real-time minutes to return
const COOLDOWN := 300.0         # 5 minutes between sends
const LOST_CHANCE := 0.05       # 5% chance the scout is lost (no loot)

# regions: each has a danger tier (1-3) and a flavour name
const REGIONS := [
	{"id": "ridgeline", "name": "the Ridgeline", "danger": 1},
	{"id": "old_road", "name": "the Old Road", "danger": 1},
	{"id": "pine_hollow", "name": "Pine Hollow", "danger": 1},
	{"id": "crag_pass", "name": "the Crag Pass", "danger": 2},
	{"id": "mire_edge", "name": "the Mire Edge", "danger": 2},
	{"id": "burnt_wood", "name": "the Burnt Wood", "danger": 2},
	{"id": "scar_approach", "name": "the Scar Approach", "danger": 3},
	{"id": "broken_tower", "name": "the Broken Tower", "danger": 3},
]

# gold reward by danger tier
const GOLD := {1: 5, 2: 12, 3: 20}
# bonus gold roll (0 to this, added on top)
const GOLD_BONUS := {1: 3, 2: 6, 3: 10}

# ── transient state (not persisted in roster) ──────────────
# uid -> last report dict {region, gold, lost, at}
var _reports := {}

func setup(t: Node) -> void:
	town = t
	print("SCOUT on: System 27 (scouting, %d regions, %ds duration)" % [REGIONS.size(), int(DURATION)])

# ── helpers ────────────────────────────────────────────────
func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

func _pick_region(user_id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:region:%d" % [user_id, int(Time.get_unix_time_from_system())])
	return REGIONS[rng.randi_range(0, REGIONS.size() - 1)]

func _is_out(h: Dictionary) -> bool:
	return String(h.get("scout_out", "")) != ""

func _time_left(h: Dictionary) -> float:
	var at := float(h.get("scout_at", 0.0))
	if at <= 0.0:
		return 0.0
	return maxf(0.0, DURATION - (Time.get_unix_time_from_system() - at))

func _is_returned(h: Dictionary) -> bool:
	return _is_out(h) and _time_left(h) <= 0.0

func _cooldown_left(h: Dictionary) -> float:
	var ret := float(h.get("scout_last_return", 0.0))
	if ret <= 0.0:
		return 0.0
	return maxf(0.0, COOLDOWN - (Time.get_unix_time_from_system() - ret))

func _danger_for(region_id: String) -> int:
	for r: Dictionary in REGIONS:
		if String(r["id"]) == region_id:
			return int(r["danger"])
	return 1

# ── send ───────────────────────────────────────────────────

## Send a scout. Returns the town's answer.
## Empty string means hero not found (caller should refuse).
func scout(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not _roster().is_alive(user_id):
		return "Dead heroes cannot send scouts."
	# already on a scout?
	if _is_out(h):
		if _is_returned(h):
			return "Your scout is back. Read the report first."
		var mins := ceili(_time_left(h) / 60.0)
		return "Your scout is already out. Back in %d min." % mins
	var cd := _cooldown_left(h)
	if cd > 0.0:
		return "A scout can go out again in %d min." % ceili(cd / 60.0)
	var region := _pick_region(user_id)
	h["scout_out"] = String(region["id"])
	h["scout_at"] = Time.get_unix_time_from_system()
	h["scout_region"] = String(region["name"])
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _rname := String(region["name"])
		var _line := LorePool.pick("scout_lines", "dispatch",
			{"name": _hname, "region": _rname},
			"%s sends a scout toward %s." % [_hname, _rname])
		town.chronicle_line(_line, "scout")
	return "Scout sent to %s. Back in %d min." % [String(region["name"]), ceili(DURATION / 60.0)]

# ── report ─────────────────────────────────────────────────

## Read the scout report. Returns the report string.
## Empty string means hero not found.
func report(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not _is_out(h):
		return "No scout has gone out yet."
	if not _is_returned(h):
		var mins := ceili(_time_left(h) / 60.0)
		return "Your scout is still out. Back in %d min." % mins
	# generate the report
	var region_id := String(h.get("scout_out", ""))
	var region_name := String(h.get("scout_region", region_id))
	var danger := _danger_for(region_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:report:%f" % [user_id, float(h.get("scout_at", 0.0))])
	var lost := rng.randf() < LOST_CHANCE
	var parts: PackedStringArray = []
	parts.append("Scout report from %s." % region_name)
	if lost:
		parts.append("The scout did not come back.")
		# FX-40 wire: route through LorePool for variant Chronicle lines
		if town and town.has_method("chronicle_line"):
			var _hname := String(h.get("name", user_id))
			var _line := LorePool.pick("scout_lines", "lost",
				{"name": _hname, "region": region_name},
				"%s's scout was lost in %s." % [_hname, region_name])
			town.chronicle_line(_line, "scout")
		_finalise(h, user_id, 0, true)
		return " ".join(parts)
	# danger colour
	match danger:
		1: parts.append("The way looks quiet.")
		2: parts.append("The way looks watched.")
		3: parts.append("The way looks bad. Go ready.")
	# findings
	var roll := rng.randi_range(1, 100)
	if roll <= 20:
		parts.append("They found nothing worth carrying.")
	elif roll <= 50:
		parts.append("They found: herbs.")
	elif roll <= 70:
		parts.append("They found: ore.")
	elif roll <= 85:
		parts.append("They found: a map fragment.")
	else:
		parts.append("They found: a rare stone.")
	# tracks / traps / safe route
	var env_roll := rng.randi_range(1, 100)
	if env_roll <= 30:
		parts.append("They found tracks. Something passed here.")
	elif env_roll <= 50:
		parts.append("They found traps on the way.")
	elif env_roll <= 65:
		parts.append("A safe way through was marked.")
	# gold reward
	var gold := int(GOLD.get(danger, 5)) + rng.randi_range(0, int(GOLD_BONUS.get(danger, 3)))
	h["gold"] = int(h.get("gold", 0)) + gold
	parts.append("+%d gold." % gold)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _line := LorePool.pick("scout_lines", "return",
			{"name": _hname, "region": region_name, "gold": gold},
			"%s's scout returns from %s with %d gold." % [_hname, region_name, gold])
		town.chronicle_line(_line, "scout")
	_finalise(h, user_id, gold, false)
	return " ".join(parts)

func _finalise(h: Dictionary, user_id: String, gold: int, lost: bool) -> void:
	h["scout_total"] = int(h.get("scout_total", 0)) + 1
	h["scout_out"] = ""
	h["scout_at"] = 0.0
	h["scout_region"] = ""
	h["scout_last_return"] = Time.get_unix_time_from_system()
	_reports[user_id] = {
		"region": String(h.get("scout_out", "")),
		"gold": gold,
		"lost": lost,
		"at": Time.get_unix_time_from_system(),
	}
	var r := _roster()
	if r:
		r.changed.emit(user_id)

# ── snapshot output ────────────────────────────────────────

func hero_snapshot(user_id: String) -> Dictionary:
	var h := _hero(user_id)
	var out := {
		"scout_total": int(h.get("scout_total", 0)),
		"scout_out": String(h.get("scout_out", "")),
		"scout_region": String(h.get("scout_region", "")),
	}
	if _is_out(h):
		out["scout_time_left"] = int(_time_left(h))
		out["scout_done"] = _is_returned(h)
	else:
		out["scout_time_left"] = 0
		out["scout_done"] = false
	out["scout_cooldown"] = int(_cooldown_left(h))
	if _reports.has(user_id):
		out["scout_last_report"] = _reports[user_id]
	return out

## Tick before snapshot: auto-complete does not apply to scouts
## (a scout stays "returned" until report() is called), but we
## derive fields the snapshot needs.
func tick_for_snapshot(h: Dictionary, _user_id: String) -> void:
	pass  # no auto-complete; scout stays out until report() called
