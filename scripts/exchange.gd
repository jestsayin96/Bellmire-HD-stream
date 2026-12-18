extends Node
## The Exchange (Mr E, 16 Dec): one stall by the square, kept by the Factor, where anyone may leave a thing to be
## sold. The thing is held in escrow; a buyer gets it at once; the seller's share goes straight into their bank,
## online or not; the market keeps a tenth. Open to everyone, no unlock. Personal stalls are untouched.

const SafeFile := preload("res://scripts/safe_file.gd")
const FILE := "user://exchange.json"
const MAX_LISTINGS := 6
const LIFE_S := 7 * 24 * 3600
const MIN_PRICE := 1
const MAX_PRICE := 99999
const TAX := 0.10

var town: Node
var listings: Array = []          # {id, seller, seller_name, kind, key, name, qty, price, slot, tier, listed_at}
var _next_id := 1
var _tick := 5.0
var sold := 0                     # tests

func setup(t: Node) -> void:
	town = t
	load_all()
	print("EXCHANGE on: %d listing(s) held" % listings.size())

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 60.0
		expire()

func _now() -> float:
	return Time.get_unix_time_from_system()

func _hero(uid: String) -> Dictionary:
	var r: Roster = town.get("roster") if town != null else null
	return r.get_hero(uid) if r != null else {}

# ------------------------------------------------------------ what a hero has that may be sold

## the recipe that makes this piece: {slot, tier}
func _made(out_id: String) -> Dictionary:
	var all: Dictionary = Economy.recipes()
	for rk in all:
		if String((all[rk] as Dictionary).get("output", rk)) == out_id:
			return {"slot": "armour" if String(rk).begins_with("a_") else "weapon", "tier": int(all[rk].get("tier", 1))}
	return {"slot": "weapon", "tier": 1}

func _gear_name(id: String) -> String:
	return String(preload("res://scripts/encyclopedia.gd")._gear().get(id, id.capitalize()))

## [{kind, key, name, qty, slot, tier, rarity}] - gold is never here, nor are the starter kit's own gifts
func sellable(uid: String) -> Array:
	var h := _hero(uid)
	var out: Array = []
	if h.is_empty():
		return out
	var seen := {}
	for id in h.get("forged", []):
		var k := String(id)
		seen[k] = int(seen.get(k, 0)) + 1
	for k in seen:
		var m := _made(String(k))
		out.append({"kind": "gear", "key": String(k), "name": _gear_name(String(k)), "qty": int(seen[k]),
				"slot": m.slot, "tier": m.tier, "rarity": Economy.rarity_of(int(m.tier))})
	for k in h.get("owned", []):
		var it := Roster.item(String(k))
		if it.is_empty() or bool(it.get("quest", false)):
			continue
		out.append({"kind": "wear", "key": String(k), "name": String(it.get("name", k)), "qty": 1,
				"slot": String(it.get("slot", it.get("kind", ""))), "tier": 0, "rarity": String(it.get("rarity", "common"))})
	for pair in [["materials", "material"], ["goods", "goods"]]:
		var bag: Dictionary = h.get(pair[0], {})
		for k in bag:
			if int(bag[k]) <= 0:
				continue
			var nm := String(Economy.materials().get(String(k), {}).get("name", "")) if pair[1] == "material" \
					else String(Roster.goods_lookup(String(k)).get("name", ""))
			out.append({"kind": pair[1], "key": String(k), "name": nm if nm != "" else String(k).capitalize(),
					"qty": int(bag[k]), "slot": "", "tier": 0, "rarity": "common"})
	var gift_p := StarterKit.POTIONS if bool(h.get("kit_given", false)) else 0
	var gift_o := StarterKit.OIL if bool(h.get("kit_given", false)) else 0
	for row in [["potion", "potions", "Healing potion", gift_p], ["oil", "oil", "Lamp oil", gift_o]]:
		var n := int(h.get(row[1], 0)) - int(row[3])
		if n > 0:
			out.append({"kind": row[0], "key": row[1], "name": row[2], "qty": n, "slot": "", "tier": 0, "rarity": "common"})
	return out

func _find(uid: String, words: String) -> Dictionary:
	var w := words.strip_edges().to_lower().replace("'", "").replace("’", "")
	for s in sellable(uid):
		if String(s.key).to_lower() == w or String(s.name).to_lower().replace("'", "").replace("’", "") == w:
			return s
	return {}

# ------------------------------------------------------------ escrow

## take `qty` of it off the hero. Worn pieces come off first; a craft that raised their tier takes the rise back.
func _take(h: Dictionary, s: Dictionary, qty: int) -> void:
	match String(s.kind):
		"gear":
			var shelf: Array = h.get("forged", [])
			for i in qty:
				shelf.erase(String(s.key))
			h["forged"] = shelf
			var slot := String(s.slot)
			var best := 0
			for id in shelf:
				var m := _made(String(id))
				if m.slot == slot:
					best = maxi(best, int(m.tier))
			var tier := int(s.tier)
			if int(h.get(slot, 0)) == tier and best < tier:
				var from: Dictionary = h.get("forged_from", {})
				h[slot] = maxi(best, int(from.get(slot, tier - 1)))
				town.roster._stamp(h)
		"wear":
			for d in ["acc", "cos"]:
				var worn: Dictionary = h.get(d, {})
				for slot_key in worn.keys():
					if String(worn[slot_key]) == String(s.key):
						worn.erase(slot_key)
			(h["owned"] as Array).erase(String(s.key))
		"material", "goods":
			var bag: Dictionary = h["materials" if s.kind == "material" else "goods"]
			bag[s.key] = int(bag.get(s.key, 0)) - qty
			if int(bag[s.key]) <= 0:
				bag.erase(s.key)
		_:
			h[String(s.key)] = int(h.get(String(s.key), 0)) - qty

func _give(h: Dictionary, l: Dictionary) -> void:
	var qty := int(l.qty)
	match String(l.kind):
		"gear":
			var shelf: Array = h.get("forged", [])
			for i in qty:
				shelf.append(String(l.key))
			h["forged"] = shelf
			var slot := String(l.slot)
			var best := mini(int(l.tier), Roster.forged_max(Roster.ARMOUR if slot == "armour" else Roster.WEAPONS))
			if best > int(h.get(slot, 0)):
				var from: Dictionary = h.get("forged_from", {})
				from[slot] = int(h.get(slot, 0))
				h["forged_from"] = from
				h[slot] = best
				town.roster._stamp(h)
		"wear":
			var owned: Array = h.get("owned", [])
			owned.append(String(l.key))
			h["owned"] = owned
		"material", "goods":
			var field := "materials" if l.kind == "material" else "goods"
			var bag: Dictionary = h.get(field, {})
			bag[l.key] = int(bag.get(l.key, 0)) + qty
			h[field] = bag
		_:
			h[String(l.key)] = int(h.get(String(l.key), 0)) + qty

func _changed(uid: String) -> void:
	town.roster.changed.emit(uid)
	var hs = town.get("heroes")
	if hs is Dictionary and hs.has(uid) and is_instance_valid(hs[uid]):
		hs[uid].refresh()

func count_of(uid: String) -> int:
	return listings.filter(func(l): return String(l.seller) == uid).size()

# ------------------------------------------------------------ the three things a viewer does

## {ok, msg}
func list_item(uid: String, words: String, price: int, qty := 1) -> Dictionary:
	var h := _hero(uid)
	if h.is_empty():
		return {"ok": false, "msg": "No hero yet - enlist first."}
	if price < MIN_PRICE or price > MAX_PRICE:
		return {"ok": false, "msg": "Ask between %d and %d gold." % [MIN_PRICE, MAX_PRICE]}
	if count_of(uid) >= MAX_LISTINGS:
		return {"ok": false, "msg": "The Factor already holds %d of your things. Cancel one first." % MAX_LISTINGS}
	var s := _find(uid, words)
	if s.is_empty():
		return {"ok": false, "msg": "You have no \"%s\" to sell (gold and starter gifts cannot be listed)." % words.left(40)}
	qty = clampi(qty, 1, int(s.qty))
	_take(h, s, qty)
	listings.append({"id": _next_id, "seller": uid, "seller_name": String(h.get("name", "Someone")), "kind": s.kind,
			"key": s.key, "name": s.name, "qty": qty, "price": price, "slot": s.slot, "tier": s.tier,
			"rarity": s.rarity, "listed_at": _now()})
	_next_id += 1
	save_all()
	_changed(uid)
	town.chronicle_line("%s leaves %s with the Factor at the Exchange: %d gold." % [h.name, _label(s.name, qty), price], "town", [h.name])
	return {"ok": true, "msg": "Listed %s for %d gold (the market keeps a tenth). It is held for 7 days." % [_label(s.name, qty), price]}

func _label(nm: String, qty: int) -> String:
	return nm if qty <= 1 else "%s x%d" % [nm, qty]

func _index(id: int) -> int:
	for i in listings.size():
		if int(listings[i].id) == id:
			return i
	return -1

func buy(uid: String, id: int) -> Dictionary:
	var h := _hero(uid)
	if h.is_empty():
		return {"ok": false, "msg": "No hero yet - enlist first."}
	var i := _index(id)
	if i < 0:
		return {"ok": false, "msg": "That is gone - someone was quicker."}
	var l: Dictionary = listings[i]
	if String(l.seller) == uid:
		return {"ok": false, "msg": "That is your own listing. Cancel it instead."}
	var price := int(l.price)
	if int(h.get("gold", 0)) < price:
		return {"ok": false, "msg": "%s asks %d gold - you have %d." % [String(l.name), price, int(h.get("gold", 0))]}
	listings.remove_at(i)               # first: a second buyer in the same beat finds it gone
	var tax := maxi(1, int(price * TAX))
	h["gold"] = int(h.gold) - price
	_give(h, l)
	var seller := _hero(String(l.seller))
	if not seller.is_empty():
		if town.get("bank") != null:
			town.bank._tick_interest(seller)
		seller["bank"] = int(seller.get("bank", 0)) + price - tax
		if not seller.has("bank_at"):
			seller["bank_at"] = _now()
		if town.get("notifications") != null:
			town.notifications.push_uid(String(l.seller), "exchange", "%s bought your %s: %d gold is in your bank." % [h.name, _label(l.name, l.qty), price - tax])
		_changed(String(l.seller))
	if town.get("gold_sinks") != null:
		town.gold_sinks.spend(uid, "shop", price - tax)
		town.gold_sinks.spend(uid, "shop_tax", tax)
	sold += 1
	save_all()
	_changed(uid)
	town.chronicle_line("The Factor hands %s %s, and banks %d gold for %s." % [h.name, _label(l.name, l.qty), price - tax, l.seller_name], "town", [h.name, l.seller_name])
	_fetch(uid)
	return {"ok": true, "msg": "You buy %s for %d gold." % [_label(l.name, l.qty), price]}

func cancel(uid: String, id: int) -> Dictionary:
	var i := _index(id)
	if i < 0 or String(listings[i].seller) != uid:
		return {"ok": false, "msg": "You have no such listing."}
	var l: Dictionary = listings[i]
	listings.remove_at(i)
	var h := _hero(uid)
	if not h.is_empty():
		_give(h, l)
		_changed(uid)
	save_all()
	return {"ok": true, "msg": "%s is back in your bag." % _label(l.name, l.qty)}

## unsold after a week: home it goes
func expire(now := -1.0) -> int:
	var t := now if now > 0.0 else _now()
	var gone := 0
	for l in listings.duplicate():
		if t - float(l.listed_at) < LIFE_S:
			continue
		var h := _hero(String(l.seller))
		if h.is_empty():
			continue                    # keep holding it; never destroy a viewer's thing
		listings.erase(l)
		_give(h, l)
		_changed(String(l.seller))
		if town.get("notifications") != null:
			town.notifications.push_uid(String(l.seller), "exchange", "Nobody bought your %s. The Factor has sent it back." % _label(l.name, l.qty))
		gone += 1
	if gone > 0:
		save_all()
	return gone

## the buyer's hero strolls over to collect (the thing is already theirs)
func _fetch(uid: String) -> void:
	var hs = town.get("heroes")
	var spot = town.get("exchange_spot")
	if hs is Dictionary and hs.has(uid) and spot is Vector3:
		var b = hs[uid]
		if is_instance_valid(b) and b.visible and String(b.errand) == "" and b.global_position.y > -100.0:
			b.go(spot, "exchange")

# ------------------------------------------------------------ chat, hub and disk

func chat(uid: String, rest: String) -> String:
	var p := rest.strip_edges().split(" ", false)
	var verb := String(p[0]).to_lower() if p.size() > 0 else ""
	if verb == "list" and p.size() >= 3 and String(p[1]).is_valid_int():
		return String(list_item(uid, " ".join(p.slice(2)), int(p[1])).msg)
	if verb == "buy" and p.size() >= 2 and String(p[1]).is_valid_int():
		return String(buy(uid, int(p[1])).msg)
	if verb == "cancel" and p.size() >= 2 and String(p[1]).is_valid_int():
		return String(cancel(uid, int(p[1])).msg)
	var bits: Array = []
	for l in listings.slice(maxi(0, listings.size() - 5)):
		bits.append("#%d %s %dg" % [int(l.id), _label(l.name, l.qty), int(l.price)])
	return "The Exchange: %s. !exchange list <price> <item> / buy <number> / cancel <number>" % (", ".join(bits) if not bits.is_empty() else "nothing on the counter yet")

func snapshot_data() -> Dictionary:
	var rows: Array = []
	for l in listings:
		rows.append({"id": int(l.id), "seller": l.seller_name, "kind": l.kind, "name": l.name, "qty": int(l.qty),
				"price": int(l.price), "slot": l.slot, "tier": int(l.tier), "rarity": l.get("rarity", "common"),
				"ends_in_h": int(maxf(0.0, LIFE_S - (_now() - float(l.listed_at))) / 3600.0)})
	return {"exchange": rows, "exchange_max": MAX_LISTINGS}

## written beside itself first, the last good copy kept: a crash mid-write cannot empty the counter
func save_all() -> void:
	var tmp := FILE + ".tmp"
	if SafeFile.locked():
		return
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"next": _next_id, "listings": listings}))
	f.close()
	var abs_f := ProjectSettings.globalize_path(FILE)
	if FileAccess.file_exists(FILE):
		DirAccess.copy_absolute(abs_f, abs_f + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_f)

func load_all() -> void:
	for path in [FILE, FILE + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var j = JSON.parse_string(FileAccess.get_file_as_string(path))
		if j is Dictionary:
			listings = (j as Dictionary).get("listings", [])
			_next_id = int((j as Dictionary).get("next", listings.size() + 1))
			return
