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

func setup(t: Node) -> void:
	town = t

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
	return {"bet_active": not my.is_empty(),
		"bet_option": my.get("option", ""),
		"bet_amount": my.get("amount", 0)}

func snapshot_data() -> Dictionary:
	if active.size() == 0:
		return {"bet_round": false}
	return {"bet_round": true, "bet_topic": active.get("topic", ""),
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
	for uid in active["bets"]:
		var b: Dictionary = active["bets"][uid]
		var h: Dictionary = _hero(uid)
		if not h.is_empty():
			h["gold"] = h.get("gold", 0) + b["amount"]
	active = {}
	last_end = Time.get_unix_time_from_system()

func _hero(user_id: String) -> Dictionary:
	if not town or not town.roster:
		return {}
	return town.roster.heros.get(user_id, {})
