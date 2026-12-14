# crafting.gd — System 26 foundation
# S279 — Wraps existing forge/armoury/brew/oil/repair flows,
#         tracks per-hero crafting stats and derives craft level.
extends Node

var town: Node
var roster: Node

# ── thresholds ──────────────────────────────────────────────
const LEVELS := [0, 5, 15, 30, 50, 80, 120, 170, 230, 300]

# ── counter map (matches hub_actions COUNTERS keys) ────────
const COUNTERS := ["forge", "armoury", "brew", "oil", "repair"]

# ── per-hero data ──────────────────────────────────────────
# key: user_id  value: { craft_total, craft_forge, craft_armour,
#                        craft_brew, craft_oil, craft_repair, craft_level }
var stats := {}

func setup(t: Node) -> void:
	town = t
	roster = t.roster

# ── helpers ────────────────────────────────────────────────
func _ensure(user_id: String) -> Dictionary:
	if not stats.has(user_id):
		stats[user_id] = {
			"craft_total": 0,
			"craft_forge": 0,
			"craft_armour": 0,
			"craft_brew": 0,
			"craft_oil": 0,
			"craft_repair": 0,
			"craft_level": 0,
		}
	return stats[user_id]

func _level_for(total: int) -> int:
	var lv := 0
	for i in range(LEVELS.size()):
		if total >= LEVELS[i]:
			lv = i
	return lv

func _bump(user_id: String, key: String) -> void:
	var s := _ensure(user_id)
	s[key] += 1
	s["craft_total"] += 1
	s["craft_level"] = _level_for(s["craft_total"])

# ── craft entry point (called from hub_actions decide) ─────
func craft(user_id: String, counter: String) -> Dictionary:
	if not roster:
		return {"ok": false, "err": "no_roster"}
	if counter not in COUNTERS:
		return {"ok": false, "err": "bad_counter"}

	var hero: Dictionary = roster.get_hero(user_id)
	if hero.is_empty():
		return {"ok": false, "err": "no_hero"}

	# snapshot before
	var gold_before: int = int(hero.get("gold", 0))

	# delegate to existing systems
	var ok := false
	match counter:
		"forge":
			var kind: String = String(hero.get("weapon_kind", "sword"))
			roster.buy_weapon(user_id, kind)
			var after: Dictionary = roster.get_hero(user_id)
			ok = int(after.get("gold", 0)) < gold_before
			if ok:
				_bump(user_id, "craft_forge")
		"armoury":
			roster.buy_armour(user_id)
			var after: Dictionary = roster.get_hero(user_id)
			ok = int(after.get("gold", 0)) < gold_before
			if ok:
				_bump(user_id, "craft_armour")
		"brew":
			roster.buy_potion(user_id, 1)
			var after: Dictionary = roster.get_hero(user_id)
			ok = int(after.get("gold", 0)) < gold_before
			if ok:
				_bump(user_id, "craft_brew")
		"oil":
			roster.buy_oil(user_id, 1)
			var after: Dictionary = roster.get_hero(user_id)
			ok = int(after.get("gold", 0)) < gold_before
			if ok:
				_bump(user_id, "craft_oil")
		"repair":
			Economy.repair(roster, user_id)
			var after: Dictionary = roster.get_hero(user_id)
			ok = int(after.get("gold", 0)) < gold_before
			if ok:
				_bump(user_id, "craft_repair")

	# FX-40 wire: route through LorePool for variant Chronicle lines.
	# Pool keys match the counter names (forge/armoury/brew/oil/repair).
	if ok and town and town.has_method("chronicle_line"):
		var _hn: String = String(hero.get("name", user_id))
		var _fb: String = ""
		match counter:
			"forge":   _fb = "%s commissions a new blade from the smithy." % _hn
			"armoury": _fb = "%s has new armour fitted at the armoury." % _hn
			"brew":    _fb = "%s picks up a fresh potion at the brewery." % _hn
			"oil":     _fb = "%s stocks up on lamp oil." % _hn
			"repair":  _fb = "%s brings their gear to the smith for repair." % _hn
		if _fb != "":
			var _line := LorePool.pick("craft_lines", counter, {"name": _hn}, _fb)
			town.chronicle_line(_line, "craft")

	return {"ok": ok, "counter": counter, "user_id": user_id}

# ── snapshot output ────────────────────────────────────────
func hero_snapshot(user_id: String) -> Dictionary:
	var s := _ensure(user_id)
	return {
		"craft_total": s["craft_total"],
		"craft_forge": s["craft_forge"],
		"craft_armour": s["craft_armour"],
		"craft_brew": s["craft_brew"],
		"craft_oil": s["craft_oil"],
		"craft_repair": s["craft_repair"],
		"craft_level": s["craft_level"],
	}

# ── available crafts for a hero ────────────────────────────
func available(user_id: String) -> Array:
	if not roster:
		return []
	var hero: Dictionary = roster.get_hero(user_id)
	if hero.is_empty():
		return []
	var gold: int = int(hero.get("gold", 0))
	var out := []
	# forge — next weapon cost
	var wpn_tier: int = int(hero.get("weapon", 0))
	if wpn_tier < roster.WEAPONS.size() - 1:
		var cost: int = roster.cost_for(user_id, "weapon")
		if gold >= cost:
			out.append({"counter": "forge", "cost": cost})
	# armoury — next armour cost
	var arm_tier: int = int(hero.get("armour", 0))
	if arm_tier < roster.ARMOUR.size() - 1:
		var cost: int = roster.cost_for(user_id, "armour")
		if gold >= cost:
			out.append({"counter": "armoury", "cost": cost})
	# brew
	if gold >= roster.POTION_COST:
		out.append({"counter": "brew", "cost": roster.POTION_COST})
	# oil
	if gold >= roster.OIL_COST:
		out.append({"counter": "oil", "cost": roster.OIL_COST})
	# repair — only if hero has damage
	var hp: int = int(hero.get("hp", 0))
	var hp_max: int = int(hero.get("hp_max", 0))
	if hp < hp_max and gold >= 10:
		out.append({"counter": "repair", "cost": 10})
	return out
