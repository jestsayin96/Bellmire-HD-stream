extends Node
## scout.gd — System 27 foundation
## S280 — Scouting: a hero sends a scout ahead into the wild.
##         One scout at a time per viewer. Auto-returns after DURATION
##         seconds. Reports danger, findings, tracks. Rewards gold.
##         Per-hero stats: scout_out, scout_at, scout_region,
##         scout_total, scout_last_return.

var town: Node

# ── constants ──────────────────────────────────────────────
var DURATION := 600.0 if OS.get_environment("JESTS_SCOUT_S") == "" else float(OS.get_environment("JESTS_SCOUT_S"))   # 10 real-time minutes to return
var COOLDOWN := 300.0 if OS.get_environment("JESTS_SCOUT_S") == "" else 5.0         # 5 minutes between sends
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

## Mr E 16 Dec: a scout is a BODY. It walks out of the gate to a real place, keeps watch there, and walks home; the report
## and the pay come only when it is home, and what it reports is what is really out there.
const REGION_SITE := {"ridgeline": "the Northwood", "old_road": "Coalfoot Steading", "pine_hollow": "the Greenwood",
	"crag_pass": "the Eastwood", "mire_edge": "the Mire", "burnt_wood": "the Ashwood", "scar_approach": "", "broken_tower": "the Old Footing"}
var _bodies := {}               # uid -> {"v": Townsfolk, "phase": "out"|"watch"|"back", "spot": Vector3, "gate": Vector3, "t": float}
var _seen := {}                 # uid -> what the watch saw, for the report
var _boot_t := 4.0

func region_spot(rid: String) -> Vector3:
	if town == null:
		return Vector3.ZERO
	if rid == "scar_approach" or REGION_SITE.get(rid, "") == "":
		var sc = town.get("_scar_info")
		if typeof(sc) == TYPE_DICTIONARY and (sc as Dictionary).has("post"):
			return (sc["post"] as Vector3) + (sc["fwd"] as Vector3) * 8.0
		return Vector3.ZERO
	var v = town.get("valley")
	if v != null and (v.get("sites") as Dictionary).has(REGION_SITE[rid]):
		var d: Dictionary = (v.get("sites") as Dictionary)[REGION_SITE[rid]]
		var door: Vector3 = d.get("door", d["pos"])
		return door
	return Vector3.ZERO

func _nearest_gate(p: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var bd := 1e9
	var wi = town.get("_wall_info")
	if typeof(wi) == TYPE_DICTIONARY:
		for g in (wi as Dictionary).get("gates", []):
			var gv: Vector3 = g
			if gv.distance_to(p) < bd:
				bd = gv.distance_to(p)
				best = gv
	if best == Vector3.ZERO:
		best = town.call("_gate", -1.0)
	var out := Vector3(best.x, 0.0, best.z).normalized()
	best = best + out * 4.0
	best.y = float(town.call("height_at", best.x, best.z))
	return best

func _spawn_body(uid: String, rid: String) -> void:
	var spot := region_spot(rid)
	if spot == Vector3.ZERO or _bodies.has(uid):
		return
	var h := _hero(uid)
	var gate := _nearest_gate(spot)
	var v := Townsfolk.new()
	v.role = "scout"
	v.person_name = "%s's scout" % String(h.get("name", "A"))
	v.speed = 11.0       # about 4.4 m/s: a scout jogs
	v.town = town
	v._linger = 99999.0
	v._wait = 99999.0
	v.position = gate
	add_child(v)
	v._route = town.route(gate, spot)
	if v._route.is_empty():
		v.queue_free()
		return
	_bodies[uid] = {"v": v, "phase": "out", "spot": spot, "gate": gate, "t": 0.0}
	print("[SCOUT] ", v.person_name, " leaves by the gate for ", rid)

func _look_around(spot: Vector3) -> Dictionary:
	var out := {"animals": {}, "raiders": 0, "strays": 0}
	var wl = town.get("wildlife_node")
	if wl != null:
		for a in (wl.get("animals") as Array):
			var n = a.get("node")
			if is_instance_valid(n) and a["state"] != "dead" and bool(wl.KINDS[a["kind"]]["hostile"]) \
					and Vector2(n.global_position.x - spot.x, n.global_position.z - spot.z).length() < 55.0:
				var nm := String(wl.KINDS[a["kind"]]["name"])
				out["animals"][nm] = int(out["animals"].get(nm, 0)) + 1
	var rd = town.get("raids")
	if rd != null:
		out["raiders"] = (rd.get("raiders") as Array).size()
	return out

func _process(delta: float) -> void:
	if town == null or town.get("roster") == null:
		return
	_boot_t -= delta
	if _boot_t <= 0.0:
		_boot_t = 5.0
		# a scout out when the game started has no body yet: it goes out now
		for uid in town.roster.heroes.keys():
			var h: Dictionary = town.roster.heroes[uid]
			if _is_out(h) and not _bodies.has(String(uid)) and not bool(h.get("scout_home", false)):
				_spawn_body(String(uid), String(h.get("scout_out", "")))
	for uid in _bodies.keys():
		var e: Dictionary = _bodies[uid]
		var v: Townsfolk = e["v"]
		var h := _hero(String(uid))
		if not is_instance_valid(v) or h.is_empty():
			_bodies.erase(uid)
			continue
		e["t"] = float(e["t"]) + delta
		var elapsed := Time.get_unix_time_from_system() - float(h.get("scout_at", 0.0))
		match String(e["phase"]):
			"out":
				if v._route.is_empty():
					e["phase"] = "watch"
					v.stay = true
					v._wait = 99999.0
					Rig.play(v._anim, "Idle_B")
					_seen[uid] = _look_around(e["spot"])
					v.say_once("Quiet enough... I'll keep watch a while.")
			"watch":
				if elapsed >= DURATION * 0.72 or bool(e.get("recalled", false)):
					_seen[uid] = _look_around(e["spot"])
					e["phase"] = "back"
					v.stay = false
					v._route = town.route(v.global_position, e["gate"])
			"back":
				if v._route.is_empty() or v.global_position.distance_to(e["gate"]) < 3.0:
					h["scout_home"] = true
					_roster().changed.emit(String(uid))
					v.say_once("Back safe. The report is ready.")
					var hn := String(h.get("name", uid))
					town.chronicle_line("%s's scout is back at the gate from %s." % [hn, String(h.get("scout_region", "the wild"))], "scout", [hn])
					get_tree().create_timer(6.0).timeout.connect(v.queue_free)
					_bodies.erase(uid)

## a scout who is out keeps watch for the town: they run home with word of trouble on the way.
## Returns true if a scout carried the word (so the town can say who saw it).
func _plural(n: String) -> String:
	if n.ends_with("wolf"):
		return n.trim_suffix("wolf") + "wolves"
	if n.ends_with("fox"):
		return n + "es"
	return n + "s"

func carry_warning(text: String) -> bool:
	for uid in _bodies.keys():
		var e: Dictionary = _bodies[uid]
		if String(e["phase"]) == "watch" and is_instance_valid(e["v"]):
			var v: Townsfolk = e["v"]
			e["recalled"] = true
			v.say_once(text)
			return true
	return false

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
	# back only when the scout's body is home at the gate (nothing is reported or paid for a trip nobody saw)
	return _is_out(h) and _time_left(h) <= 0.0 and bool(h.get("scout_home", false))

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
	h["scout_home"] = false
	_spawn_body(user_id, String(region["id"]))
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
	var lost := false        # the watch is a real body: it is home, or it is not reported on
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
	# what the watch really saw
	var saw: Dictionary = _seen.get(user_id, {})
	var animals: Dictionary = saw.get("animals", {})
	if animals.is_empty():
		parts.append("The way looks quiet - nothing hostile in sight.")
	else:
		var bits: PackedStringArray = []
		for k in animals:
			bits.append("%d %s" % [int(animals[k]), String(k) if int(animals[k]) == 1 else _plural(String(k))])
		parts.append("Seen from the watch: %s." % ", ".join(bits))
		if danger < 2:
			danger = 2
	if int(saw.get("raiders", 0)) > 0:
		parts.append("Raiders are on the field: %d." % int(saw["raiders"]))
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
	h["scout_home"] = false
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
