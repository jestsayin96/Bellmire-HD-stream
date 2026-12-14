class_name Morality
extends Node
## System 44 — morality score, alignment tiers, shadow-hall membership, jail.
## S276 — foundation layer. No chat commands yet (chatbot lane).

const MIN_SCORE := -100
const MAX_SCORE := 100

# Alignment tier thresholds
const SHADOW_THRESHOLD := -50
const SHADY_THRESHOLD  := -20
const GOOD_THRESHOLD   :=  20
const VIRTUOUS_THRESHOLD := 50

# Jail: base duration in seconds, scales with offence severity
const JAIL_BASE := 300.0

# FX-22: at most this many of the town's own adventurers wear the Dark Guild's colours at once
const NPC_SHADOW_MAX := 3

var town: Node

func setup(t: Node) -> void:
	town = t
	print("MORALITY on: System 44 (morality score, shadow hall, jail)")

func _roster() -> Roster:
	return town.roster if town else null

## FX-22: the town's own adventurers ("npc:N") live on the Adventurers roster, not the viewers' one.
func roster_for(user_id: String) -> Roster:
	if town and user_id.begins_with("npc:") and town.adventurers != null and town.adventurers.npcs != null:
		return town.adventurers.npcs
	return _roster()

func _hero(user_id: String) -> Dictionary:
	var r := roster_for(user_id)
	if r == null: return {}
	return r.get_hero(user_id)

func _name(user_id: String) -> String:
	return String(_hero(user_id).get("name", "Someone"))

## how many of the town's own adventurers are in the hall
func npc_member_count() -> int:
	var n := 0
	if town and town.adventurers != null and town.adventurers.npcs != null:
		for uid in town.adventurers.npcs.heroes:
			if bool((town.adventurers.npcs.heroes[uid] as Dictionary).get("shadow_hall", false)):
				n += 1
	return n

# ── score ──────────────────────────────────────────────────────
func score(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty(): return 0
	return int(h.get("morality", 0))

func shift(user_id: String, delta: int, reason: String = "") -> int:
	"""Add delta to morality score, clamped. Returns new score."""
	var h := _hero(user_id)
	if h.is_empty(): return 0
	var old: int = int(h.get("morality", 0))
	var val: int = clampi(old + delta, MIN_SCORE, MAX_SCORE)
	h["morality"] = val
	var r := roster_for(user_id)
	if r: r.changed.emit(user_id)
	# FX-22: a town adventurer who sinks into shady territory is taken in by the Dark Guild (a viewer's
	# membership stays their own choice; the town band is capped so the delve parties are never all dark)
	if user_id.begins_with("npc:") and val <= SHADY_THRESHOLD and not is_shadow_member(user_id) and npc_member_count() < NPC_SHADOW_MAX:
		shadow_join(user_id)
	return val

# ── alignment tier ─────────────────────────────────────────────
static func tier_of(morality_score: int) -> String:
	if morality_score <= SHADOW_THRESHOLD: return "shadow"
	if morality_score <= SHADY_THRESHOLD:  return "shady"
	if morality_score <  GOOD_THRESHOLD:   return "neutral"
	if morality_score <  VIRTUOUS_THRESHOLD: return "good"
	return "virtuous"

func alignment(user_id: String) -> String:
	return tier_of(score(user_id))

# ── shadow hall ────────────────────────────────────────────────
func shadow_eligible(user_id: String) -> bool:
	return score(user_id) <= SHADY_THRESHOLD

func is_shadow_member(user_id: String) -> bool:
	var h := _hero(user_id)
	if h.is_empty(): return false
	return bool(h.get("shadow_hall", false))

func shadow_join(user_id: String) -> bool:
	"""Join the shadow hall. Returns true on success."""
	var h := _hero(user_id)
	if h.is_empty(): return false
	if not shadow_eligible(user_id): return false
	if is_shadow_member(user_id): return false
	h["shadow_hall"] = true
	h["shadow_joined"] = Time.get_unix_time_from_system()
	var r := roster_for(user_id)
	if r: r.changed.emit(user_id)
	print("[SHADOW-JOIN] npc=%s name=%s morality=%d" % [user_id, String(h.get("name", "")), int(h.get("morality", 0))])
	if town and town.has_method("chronicle_line"):
		# FX-40 wire: route through LorePool for variant Chronicle lines
		var _hname := String(h.get("name", "Someone"))
		var _line := LorePool.pick("shadow_join_lines", "join",
			{"name": _hname},
			"%s slips into the Dark Guild's door and does not come back out the same." % _hname)
		town.chronicle_line(_line, "town", [_hname])
	return true

func shadow_leave(user_id: String) -> bool:
	"""Leave the shadow hall. Returns true on success."""
	var h := _hero(user_id)
	if h.is_empty(): return false
	if not is_shadow_member(user_id): return false
	h["shadow_hall"] = false
	var r := roster_for(user_id)
	if r: r.changed.emit(user_id)
	return true

# ── jail ───────────────────────────────────────────────────────
func jail(user_id: String, severity: float = 1.0) -> void:
	"""Send hero to jail. severity multiplies JAIL_BASE seconds."""
	var h := _hero(user_id)
	if h.is_empty(): return
	var dur: float = JAIL_BASE * maxf(severity, 0.1)
	h["jail_until"] = Time.get_unix_time_from_system() + dur
	var r := roster_for(user_id)
	if r: r.changed.emit(user_id)

func is_jailed(user_id: String) -> bool:
	var h := _hero(user_id)
	if h.is_empty(): return false
	var until: float = float(h.get("jail_until", 0.0))
	return until > Time.get_unix_time_from_system()

func check_jail(user_id: String) -> void:
	"""Release hero if jail time has expired."""
	var h := _hero(user_id)
	if h.is_empty(): return
	var until: float = float(h.get("jail_until", 0.0))
	if until > 0.0 and until <= Time.get_unix_time_from_system():
		h["jail_until"] = 0.0
		var r := _roster()
		if r: r.changed.emit(user_id)

func jail_remaining(user_id: String) -> float:
	"""Seconds left in jail, or 0.0 if free."""
	var h := _hero(user_id)
	if h.is_empty(): return 0.0
	var until: float = float(h.get("jail_until", 0.0))
	var left: float = until - Time.get_unix_time_from_system()
	return maxf(left, 0.0)
