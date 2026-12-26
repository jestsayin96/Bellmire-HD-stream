extends Node
## FIX-AUTONOMY (Dec 14): viewer heroes whose player has gone quiet live their own life.
## They BUY what they need, take jobs and bounties, delve alone and join their party's delve.
## They NEVER sell. Any chat activity from the viewer (h["last_seen_at"]) hands control straight back.
## Calls roster/unit methods directly so nothing is spammed into Twitch chat.

const IDLE_AFTER := 300.0       # seconds of silence before a hero acts on its own
const TICK := 20.0              # one hero acts per tick
const SPEND_FRAC := 0.5         # never spend more than half the purse in one purchase
const DELVE_CHANCE := 0.45

var town: Node
var _t := 30.0
var _cursor := 0

func setup(t: Node) -> void:
	town = t
	print("HERO AUTONOMY on: quiet viewer heroes buy, take jobs/bounties and delve (idle > %ds)" % int(IDLE_AFTER))

func _process(delta: float) -> void:
	if town == null or town.roster == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	var ids: Array = town.roster.heroes.keys()
	if ids.is_empty():
		return
	for _i in mini(ids.size(), 3):
		_cursor = (_cursor + 1) % ids.size()
		_act(String(ids[_cursor]))

func _idle(uid: String, h: Dictionary) -> bool:
	if uid.begins_with("npc:") or not uid.is_valid_int():
		return false
	var seen := float(h.get("last_seen_at", 0.0))
	return seen > 0.0 and Time.get_unix_time_from_system() - seen > IDLE_AFTER

func _act(uid: String) -> void:
	var r: Roster = town.roster
	var h: Dictionary = r.get_hero(uid)
	if uid == town.played_uid or h.is_empty() or not _idle(uid, h) or not r.is_alive(uid):
		return
	if town.rally != null and bool(town.rally.get("active")) and (town.rally.get("participants") as Dictionary).has(uid):
		return    # on the arena sand
	if town.chat != null and String(town.chat.away.get(uid, "")) != "":
		return    # busy already
	# 1) buy what they need (never sell)
	var gold := int(h.get("gold", 0))
	if int(h.get("potions", 0)) < 2 and gold >= 20:
		r.buy_potion(uid, 1)
	elif int(h.get("oil", 0)) < 2 and gold >= 20:
		r.buy_oil(uid, 1)
	# 2) a bounty and a job if free-handed
	if String(h.get("bounty_active", "")) == "" and town.has_node("Bounty"):
		var bk: Node = town.get_node("Bounty")
		var ids: Array = bk.board_ids()
		if not ids.is_empty():
			bk.accept(uid, String(ids[randi() % ids.size()]))
	if String(h.get("errand", "")) == "" and town.has_node("Errand"):
		var ek: Node = town.get_node("Errand")
		var posted: Array = ek.posted()
		if not posted.is_empty():
			var job: Dictionary = posted[randi() % posted.size()]
			ek.accept(uid, String(job.get("id", "")))
	# 3) delve: join the party's muster, or go alone
	if randf() < DELVE_CHANCE and town.has_method("solo_refusal") and String(town.call("solo_refusal", uid)) == "":
		# Mr E 15 Dec: "nobody parties up on their own, everybody goes diving by themselves". Quiet heroes now walk to
		# the muster (where the delve starts together) 85% of the time; only the odd loner goes down alone.
		if (r.party_of(uid) != "" or randf() < 0.85) and town.has_method("_on_delve"):
			town.call("_on_delve", uid)
		elif town.has_method("_on_solo"):
			town.call("_on_solo", uid)
