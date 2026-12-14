extends Node
## S288: Shadow Hall extras — PvP duelling, confiscation, shadow jobs.
## Foundation: morality.gd (S276) provides membership, scores, jail.
## This node adds shadow-exclusive ACTIONS for members.

var town: Node
var _duel_cd: Dictionary = {}     # uid -> last_duel_msec
var _job_cd: Dictionary = {}      # uid -> last_job_msec
var _stats: Dictionary = {}       # uid -> {duel_wins, duel_losses, jobs_done, confiscations}

const DUEL_COOLDOWN := 300.0      # 5 min between duels
const DUEL_STAKE := 50            # gold risked per duel
const CONFISCATE_CHANCE := 0.35   # 35% base success
const CONFISCATE_GOLD_MAX := 40   # max gold stolen per confiscation
const CONFISCATE_JAIL := 1.5      # jail severity on failure
const JOB_COOLDOWN := 180.0       # 3 min between jobs
const JOB_PAY_MIN := 30
const JOB_PAY_MAX := 80
const JOB_SHIFT := -5             # morality cost per job
const JOB_NAMES := ["smuggling", "sabotage", "extortion", "forgery"]

var rng := RandomNumberGenerator.new()


func setup(t: Node) -> void:
	town = t
	rng.randomize()


# ---- helpers ----

func _ensure_stats(uid: String) -> Dictionary:
	if not _stats.has(uid):
		_stats[uid] = {"duel_wins": 0, "duel_losses": 0, "jobs_done": 0, "confiscations": 0}
	return _stats[uid]


func _hero(user_id: String) -> Dictionary:
	if not town or not town.roster:
		return {}
	if user_id.begins_with("npc:") and town.morality != null:      # FX-22: the town's own adventurers
		var nr: Roster = town.morality.roster_for(user_id)
		return nr.get_hero(user_id) if nr else {}
	return town.roster.get_hero(user_id)


func _resolve_uid(name_or_login: String) -> String:
	## Find a hero uid by display name (case-insensitive).
	if not town or not town.roster:
		return ""
	var search := name_or_login.to_lower().strip_edges()
	if search == "":
		return ""
	for uid in town.roster.heroes:
		var h: Dictionary = town.roster.heroes[uid]
		if String(h.get("name", "")).to_lower() == search:
			return uid
	return ""


func _now_sec() -> float:
	return Time.get_ticks_msec() / 1000.0


func _is_member(uid: String) -> bool:
	if not town or town.morality == null:
		return false
	return town.morality.is_shadow_member(uid)


func _is_jailed(uid: String) -> bool:
	if not town or town.morality == null:
		return false
	return town.morality.is_jailed(uid)


# ---- PvP duel ----

func duel(uid: String, target_name: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _is_member(uid):
		return "Only shadow hall members may issue duels."
	if _is_jailed(uid):
		return "%s is in jail and cannot duel." % String(h.get("name", "Someone"))
	# cooldown
	var now := _now_sec()
	if _duel_cd.has(uid) and (now - float(_duel_cd[uid])) < DUEL_COOLDOWN:
		var left := int(DUEL_COOLDOWN - (now - float(_duel_cd[uid])))
		return "You must wait %d seconds before another duel." % left
	# resolve target
	var target_uid := _resolve_uid(target_name)
	if target_uid == "":
		return "No hero named '%s' was found in town." % target_name
	if target_uid == uid:
		return "You cannot duel yourself."
	var th := _hero(target_uid)
	if th.is_empty():
		return "No hero named '%s' was found in town." % target_name
	if _is_jailed(target_uid):
		return "%s is in jail and cannot be challenged." % String(th.get("name", "Someone"))
	# both need enough gold
	var attacker_gold := int(h.get("gold", 0))
	var defender_gold := int(th.get("gold", 0))
	var stake := mini(DUEL_STAKE, mini(attacker_gold, defender_gold))
	if stake <= 0:
		return "Neither duelist has gold to wager."
	# dice combat: each rolls 1d20 + level modifier
	var a_level := int(h.get("level", 1))
	var d_level := int(th.get("level", 1))
	var a_roll := rng.randi_range(1, 20) + (a_level / 3)
	var d_roll := rng.randi_range(1, 20) + (d_level / 3)
	_duel_cd[uid] = now
	var a_name := String(h.get("name", "Attacker"))
	var d_name := String(th.get("name", "Defender"))
	var st := _ensure_stats(uid)
	var st2 := _ensure_stats(target_uid)
	if a_roll >= d_roll:
		# attacker wins
		h["gold"] = attacker_gold - stake + stake
		# Wait, attacker wins STAKE from defender
		h["gold"] = attacker_gold + stake
		th["gold"] = defender_gold - stake
		st["duel_wins"] = int(st["duel_wins"]) + 1
		st2["duel_losses"] = int(st2["duel_losses"]) + 1
		if town.morality != null:
			town.morality.shift(uid, -2, "duel_win")
		if town.reputation != null and int(st["duel_wins"]) == 1:
			town.reputation.shift(uid, "dark_guild", 5)   # FX-37: first duel win
		return "%s defeats %s in a shadow duel! (%d vs %d) Won %dg." % [a_name, d_name, a_roll, d_roll, stake]
	else:
		# defender wins
		h["gold"] = attacker_gold - stake
		th["gold"] = defender_gold + stake
		st["duel_losses"] = int(st["duel_losses"]) + 1
		st2["duel_wins"] = int(st2["duel_wins"]) + 1
		if town.morality != null:
			town.morality.shift(uid, -3, "duel_loss")
		return "%s is bested by %s! (%d vs %d) Lost %dg." % [a_name, d_name, a_roll, d_roll, stake]


# ---- confiscation (theft) ----

func confiscate(uid: String, target_name: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _is_member(uid):
		return "Only shadow hall members may confiscate."
	if _is_jailed(uid):
		return "%s is in jail." % String(h.get("name", "Someone"))
	var target_uid := _resolve_uid(target_name)
	if target_uid == "":
		return "No hero named '%s' was found in town." % target_name
	if target_uid == uid:
		return "You cannot steal from yourself."
	var th := _hero(target_uid)
	if th.is_empty():
		return "No hero named '%s' was found in town." % target_name
	var target_gold := int(th.get("gold", 0))
	if target_gold <= 0:
		return "%s has no gold to take." % String(th.get("name", "They"))
	var st := _ensure_stats(uid)
	var roll := rng.randf()
	var a_name := String(h.get("name", "Thief"))
	var t_name := String(th.get("name", "Victim"))
	if roll < CONFISCATE_CHANCE:
		# success
		var take := mini(CONFISCATE_GOLD_MAX, target_gold)
		take = rng.randi_range(1, take)
		th["gold"] = target_gold - take
		h["gold"] = int(h.get("gold", 0)) + take
		st["confiscations"] = int(st["confiscations"]) + 1
		if town.morality != null:
			town.morality.shift(uid, -4, "confiscate")
		if town.reputation != null:
			town.reputation.shift(uid, "dark_guild", 1)   # FX-37
		return "%s lifts %dg from %s's purse unnoticed." % [a_name, take, t_name]
	else:
		# caught — jailed
		if town.morality != null:
			town.morality.shift(uid, -6, "confiscate_caught")
			town.morality.jail(uid, CONFISCATE_JAIL)
		if town.reputation != null:
			town.reputation.shift(uid, "dark_guild", -1)   # FX-37: caught
			town.reputation.shift(uid, "bellmire", -1)
		return "%s is caught stealing from %s and thrown in jail!" % [a_name, t_name]


# ---- shadow jobs ----

func job(uid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _is_member(uid):
		return "Only shadow hall members may take shadow jobs."
	if _is_jailed(uid):
		return "%s is in jail and cannot work." % String(h.get("name", "Someone"))
	var now := _now_sec()
	if _job_cd.has(uid) and (now - float(_job_cd[uid])) < JOB_COOLDOWN:
		var left := int(JOB_COOLDOWN - (now - float(_job_cd[uid])))
		return "Wait %d seconds before the next shadow job." % left
	var pay := rng.randi_range(JOB_PAY_MIN, JOB_PAY_MAX)
	var job_type: String = JOB_NAMES[rng.randi_range(0, JOB_NAMES.size() - 1)]
	h["gold"] = int(h.get("gold", 0)) + pay
	_job_cd[uid] = now
	var st := _ensure_stats(uid)
	st["jobs_done"] = int(st["jobs_done"]) + 1
	if town.morality != null:
		town.morality.shift(uid, JOB_SHIFT, "shadow_job")
	print("[SHADOW-JOB] npc=%s job=%s pay=%d" % [uid, job_type, pay])
	town.chronicle_line(town.shadow_board._shadow_line("dark_hall_job", {"name": String(h.get("name", "Someone")), "job": job_type, "gold": str(pay)}, "%s runs a %s job for the Dark Guild and comes back with %dg." % [String(h.get("name", "Someone")), job_type, pay]), "town", [String(h.get("name", ""))])
	return "%s completes a %s job. Earned %dg." % [String(h.get("name", "Someone")), job_type, pay]


# ---- status ----

## FX-17: the Dark Guild fence. Goods raiders carried off when a raid expired are offered back to members at 125%
## of their base value; the hero pays gold, the town's stores and treasury get the goods back.
func buyback(uid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if not _is_member(uid):
		return "Only Shadow Hall members may deal with the fence."
	var eco = town.get("economy")
	if eco == null:
		return "The fence is closed."
	var st: Dictionary = eco.stolen
	var gold := int(st.get("gold", 0))
	var goods: Dictionary = st.get("goods", {})
	var value := float(gold)
	for k in goods:
		value += float(goods[k]) * float(eco.BASE_PRICE.get(k, 5.0))
	if value < 1.0:
		return "The fence has nothing of the town's goods."
	var cost := int(ceil(value * 1.25))
	if not town.roster.spend(h, cost):
		return "The fence wants %d gold for the town's stolen goods." % cost
	eco.treasury += gold
	for k in goods:
		eco.stock[k] = float(eco.stock.get(k, 0.0)) + float(goods[k])
	eco.stolen = {"gold": 0, "goods": {}}
	return "%s buys back the town's stolen goods from the fence for %d gold." % [String(h.get("name", "Someone")), cost]

func status(uid: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	var name := String(h.get("name", "Someone"))
	if not _is_member(uid):
		return "%s is not a shadow hall member." % name
	var st := _ensure_stats(uid)
	var parts := []
	parts.append("Duels won: %d" % int(st.get("duel_wins", 0)))
	parts.append("lost: %d" % int(st.get("duel_losses", 0)))
	parts.append("Jobs: %d" % int(st.get("jobs_done", 0)))
	parts.append("Thefts: %d" % int(st.get("confiscations", 0)))
	if _is_jailed(uid) and town.morality != null:
		var left := int(town.morality.jail_remaining(uid))
		parts.append("JAILED (%ds)" % left)
	return "%s — Shadow Hall: %s" % [name, ", ".join(parts)]


# ---- snapshot ----

func hero_snapshot(user_id: String) -> Dictionary:
	var st: Dictionary = _stats.get(user_id, {})
	return {
		"shadow_duel_wins": int(st.get("duel_wins", 0)),
		"shadow_duel_losses": int(st.get("duel_losses", 0)),
		"shadow_jobs_done": int(st.get("jobs_done", 0)),
		"shadow_confiscations": int(st.get("confiscations", 0)),
	}


func snapshot_data() -> Dictionary:
	var members := 0
	var guild: Array = []
	if town and town.morality and town.roster:
		var rosters: Array = [town.roster]
		if town.adventurers != null and town.adventurers.npcs != null:
			rosters.append(town.adventurers.npcs)
		for ro in rosters:
			for uid in ro.heroes:
				if not town.morality.is_shadow_member(uid):
					continue
				members += 1
				var h: Dictionary = ro.heroes[uid]
				var st: Dictionary = _stats.get(uid, {})
				var pts := int(h.get("shadow_rank_pts", 0))
				var row := {"name": String(h.get("name", "")), "town_band": String(uid).begins_with("npc:"),
					"rank": town.shadow_board.rank_title(pts), "morality": int(h.get("morality", 0)),
					"jailed": town.morality.is_jailed(uid), "contract": String(h.get("contract_active", "")),
					"contracts_done": int(h.get("contract_total", 0)), "jobs_done": int(st.get("jobs_done", 0))}
				guild.append(row)
	guild = guild.slice(0, 12)
	return {
		"shadow_hall_members": members,
		"shadow_duels_today": _duel_cd.size(),
		"shadow_guild": guild,
	}
