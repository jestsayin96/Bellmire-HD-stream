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

# ── boss bags (two-bag rotation) ──────────────────────────
var _lesser: Array = []
var _greater: Array = []
var _lesser_bag: Array = []
var _greater_bag: Array = []
var _spawn_timer := 0.0
var _first := true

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

func _begin_rally() -> void:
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
	_say("%s rises against the town. Rally to fight it!" % boss_name)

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
	match result:
		"won":
			_say("%s has fallen. The town holds." % boss_name)
			_distribute_rewards()
		"lapsed":
			_say("%s withdrew, unbroken. The rally is over." % boss_name)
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
	if not active:
		return "There is no rally to join."
	if participants.has(user_id):
		return "You are already in the rally."
	var hero := _hero(user_id)
	if hero.is_empty():
		return ""
	# check not dead
	if hero.get("dead", false):
		return "You cannot join while you are down."
	# check not in scar (delve)
	if hero.get("in_scar", false) or hero.get("delving", false):
		return "You cannot join while you are in the scar."
	participants[user_id] = {"blows": 0, "damage": 0, "cd": 0.0,
		"display": String(hero.get("name", ""))}
	return "You joined the rally against %s." % boss_name

func leave(user_id: String) -> String:
	if not active:
		return "There is no rally to leave."
	if not participants.has(user_id):
		return "You are not in the rally."
	participants.erase(user_id)
	return "You stepped back from the rally."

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
	if town and town.has_method("feed_line"):
		town.feed_line(line)
	print("RALLY: " + line)
