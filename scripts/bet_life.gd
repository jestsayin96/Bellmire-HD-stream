extends Node
## FX-23 - the betting parlour is not empty. When a round opens, 2-4 town adventurers ("npc:N") put a few
## coins on it, staggered, so the pot has stakes in it and the Chronicle has something to say.
## NPCs never open rounds; they only wager on live ones. JESTS_BET_SPEED=N (verification only) speeds the
## stagger N times; default 1.

var town: Node
var _speed := 1.0
var _seen_round := 0
var _due: Array = []         # unix times of the NPC wagers still to place this round
var _placed: Array = []      # uids that have bet this round
var _scan_t := 1.0

func setup(t: Node) -> void:
	town = t
	var sp := OS.get_environment("JESTS_BET_SPEED")
	if sp != "":
		_speed = maxf(float(sp), 1.0)
	print("BET LIFE on: town adventurers wager on live rounds (speed x%.1f)" % _speed)

func _process(delta: float) -> void:
	if not Adventurers.NPC_ADVENTURERS:      # FX-56: viewers are the only adventurers; nobody here to drift, wager or stall
		return
	if town == null or not town.has_node("Bets"):
		return
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 1.0
	var bt: Node = town.get_node("Bets")
	if bt.active.size() == 0:
		_seen_round = 0
		_due.clear()
		return
	var rid := int(bt.active["id"])
	var now := Time.get_unix_time_from_system()
	if rid != _seen_round:
		_seen_round = rid
		_placed.clear()
		_due.clear()
		var at := now + randf_range(8.0, 15.0) / _speed
		for i in randi_range(2, 4):
			_due.append(at)
			at += randf_range(15.0, 45.0) / _speed
	while not _due.is_empty() and now >= float(_due[0]):
		_due.pop_front()
		_wager(bt)

func _wager(bt: Node) -> void:
	var r: Roster = town.adventurers.npcs if town.adventurers != null else null
	if r == null:
		return
	var pool: Array = []
	for uid in r.heroes:
		var u := String(uid)
		if u.begins_with("npc:") and r.is_alive(u) and not _placed.has(u) and not bt.active["bets"].has(u):
			pool.append(u)
	if pool.is_empty():
		return
	var uid: String = String(pool[randi() % pool.size()])
	var opts: Array = bt.active["options"]
	var opt: String = String(opts[randi() % opts.size()])
	var amt := clampi(randi_range(15, 60), bt.MIN_BET, bt.MAX_BET)
	var gold := int(r.get_hero(uid).get("gold", 0))
	if gold < amt:
		# the band spends its purse on kit (Roster.kit_up_after_delve), so most are skint: the tavern stands
		# them the stake, the way it would on a slow night. Winnings and losses then run through the same purse.
		(r.get_hero(uid) as Dictionary)["gold"] = gold + (amt - gold)
	var res: Dictionary = bt.place_bet(uid, opt, amt)
	if res.has("ok"):
		_placed.append(uid)
		var nm := String(r.get_hero(uid).get("name", ""))
		print("[BET-NPC] uid=%s name=%s option=%s amount=%dg round=%d" % [uid, nm, opt, amt, int(bt.active["id"])])
		# FX-40 wire: route through LorePool for variant Chronicle lines
		var _line := LorePool.pick("bet_lines", "npc_placed",
			{"name": nm, "amount": amt, "option": opt},
			"%s puts %dg on \"%s\"." % [nm, amt, opt])
		town.chronicle_line(_line, "town", [nm])
