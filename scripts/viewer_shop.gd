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
	return "Bought %d %s for %dg (tax %dg)." % [qty, unit, total_cost, tax]

# ---------------------------------------------------------------- snapshot

func hero_snapshot(user_id: String) -> Dictionary:
	var s: Dictionary = _shops.get(user_id, {})
	var listings: Array[Dictionary] = []
	for l: Dictionary in s.get("listings", []):
		listings.append({"item": l["item"], "qty": int(l["qty"]), "ask": int(l["ask"])})
	return {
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
	return {"shops_open": open_count, "shops_listings": total_listings}

# ---------------------------------------------------------------- internal

func _ensure(user_id: String) -> Dictionary:
	if not _shops.has(user_id):
		_shops[user_id] = {"open": false, "listings": [], "last_open": 0.0,
			"last_stock": 0.0, "sales_total": 0, "gold_earned": 0}
	return _shops[user_id]

func _hero(user_id: String) -> Dictionary:
	if not town or not town.roster:
		return {}
	return town.roster.heroes.get(user_id, {})
