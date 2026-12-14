class_name Reputation
extends Node
## FX-37 prep: per-viewer standing with the town's named factions.
## Bellmire Guild (honest) and Dark Guild (shadow) are tracked separately.
## Standing shifts on action (errand done, bounty claimed, contract run, etc.).
##
## Game-side state only — FX-37 needs FU to wire the shift() calls at every
## action site and to publish hero_snapshot() into the per-hero snapshot row.
## This file is ready to mount under town; call town.reputation.shift(uid, faction, n).

const FACTIONS := ["bellmire", "dark_guild"]

## Tier thresholds. standing >= row[0] earns row[1] label.
const TIERS := [
	[0,   "stranger"],
	[10,  "known"],
	[25,  "trusted"],
	[50,  "friend"],
	[100, "esteemed"],
	[200, "legend"],
]

var town: Node
## user_id -> {faction_id: int_standing}
var _standings: Dictionary = {}

func setup(t: Node) -> void:
	town = t
	print("REPUTATION on: System FX-37 (per-viewer faction standing)")

## Shift standing with a faction. Positive values accrue; negative values
## deduct. Fires a Chronicle line when the viewer crosses into a new tier.
func shift(user_id: String, faction: String, delta: int) -> void:
	if user_id == "" or faction == "" or delta == 0:
		return
	if not _standings.has(user_id):
		_standings[user_id] = {}
	var cur: int = int(_standings[user_id].get(faction, 0))
	var next_v: int = maxi(0, cur + delta)      # standing floors at 0
	_standings[user_id][faction] = next_v
	# Tier-up chronicle (never fires on negative delta)
	var old_tier := _tier_for(cur)
	var new_tier := _tier_for(next_v)
	if old_tier != new_tier and delta > 0:
		if town and town.has_method("chronicle_line"):
			var nm := _name(user_id)
			town.chronicle_line("%s is %s to the %s now." % [nm, new_tier, _label(faction)], "rep", [nm])

## Standing with a specific faction.
func standing(user_id: String, faction: String) -> int:
	return int(_standings.get(user_id, {}).get(faction, 0))

## Per-hero snapshot for the hub paintReputation() tab.
## Returns {faction_id: {standing, tier}}.
func hero_snapshot(user_id: String) -> Dictionary:
	var out: Dictionary = {}
	for faction in FACTIONS:
		var n: int = standing(user_id, faction)
		out[faction] = {
			"standing": n,
			"tier": _tier_for(n),
			"label": _label(faction),
		}
	return out

## Town-wide snapshot: top standing per faction.
func snapshot_data() -> Dictionary:
	var out: Dictionary = {}
	for faction in FACTIONS:
		var best_uid := ""
		var best_n := 0
		for uid in _standings:
			var n: int = standing(String(uid), faction)
			if n > best_n:
				best_n = n
				best_uid = String(uid)
		out[faction] = {
			"label": _label(faction),
			"top_name": _name(best_uid) if best_uid != "" else "",
			"top_standing": best_n,
		}
	return {"reputation_top": out}

func _tier_for(n: int) -> String:
	var t := String(TIERS[0][1])
	for row in TIERS:
		if n >= int(row[0]):
			t = String(row[1])
	return t

func _label(faction: String) -> String:
	return "Bellmire Guild" if faction == "bellmire" else "Dark Guild"

func _name(uid: String) -> String:
	if not town or not town.get("roster"):
		return uid
	var h: Dictionary = town.roster.heroes.get(uid, {})
	return String(h.get("name", uid))

# ---------------------------------------------------------------- persistence

const SAVE_PATH := "user://reputation.json"

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_standings))

func load_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var clean: Dictionary = {}
		for uid in parsed:
			if typeof(parsed[uid]) != TYPE_DICTIONARY:
				continue
			clean[String(uid)] = {}
			for fac in parsed[uid]:
				clean[String(uid)][String(fac)] = int(parsed[uid][fac])
		_standings = clean
