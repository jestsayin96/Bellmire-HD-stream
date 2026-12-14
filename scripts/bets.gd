extends Node
# bets.gd — System 31: Spectator Bets
# Viewers wager gold on outcomes (rallies, duels, events).
# Hub actions: bet_place, bet_check

const MIN_BET := 5
const MAX_BET := 500
const HOUSE_CUT := 0.05
const ROUND_TIMEOUT := 300.0
const COOLDOWN := 30.0

var town: Node
var active: Dictionary = {}
var round_id: int = 0
var last_end: float = 0.0
var history: Array[Dictionary] = []

# ── E2: bet_lines from data/lore_lines.json (C-361 content) ──
var _bl: Dictionary = {}
var _bl_tried := false

func setup(t: Node) -> void:
	town = t

# ── E2: lazy-load bet_lines from lore_lines.json ─────────
func _bl_ready() -> bool:
	if not _bl.is_empty():
		return true
	if _bl_tried:
		return false
	_bl_tried = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			var bl = (d as Dictionary).get("bet_lines")
			if bl is Dictionary:
				_bl = bl as Dictionary
	return not _bl.is_empty()

## E2: pick a random line from base + alt pools, replace tokens.
func _bl_pick(key: String, tokens: Dictionary = {}) -> String:
	if not _bl_ready():
		return ""
	var pool: Array = []
	var base = _bl.get(key)
	if base is Array:
		pool.append_array(base as Array)
	for suffix in ["_alt", "_alt2", "_alt3", "_alt4"]:
		var alt = _bl.get(key + suffix)
		if alt is Array:
			pool.append_array(alt as Array)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

## E2: pick a reply string from the replies dict.
func _bl_reply(key: String, tokens: Dictionary = {}) -> String:
	if not _bl_ready():
		return ""
	var pool: Array = []
	for suffix in ["", "_alt", "_alt2", "_alt3", "_alt4"]:
		var rd = _bl.get("replies" + suffix)
		if rd is Dictionary:
			var val = (rd as Dictionary).get(key, "")
			if val is String and String(val) != "":
				pool.append(val)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

func open_round(topic: String, options: Array) -> Dictionary:
	if active.size() > 0:
		return {"err": "round_active"}
	var now := Time.get_unix_time_from_system()
	if now - last_end < COOLDOWN:
		return {"err": "cooldown"}
	round_id += 1
	var pool := {}
	for opt in options:
		pool[opt] = 0
	active = {"id": round_id, "topic": topic, "options": options,
		"pool": pool, "bets": {}, "started": now}
	# E2: crier announcement
	var line := _bl_pick("open", {"topic": topic})
	if line != "":
		_say(line)
	print("[BETS-OPEN] round=%d topic=%s options=%s" % [round_id, topic, str(options)])
	return {"ok": true, "round_id": round_id}

func place_bet(user_id: String, option: String, amount: int) -> Dictionary:
	if active.size() == 0:
		return {"err": "no_round"}
	if not active["options"].has(option):
		return {"err": "bad_option"}
	if active["bets"].has(user_id):
		return {"err": "already_bet"}
	amount = clampi(amount, MIN_BET, MAX_BET)
	var h: Dictionary = _hero(user_id)
	if h.is_empty():
		return {"err": "no_hero"}
	if h.get("gold", 0) < amount:
		return {"err": "broke"}
	h["gold"] = h.get("gold", 0) - amount
	active["bets"][user_id] = {"option": option, "amount": amount}
	active["pool"][option] = active["pool"].get(option, 0) + amount
	return {"ok": true, "option": option, "amount": amount}

func resolve(winner: String) -> Dictionary:
	if active.size() == 0:
		return {"err": "no_round"}
	if not active["options"].has(winner):
		return {"err": "bad_winner"}
	var total: int = 0
	for opt in active["pool"]:
		total += active["pool"][opt]
	var house: int = int(total * HOUSE_CUT)
	var pot: int = total - house
	var w_pool: int = active["pool"].get(winner, 0)
	var payouts: Dictionary = {}
	if w_pool > 0:
		for uid in active["bets"]:
			var b: Dictionary = active["bets"][uid]
			if b["option"] == winner:
				var share: float = float(b["amount"]) / float(w_pool)
				var payout: int = int(share * pot)
				var h: Dictionary = _hero(uid)
				if not h.is_empty():
					h["gold"] = h.get("gold", 0) + payout
					payouts[uid] = payout
	var result := {"round_id": active["id"], "topic": active["topic"],
		"winner": winner, "total": total, "house": house,
		"payouts": payouts, "bet_count": active["bets"].size()}
	history.push_back(result)
	if history.size() > 10:
		history.pop_front()
	# E2: crier announcements for result
	var line := _bl_pick("result", {"option": winner, "total": str(total)})
	if line != "":
		_say(line)
	if house > 0:
		var hline := _bl_pick("house", {"gold": str(house)})
		if hline != "":
			_say(hline)
	if w_pool == 0:
		var nwline := _bl_pick("no_winner", {"option": winner})
		if nwline != "":
			_say(nwline)
	print("[BETS-RESULT] round=%d winner=%s total=%d house=%d bets=%d paid=%d" % [int(result["round_id"]), winner, total, house, int(result["bet_count"]), payouts.size()])
	active = {}
	last_end = Time.get_unix_time_from_system()
	return result

func check_bets(user_id: String) -> Dictionary:
	if active.size() == 0:
		return {"active": false, "history_count": history.size()}
	var my: Dictionary = active["bets"].get(user_id, {})
	return {"active": true, "round_id": active["id"], "topic": active["topic"],
		"options": active["options"], "pool": active["pool"].duplicate(),
		"bet_count": active["bets"].size(), "my_bet": my}

func hero_snapshot(user_id: String) -> Dictionary:
	var my: Dictionary = active["bets"].get(user_id, {}) if active.size() > 0 else {}
	var mine: Array = []
	if not my.is_empty():
		mine.append({"name": String(active.get("topic", "")), "pick": String(my.get("option", "")), "gold": int(my.get("amount", 0)), "amount": int(my.get("amount", 0))})
	return {"bet_active": not my.is_empty(),
		"bet_option": my.get("option", ""),
		"bet_amount": my.get("amount", 0),
		"bets": mine}

func snapshot_data() -> Dictionary:
	if active.size() == 0:
		return {"bet_round": false, "bets_open": [], "bets_settled": bets_settled()}
	return {"bet_round": true, "bets_open": bets_open(), "bets_settled": bets_settled(), "bet_topic": active.get("topic", ""),
		"bet_options": active.get("options", []),
		"bet_pool": active["pool"].duplicate(),
		"bet_count": active["bets"].size()}

func _process(_delta: float) -> void:
	if active.size() == 0:
		return
	var now := Time.get_unix_time_from_system()
	if now - active["started"] > ROUND_TIMEOUT:
		_timeout()

func _timeout() -> void:
	print("[BETS-TIMEOUT] round=%d stakes_refunded=%d bets=%d" % [int(active.get("id", 0)), _staked(), (active["bets"] as Dictionary).size()])
	# E2: crier announcement
	var line := _bl_pick("timeout")
	if line != "":
		_say(line)
	for uid in active["bets"]:
		var b: Dictionary = active["bets"][uid]
		var h: Dictionary = _hero(uid)
		if not h.is_empty():
			h["gold"] = h.get("gold", 0) + b["amount"]
	active = {}
	last_end = Time.get_unix_time_from_system()

func _staked() -> int:
	var n := 0
	for uid in active.get("bets", {}):
		n += int(active["bets"][uid]["amount"])
	return n

## the hub's Bets tab: the open book (one round at a time), with each option's live pool
func bets_open() -> Array:
	if active.size() == 0:
		return []
	var total := 0
	var opts: Array = []
	for o in active["options"]:
		var p := int(active["pool"].get(o, 0))
		total += p
		opts.append({"name": String(o), "pool": p})
	var left := maxi(0, int(ROUND_TIMEOUT - (Time.get_unix_time_from_system() - float(active["started"]))))
	return [{"id": int(active["id"]), "name": String(active["topic"]), "pool": total, "options": opts, "closes": "%d:%02d" % [left / 60, left % 60]}]

func bets_settled() -> Array:
	var out: Array = []
	for i in range(history.size() - 1, maxi(-1, history.size() - 6), -1):
		var r: Dictionary = history[i]
		out.append({"name": "%s - %s" % [String(r["topic"]), String(r["winner"])], "pool": int(r["total"])})
	return out

func _hero(user_id: String) -> Dictionary:
	if not town or not town.roster:
		return {}
	# FX-23: the town's own adventurers ("npc:N") live on Adventurers.npcs, not the viewers' roster
	if user_id.begins_with("npc:") and town.morality != null:
		var nr: Roster = town.morality.roster_for(user_id)
		return nr.get_hero(user_id) if nr else {}
	return town.roster.heroes.get(user_id, {})

func _say(line: String) -> void:
	if town and town.has_method("feed_line"):
		town.feed_line(line)
	print("BETS: " + line)
