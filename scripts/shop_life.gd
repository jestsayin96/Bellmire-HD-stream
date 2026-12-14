extends Node
## FX-24 - the market square is not empty. Town adventurers ("npc:N") set up stalls selling potions and oil,
## pack up after 5-10 minutes, and shop at each other's (and at viewers') stalls. Every beat is a Chronicle
## line (written by ViewerShop itself). JESTS_SHOP_SPEED=N (verification only) speeds the timers N times.

var town: Node
var _speed := 1.0
var _open_t := 25.0
var _buy_t := 35.0
var _scan_t := 1.0
var _close_at: Dictionary = {}      # npc uid -> unix time to pack up

const MAX_NPC_STALLS := 3

func setup(t: Node) -> void:
	town = t
	var sp := OS.get_environment("JESTS_SHOP_SPEED")
	if sp != "":
		_speed = maxf(float(sp), 1.0)
	print("SHOP LIFE on: town adventurers run and visit market stalls (speed x%.1f)" % _speed)

func _vs() -> Node:
	return town.get_node("ViewerShop") if town and town.has_node("ViewerShop") else null

func _npcs() -> Roster:
	return town.adventurers.npcs if town and town.adventurers != null else null

func _process(delta: float) -> void:
	if not Adventurers.NPC_ADVENTURERS:      # FX-56: viewers are the only adventurers; nobody here to drift, wager or stall
		return
	var vs := _vs()
	if vs == null or _npcs() == null:
		return
	var d := delta * _speed
	_open_t -= d
	_buy_t -= d
	_scan_t -= delta
	if _open_t <= 0.0:
		_open_t = randf_range(90.0, 180.0)
		_open_stalls(vs)
	if _buy_t <= 0.0:
		_buy_t = randf_range(25.0, 45.0)
		_shop(vs)
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_pack_up(vs)

func _running(vs: Node) -> Array:
	var out: Array = []
	for uid in _close_at:
		if vs._shops.has(uid) and bool(vs._shops[uid].get("open", false)):
			out.append(uid)
	return out

## open 1-3 new stalls (never more than MAX_NPC_STALLS at once), each with one listing
func _open_stalls(vs: Node) -> void:
	var r := _npcs()
	var room := MAX_NPC_STALLS - _running(vs).size()
	if room <= 0:
		return
	var cands: Array = []
	for uid in r.heroes:
		var u := String(uid)
		if u.begins_with("npc:") and r.is_alive(u) and not _close_at.has(u):
			cands.append(u)
	cands.shuffle()
	for i in mini(randi_range(2, 3), mini(room, cands.size())):
		var uid: String = String(cands[i])
		var h: Dictionary = r.get_hero(uid)
		if String(vs.open_shop(uid)).begins_with("You open"):
			_close_at[uid] = Time.get_unix_time_from_system() + randf_range(300.0, 600.0) / _speed
			var item: String = ["potions", "oil"][randi() % 2]
			var qty := randi_range(1, 3)
			if int(h.get(item, 0)) < qty:
				h[item] = qty      # the band lays in wares for the stall; what a hero already carries is used first
			vs.stock_item(uid, item, qty, randi_range(15, 50))

## a pack-up call: the stall closes, unsold stock goes home
func _pack_up(vs: Node) -> void:
	var now := Time.get_unix_time_from_system()
	for uid in _close_at.keys():
		if now >= float(_close_at[uid]):
			if vs._shops.has(uid) and bool(vs._shops[uid].get("open", false)):
				vs.close_shop(uid)
				var nm := String(_npcs().get_hero(String(uid)).get("name", "Someone"))
				town.chronicle_line(town.viewer_shop._shop_line("close", {"name": nm}, "%s packs up their stall and heads home." % nm) if town and town.get("viewer_shop") != null else "%s packs up their stall and heads home." % nm, "town", [nm])
			_close_at.erase(uid)

## one idle adventurer (no stall of their own) with a 20% chance each tick browses and buys one thing
func _shop(vs: Node) -> void:
	var r := _npcs()
	var buyers: Array = []
	for uid in r.heroes:
		var u := String(uid)
		if u.begins_with("npc:") and r.is_alive(u) and not _close_at.has(u):
			buyers.append(u)
	if buyers.is_empty() or randf() >= 0.2 * minf(float(buyers.size()), 5.0):
		return
	var buyer: String = String(buyers[randi() % buyers.size()])
	var shops: Array = vs.browse(buyer)["shops"]
	if shops.is_empty():
		return
	var shop: Dictionary = shops[randi() % shops.size()]
	var items: Array = shop["items"]
	var it: Dictionary = items[randi() % items.size()]
	var h: Dictionary = r.get_hero(buyer)
	var cost := int(it["ask"])
	if int(h.get("gold", 0)) < cost:
		h["gold"] = cost      # pocket money from the tavern, as with the bets: the band is skint after kitting up
	vs.buy_item(buyer, String(shop["seller_id"]), int(it["slot"]), 1)
