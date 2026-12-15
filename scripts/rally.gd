extends Node
## rally.gd — System 23 foundation
## S284 — Community Boss Rally: a great beast appears and all enlisted viewers
##         can join the fight. Each participant's hero deals damage on a timer
##         based on their attack stat. When the boss falls, every participant
##         who struck a blow shares a gold reward. The boss catalogue lives in
##         data/bosses.json (lesser / greater bags, two-bag rotation so every
##         boss appears before any repeats).
##
##  Hub panel: paintRally() reads rally_active, rally_boss, rally_hp,
##  rally_hp_max, rally_time, rally_participants, rally_top from snapshot.
##  Hub text: lore_lines.json -> hub_rally_text (C-346).
##  Hub actions: "rally_join", "rally_leave" KINDS in hub_actions.gd.

var town: Node

# ── constants ──────────────────────────────────────────────
const SPAWN_MIN := 900.0          # 15 min between rallies
const SPAWN_MAX := 1500.0         # 25 min
const DURATION := 300.0           # 5 min to kill the boss
const STRIKE_CD := 10.0           # one blow every 10 s per hero
const REWARD_BASE := 20           # gold per participant (scales with tier)
const REWARD_TOP := 10            # bonus for top 3 contributors
const LESSER_CHANCE := 0.65       # 65 % lesser, 35 % greater

# ── state ──────────────────────────────────────────────────
var active := false               # is a rally running right now?
var boss_name := ""
var boss_hp := 0
var boss_hp_max := 0
var boss_attack := 0
var boss_tier := 1                # 1 = lesser, 2 = greater
var time_left := 0.0
var participants: Dictionary = {} # user_id -> {blows, last_strike, display}
var outcome := ""                 # "", "won", "lost", "lapsed"
var boss_node: Node3D = null      # Mr E 15 Dec: the beast is SEEN - a big figure in the market square

# ── boss bags (two-bag rotation) ──────────────────────────
var _lesser: Array = []
var _greater: Array = []
var _lesser_bag: Array = []
var _greater_bag: Array = []
var _spawn_timer := 0.0
var _first := true

# ── E2: rally_lines from data/lore_lines.json (C-360 content) ──
var _rl: Dictionary = {}
var _rl_tried := false

func setup(t: Node) -> void:
	town = t
	_load_bosses()
	_spawn_timer = 60.0  # first rally 60 s after the town is up
	print("RALLY on: System 23 (community boss rally) — %d lesser, %d greater in catalogue" % [_lesser.size(), _greater.size()])

func _load_bosses() -> void:
	var f := FileAccess.open("res://data/bosses.json", FileAccess.READ)
	if f == null:
		push_warning("RALLY: bosses.json not found")
		return
	var j = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(j) != TYPE_DICTIONARY:
		push_warning("RALLY: bosses.json is not a dictionary")
		return
	_lesser = j.get("lesser", [])
	_greater = j.get("greater", [])

# ── E2: lazy-load rally_lines from lore_lines.json ────────
func _rl_ready() -> bool:
	if not _rl.is_empty():
		return true
	if _rl_tried:
		return false
	_rl_tried = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			var rl = (d as Dictionary).get("rally_lines")
			if rl is Dictionary:
				_rl = rl as Dictionary
	return not _rl.is_empty()

## E2: pick a random line from base + alt pools, replace tokens.
## Returns "" if pool is empty or lines not loaded (caller keeps fallback).
func _rl_pick(key: String, tokens: Dictionary = {}) -> String:
	if not _rl_ready():
		return ""
	var pool: Array = []
	var base = _rl.get(key)
	if base is Array:
		pool.append_array(base as Array)
	for suffix in ["_alt", "_alt2", "_alt3", "_alt4"]:
		var alt = _rl.get(key + suffix)
		if alt is Array:
			pool.append_array(alt as Array)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

## E2: pick a call line (call is a dict with "1"/"2" keys by boss tier).
func _rl_call(tier: int, tokens: Dictionary = {}) -> String:
	if not _rl_ready():
		return ""
	var pool: Array = []
	var t := str(tier)
	for suffix in ["", "_alt", "_alt2", "_alt3", "_alt4"]:
		var cd = _rl.get("call" + suffix)
		if cd is Dictionary:
			var arr = (cd as Dictionary).get(t)
			if arr is Array:
				pool.append_array(arr as Array)
	if pool.is_empty():
		return ""
	var line: String = String(pool.pick_random())
	for k in tokens:
		line = line.replace("{%s}" % k, String(tokens[k]))
	return line

## E2: pick a reply string from replies + replies_alt dicts.
func _rl_reply(key: String, tokens: Dictionary = {}) -> String:
	if not _rl_ready():
		return ""
	var pool: Array = []
	for suffix in ["", "_alt", "_alt2", "_alt3", "_alt4"]:
		var rd = _rl.get("replies" + suffix)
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

# ── bag draw (each boss appears before any repeats) ───────
func _draw_boss() -> Dictionary:
	var is_lesser := randf() < LESSER_CHANCE
	if is_lesser:
		if _lesser_bag.is_empty():
			_lesser_bag = _lesser.duplicate()
			_lesser_bag.shuffle()
		return _lesser_bag.pop_back()
	else:
		if _greater_bag.is_empty():
			_greater_bag = _greater.duplicate()
			_greater_bag.shuffle()
		return _greater_bag.pop_back()

# ── process ───────────────────────────────────────────────
func _process(delta: float) -> void:
	if not active:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_begin_rally()
		return
	# ── tick the rally ──
	time_left -= delta
	if time_left <= 0.0:
		if boss_hp > 0:
			_end_rally("lapsed")
		return
	# ── auto-strike for every participant ──
	for uid in participants:
		var p: Dictionary = participants[uid]
		p["cd"] = p.get("cd", 0.0) - delta
		if p["cd"] <= 0.0:
			_strike(uid, p)
			p["cd"] = STRIKE_CD

## SV-205-H: abort any in-progress rally when a bits_summon raid takes over.
## Live verify saw a rally boss (Grubmother) that spawned BEFORE a Jestiny
## cheer stay alive through the whole Jestiny raid; SV-203-B only blocks NEW
## _begin_rally calls, not one already running. This drops the current boss,
## clears participants, resets the timer, and announces.
func abort_active_rally(reason: String) -> void:
	if not active:
		return
	print("RALLY: aborted mid-fight - ", reason)
	if town != null and "feed" in town:
		(town.get("feed") as Array).append("The Host arrives. The hunt for %s is called off." % boss_name)
	active = false
	_hide_boss(false)
	boss_hp = 0
	participants.clear()
	outcome = "aborted"
	_spawn_timer = randf_range(SPAWN_MIN, SPAWN_MAX)
	boss_name = ""

func _begin_rally() -> void:
	# SV-203-B / SV-205-G: block new rallies while a bits_summon raid is live.
	# SV-205-H covers the opposite case - a rally already running when the raid
	# fires - via abort_active_rally() called from raids.gd.
	if town != null:
		var raids_node = town.get("raids")
		if raids_node != null and raids_node.has_method("is_bits_summon_live") \
				and bool(raids_node.call("is_bits_summon_live")):
			_spawn_timer = SPAWN_MIN           # +15 min; try again after the raid
			return
	var b := _draw_boss()
	if b.is_empty():
		_spawn_timer = 60.0
		return
	boss_name = String(b.get("name", "Unknown Beast"))
	boss_hp_max = int(b.get("hp", 150))
	boss_hp = boss_hp_max
	boss_attack = int(b.get("attack", 15))
	boss_tier = 2 if boss_hp_max >= 200 else 1
	time_left = DURATION
	participants.clear()
	outcome = ""
	active = true
	var line := _rl_call(boss_tier, {"name": boss_name})
	if line == "":
		line = "%s rises against the town. Rally to fight it!" % boss_name
	_say(line)
	_show_boss()

func _show_boss() -> void:
	_hide_boss(false)
	if town == null:
		return
	var mp = town.get("_market_pos")
	if typeof(mp) != TYPE_VECTOR3:
		return
	var m := Monster.new()
	m.def = Bestiary.make("hewer")
	if m.def.is_empty():
		m.free()
		return
	m.state = Monster.S.IDLE
	m.ground_fn = Callable(town, "height_at")
	m.max_hp = 9999.0
	m.hp = 9999.0
	var at: Vector3 = (mp as Vector3) + Vector3(0.0, 0.0, 9.0)
	at.y = float(town.call("height_at", at.x, at.z))
	m.position = at
	town.add_child(m)
	m.scale = Vector3.ONE * (3.2 if boss_tier >= 2 else 2.3)
	m.set_meta("rally_boss", true)
	boss_node = m

func _hide_boss(felled: bool) -> void:
	if boss_node != null and is_instance_valid(boss_node):
		if felled and boss_node.has_method("die"):
			boss_node.call("die")
		else:
			boss_node.queue_free()
	boss_node = null

func _strike(uid: String, p: Dictionary) -> void:
	if boss_hp <= 0:
		return
	var hero := _hero(uid)
	if hero.is_empty():
		return
	# damage = hero attack stat, clamped 1-50
	var atk := clampi(int(hero.get("attack", 5)), 1, 50)
	# variance ±20 %
	var dmg := int(atk * randf_range(0.8, 1.2))
	if dmg < 1:
		dmg = 1
	boss_hp -= dmg
	p["blows"] = p.get("blows", 0) + 1
	p["damage"] = p.get("damage", 0) + dmg
	if boss_hp <= 0:
		boss_hp = 0
		_end_rally("won")

func _end_rally(result: String) -> void:
	outcome = result
	active = false
	_spawn_timer = randf_range(SPAWN_MIN, SPAWN_MAX)
	_hide_boss(result == "won")
	match result:
		"won":
			var line := _rl_pick("fallen", {"name": boss_name})
			if line == "":
				line = "%s has fallen. The town holds." % boss_name
			_say(line)
			_distribute_rewards()
			if town and town.morality != null:   # FX-6 G: standing against the boss is the light side
				for _mu in participants:
					town.morality.shift(String(_mu), 2, "rally_boss_down")
		"lapsed":
			var line := _rl_pick("lapsed", {"name": boss_name})
			if line == "":
				line = "%s withdrew, unbroken. The rally is over." % boss_name
			_say(line)
	# track rally_total on each participant
	var r := _roster()
	if r:
		for uid in participants:
			var hero := r.get_hero(uid)
			if not hero.is_empty():
				hero["rally_total"] = hero.get("rally_total", 0) + 1

func _distribute_rewards() -> void:
	var r := _roster()
	if r == null:
		return
	# sort participants by damage dealt
	var sorted_uids: Array = participants.keys()
	sorted_uids.sort_custom(func(a, b): return participants[a].get("damage", 0) > participants[b].get("damage", 0))
	for i in sorted_uids.size():
		var uid: String = sorted_uids[i]
		var hero := r.get_hero(uid)
		if hero.is_empty():
			continue
		var gold := REWARD_BASE * boss_tier
		# top 3 bonus
		if i < 3:
			gold += REWARD_TOP * (3 - i) * boss_tier
		hero["gold"] = hero.get("gold", 0) + gold
		hero["rally_gold"] = hero.get("rally_gold", 0) + gold

# ── hub actions: join / leave ─────────────────────────────
func join(user_id: String) -> String:
	var _jh: Dictionary = town.roster.get_hero(user_id) if (town and town.roster) else {}
	if float(_jh.get("jail_until", 0.0)) > Time.get_unix_time_from_system():
		return "%s is in jail and cannot join the rally." % String(_jh.get("name", "Someone"))
	if not active:
		var line := _rl_reply("err_none_join")
		return line if line != "" else "There is no rally to join."
	if participants.has(user_id):
		var line := _rl_reply("err_already")
		return line if line != "" else "You are already in the rally."
	var hero := _hero(user_id)
	if hero.is_empty():
		return ""
	# check not dead
	if hero.get("dead", false):
		var line := _rl_reply("err_dead")
		return line if line != "" else "You cannot join while you are down."
	# check not in scar (delve)
	if hero.get("in_scar", false) or hero.get("delving", false):
		var line := _rl_reply("err_scar")
		return line if line != "" else "You cannot join while you are in the scar."
	participants[user_id] = {"blows": 0, "damage": 0, "cd": 0.0,
		"display": String(hero.get("name", ""))}
	var line := _rl_reply("join_ok", {"name": boss_name})
	return line if line != "" else "You joined the rally against %s." % boss_name

func leave(user_id: String) -> String:
	if not active:
		var line := _rl_reply("err_none_leave")
		return line if line != "" else "There is no rally to leave."
	if not participants.has(user_id):
		var line := _rl_reply("err_not_in")
		return line if line != "" else "You are not in the rally."
	participants.erase(user_id)
	var line := _rl_reply("leave_ok")
	return line if line != "" else "You stepped back from the rally."

# ── snapshot data for the hub ─────────────────────────────
func snapshot_data() -> Dictionary:
	if not active:
		return {"rally_active": false}
	# top contributors
	var top: Array[Dictionary] = []
	var sorted_uids: Array = participants.keys()
	sorted_uids.sort_custom(func(a, b): return participants[a].get("damage", 0) > participants[b].get("damage", 0))
	for i in mini(sorted_uids.size(), 5):
		var uid: String = sorted_uids[i]
		var p: Dictionary = participants[uid]
		top.append({"name": String(p.get("display", "")).substr(0, 25), "blows": p.get("blows", 0)})
	return {
		"rally_active": true,
		"rally_boss": boss_name.substr(0, 40),
		"rally_hp": boss_hp,
		"rally_hp_max": boss_hp_max,
		"rally_time": int(time_left),
		"rally_participants": participants.size(),
		"rally_top": top,
	}

## Per-hero snapshot fields (called per hero row in snapshot_pub.gd).
func hero_snapshot(user_id: String) -> Dictionary:
	var d: Dictionary = {"rally_total": 0, "rally_in": false, "rally_blows": 0}
	var hero := _hero(user_id)
	if not hero.is_empty():
		d["rally_total"] = hero.get("rally_total", 0)
	if participants.has(user_id):
		d["rally_in"] = true
		d["rally_blows"] = participants[user_id].get("blows", 0)
	return d

# ── helpers ───────────────────────────────────────────────
func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

func _say(line: String) -> void:
	# FX-25 followup: route through chronicle_line so rally events ring the
	# Chronicle chime, get the kind tag, and log as "FEED" for headless grep.
	# Falls back to feed_line if chronicle_line is missing.
	if town and town.has_method("chronicle_line"):
		town.chronicle_line(line, "rally")
	elif town and town.has_method("feed_line"):
		town.feed_line(line)
	print("RALLY: " + line)
