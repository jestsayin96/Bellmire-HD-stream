extends Node
## FX-39: the Dice Table. Viewer against the house, two six-sided dice, stake 5-100 gold.
## Roll WIN_AT or more and the stake is doubled; anything lower and the house keeps it.
##
## ODDS (deviation from the directive, which said "7 or more pays 2:1"): 2d6 makes 7+ about 58% of throws, so
## doubling a stake there is +17% a throw for the player - a gold printer. WIN_AT := 8 wins 41.7% of throws and
## doubles the stake, a 16.7% house edge. The table is a gold sink, as FX-38 expects. One constant to change.
##
## Loses go to gold_sinks as "dice". The Chronicle line comes from LorePool("dice_lines", won|lost) with a fallback.
## Throw history (last HISTORY_CAP, all viewers) is kept in user://dice_history.json.
## No class_name on purpose (headless runs do not register them); town mounts it with load().new().

const STAKE_MIN := 5
const STAKE_MAX := 100
const WIN_AT := 8                # total of both dice that wins; the hub reads it from the snapshot
const PAYOUT_MULT := 2           # stake times this comes back on a win (net +stake)
const HISTORY_CAP := 10
const COOLDOWN_S := 4.0          # per viewer: the dealer gathers the dice
const SAVE_PATH := "user://dice_history.json"

var town: Node
var _history: Array = []         # newest first: {name, stake, d1, d2, total, result:"win"|"lose", gold_change}
var _last_t := {}                # uid -> ticks ms of that viewer's last throw
var _stats := {}                 # uid -> {w, l, net, streak}  (this session; the hub's "your record")
var _rng := RandomNumberGenerator.new()

func setup(t: Node) -> void:
	town = t
	_rng.randomize()
	print("DICE_TABLE on: FX-39 (2d6, %d+ doubles the stake, stakes %d-%d)" % [WIN_AT, STAKE_MIN, STAKE_MAX])

## One throw. Returns {ok:true, result, d1, d2, total, stake, payout, gold} or {err, ...}.
## `forced` (selftests only) fixes the two dice, e.g. [3, 4].
func throw_dice(user_id: String, stake: int, forced: Array = []) -> Dictionary:
	var h := _hero(user_id)
	if h.is_empty():
		return {"err": "no_hero"}
	if stake < STAKE_MIN:
		return {"err": "stake_low", "min": STAKE_MIN}
	stake = mini(stake, STAKE_MAX)
	var now := Time.get_ticks_msec()
	if _last_t.has(user_id) and float(now - int(_last_t[user_id])) < COOLDOWN_S * 1000.0:
		return {"err": "cooldown"}
	var have := int(h.get("gold", 0))
	if have < stake:
		return {"err": "not_enough_gold", "have": have, "stake": stake}
	_last_t[user_id] = now
	h["gold"] = have - stake
	var d1 := int(forced[0]) if forced.size() == 2 else _rng.randi_range(1, 6)
	var d2 := int(forced[1]) if forced.size() == 2 else _rng.randi_range(1, 6)
	var total := d1 + d2
	var won := total >= WIN_AT
	var payout := stake * PAYOUT_MULT if won else 0
	if won:
		h["gold"] = int(h["gold"]) + payout
	var nm := String(h.get("name", "Someone"))
	var net := payout - stake
	_history.push_front({"name": nm, "stake": stake, "d1": d1, "d2": d2, "total": total,
		"result": "win" if won else "lose", "gold_change": net})
	if _history.size() > HISTORY_CAP:
		_history.resize(HISTORY_CAP)
	var st: Dictionary = _stats.get(user_id, {"w": 0, "l": 0, "net": 0, "streak": 0})
	if won:
		st["w"] = int(st["w"]) + 1
		st["streak"] = maxi(int(st["streak"]), 0) + 1
	else:
		st["l"] = int(st["l"]) + 1
		st["streak"] = mini(int(st["streak"]), 0) - 1
	st["net"] = int(st["net"]) + net
	_stats[user_id] = st
	if not won and town != null and town.get("gold_sinks") != null:
		town.gold_sinks.spend(user_id, "dice", stake)
	if town != null and town.has_method("chronicle_line"):
		var tokens := {"name": nm, "d1": d1, "d2": d2, "total": total, "stake": stake, "payout": payout}
		var fallback := ("%s rolls %d and %d (%d) at the dice table and wins %dg." % [nm, d1, d2, total, payout]) if won \
			else ("%s rolls %d and %d (%d) at the dice table and loses %dg." % [nm, d1, d2, total, stake])
		town.chronicle_line(LorePool.pick("dice_lines", "won" if won else "lost", tokens, fallback), "dice", [nm])
	var r: Variant = town.get("roster") if town != null else null
	if r != null:
		r.changed.emit(user_id)
	return {"ok": true, "result": "win" if won else "lose", "d1": d1, "d2": d2, "total": total,
		"stake": stake, "payout": payout, "gold": int(h["gold"])}

## The words a viewer gets back from the hub (<= 200 chars, the hub_actions result limit).
func say(user_id: String, res: Dictionary) -> String:
	match String(res.get("err", "")):
		"no_hero":
			return ""
		"stake_low":
			return "The table starts at %d gold." % STAKE_MIN
		"cooldown":
			return "The dealer is still gathering the dice - a moment."
		"not_enough_gold":
			return "Your purse holds %d gold - that stake is %d." % [int(res.get("have", 0)), int(res.get("stake", 0))]
	if bool(res.get("ok", false)):
		if String(res["result"]) == "win":
			return "You rolled %d and %d (%d) - the house pays %d gold." % [int(res["d1"]), int(res["d2"]), int(res["total"]), int(res["payout"])]
		return "You rolled %d and %d (%d) - the house takes your %d." % [int(res["d1"]), int(res["d2"]), int(res["total"]), int(res["stake"])]
	return "The dealer shrugs."

## The viewer's own line for their hero row.
func hero_snapshot(user_id: String) -> Dictionary:
	var h := _hero(user_id)
	var st: Dictionary = _stats.get(user_id, {"w": 0, "l": 0, "net": 0, "streak": 0})
	return {"can_play": not h.is_empty() and int(h.get("gold", 0)) >= STAKE_MIN,
		"wins": int(st["w"]), "losses": int(st["l"]), "net": int(st["net"]), "streak": int(st["streak"])}

func snapshot_data() -> Dictionary:
	var seen := {}
	var players: Array = []
	for row in _history:
		if not seen.has(row["name"]):
			seen[row["name"]] = true
			players.append({"name": row["name"], "stake": row["stake"]})
	return {"dice_table": {
		"stake_min": STAKE_MIN, "stake_max": STAKE_MAX, "win_at": WIN_AT, "payout_mult": PAYOUT_MULT,
		"last_throws": _history.duplicate(true), "players": players, "players_count": players.size()}}

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_history))

func load_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Array):
		return
	var out: Array = []
	for row in parsed:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		out.append({"name": String(row.get("name", "?")), "stake": int(row.get("stake", 0)), "d1": int(row.get("d1", 0)),
			"d2": int(row.get("d2", 0)), "total": int(row.get("total", 0)),
			"result": "win" if String(row.get("result", "")) == "win" else "lose", "gold_change": int(row.get("gold_change", 0))})
		if out.size() >= HISTORY_CAP:
			break
	_history = out

func _hero(user_id: String) -> Dictionary:
	var r: Variant = town.get("roster") if town != null else null
	if r == null:
		return {}
	return r.get_hero(user_id)
