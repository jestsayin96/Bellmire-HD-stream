class_name GoldSinks
extends Node
## FX-38 prep: per-viewer gold-spend tracker.
## Pure accumulator — no rules, no tiers. Every place gold leaves a hero's
## purse (not transfers like bank deposit) calls:
##   town.gold_sinks.spend(user_id, "shop", amount)
##
## Categories accrue by key. Hub paintGoldSinks() reads hero_snapshot() for
## a per-category breakdown.
##
## FX-38 needs FU to:
##   1. Register this node under town (town.gold_sinks = new()...)
##   2. Wire spend() calls at every gold-deduction site (shop buy, craft cost,
##      training fee if any, fines, dark tribute, etc.)
##   3. Add row["gold_sinks"] = town.gold_sinks.hero_snapshot(id) in snapshot_pub.gd
##
## No Chronicle lines — each gold-leaving event already narrates through its
## own system (shop buy narrates, craft narrates, etc.). This module is
## bookkeeping only.

## Categories the hub expects (free-form; add new ones as FU wires more sites)
const KNOWN_CATEGORIES := ["shop", "shop_tax", "craft", "training", "fines", "dark_tribute", "donation", "repair", "other"]

var town: Node
## user_id -> {category: int_total}
var _sinks: Dictionary = {}

func setup(t: Node) -> void:
	town = t
	print("GOLD_SINKS on: System FX-38 (per-viewer spend tracker)")

## Record a gold-leaving-purse event. Amount must be positive. Unknown
## categories are accepted (append to KNOWN_CATEGORIES later).
func spend(user_id: String, category: String, amount: int) -> void:
	if user_id == "" or category == "" or amount <= 0:
		return
	if not _sinks.has(user_id):
		_sinks[user_id] = {}
	_sinks[user_id][category] = int(_sinks[user_id].get(category, 0)) + amount

## Per-hero snapshot for the hub paintGoldSinks() tab.
## Returns {category: int_total, ...}.
func hero_snapshot(user_id: String) -> Dictionary:
	var raw: Dictionary = {}
	# Also add a "total" key so the hub doesn't have to sum. FX-37/38 persistence test: JSON gives numbers back
	# as floats after a load, so every value is cast to int here - the hub never sees "70.0".
	var total := 0
	var src: Dictionary = _sinks.get(user_id, {})
	for k in src:
		raw[k] = int(src[k])
		total += int(src[k])
	raw["total"] = total
	return raw

## Town-wide snapshot: aggregate spend per category across all viewers.
func snapshot_data() -> Dictionary:
	var agg: Dictionary = {}
	for uid in _sinks:
		for cat in _sinks[uid]:
			agg[cat] = int(agg.get(cat, 0)) + int(_sinks[uid][cat])
	return {"gold_sinks_town": agg}

# ---------------------------------------------------------------- persistence

const SAVE_PATH := "user://gold_sinks.json"

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_sinks))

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
			for cat in parsed[uid]:
				clean[String(uid)][String(cat)] = int(parsed[uid][cat])
		_sinks = clean
