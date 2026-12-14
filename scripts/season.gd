class_name Season
extends Node
## System 30 — seasons & prestige.  Competitive time periods with XP rollover
## into permanent prestige.  S277 — foundation layer.  No chat commands yet.

# Season length in seconds (7 real days).
const DURATION := 604800.0

# Epoch: season 1 starts at this UTC unix timestamp.
# 2026-12-01 00:00:00 UTC.
const EPOCH := 1796083200.0

# Prestige award: season_xp / DIVISOR, floored, min 1 if any XP earned.
const DIVISOR := 100

# Prestige tier thresholds (cumulative lifetime prestige).
const TIER_PROVEN     := 50
const TIER_VETERAN    := 200
const TIER_ELITE      := 500
const TIER_LEGEND     := 1000

var town: Node

func setup(t: Node) -> void:
	town = t
	print("SEASON on: System 30 (seasons & prestige) — season %d" % current_season())

func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null: return {}
	return r.get_hero(user_id)

# ── season clock (deterministic from EPOCH) ───────────────────
func current_season() -> int:
	var elapsed := maxf(Time.get_unix_time_from_system() - EPOCH, 0.0)
	return int(elapsed / DURATION) + 1

func season_start_time() -> float:
	return EPOCH + float(current_season() - 1) * DURATION

func time_remaining() -> float:
	var end := season_start_time() + DURATION
	return maxf(end - Time.get_unix_time_from_system(), 0.0)

func days_remaining() -> int:
	return int(time_remaining() / 86400.0)

# ── per-viewer season XP ──────────────────────────────────
func season_xp(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty(): return 0
	if int(h.get("season_num", 0)) != current_season():
		return 0
	return int(h.get("season_xp", 0))

func award_xp(user_id: String, amount: int, _reason: String = "") -> int:
	if amount <= 0: return season_xp(user_id)
	var h := _hero(user_id)
	if h.is_empty(): return 0
	_ensure_current(h)
	var val: int = int(h.get("season_xp", 0)) + amount
	h["season_xp"] = val
	var r := _roster()
	if r: r.changed.emit(user_id)
	return val

func _ensure_current(h: Dictionary) -> void:
	var sn: int = current_season()
	var hn: int = int(h.get("season_num", 0))
	if hn == sn:
		return
	var old_xp: int = int(h.get("season_xp", 0))
	var tier_before: String = prestige_tier(int(h.get("prestige", 0)))
	if old_xp > 0:
		var earned: int = maxi(old_xp / DIVISOR, 1)
		var new_prestige: int = int(h.get("prestige", 0)) + earned
		h["prestige"] = new_prestige
		if old_xp > int(h.get("season_best_xp", 0)):
			h["season_best_xp"] = old_xp
		# FX-49: narrate prestige + tier crossing. FX-40 wire: route through LorePool.
		if town and town.has_method("chronicle_line"):
			var hero_name := String(h.get("name", "Someone"))
			var _p_line := LorePool.pick("season_lines", "prestige",
				{"name": hero_name, "n": new_prestige},
				"%s ascends — prestige %d begins." % [hero_name, new_prestige])
			town.chronicle_line(_p_line, "town", [hero_name])
			var tier_after: String = prestige_tier(new_prestige)
			if tier_after != tier_before:
				var _t_line := LorePool.pick("season_lines", "tier_up",
					{"name": hero_name, "tier": tier_after},
					"%s reaches the %s tier this season." % [hero_name, tier_after])
				town.chronicle_line(_t_line, "town", [hero_name])
	h["season_xp"] = 0
	h["season_num"] = sn

# ── prestige ──────────────────────────────────────────
func prestige(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty(): return 0
	return int(h.get("prestige", 0))

static func prestige_tier(prestige_val: int) -> String:
	if prestige_val >= TIER_LEGEND:  return "legend"
	if prestige_val >= TIER_ELITE:   return "elite"
	if prestige_val >= TIER_VETERAN: return "veteran"
	if prestige_val >= TIER_PROVEN:  return "proven"
	return "newcomer"

func tier(user_id: String) -> String:
	return prestige_tier(prestige(user_id))

func season_best_xp(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty(): return 0
	return int(h.get("season_best_xp", 0))
