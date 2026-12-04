class_name Dropbag extends Node
## S274: corpse-run bag lifecycle — sweep expired bags, query bag state.

var town: Node

func setup(t: Node) -> void:
	town = t

func _roster() -> Node:
	return town.roster

## Remove bags older than BAG_LIFE_S. Returns count removed.
func sweep(now := -1) -> int:
	var r := _roster()
	var t := now if now >= 0 else int(Time.get_unix_time_from_system())
	var keep := []
	var removed := 0
	for bag: Dictionary in r.bags:
		if (t - int(bag.get("t", t))) >= r.BAG_LIFE_S:
			removed += 1
		else:
			keep.append(bag)
	r.bags = keep
	return removed

## Called before snapshot publish; sweeps stale bags.
func tick_for_snapshot() -> void:
	sweep()

## Count of active (not-expired) bags belonging to user_id.
func bags_for_hero(user_id: String, now := -1) -> int:
	var r := _roster()
	var t := now if now >= 0 else int(Time.get_unix_time_from_system())
	var count := 0
	for bag: Dictionary in r.bags:
		if String(bag.get("owner", "")) == user_id and (t - int(bag.get("t", t))) < r.BAG_LIFE_S:
			count += 1
	return count

## Full query: returns {count, bags[{floor, gold, potions, oil, left_s, owner_left_s, open}]}.
func query(user_id: String, now := -1) -> Dictionary:
	var r := _roster()
	var t := now if now >= 0 else int(Time.get_unix_time_from_system())
	var out := []
	for bag: Dictionary in r.bags:
		if String(bag.get("owner", "")) != user_id:
			continue
		var age := t - int(bag.get("t", t))
		if age >= r.BAG_LIFE_S:
			continue
		out.append({"floor": int(bag.get("floor", 0)),
			"gold": int(bag.get("gold", 0)),
			"potions": int(bag.get("potions", 0)),
			"oil": int(bag.get("oil", 0)),
			"left_s": maxi(0, r.BAG_LIFE_S - age),
			"owner_left_s": maxi(0, r.BAG_OWNER_S - age),
			"open": age >= r.BAG_OWNER_S})
	return {"count": out.size(), "bags": out}

## Total active bags across all players.
func active() -> int:
	var r := _roster()
	var t := int(Time.get_unix_time_from_system())
	var count := 0
	for bag: Dictionary in r.bags:
		if (t - int(bag.get("t", t))) < r.BAG_LIFE_S:
			count += 1
	return count
