extends Node
## shadow_board.gd - the Dark Guild contract board (FX-6 E).
## Mirrors the Bounty Board (rotating, day-seeded list; accept / claim) but is HIDDEN: only Shadow Hall
## members can see or take it. Three contract kinds: assassinate a named townsperson, steal from a
## shopkeeper, smuggle a run past the watch. Reward: gold + Shadow Hall rank points; each success costs
## 1-3 morality. A failed run gets the hero caught: jail.
## Hero keys: contract_active, contract_at, contract_total, shadow_rank_pts.
## Reached through the hub only (kind shadow_job with args.contract = "board" | "claim" | <contract id>),
## so the hub_actions CHECK constraint needs no change.

var town: Node

const MAX_BOARD := 3
const DURATION := 120.0           # seconds the run takes before it can be claimed
const BOARD_SEED := "bellmire-shadow"
const RANKS := [[0, "Cutpurse"], [10, "Footpad"], [30, "Knife"], [70, "Shade"], [150, "Hand of the Hall"]]

# kind: assassinate | steal | smuggle. odds = chance the run goes clean.
const CATALOGUE: Array[Dictionary] = [
	{"id": "quiet_end",    "name": "A Quiet End",       "kind": "assassinate", "desc": "A townsperson has outlived their welcome. Make it look natural.", "gold": 90,  "rank": 4, "moral": 3, "odds": 0.55},
	{"id": "loose_tongue", "name": "Loose Tongue",      "kind": "assassinate", "desc": "Someone talks too much in the market. Silence them.",            "gold": 70,  "rank": 3, "moral": 2, "odds": 0.65},
	{"id": "till_dip",     "name": "Dip the Till",      "kind": "steal",       "desc": "Lift the day's takings from a shopkeeper.",                       "gold": 45,  "rank": 2, "moral": 1, "odds": 0.75},
	{"id": "strongbox",    "name": "The Strongbox",     "kind": "steal",       "desc": "A shop's strongbox, a quiet night, a good lock.",                 "gold": 80,  "rank": 3, "moral": 2, "odds": 0.6},
	{"id": "gate_run",     "name": "Gate Run",          "kind": "smuggle",     "desc": "Slip a crate past the gate watch.",                               "gold": 40,  "rank": 2, "moral": 1, "odds": 0.8},
	{"id": "river_run",    "name": "River Run",         "kind": "smuggle",     "desc": "Float contraband down the Ford after dark.",                      "gold": 65,  "rank": 3, "moral": 2, "odds": 0.7},
]
var _by_id: Dictionary = {}

func setup(t: Node) -> void:
	town = t
	for i in CATALOGUE.size():
		_by_id[CATALOGUE[i]["id"]] = i
	print("SHADOW BOARD on: Dark Guild contracts - %d in catalogue, %d on board (members only)" % [CATALOGUE.size(), MAX_BOARD])

func _roster() -> Roster:
	return town.roster if town else null

func _hero(uid: String) -> Dictionary:
	var r: Roster = town.morality.roster_for(uid) if town and town.morality != null else _roster()
	return r.get_hero(uid) if r else {}

func _emit(uid: String) -> void:
	var r: Roster = town.morality.roster_for(uid) if town and town.morality != null else _roster()
	if r: r.changed.emit(uid)

func _feed(text: String, who: String) -> void:
	if town and town.has_method("chronicle_line"):
		town.chronicle_line(text, "town", [who])

func _member(h: Dictionary) -> bool:
	return bool(h.get("shadow_hall", false))

func _jailed(h: Dictionary) -> bool:
	return float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system()

func rank_title(pts: int) -> String:
	var t: String = RANKS[0][1]
	for r in RANKS:
		if pts >= int(r[0]):
			t = String(r[1])
	return t

func board() -> Array[Dictionary]:
	var d := Time.get_date_dict_from_system()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d:%d" % [BOARD_SEED, d["year"], d["month"], d["day"]])
	var pool: Array[int] = []
	for i in CATALOGUE.size():
		pool.append(i)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[Dictionary] = []
	for k in mini(MAX_BOARD, pool.size()):
		out.append(CATALOGUE[pool[k]])
	return out

func board_text(uid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _member(h):
		return "The Dark Guild keeps no board for you."
	var parts: Array[String] = []
	for b in board():
		parts.append("%s [%s] %dg" % [b["name"], b["id"], int(b["gold"])])
	return "Contracts: " + "; ".join(parts)

func accept(uid: String, cid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _member(h):
		return "The Dark Guild keeps no board for you."
	if _jailed(h):
		return "%s is in jail and cannot take contracts." % String(h.get("name", "Someone"))
	if String(h.get("contract_active", "")) != "":
		return "Finish your current contract first."
	var ok := false
	for b in board():
		if String(b["id"]) == cid:
			ok = true
	if not ok:
		return "That contract is not on tonight's board."
	h["contract_active"] = cid
	h["contract_at"] = Time.get_unix_time_from_system()
	_emit(uid)
	var cn := String(CATALOGUE[_by_id[cid]]["name"])
	print("[SHADOW-CLAIM] npc=%s contract=%s name=%s" % [uid, cid, String(h.get("name", ""))])
	_feed(_shadow_line("dark_contract_accept", {"name": String(h.get("name", "Someone")), "contract": cn}, "%s takes a contract from the Dark Guild: %s." % [String(h.get("name", "Someone")), cn]), String(h.get("name", "")))
	return "Contract taken: %s. Come back in %d seconds to claim it." % [String(CATALOGUE[_by_id[cid]]["name"]), int(DURATION)]

func claim(uid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _member(h):
		return "The Dark Guild keeps no board for you."
	var cid := String(h.get("contract_active", ""))
	if cid == "" or not _by_id.has(cid):
		h["contract_active"] = ""
		return "You hold no contract."
	var left := DURATION - (Time.get_unix_time_from_system() - float(h.get("contract_at", 0.0)))
	if left > 0.0:
		return "The job is not done yet (%d s)." % int(ceil(left))
	var c: Dictionary = CATALOGUE[_by_id[cid]]
	var name_ := String(h.get("name", "Someone"))
	h["contract_active"] = ""
	h["contract_at"] = 0.0
	var line := ""
	if randf() <= float(c["odds"]):
		h["gold"] = int(h.get("gold", 0)) + int(c["gold"])
		h["shadow_rank_pts"] = int(h.get("shadow_rank_pts", 0)) + int(c["rank"])
		h["contract_total"] = int(h.get("contract_total", 0)) + 1
		if town and town.morality != null:
			town.morality.shift(uid, -int(c["moral"]), "contract_" + String(c["kind"]))
		if town and town.reputation != null:
			town.reputation.shift(uid, "dark_guild", 2)   # FX-37
			town.reputation.shift(uid, "bellmire", -1)
		line = "%s: %s is done. +%dg, +%d rank (%s)." % [c["name"], name_, int(c["gold"]), int(c["rank"]), rank_title(int(h["shadow_rank_pts"]))]
		print("[SHADOW-COMPLETE] npc=%s contract=%s result=ok gold=%d" % [uid, cid, int(c["gold"])])
		_feed(_shadow_line("dark_contract_done", {"name": name_, "contract": String(c["name"]), "gold": str(int(c["gold"]))}, "%s finishes \"%s\" and pockets %dg in Dark Guild coin." % [name_, c["name"], int(c["gold"])]), name_)
		match String(c["kind"]):
			"assassinate": line += _kill_one()
			"steal": line += _skim_treasury(int(c["gold"]))
	else:
		if town and town.morality != null:
			town.morality.jail(uid, 1.0)
		if town and town.reputation != null:
			town.reputation.shift(uid, "dark_guild", -1)   # FX-37: caught
			town.reputation.shift(uid, "bellmire", -1)
		line = "%s: %s is caught and thrown in jail." % [c["name"], name_]
		print("[SHADOW-COMPLETE] npc=%s contract=%s result=caught" % [uid, cid])
		_feed(_shadow_line("dark_contract_caught", {"name": name_, "contract": String(c["name"])}, "%s is caught running \"%s\" and dragged to the town cells." % [name_, c["name"]]), name_)
	_emit(uid)
	return line

## the mark: an ordinary townsperson (never a shopkeeper, landmark NPC, notable or child)
func _kill_one() -> String:
	if town == null:
		return ""
	var cands: Array = []
	for v in town.people:
		if is_instance_valid(v) and not Townsfolk.is_immortal(v) and String(v.role) != "child" and not (v is HeroBody):
			cands.append(v)
	if cands.is_empty():
		return " (no one in town is fit to be a mark)"
	var mark: Townsfolk = cands[randi() % cands.size()]
	var nm := String(mark.person_name)
	# FX-25 followup: pick from shadow_hall.dark_kill variants so repeat
	# assassinations don't read the same line every time. Falls back to the
	# original wording if the lore pool is missing or empty.
	var _pool: Array = _dark_kill_pool()
	var _tmpl: String = ("%s is found dead. The Dark Guild's work."
		if _pool.is_empty() else String(_pool[randi() % _pool.size()]))
	town.bury(mark, _tmpl.replace("{name}", nm) if "{name}" in _tmpl else (_tmpl % nm))
	return " %s is dead." % nm

func _skim_treasury(g: int) -> String:
	var e = town.get("economy") if town else null
	if e == null:
		return ""
	var take := mini(g, int(e.treasury))
	e.treasury = int(e.treasury) - take
	return " The town treasury is %dg lighter." % take

## 1..5, the hero's place on the RANKS ladder (the hub's "hall level")
func hall_level(pts: int) -> int:
	var lv := 1
	for i in RANKS.size():
		if pts >= int(RANKS[i][0]):
			lv = i + 1
	return lv

## the hub's "dark board" rows: name, pay and risk (percent chance of being caught)
func dark_rows() -> Array:
	var out: Array = []
	for x in board():
		out.append({"name": x["name"], "pay": "%dg" % int(x["gold"]), "risk": "%d%%" % int(round((1.0 - float(x["odds"])) * 100.0))})
	return out

func hero_snapshot(uid: String) -> Dictionary:
	var h := _hero(uid)
	if h.is_empty() or not _member(h):
		return {}
	var b: Array = []
	for x in board():
		b.append({"id": x["id"], "name": x["name"], "kind": x["kind"], "desc": x["desc"], "gold": x["gold"]})
	var out := {"board": b, "active": String(h.get("contract_active", "")), "total": int(h.get("contract_total", 0)),
			"rank_pts": int(h.get("shadow_rank_pts", 0)), "rank": rank_title(int(h.get("shadow_rank_pts", 0)))}
	if String(h.get("contract_active", "")) != "":
		out["ready_in"] = maxi(0, int(ceil(DURATION - (Time.get_unix_time_from_system() - float(h.get("contract_at", 0.0))))))
	return out


## FX-25 followup: static cache of shadow_hall.dark_kill lines from
## lore_lines.json so assassination deaths read a different variant each
## time. Loaded once per session; empty list falls back to the hardcoded
## line in _hit().
static var _dark_kill_cache: Array = []
static var _dark_kill_loaded: bool = false

static func _dark_kill_pool() -> Array:
	if _dark_kill_loaded:
		return _dark_kill_cache
	_dark_kill_loaded = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			var v: Variant = (parsed as Dictionary).get("shadow_hall", {}).get("dark_kill", [])
			if v is Array:
				_dark_kill_cache = v as Array
	return _dark_kill_cache


# FX-25 followup: lore variant picker for the 3 dark contract Chronicle beats
# (accept/done/caught) and the hall job beat. Loads lore_lines.json once per
# session; falls back to the caller's hardcoded wording if pool missing.
static var _shadow_lore_cache: Dictionary = {}
static var _shadow_lore_loaded: bool = false

static func _shadow_line(key: String, tokens: Dictionary, fallback: String) -> String:
	if not _shadow_lore_loaded:
		_shadow_lore_loaded = true
		var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var sh: Variant = (parsed as Dictionary).get("shadow_hall", {})
				if sh is Dictionary:
					for k in ["dark_contract_accept", "dark_contract_done", "dark_contract_caught", "dark_hall_job"]:
						var v: Variant = (sh as Dictionary).get(k, [])
						if v is Array and not (v as Array).is_empty():
							_shadow_lore_cache[k] = v as Array
	var pool: Array = _shadow_lore_cache.get(key, [])
	if pool.is_empty():
		return fallback
	var tmpl: String = String(pool[randi() % pool.size()])
	for tk in tokens:
		tmpl = tmpl.replace("{" + String(tk) + "}", String(tokens[tk]))
	return tmpl
