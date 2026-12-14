extends Node
# viewer_shop.gd — System 29: Viewer Shops
# Viewers open a market stall and sell consumables to other viewers.
# Hub actions: shop_open, shop_close, shop_stock, shop_unstock, shop_browse, shop_buy

const MARKET_TAX := 0.10
const MAX_LISTINGS := 4
const MIN_PRICE := 1
const MAX_PRICE := 9999
const COOLDOWN_OPEN := 60.0
const COOLDOWN_STOCK := 10.0

## What viewers may list. Keys match hero dict fields; "unit" is the display word.
const TRADEABLE := {
	"potions": {"unit": "potion", "units": "potions", "min": 1},
	"oil": {"unit": "oil", "units": "oil", "min": 1},
}

var town: Node
## _shops[uid] = {open, listings[], last_open, last_stock, sales_total, gold_earned}
var _shops: Dictionary = {}

func setup(t: Node) -> void:
	town = t

# ---------------------------------------------------------------- open / close

func open_shop(user_id: String) -> String:
	var h: Dictionary = _hero(user_id)
	if h.is_empty():
		return ""
	var s: Dictionary = _ensure(user_id)
	if s["open"]:
		return "Your stall is already open."
	var now := Time.get_unix_time_from_system()
	if now - float(s.get("last_open", 0.0)) < COOLDOWN_OPEN:
		return "Wait a moment before reopening your stall."
	s["open"] = true
	s["last_open"] = now
	print("[STALL-OPEN] npc=%s name=%s" % [user_id, _name(user_id)])
	_feed(_shop_line("open", {"name": _name(user_id)}, "%s opens a market stall." % _name(user_id)), _name(user_id))
	return "You open your market stall."

func close_shop(user_id: String) -> String:
	var h: Dictionary = _hero(user_id)
	if h.is_empty():
		return ""
	var s: Dictionary = _ensure(user_id)
	if not s["open"]:
		return "Your stall is not open."
	s["open"] = false
	# return unsold stock
	for listing: Dictionary in s["listings"]:
		var key: String = listing["item"]
		var qty: int = int(listing["qty"])
		h[key] = int(h.get(key, 0)) + qty
	s["listings"] = []
	print("[STALL-CLOSE] npc=%s name=%s" % [user_id, _name(user_id)])
	_feed(_shop_line("close", {"name": _name(user_id)}, "%s closes their stall." % _name(user_id)), _name(user_id))
	return "You close your stall. Unsold stock returned."

# ---------------------------------------------------------------- stock / unstock

func stock_item(user_id: String, item: String, qty: int, ask: int) -> String:
	var h: Dictionary = _hero(user_id)
	if h.is_empty():
		return ""
	if not TRADEABLE.has(item):
		return "You cannot sell that. Try: %s." % ", ".join(TRADEABLE.keys())
	var s: Dictionary = _ensure(user_id)
	if not s["open"]:
		return "Open your stall first."
	if s["listings"].size() >= MAX_LISTINGS:
		return "Your stall is full (%d slots)." % MAX_LISTINGS
	var now := Time.get_unix_time_from_system()
	if now - float(s.get("last_stock", 0.0)) < COOLDOWN_STOCK:
		return "Wait a moment before listing another item."
	qty = maxi(qty, 1)
	var have: int = int(h.get(item, 0))
	if have < qty:
		return "You only have %d %s." % [have, TRADEABLE[item]["units"]]
	ask = clampi(ask, MIN_PRICE, MAX_PRICE)
	h[item] = have - qty
	s["listings"].append({"item": item, "qty": qty, "ask": ask})
	s["last_stock"] = now
	print("[STALL-STOCK] npc=%s item=%s qty=%d ask=%dg" % [user_id, item, qty, ask])
	_feed(_shop_line("stock", {"name": _name(user_id), "qty": str(qty), "units": String(TRADEABLE[item]["units"]), "ask": str(ask)}, "%s stocks %d %s at %dg each." % [_name(user_id), qty, TRADEABLE[item]["units"], ask]), _name(user_id))
	return "Listed %d %s at %dg each." % [qty, TRADEABLE[item]["units"], ask]

func unstock_item(user_id: String, slot: int) -> String:
	var h: Dictionary = _hero(user_id)
	if h.is_empty():
		return ""
	var s: Dictionary = _ensure(user_id)
	if not s["open"]:
		return "Your stall is not open."
	if slot < 0 or slot >= s["listings"].size():
		return "No listing in that slot."
	var listing: Dictionary = s["listings"][slot]
	h[listing["item"]] = int(h.get(listing["item"], 0)) + int(listing["qty"])
	s["listings"].remove_at(slot)
	return "Removed listing. Stock returned."

# ---------------------------------------------------------------- browse / buy

func browse(_user_id: String) -> Dictionary:
	var open_shops: Array[Dictionary] = []
	for uid: String in _shops:
		var sh: Dictionary = _shops[uid]
		if not sh.get("open", false):
			continue
		if sh["listings"].size() == 0:
			continue
		var seller: Dictionary = _hero(uid)
		if seller.is_empty():
			continue
		var sname: String = String(seller.get("name", uid))
		var items: Array[Dictionary] = []
		for i: int in sh["listings"].size():
			var l: Dictionary = sh["listings"][i]
			items.append({"slot": i, "item": l["item"],
				"unit": TRADEABLE[l["item"]]["unit"],
				"qty": int(l["qty"]), "ask": int(l["ask"])})
		open_shops.append({"seller_id": uid, "seller_name": sname, "items": items})
	return {"shops": open_shops, "count": open_shops.size()}

func buy_item(buyer_id: String, seller_id: String, slot: int, qty: int) -> String:
	var bh: Dictionary = _hero(buyer_id)
	if bh.is_empty():
		return ""
	if float(bh.get("jail_until", 0.0)) > Time.get_unix_time_from_system():
		return "%s is in jail and cannot shop." % String(bh.get("name", "Someone"))
	if buyer_id == seller_id:
		return "You cannot buy from yourself."
	if not _shops.has(seller_id):
		return "That shop does not exist."
	var sh: Dictionary = _shops[seller_id]
	if not sh.get("open", false):
		return "That shop is closed."
	if slot < 0 or slot >= sh["listings"].size():
		return "No listing in that slot."
	var listing: Dictionary = sh["listings"][slot]
	qty = clampi(qty, 1, int(listing["qty"]))
	var total_cost: int = qty * int(listing["ask"])
	if int(bh.get("gold", 0)) < total_cost:
		return "You need %dg but only have %dg." % [total_cost, int(bh.get("gold", 0))]
	# transaction
	var tax: int = maxi(1, int(total_cost * MARKET_TAX))
	var seller_gets: int = total_cost - tax
	bh["gold"] = int(bh.get("gold", 0)) - total_cost
	if town and town.gold_sinks != null:      # FX-38: what the stall took, and what the market kept
		town.gold_sinks.spend(buyer_id, "shop", seller_gets)
		town.gold_sinks.spend(buyer_id, "shop_tax", tax)
	bh[listing["item"]] = int(bh.get(listing["item"], 0)) + qty
	var seller_h: Dictionary = _hero(seller_id)
	if not seller_h.is_empty():
		seller_h["gold"] = int(seller_h.get("gold", 0)) + seller_gets
	listing["qty"] = int(listing["qty"]) - qty
	sh["sales_total"] = int(sh.get("sales_total", 0)) + qty
	sh["gold_earned"] = int(sh.get("gold_earned", 0)) + seller_gets
	if int(listing["qty"]) <= 0:
		sh["listings"].remove_at(slot)
	var unit: String = TRADEABLE[listing["item"]]["units"] if qty > 1 else TRADEABLE[listing["item"]]["unit"]
	AudioBank.play_shop_buy()  # SV-199-H: shop buy sfx
	var hist: Array = sh.get("history", [])
	hist.push_front({"item": String(TRADEABLE[listing["item"]]["unit"]), "buyer": String(bh.get("name", "")), "gold": seller_gets})
	sh["history"] = hist.slice(0, 10)
	print("[STALL-BUY] buyer=%s seller=%s item=%s qty=%d total=%dg" % [buyer_id, seller_id, listing["item"], qty, total_cost])
	_feed(_shop_line("buy", {"name": String(bh.get("name", "Someone")), "qty": str(qty), "unit": unit, "seller": _name(seller_id), "total": str(total_cost)}, "%s buys %d %s from %s's stall for %dg." % [String(bh.get("name", "Someone")), qty, unit, _name(seller_id), total_cost]), String(bh.get("name", "")))
	return "Bought %d %s for %dg (tax %dg)." % [qty, unit, total_cost, tax]

# ---------------------------------------------------------------- snapshot

func hero_snapshot(user_id: String) -> Dictionary:
	var s: Dictionary = _shops.get(user_id, {})
	var listings: Array[Dictionary] = []
	for l: Dictionary in s.get("listings", []):
		listings.append({"item": l["item"], "qty": int(l["qty"]), "ask": int(l["ask"])})
	var hname := String(_hero(user_id).get("name", ""))
	var stock: Array = []
	for l2 in listings:
		stock.append({"name": String(TRADEABLE[l2["item"]]["unit"]).capitalize(), "price": int(l2["ask"]), "qty": int(l2["qty"])})
	return {
		"stall_name": ("%s's Stall" % hname) if (not s.is_empty() and hname != "") else "",
		"stall_open": bool(s.get("open", false)),
		"stall_stock": stock,
		"stall_earned": int(s.get("gold_earned", 0)),
		"stall_history": s.get("history", []),
		"shop_open": s.get("open", false),
		"shop_stock_count": listings.size(),
		"shop_listings": listings,
		"shop_sales_total": int(s.get("sales_total", 0)),
		"shop_gold_earned": int(s.get("gold_earned", 0)),
	}

func snapshot_data() -> Dictionary:
	var open_count: int = 0
	var total_listings: int = 0
	for uid: String in _shops:
		var sh: Dictionary = _shops[uid]
		if sh.get("open", false):
			open_count += 1
			total_listings += sh["listings"].size()
	# FX-24: the hub's street: every open stall, with its shelf (viewers' and the town band's)
	var stalls: Array = []
	for uid2: String in _shops:
		var sh2: Dictionary = _shops[uid2]
		if not sh2.get("open", false) or stalls.size() >= 12:
			continue
		var on: String = _name(uid2)
		var shelf: Array = []
		for l3: Dictionary in sh2["listings"]:
			shelf.append({"name": String(TRADEABLE[l3["item"]]["unit"]).capitalize(), "price": int(l3["ask"]), "qty": int(l3["qty"])})
		stalls.append({"name": "%s's Stall" % on, "owner": on, "open": true, "stock_count": shelf.size(), "stock": shelf,
			"sales_total": int(sh2.get("sales_total", 0)), "town_band": uid2.begins_with("npc:")})
	return {"shops_open": open_count, "shops_listings": total_listings, "viewer_stalls": stalls}

# ---------------------------------------------------------------- internal

func _ensure(user_id: String) -> Dictionary:
	if not _shops.has(user_id):
		_shops[user_id] = {"open": false, "listings": [], "last_open": 0.0,
			"last_stock": 0.0, "sales_total": 0, "gold_earned": 0}
	return _shops[user_id]

func _hero(user_id: String) -> Dictionary:
	if not town or not town.roster:
		return {}
	# FX-24: the town's own adventurers ("npc:N") live on Adventurers.npcs
	if user_id.begins_with("npc:") and town.morality != null:
		var nr: Roster = town.morality.roster_for(user_id)
		return nr.get_hero(user_id) if nr else {}
	return town.roster.heroes.get(user_id, {})

func _name(user_id: String) -> String:
	return String(_hero(user_id).get("name", "Someone"))

func _feed(text: String, who: String) -> void:
	if town and town.has_method("chronicle_line"):
		town.chronicle_line(text, "town", [who])


# FX-25 followup: variant picker for shop_lines pool in lore_lines.json.
# Loaded once per session; falls back to the caller's hardcoded wording.
var _shop_lore_cache: Dictionary = {}
var _shop_lore_loaded := false
func _shop_line(key: String, tokens: Dictionary, fallback: String) -> String:
	if not _shop_lore_loaded:
		_shop_lore_loaded = true
		var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var sl: Variant = (parsed as Dictionary).get("shop_lines", {})
				if sl is Dictionary:
					for k in ["open", "close", "stock", "buy"]:
						var v: Variant = (sl as Dictionary).get(k, [])
						if v is Array and not (v as Array).is_empty():
							_shop_lore_cache[k] = v as Array
	var pool: Array = _shop_lore_cache.get(key, [])
	if pool.is_empty():
		return fallback
	var tmpl: String = String(pool[randi() % pool.size()])
	for tk in tokens:
		tmpl = tmpl.replace("{" + String(tk) + "}", String(tokens[tk]))
	return tmpl
