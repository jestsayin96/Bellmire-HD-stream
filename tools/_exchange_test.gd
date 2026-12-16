extends RefCounted
## Exchange self-test, run through the audit harness (tools/_audit.gd). Test ids 9200+, restore saves after.
var fails := 0
func ok(cond: bool, what: String) -> void:
	print("[PROBE] ", "PASS " if cond else "FAIL ", what)
	if not cond:
		fails += 1
func run(h) -> void:
	var t = h.town
	var x = t.exchange
	var r = t.roster
	x.listings = []
	for u in ["9200", "9201", "9202"]:
		t.chat_line(u, "Ex" + u, "!enlist knight")
	await h.wait(3.0)
	var a: Dictionary = r.get_hero("9200")
	var b: Dictionary = r.get_hero("9201")
	var c: Dictionary = r.get_hero("9202")
	for hh in [a, b, c]:
		hh["gold"] = 1000
		hh["bank"] = 0
		hh["kit_given"] = false
		hh["armour"] = 1
		hh["weapon"] = 1
		hh["forged"] = []
		hh["materials"] = {}
		hh["owned"] = []
		hh["forged_from"] = {}
	a["materials"] = {"iron_ore": 5}
	var res = x.list_item("9200", "iron_ore", 100, 3)
	ok(res.ok and int(a.materials.get("iron_ore", 0)) == 2 and x.listings.size() == 1, "list 3 of 5 ore: " + res.msg)
	var id := int(x.listings[0].id)
	ok(not x.buy("9200", id).ok, "seller cannot buy their own")
	b["gold"] = 10
	ok(not x.buy("9201", id).ok and x.listings.size() == 1, "buyer without gold refused")
	b["gold"] = 1000
	# the seller is offline: no body in the world
	if t.heroes.has("9200"):
		t.people.erase(t.heroes["9200"])
		t.heroes["9200"].queue_free()
		t.heroes.erase("9200")
	res = x.buy("9201", id)
	ok(res.ok and int(b.gold) == 900 and int(a.bank) == 90 and int(b.materials.get("iron_ore", 0)) == 3, "buy: buyer pays 100, offline seller banks 90 (tax 10): bank=%d" % int(a.bank))
	ok(not x.buy("9202", id).ok and int(c.gold) == 1000, "second buyer finds it gone and pays nothing")
	ok(int(a.gold) == 1000, "seller's purse untouched")
	# cancel
	res = x.list_item("9200", "iron_ore", 5, 2)
	id = int(x.listings[0].id)
	ok(not x.cancel("9201", id).ok, "another viewer cannot cancel it")
	ok(x.cancel("9200", id).ok and int(a.materials.get("iron_ore", 0)) == 2, "cancel returns the ore")
	# expiry
	x.list_item("9200", "iron_ore", 5, 2)
	ok(x.expire() == 0, "a fresh listing does not expire")
	ok(x.expire(Time.get_unix_time_from_system() + 8 * 86400) == 1 and int(a.materials.get("iron_ore", 0)) == 2, "after 8 days it comes home")
	# six at most
	a["materials"] = {"iron_ore": 20}
	for i in 6:
		x.list_item("9200", "iron_ore", 5, 1)
	ok(not x.list_item("9200", "iron_ore", 5, 1).ok and x.listings.size() == 6, "seventh listing refused")
	for l in x.listings.duplicate():
		x.cancel("9200", int(l.id))
	# gold and unknown things
	ok(not x.list_item("9200", "gold", 5).ok, "gold cannot be listed")
	a["kit_given"] = true
	a["potions"] = StarterKit.POTIONS
	ok(not x.list_item("9200", "potion", 5).ok, "starter-kit potions cannot be listed")
	# a crafted piece that raised the tier gives the rise back
	var rk := ""
	var out := ""
	for k in Economy.recipes():
		if String(k).begins_with("a_") and int(Economy.recipes()[k].get("tier", 1)) == 3:
			rk = k
			out = String(Economy.recipes()[k].get("output", k))
			break
	a["forged"] = [out]
	a["armour"] = 3
	a["forged_from"] = {"armour": 1}
	res = x.list_item("9200", out, 200)
	ok(res.ok and int(a.armour) == 1 and (a.forged as Array).is_empty(), "selling the crafted piece drops armour 3 -> 1: " + res.msg)
	id = int(x.listings[0].id)
	res = x.buy("9201", id)
	ok(res.ok and int(b.armour) == 3 and (b.forged as Array).has(out), "the buyer takes it up: armour %d" % int(b.armour))
	# chat and hub routes
	ok("Exchange" in t.chat_line("9202", "Ex9202", "!exchange"), "!exchange answers")
	var Desk = load("res://scripts/hub_actions.gd")
	var tr: Dictionary = Desk.translate("shop_stock", {"at": "exchange", "item": "iron ore", "price": 9})
	ok(String(tr.get("exchange", "")) == "list", "hub list translates")
	ok(String(Desk.translate("shop_buy", {"at": "exchange", "id": 3}).get("exchange", "")) == "buy", "hub buy translates")
	ok(String(Desk.translate("shop_buy", {"seller": "x", "slot": 0}).get("shop", "")) == "buy", "a stall buy is still a stall buy")
	ok(x.snapshot_data().has("exchange"), "snapshot carries the counter")
	x.save_all()
	var n: int = x.listings.size()
	x.load_all()
	ok(x.listings.size() == n, "saved and read back")
	# something on the counter for the picture
	a["materials"] = {"iron_ore": 9}
	a["owned"] = ["guild_cloak", "nightwatch_ring"]
	x.list_item("9200", "iron_ore", 12, 4)
	x.list_item("9200", "guild_cloak", 60)
	b["forged"] = [out]
	x.list_item("9201", out, 300)
	await h.wait(4.0)
	h.solo(true)
	t.daylight.override_hour = 12.0
	var sp: Vector3 = t.exchange_spot
	var dir: Vector3 = (t._market_pos - sp).normalized()
	h.look(sp, 7.5, rad_to_deg(atan2(dir.x, dir.z)) + 15.0, -20.0)
	await h.shot("b4_exchange", 1.5)
	print("[PROBE] FAILS ", fails)
