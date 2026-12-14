class_name Achievements
extends Node
## System 32 — deeds, progress tracking, and titles.
## S278 — foundation layer. No chat commands yet (chatbot lane).
## The hub reads hub_achievements_text and paints the Deeds panel from
## snapshot fields: deeds_earned, deeds_total, title, deeds_recent.

# ── deed catalogue ────────────────────────────────────────────
# Each entry: { id, name, desc, stat, threshold, hidden, title }
#   stat     — hero-dict key whose int value is compared to threshold.
#              "" means manual-only (awarded by game code, not auto-scanned).
#   title    — if non-empty, earning the deed unlocks this as a wearable title.
const DEEDS: Array[Dictionary] = [
	# ── daily check-in ──
	{"id": "first_dawn",    "name": "First Dawn",       "desc": "Check in for the first time.",
	 "stat": "daily_total", "threshold": 1,  "hidden": false, "title": "Early Riser"},
	{"id": "week_walker",   "name": "Week Walker",      "desc": "Check in 7 days total.",
	 "stat": "daily_total", "threshold": 7,  "hidden": false, "title": ""},
	{"id": "month_keeper",  "name": "Month Keeper",     "desc": "Check in 30 days total.",
	 "stat": "daily_total", "threshold": 30, "hidden": false, "title": "Steadfast"},
	{"id": "streak_three",  "name": "Three in a Row",   "desc": "Reach a 3-day streak.",
	 "stat": "daily_best",  "threshold": 3,  "hidden": false, "title": ""},
	{"id": "streak_seven",  "name": "Iron Will",        "desc": "Reach a 7-day streak.",
	 "stat": "daily_best",  "threshold": 7,  "hidden": false, "title": "Resolute"},
	# ── errands ──
	{"id": "first_errand",  "name": "Willing Hands",    "desc": "Complete your first errand.",
	 "stat": "errand_total","threshold": 1,  "hidden": false, "title": ""},
	{"id": "ten_errands",   "name": "Trusted Worker",   "desc": "Complete 10 errands.",
	 "stat": "errand_total","threshold": 10, "hidden": false, "title": "Trusted"},
	{"id": "fifty_errands", "name": "Pillar of the Town","desc": "Complete 50 errands.",
	 "stat": "errand_total","threshold": 50, "hidden": false, "title": "Pillar"},
	# ── prestige ──
	{"id": "first_prestige","name": "Seasoned",         "desc": "Earn your first prestige.",
	 "stat": "prestige",    "threshold": 1,  "hidden": false, "title": ""},
	{"id": "proven_rank",   "name": "Proven",           "desc": "Reach Proven prestige tier (50).",
	 "stat": "prestige",    "threshold": 50, "hidden": false, "title": "Proven"},
	{"id": "veteran_rank",  "name": "Old Guard",        "desc": "Reach Veteran prestige tier (200).",
	 "stat": "prestige",    "threshold": 200,"hidden": false, "title": "Veteran"},
	# ── morality ──
	{"id": "virtuous",      "name": "Paragon",          "desc": "Reach Virtuous alignment.",
	 "stat": "morality",    "threshold": 50, "hidden": false, "title": "Paragon"},
	{"id": "shadow_sworn",  "name": "Shadow Sworn",     "desc": "Join the shadow hall.",
	 "stat": "",            "threshold": 1,  "hidden": false, "title": "Shadow"},
	# ── hidden ──
	{"id": "night_owl",     "name": "Night Owl",        "desc": "A hidden deed. Keep walking.",
	 "stat": "",            "threshold": 1,  "hidden": true,  "title": "Night Owl"},
]

var town: Node
var _by_id: Dictionary = {}  # deed id -> index in DEEDS

func setup(t: Node) -> void:
	town = t
	for i in DEEDS.size():
		_by_id[DEEDS[i]["id"]] = i
	print("ACHIEVEMENTS on: System 32 (deeds & titles) — %d deeds defined" % DEEDS.size())

func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null: return {}
	return r.get_hero(user_id)

# ── earned deeds storage ──────────────────────────────────────
# Hero dict stores:  h["deeds"] = { "first_dawn": 1733097600.0, ... }
#                    h["title"] = "Early Riser"

func _deeds(h: Dictionary) -> Dictionary:
	if not h.has("deeds"):
		h["deeds"] = {}
	return h["deeds"]

func is_earned(user_id: String, deed_id: String) -> bool:
	var h := _hero(user_id)
	if h.is_empty(): return false
	var d: Dictionary = h.get("deeds", {})
	return d.has(deed_id)

func earned_at(user_id: String, deed_id: String) -> float:
	"""Unix timestamp when the deed was earned, or 0.0."""
	var h := _hero(user_id)
	if h.is_empty(): return 0.0
	var d: Dictionary = h.get("deeds", {})
	return float(d.get(deed_id, 0.0))

func earned_count(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty(): return 0
	return h.get("deeds", {}).size()

# ── award ─────────────────────────────────────────────────────
func award(user_id: String, deed_id: String) -> bool:
	"""Award a specific deed. Returns true if newly earned."""
	if not _by_id.has(deed_id): return false
	var h := _hero(user_id)
	if h.is_empty(): return false
	var d := _deeds(h)
	if d.has(deed_id): return false
	d[deed_id] = Time.get_unix_time_from_system()
	# auto-record for recent-deeds snapshot
	_push_recent(h, deed_id)
	# FX-49: narrate the deed earn. FX-40 wire: route through LorePool.
	if town and town.has_method("chronicle_line"):
		var deed_name := String(DEEDS[_by_id[deed_id]].get("name", deed_id))
		var hero_name := String(h.get("name", "Someone"))
		var _line := LorePool.pick("deed_lines", "earned",
			{"name": hero_name, "deed": deed_name},
			"%s earns the title: %s." % [hero_name, deed_name])
		town.chronicle_line(_line, "town", [hero_name])
	var r := _roster()
	if r: r.changed.emit(user_id)
	return true

func _push_recent(h: Dictionary, deed_id: String) -> void:
	"""Keep last 5 deed ids for the hub's 'recent deeds' panel."""
	var recent: Array = h.get("deeds_recent", [])
	recent.push_front(deed_id)
	if recent.size() > 5:
		recent.resize(5)
	h["deeds_recent"] = recent

# ── auto-scan: check hero stats against catalogue ─────────────
func check_all(user_id: String) -> Array[String]:
	"""Scan the hero's stats and award any newly-met thresholds.
	   Returns array of newly earned deed ids (may be empty)."""
	var h := _hero(user_id)
	if h.is_empty(): return []
	var d := _deeds(h)
	var newly: Array[String] = []
	for def_dict in DEEDS:
		var did: String = def_dict["id"]
		if d.has(did): continue
		var stat_key: String = def_dict["stat"]
		if stat_key == "": continue  # manual-only
		var val: int = int(h.get(stat_key, 0))
		if val >= int(def_dict["threshold"]):
			d[did] = Time.get_unix_time_from_system()
			_push_recent(h, did)
			newly.append(did)
	if newly.size() > 0:
		var r := _roster()
		if r: r.changed.emit(user_id)
	return newly

# ── title management ──────────────────────────────────────────
func current_title(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty(): return ""
	return String(h.get("title", ""))

func set_title(user_id: String, title: String) -> bool:
	"""Set a title the hero has earned. Empty string clears."""
	var h := _hero(user_id)
	if h.is_empty(): return false
	if title == "":
		h["title"] = ""
		var r := _roster()
		if r: r.changed.emit(user_id)
		return true
	# verify the hero earned a deed that grants this title
	var d: Dictionary = h.get("deeds", {})
	for def_dict in DEEDS:
		if def_dict["title"] == title and d.has(def_dict["id"]):
			h["title"] = title
			var r := _roster()
			if r: r.changed.emit(user_id)
			return true
	return false

func available_titles(user_id: String) -> Array[String]:
	"""Titles the hero may wear (from earned deeds that grant one)."""
	var h := _hero(user_id)
	if h.is_empty(): return []
	var d: Dictionary = h.get("deeds", {})
	var titles: Array[String] = []
	for def_dict in DEEDS:
		if def_dict["title"] != "" and d.has(def_dict["id"]):
			titles.append(def_dict["title"])
	return titles

# ── snapshot helpers (called by snapshot_pub.gd) ──────────────
func hero_snapshot(user_id: String) -> Dictionary:
	"""Fields the hub's Deeds panel reads per hero."""
	var h := _hero(user_id)
	if h.is_empty():
		return {"deeds_earned": 0, "deeds_total": DEEDS.size(),
				"title": "", "deeds_recent": []}
	return {
		"deeds_earned": h.get("deeds", {}).size(),
		"deeds_total": DEEDS.size(),
		"title": String(h.get("title", "")),
		"deeds_recent": h.get("deeds_recent", []),
	}

func deed_progress(user_id: String) -> Array[Dictionary]:
	"""Full deed list with progress, for the hub's expanded view.
	   Each: { id, name, desc, threshold, progress, earned, earned_at, hidden }."""
	var h := _hero(user_id)
	var d: Dictionary = h.get("deeds", {}) if not h.is_empty() else {}
	var out: Array[Dictionary] = []
	for def_dict in DEEDS:
		var did: String = def_dict["id"]
		var prog: int = 0
		if def_dict["stat"] != "" and not h.is_empty():
			prog = int(h.get(def_dict["stat"], 0))
		var row: Dictionary = {
			"id": did,
			"name": def_dict["name"],
			"desc": def_dict["desc"],
			"threshold": def_dict["threshold"],
			"progress": mini(prog, int(def_dict["threshold"])),
			"earned": d.has(did),
			"earned_at": float(d.get(did, 0.0)),
			"hidden": def_dict["hidden"],
		}
		out.append(row)
	return out
