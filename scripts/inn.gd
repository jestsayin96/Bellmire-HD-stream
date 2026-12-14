class_name Inn
extends Node
## System 37 (sup-nov27-2340, WORK_PLAN GAME BUILD DIRECTIVE 2 Dec 2026):
## Per-viewer rooms at the inn. Rent a room (4 tiers), store consumables
## (potions, oil) in death-safe slots, take them back, upgrade to a higher
## tier. Stored items sit in h["room_potions"] and h["room_oil"], NOT in
## h["potions"]/h["oil"], so drop_bag (S161) never touches them - death-safe
## by design, same principle as banked gold (System 25).

const TIERS := {
	"bunk":  {"level": 1, "slots": 5,  "cost": 25},
	"room":  {"level": 2, "slots": 10, "cost": 75},
	"suite": {"level": 3, "slots": 20, "cost": 200},
	"loft":  {"level": 4, "slots": 30, "cost": 500},
}
const TIER_NAMES := ["", "bunk", "room", "suite", "loft"]
const STORABLE := ["potions", "oil"]

var town: Node

func setup(t: Node) -> void:
	town = t
	print("INN on: System 37 (per-viewer rooms, death-safe storage)")

# ---------------------------------------------------------------- helpers

func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

func _tier_of(h: Dictionary) -> int:
	return int(h.get("room_tier", 0))

func _capacity(h: Dictionary) -> int:
	var t := _tier_of(h)
	if t <= 0 or t > TIER_NAMES.size() - 1:
		return 0
	return int(TIERS[TIER_NAMES[t]]["slots"])

func _used(h: Dictionary) -> int:
	return int(h.get("room_potions", 0)) + int(h.get("room_oil", 0))

# ---------------------------------------------------------------- public API

## Rent a room at the named tier (or upgrade to it if the hero already has
## a lower tier). Cost = full price minus what the current tier cost.
func rent(user_id: String, tier_name: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not TIERS.has(tier_name):
		return "No such room. Try: %s." % ", ".join(TIERS.keys())
	var t: Dictionary = TIERS[tier_name]
	var current := _tier_of(h)
	if current >= int(t["level"]):
		return "%s already has a %s (tier %d) - no downgrade." \
			% [h["name"], TIER_NAMES[current], current]
	var cost := int(t["cost"])
	if current > 0:
		cost = int(t["cost"]) - int(TIERS[TIER_NAMES[current]]["cost"])
	if int(h.get("gold", 0)) < cost:
		return "%s needs %d gold for a %s - you have %d." \
			% [h["name"], cost, tier_name, int(h["gold"])]
	h["gold"] = int(h["gold"]) - cost
	var _r0 := _roster()      # FX-38
	if _r0 and _r0.gold_sinks != null:
		_r0.gold_sinks.spend(user_id, "room", cost)
	h["room_tier"] = int(t["level"])
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-49: narrate the room purchase/upgrade to Chronicle (was silent).
	# Covers both initial rent and upgrade() (which routes through rent).
	if town and town.has_method("chronicle_line"):
		var _is_upgrade := current > 0
		var _key := "upgrade" if _is_upgrade else "rent"
		var _fb := ("%s upgrades to a %s." % [h["name"], tier_name]) if _is_upgrade \
			else ("%s takes a %s at the Inn." % [h["name"], tier_name])
		var _line := LorePool.pick("inn_lines", _key,
			{"name": h["name"], "tier": tier_name},
			_fb)
		town.chronicle_line(_line, "town")
	return "%s rents a %s at the inn (%d storage slots). Gold: %d." \
		% [h["name"], tier_name, int(t["slots"]), int(h["gold"])]

## Upgrade to the next tier. Convenience wrapper - calls rent() with the
## next tier name so the same pricing / validation path is used.
func upgrade(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	var current := _tier_of(h)
	if current <= 0:
		return "%s has no room yet - rent one first (bunk, room, suite or loft)." % h["name"]
	if current >= TIER_NAMES.size() - 1:
		return "%s already has the finest room (loft)." % h["name"]
	return rent(user_id, TIER_NAMES[current + 1])

## Store consumables from the hero's pack into the room.
func store_item(user_id: String, item: String, amount: int) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not item in STORABLE:
		return "The room can store: %s." % ", ".join(STORABLE)
	var current := _tier_of(h)
	if current <= 0:
		return "%s has no room - rent one first." % h["name"]
	if amount <= 0:
		return "Say how many to store."
	var cap := _capacity(h)
	var used := _used(h)
	var free := cap - used
	if free <= 0:
		return "%s's room is full (%d / %d slots)." % [h["name"], used, cap]
	var carried := int(h.get(item, 0))
	if carried <= 0:
		return "%s has no %s to store." % [h["name"], item]
	var qty := mini(mini(amount, carried), free)
	var key := "room_" + item
	h[item] = carried - qty
	h[key] = int(h.get(key, 0)) + qty
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-49: narrate the storage event (was silent)
	if town and town.has_method("chronicle_line"):
		var _item_phrase := ("%d %s" % [qty, item]) if qty > 1 else String(item)
		var _line := LorePool.pick("inn_lines", "store",
			{"name": h["name"], "item": _item_phrase},
			"%s stores %s at the Inn." % [h["name"], _item_phrase])
		town.chronicle_line(_line, "town")
	return "%s stores %d %s. Room: %d / %d, pack: %d %s left." \
		% [h["name"], qty, item, _used(h), cap, int(h[item]), item]

## Take consumables from the room back into the hero's pack.
func take_item(user_id: String, item: String, amount: int) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not item in STORABLE:
		return "The room holds: %s." % ", ".join(STORABLE)
	var current := _tier_of(h)
	if current <= 0:
		return "%s has no room - rent one first." % h["name"]
	if amount <= 0:
		return "Say how many to take."
	var key := "room_" + item
	var stored := int(h.get(key, 0))
	if stored <= 0:
		return "%s has no %s in the room." % [h["name"], item]
	var qty := mini(amount, stored)
	h[key] = stored - qty
	h[item] = int(h.get(item, 0)) + qty
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	return "%s takes %d %s from the room. Pack: %d %s, room: %d / %d." \
		% [h["name"], qty, item, int(h[item]), item, _used(h), _capacity(h)]

# ---------------------------------------------------------------- snapshot

## Hub paintBody's innSection() reads:
##   h.room_tier         — int 0-4 (null means unpublished; 0 means no room)
##   h.room_cap          — int, max storage slots
##   h.room_used         — int, current usage
##   h.room_items        — array of item-name strings held in the room
##   h.room_cost         — int, cost to upgrade one tier
## Without this emit the Inn panel always showed "unpublished".
func hero_snapshot(user_id: String) -> Dictionary:
	var h := _hero(user_id)
	if h.is_empty():
		return {}
	var tier := _tier_of(h)
	var cap := _capacity(h)
	var used := _used(h)
	# Build room_items as a flat list: one entry per stored unit of each STORABLE.
	var items: Array = []
	for storable in STORABLE:
		var count := int(h.get("room_" + storable, 0))
		for _i in count:
			items.append(String(storable))
	# Upgrade cost: delta between next tier and current tier, or 0 at top.
	# TIER_NAMES is a bare const Array without a typed annotation, so GDScript
	# cannot infer the element type with `:=` — use explicit String casts.
	var upgrade_cost := 0
	if tier > 0 and tier < TIER_NAMES.size() - 1:
		var next_tier_name: String = String(TIER_NAMES[tier + 1])
		var current_tier_name: String = String(TIER_NAMES[tier])
		var full_cost := int(TIERS[next_tier_name]["cost"])
		var current_cost := int(TIERS[current_tier_name]["cost"])
		upgrade_cost = full_cost - current_cost
	elif tier == 0:
		# From no-room to bunk is the full bunk cost.
		upgrade_cost = int(TIERS["bunk"]["cost"])
	return {
		"room_tier": tier,
		"room_cap": cap,
		"room_used": used,
		"room_items": items,
		"room_cost": upgrade_cost,
	}
