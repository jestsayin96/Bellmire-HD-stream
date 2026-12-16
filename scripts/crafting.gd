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
			"craft_made": 0,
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
		"craft_made": int(s.get("craft_made", 0)),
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


# ══ FX-55 / System 41: materials, recipes, crafting ═══════════════════════════════════════════════════════════════
## Content owns data/recipes.json, materials.json and drops.json; Economy holds the static readers and the one
## refusal rule (craft_refusal). This is the hero's side: a stash of materials (h["materials"]), recipe discovery by
## smithy level, and execution. A made piece goes into h["forged"] (the satchel's forged shelf) AND (Mr E 04:24)
## equips: the crafter's weapon / armour tier rises to the recipe's tier (never lowered, never past the forge's best),
## so the existing gear-tier table gives the stat bump. Slot comes from the recipe id: w_ = weapon, a_ = armour.
## Hero dicts save with the roster, so the stash and shelf persist for free.

func smithy_level() -> int:
	var eco: Variant = town.get("economy") if town else null
	return int(eco.shop_level("smithy")) if eco != null else 1

func stash(user_id: String) -> Dictionary:
	var h: Dictionary = roster.get_hero(user_id) if roster else {}
	var m: Variant = h.get("materials", {})
	return m if m is Dictionary else {}

## Put materials in a hero's stash. src is the encyclopedia drop prefix ("mb:tanner", "fish:old_bone", "haul"), or "".
## Returns "name x2, name x1" for a line of narration, or "" when nothing was added.
func grant(user_id: String, mats: Dictionary, src: String = "") -> String:
	var h: Dictionary = roster.get_hero(user_id) if roster else {}
	if h.is_empty() or mats.is_empty():
		return ""
	var st: Dictionary = h.get("materials", {})
	var bits: Array = []
	var ency: Variant = town.get("encyclopedia") if town else null
	for mk in mats:
		var n := int(mats[mk])
		if n <= 0:
			continue
		st[String(mk)] = int(st.get(String(mk), 0)) + n
		bits.append("%s x%d" % [String(Economy.materials().get(String(mk), {}).get("name", mk)), n])
		if ency != null:
			ency.note(user_id, "materials", String(mk))
			if src != "":
				ency.note(user_id, "drops", "%s:%s" % [src, String(mk)])
	h["materials"] = st
	return ", ".join(bits)

## recipes a hero can see: the smithy has reached the level the pattern needs. Glimpsing a recipe for the first time
## names it in the Ledger.
func recipes_for(user_id: String) -> Array:
	var h: Dictionary = roster.get_hero(user_id) if roster else {}
	var lv := smithy_level()
	var st := stash(user_id)
	var gold := int(h.get("gold", 0))
	var ency: Variant = town.get("encyclopedia") if town else null
	var out: Array = []
	var all: Dictionary = Economy.recipes()
	for rk in all:
		var r: Dictionary = all[rk]
		if int(r.get("smithy_level", 1)) > lv:
			continue
		if ency != null and ency.seen(h, "recipes", String(rk)) == 0:
			ency.note(user_id, "recipes", String(rk))
		var need: Dictionary = r.get("materials", {})
		var needs: Array = []
		for mk in need:
			needs.append({"id": String(mk), "name": String(Economy.materials().get(String(mk), {}).get("name", mk)),
				"need": int(need[mk]), "have": int(st.get(String(mk), 0))})
		# keys match the hub's paintCraft: output / tier / cost / needs_level / materials[{name, have, need}]
		out.append({"id": String(rk), "output": String(Encyclopedia_names().get(String(r.get("output", rk)), rk)),
			"tier": int(r.get("tier", 1)), "cost": int(r.get("gold", 0)), "needs_level": int(r.get("smithy_level", 1)),
			"materials": needs, "can": Economy.craft_refusal(String(rk), st, gold, lv) == ""})
	return out

func Encyclopedia_names() -> Dictionary:
	return preload("res://scripts/encyclopedia.gd")._gear()

## Make one piece. Returns {ok, msg}. Nothing is spent unless the piece is made.
func craft_recipe(user_id: String, key: String) -> Dictionary:
	var h: Dictionary = roster.get_hero(user_id) if roster else {}
	if h.is_empty():
		return {"ok": false, "err": "no_hero", "msg": ""}
	var r: Dictionary = Economy.recipes().get(key, {})
	if r.is_empty():
		return {"ok": false, "msg": "The smith has no pattern called that."}
	var st := stash(user_id)
	var why := Economy.craft_refusal(key, st, int(h.get("gold", 0)), smithy_level())
	if why != "":
		return {"ok": false, "msg": why}
	var gold := int(r.get("gold", 0))
	if gold > 0 and not roster.spend(h, gold, "craft", user_id):
		return {"ok": false, "msg": "The smith wants %d gold for the work." % gold}
	var need: Dictionary = r.get("materials", {})
	for mk in need:
		st[String(mk)] = int(st.get(String(mk), 0)) - int(need[mk])
		if int(st[String(mk)]) <= 0:
			st.erase(String(mk))
	h["materials"] = st
	var out_id := String(r.get("output", key))
	var shelf: Array = h.get("forged", [])
	shelf.append(out_id)
	h["forged"] = shelf
	_bump(user_id, "craft_made")
	var equip_note := _equip_forged(h, key, int(r.get("tier", 1)))
	var piece := String(Encyclopedia_names().get(out_id, out_id))
	var ency: Variant = town.get("encyclopedia") if town else null
	if ency != null:
		ency.note(user_id, "recipes", key)
	if town and town.has_method("chronicle_line"):
		var hn := String(h.get("name", user_id))
		town.chronicle_line(LorePool.pick("craft_lines", "recipe", {"name": hn, "item": piece},
			"%s works at the smithy and turns out %s." % [hn, piece]), "craft", [hn])
	if roster:
		roster.changed.emit(user_id)
	return {"ok": true, "msg": "You make %s.%s" % [piece, equip_note], "item": out_id}

## equip a made piece: raise h["weapon"] / h["armour"] to the recipe's tier, capped at what the forge sells. Returns a
## short sentence ("" when it is no better than what they carry).
func _equip_forged(h: Dictionary, key: String, tier: int) -> String:
	var slot := "armour" if key.begins_with("a_") else "weapon"
	var list: Array = Roster.ARMOUR if slot == "armour" else Roster.WEAPONS
	var t := mini(tier, Roster.forged_max(list))
	if t <= int(h.get(slot, 0)):
		return " It is no better than what you already carry."
	var from: Dictionary = h.get("forged_from", {})       # the Exchange gives this rise back if the piece is sold
	from[slot] = int(h.get(slot, 0))
	h["forged_from"] = from
	h[slot] = t
	if roster:
		roster._stamp(h)
	return " You take it up: %s tier %d." % [slot, t]

## the hero's side of the hub panel: stash, forged shelf, smithy level and the recipes at that level
func panel_snapshot(user_id: String) -> Dictionary:
	var h: Dictionary = roster.get_hero(user_id) if roster else {}
	var names: Dictionary = {}
	var st := stash(user_id)
	for mk in st:
		names[String(mk)] = String(Economy.materials().get(String(mk), {}).get("name", mk))
	var shelf: Array = []
	for it in (h.get("forged", []) as Array):
		shelf.append(String(Encyclopedia_names().get(String(it), it)))
	var stash_out: Array = []
	for mk in st:
		stash_out.append({"id": String(mk), "name": names[String(mk)], "n": int(st[mk])})
	return {"smithy_level": smithy_level(), "stash": stash_out, "forged": shelf.slice(-20), "recipes": recipes_for(user_id)}
