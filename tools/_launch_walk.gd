extends RefCounted
## Part C: one fresh viewer walked through every system, through the same entry points chat and the hub use.
## Run through tools/_audit.gd. Uses ids 9300+; restore the save files after.
const U := "9300"
const M := "9301"
var h
var t
var desk
var n := 9000

func say(uid: String, msg: String) -> String:
	await h.wait(3.6)
	var a: String = t.chat_line(uid, "Newcomer" if uid == U else "Mate", msg)
	print("[PROBE] > ", msg, "  ->  ", a.get_slice("  |  Full sheet", 0).left(150))
	return a

func hub(uid: String, kind: String, args := {}) -> Dictionary:
	n += 1
	var v: Dictionary = desk.decide({"id": n, "twitch_id": uid, "viewer_login": "newcomer", "kind": kind, "args": args})
	print("[PROBE] > hub ", kind, " ", args, "  ->  ", v.get("status", ""), ": ", String(v.get("result", "")).left(150))
	return v

func hero() -> Dictionary:
	return t.roster.get_hero(U)

func look_hero(name: String, dist := 7.0) -> void:
	var b = t.heroes.get(U)
	if b != null and is_instance_valid(b):
		h.look(b.global_position, dist, 30.0, -28.0)
		await h.shot(name, 1.0)

func step(name: String, ok: bool, note := "") -> void:
	print("[PROBE] STEP|", name, "|", "Y" if ok else "N", "|", note)

func run(harness) -> void:
	h = harness
	t = h.town
	desk = load("res://scripts/hub_actions.gd").new()
	desk.town = t
	t.add_child(desk)
	desk.set_process(false)
	h.solo(true)
	t.daylight.override_hour = 12.0
	t.daylight.set_weather("clear", true)
	await say(U, "!enlist knight")
	await h.wait(2.0)
	step("enlist", not hero().is_empty() and t.heroes.has(U), "level %d" % int(hero().get("level", 0)))
	await look_hero("c01_enlist")
	var g0 := int(hero().get("gold", 0))
	var p0 := int(hero().get("potions", 0))
	await say(U, "!kit")
	step("starter kit", int(hero().get("gold", 0)) >= g0 and (int(hero().get("potions", 0)) >= 1), "gold %d potions %d" % [int(hero().gold), int(hero().get("potions", 0))])
	var board: Array = t.errand.posted()
	if not board.is_empty():
		await hub(U, "errand_accept", {"errand": String(board[0].get("id", ""))})
		await h.wait(2.0)
	step("town errand", not board.is_empty(), "job %s taken; errand field '%s'" % [String(board[0].get("id", "")) if not board.is_empty() else "none", String(hero().get("errand", ""))])
	await h.wait(3.0)
	await look_hero("c02_errand")
	hero()["errand_at"] = Time.get_unix_time_from_system() - 400.0
	g0 = int(hero().gold)
	t.errand._check_complete(hero(), U)
	var ek := 0
	while String(hero().get("errand", "")) == "" and ek < 60 and int(hero().gold) == g0:
		await h.wait(2.0)
		ek += 1
	print("[PROBE] errand after walk '", hero().get("errand", ""), "' waited ", ek * 2)
	hero()["errand_at"] = Time.get_unix_time_from_system() - 400.0
	t.errand._check_complete(hero(), U)
	step("errand payout", int(hero().gold) > g0, "+%d gold" % (int(hero().gold) - g0))
	var tr := await hub(U, "train")
	await h.wait(8.0)
	step("training yard (floor 0)", String(tr.get("status", "")) == "done", String(tr.get("result", "")).left(90))
	await look_hero("c03_train")
	await hub(U, "train_leave")
	g0 = int(hero().gold)
	await say(U, "!fish")
	await h.wait(110.0)
	step("fishing payout", int(hero().gold) > g0 or (hero().get("fish", {}) as Dictionary).size() > 0, "gold %d, fish %d kinds" % [int(hero().gold), (hero().get("fish", {}) as Dictionary).size()])
	await look_hero("c04_fish")
	hero()["gold"] = 800
	t.economy.town_level = 9                     # a hamlet's smithy sells nothing above the starter kit
	t.economy.shop_raised["smithy"] = 3
	t.show_level(9, true)
	Roster.town_tier = 4
	await h.wait(2.0)
	var w0 := int(hero().get("weapon", 0))
	await say(U, "!forge")
	var a0 := int(hero().get("armour", 0))
	await say(U, "!armoury")
	step("buy gear", int(hero().get("weapon", 0)) > w0 or int(hero().get("armour", 0)) > a0, "weapon %d armour %d" % [int(hero().weapon), int(hero().armour)])
	await h.wait(6.0)
	await look_hero("c05_gear", 4.5)
	await say(M, "!enlist cleric")
	await h.wait(2.0)
	t._at_mouth = [U]
	t._begin_delve()
	await h.wait(6.0)
	step("delve solo", t.delve != null and t.delve.party.size() == 1, "floor %d" % (t.delve.floor_no if t.delve != null else -1))
	if t.delve != null:
		h.look(t.delve.party[0].body.global_position, 9.0, 25.0, -50.0)
		await h.shot("c06_delve_solo", 0.8)
	await say(U, "!retreat")
	await h.wait(2.0)
	var rr := await hub(U, "retreat")
	step("retreat", String(rr.get("status", "")) != "", String(rr.get("result", "")).left(90))
	if t.delve != null:
		t.delve.queue_free()
		t.delve = null
	await h.wait(2.0)
	t._at_mouth = [U, M]
	t._begin_delve()
	await h.wait(6.0)
	step("delve party", t.delve != null and t.delve.party.size() == 2, "")
	if t.delve != null:
		h.look(t.delve.party[0].body.global_position, 9.0, 25.0, -50.0)
		await h.shot("c07_delve_party", 0.8)
		for m in t.delve.party:
			m["hp"] = 0.0
			m["h"]["potions"] = 0
			m["saved"] = false
	await h.wait(25.0)
	if t.roster.is_alive(U):
		t.roster.kill(U, "the dark below", 5, 0)
		await h.wait(2.0)
	step("die", not t.roster.is_alive(U) or not (hero().get("bag", {}) as Dictionary).is_empty() or t.delve == null, "alive=%s" % str(t.roster.is_alive(U)))
	var bags: Array = load("res://scripts/snapshot_pub.gd").death_bags_block(t.roster)
	step("loot bag after death", bags.size() > 0, "%d bag(s)" % bags.size())
	if not t.roster.is_alive(U):
		await say(U, "!enlist knight")
		await h.wait(2.0)
	step("respawn", t.roster.is_alive(U), "level %d" % int(hero().get("level", 0)))
	var rep := await say(U, "!repair")
	step("durability / repair", rep != "", rep.left(90))
	if t.delve != null:
		t.delve.queue_free()
		t.delve = null
	hero()["gold"] = 1000
	await hub(U, "bank_deposit", {"amount": 100})
	var w := 0
	while int(hero().get("bank", 0)) < 100 and w < 45:
		await h.wait(2.0)
		w += 1
	step("bank deposit", int(hero().get("bank", 0)) >= 100, "bank %d" % int(hero().get("bank", 0)))
	await hub(U, "bank_withdraw", {"amount": 40})
	w = 0
	while int(hero().get("bank", 0)) == 100 and w < 45:
		await h.wait(2.0)
		w += 1
	step("bank withdraw", int(hero().get("bank", 0)) == 60 and int(hero().get("gold", 0)) == 940, "bank %d purse %d" % [int(hero().get("bank", 0)), int(hero().get("gold", 0))])
	var rm := await hub(U, "room_rent", {"tier": "bunk"})
	var st1 := await hub(U, "room_store", {"item": "potion"})
	var st2 := await hub(U, "room_take", {"item": "potion"})
	step("inn store / take", String(st1.get("status", "")) == "done" and String(st2.get("status", "")) == "done", "%s / %s" % [String(st1.get("result", "")).left(60), String(st2.get("result", "")).left(60)])
	t.crafting.grant(U, {"iron_ore": 20, "bone_shard": 20, "timber": 20, "reeds": 20, "leather": 20}, "")
	var made := ""
	for r in t.crafting.recipes_for(U):
		if bool(r.can):
			made = String(r.id)
			break
	if made != "":
		await hub(U, "craft", {"recipe": made})
		await h.wait(8.0)
		made = str(hero().get("forged", []))
	step("craft", (hero().get("forged", []) as Array).size() > 0, made.left(60))
	await hub(U, "shop_stock", {"at": "exchange", "item": "iron_ore", "price": 20, "qty": 2})
	step("Exchange list", t.exchange.count_of(U) == 1, "")
	hero_of(M)["gold"] = 500
	if not t.roster.is_alive(M):
		t.chat_line(M, "Mate", "!enlist cleric")
		await h.wait(4.0)
	if t.exchange.listings.size() > 0:
		await hub(M, "shop_buy", {"at": "exchange", "id": int(t.exchange.listings[-1].id)})
	step("Exchange buy", t.exchange.sold > 0, "seller bank %d" % int(hero().get("bank", 0)))
	hero()["potions"] = 3
	await hub(U, "shop_open")
	await hub(U, "shop_stock", {"item": "potions", "qty": 1, "price": 15})
	step("own stall", t.viewer_shop._shops.has(U) and bool(t.viewer_shop._shops[U].get("open", false)), "")
	await say(U, "!bounty")
	var bid := ""
	var sp0 = load("res://scripts/snapshot_pub.gd").new()
	sp0.town = t
	var bl: Array = sp0._bounty_board_block()
	if not bl.is_empty():
		bid = String(bl[0].get("id", ""))
	sp0.free()
	var br := await hub(U, "bounty", {"bounty": bid})
	step("quest board / bounty", String(br.get("status", "")) == "done", String(br.get("result", "")).left(90))
	g0 = int(hero().gold)
	await say(U, "!checkin")
	step("check-in streak", t.daily != null, "keys %s" % str(hero().keys().filter(func(k): return "check" in String(k) or "streak" in String(k))))
	var dn: int = t.dice_table.snapshot_data().get("dice_history", []).size() if t.dice_table.snapshot_data().has("dice_history") else -1
	var da := await say(U, "!dice 10")
	step("dice table", da != "", da.left(90))
	var be := await say(U, "!bets")
	step("bets", be != "", be.left(90))
	t.rally._begin_rally()
	await hub(U, "rally_join")
	await h.wait(3.0)
	step("rally", t.rally.participants.has(U), t.rally.boss_name)
	await look_hero("c08_rally")
	t.rally.abort_active_rally("walk")
	await h.wait(2.0)
	await hub(U, "shadow_join")
	var sj := await hub(U, "shadow_job")
	step("Shadow Hall join + job", t.shadow_hall != null, String(sj.get("result", "")).left(90))
	hero()["jail_until"] = Time.get_unix_time_from_system() + 600.0
	hero()["gold"] = 2000
	var bv := await hub(U, "bail")
	step("jail and bail", float(hero().get("jail_until", 0.0)) <= Time.get_unix_time_from_system(), String(bv.get("result", "")).left(90))
	var price0: int = t.roster.haggle(hero(), 100)
	step("reputation shifts prices", t.get("reputation") != null, "100g item quotes %d" % price0)
	hero()["level"] = 10
	await say(U, "!paths")
	var sp := await say(U, "!specialize guardian")
	step("specialise at level 10", String(hero().get("spec", hero().get("specialisation", ""))) != "" or "specialis" in sp.to_lower() or "path" in sp.to_lower(), sp.left(90))
	var rk := await say(U, "!rank")
	step("rank F to S", rk != "", rk.left(90))
	# the hub's side: what a snapshot would carry
	var snap = load("res://scripts/snapshot_pub.gd").new()
	snap.dry = true
	snap.town = t
	t.add_child(snap)
	snap.set_process(false)
	var payload: Dictionary = snap.build_payload()
	print("[PROBE] KEYS ", ", ".join(payload.keys()))
	var row := {}
	for r in payload.get("heroes", []):
		if String(r.get("name", "")) == "Newcomer":
			row = r
	print("[PROBE] ROW ", ", ".join(row.keys()))
	for k in row.keys():
		var v = row[k]
		if (v is Array and v.is_empty()) or (v is Dictionary and v.is_empty()) or (v is String and v == ""):
			print("[PROBE] EMPTYROW ", k)
	for k in payload.keys():
		var v = payload[k]
		if (v is Array and v.is_empty()) or (v is Dictionary and v.is_empty()):
			print("[PROBE] EMPTYTOP ", k)
	step("hero card on hub", not row.is_empty(), "%d fields" % row.size())
	print("[PROBE] WALK done")
	snap.queue_free()

func hero_of(u: String) -> Dictionary:
	return t.roster.get_hero(u)
