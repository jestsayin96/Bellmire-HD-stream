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
const DURATION := 1200.0          # Mr E 15 Dec: 20 min (was 5) - time to click Rally on the hub AND walk out to the arena
const STRIKE_CD := 1.8            # Mr E 16 Dec: a swing every 1.8 s (was one blow every 10 s, which read as heroes standing about)
const STRIKE_SCALE := STRIKE_CD / 10.0   # each swing is worth that much of the old blow: the same damage a second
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
var _slam_t := 4.0
var _walk_t := 3.0
var _aggro_t := 2.0              # the beast swings at a fighter every few seconds (look only: the sand is never lethal)
var _slam_n := 0
var _enraged := false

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
			if _strike(uid, p):
				p["cd"] = STRIKE_CD
	# a joined hero whose body was diverted (another errand, a muster, a fresh spawn) is sent out again
	_walk_t -= delta
	if _walk_t <= 0.0:
		_walk_t = 4.0
		var _ai := _arena_info()
		if not _ai.is_empty():
			var _idx := 0
			for _uid in participants:
				var _b = _body(_uid)
				if _b != null and String(_b.get("errand")) != "rally":
					var _ac: Vector3 = _ai["pos"]
					if Vector2(_b.global_position.x - _ac.x, _b.global_position.z - _ac.z).length() > float(_ai["r"]) - 1.0:
						_send_to_arena(_uid, _idx)
				_idx += 1
	# the beast fights back: it turns on a fighter standing on the sand, swings, and the blow lands as a flash and a stagger
	_aggro_t -= delta
	if _aggro_t <= 0.0 and is_instance_valid(boss_node):
		_aggro_t = randf_range(1.2, 2.0)
		var _ai2 := _arena_info()
		var _near: Array = []
		for _u2 in participants:
			var _b2 = _body(_u2)
			if _b2 != null and not _ai2.is_empty():
				var _c2: Vector3 = _ai2["pos"]
				if Vector2(_b2.global_position.x - _c2.x, _b2.global_position.z - _c2.z).length() <= float(_ai2["r"]) - 1.0:
					_near.append(_b2)
		if not _near.is_empty():
			var _vic: Node3D = _near[randi() % _near.size()]
			var _to: Vector3 = _vic.global_position - boss_node.global_position
			boss_node.rotation.y = atan2(_to.x, _to.z)
			boss_node.call("_play", "attack")
			Spells.fx(town, "ground_slam", _vic.global_position + Vector3(0, 0.1, 0), 0.7)
			Spells.fx(town, "energy_hit", _vic.global_position + Vector3(0, 1.1, 0), 0.9)
	# the beast stamps the sand now and then - a dust ring and a thump the whole valley can see
	_slam_t -= delta
	if _slam_t <= 0.0 and is_instance_valid(boss_node) and not participants.is_empty():
		_slam_t = randf_range(5.0, 9.0)
		var bp: Vector3 = boss_node.global_position
		Spells.fx(town, "ground_slam", bp + Vector3(0, 0.1, 0), 2.2 if boss_tier >= 2 else 1.6)
		_slam_n += 1
		var _ar := _arena_info()
		if _slam_n % 3 == 0:
			Spells.fx(town, "boulder", bp + Vector3(randf_range(-7.0, 7.0), 0.1, randf_range(-7.0, 7.0)), 1.4)
		if boss_tier >= 2 and _slam_n % 4 == 0 and not _ar.is_empty():
			var _ac: Vector3 = _ar["pos"]
			var _ca := randf() * TAU
			Spells.fx(town, "comet", _ac + Vector3(cos(_ca), 0.0, sin(_ca)) * randf_range(4.0, float(_ar["r"]) - 4.0), 1.6)
		if not _enraged and boss_hp_max > 0 and boss_hp * 10 < boss_hp_max * 3:
			_enraged = true
			Spells.fx(town, "black_hole", bp + Vector3(0, 1.6, 0), 1.3, 2.5)
		if boss_tier >= 2:
			Spells.fx(town, "stone_spikes", bp + Vector3(0, 0.1, 0), 1.4)
	# the beast is tethered to the arena: it never leaves the ring
	if is_instance_valid(boss_node):
		var a := _arena_info()
		if not a.is_empty():
			var ac: Vector3 = a["pos"]
			var off := Vector2(boss_node.position.x - ac.x, boss_node.position.z - ac.z)
			if off.length() > float(a["r"]) - 5.0:
				off = off.normalized() * (float(a["r"]) - 5.0)
				boss_node.position = Vector3(ac.x + off.x, boss_node.position.y, ac.z + off.y)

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
	for _u in participants:
		_release(String(_u))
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
	_enraged = false
	_slam_n = 0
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
	_say("%s waits in the arena beyond the north gate. Heroes who join walk out to fight it - there are %d minutes." % [boss_name, int(DURATION / 60.0)])
	_show_boss()

func _show_boss() -> void:
	_hide_boss(false)
	if town == null:
		return
	var a := _arena_info()
	var at: Vector3
	if a.is_empty():
		var mp = town.get("_market_pos")
		if typeof(mp) != TYPE_VECTOR3:
			return
		at = (mp as Vector3) + Vector3(0.0, 0.0, 9.0)
	else:
		at = a["pos"]
	var m := Monster.new()
	# audit: every rally beast stood as a skeleton tagged "marrow hewer". The catalogue's names are the dungeon
	# lords, so the lord's own body stands in the ring under its own name.
	var key := boss_name.to_snake_case().replace(" ", "_")
	var lord: bool = Bestiary.BOSS_DEFS.has(key)
	if lord:
		var b: Dictionary = (Bestiary.BOSS_DEFS[key] as Dictionary).duplicate()
		b["id"] = key
		m.def = Bestiary.boss_def(b)
	else:
		m.def = Bestiary.make("hewer")
	m.def["name"] = boss_name
	if not m.def.has("h"):
		m.free()
		return
	m.state = Monster.S.IDLE
	m.ground_fn = Callable(town, "height_at")
	m.max_hp = 9999.0
	m.hp = 9999.0
	at.y = float(town.call("height_at", at.x, at.z))
	m.position = at
	town.add_child(m)
	if not a.is_empty():
		var tw: Vector3 = a["toward"]
		m.rotation.y = atan2(tw.x, tw.z)
	m.scale = Vector3.ONE * (1.0 if lord else (3.2 if boss_tier >= 2 else 2.3))
	m.set_meta("rally_boss", true)
	boss_node = m
	Spells.fx(town, "implosion", at + Vector3(0, 2.0, 0), 2.0)
	Spells.fx(town, "lightning_strike", at, 2.0)

## the arena ring (valley.gd _arena): pos, r, toward, mouth - empty before the valley is built
func _arena_info() -> Dictionary:
	if town == null:
		return {}
	var v = town.get("valley")
	if v == null:
		return {}
	var a = v.get("arena")
	return a if a is Dictionary else {}

## the viewer's hero body in the world, or null (not in town / no body yet)
func _body(uid: String):
	if town == null:
		return null
	var hs = town.get("heroes")
	if hs is Dictionary and (hs as Dictionary).has(uid):
		var b = (hs as Dictionary)[uid]
		if is_instance_valid(b):
			return b
	return null

## a joined hero walks out to its own spot on the arena sand
func _send_to_arena(uid: String, idx: int) -> void:
	var a := _arena_info()
	var b = _body(uid)
	if b == null and town != null and town.has_method("_raise") and _roster() != null and _roster().is_alive(uid):
		town.call("_raise", uid)      # a hub press can arrive before the hero has any body in the world
		b = _body(uid)
	if a.is_empty() or b == null:
		print("[RALLY] cannot send ", uid, " to the arena: arena=", not a.is_empty(), " body=", b != null)
		return
	print("[RALLY] ", uid, " walks to the arena (slot ", idx, ")")
	var v = town.get("valley")
	var dest: Vector3 = v.call("arena_stand", idx)
	b.go(dest, "rally", func() -> void:
		if is_instance_valid(b) and is_instance_valid(boss_node):
			var to: Vector3 = boss_node.global_position - b.global_position
			b.rotation.y = atan2(to.x, to.z)
			b.errand = "rally"          # stay on the sand: arriving cleared the errand, and the delve queue took the hero back below
			b.stay = true)

## a fighter whose rally is over (won, lapsed, aborted, or stepped back) walks home to the square
func _release(uid: String) -> void:
	var b = _body(uid)
	if b == null or town == null:
		return
	var mp = town.get("_market_pos")
	if typeof(mp) != TYPE_VECTOR3:
		return
	var an := randf() * TAU
	b.go((mp as Vector3) + Vector3(cos(an), 0.0, sin(an)) * 6.0, "home")

func _hide_boss(felled: bool) -> void:
	if boss_node != null and is_instance_valid(boss_node):
		if felled and boss_node.has_method("die"):
			Spells.fx(town, "implosion", boss_node.global_position + Vector3(0, 2.0, 0), 2.5)
			Spells.fx(town, "orbital_strike", boss_node.global_position, 1.5)
			boss_node.call("die")
		else:
			boss_node.queue_free()
	boss_node = null

## what each calling swings with, in turn
const SWINGS := {
	"knight": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Stab"],
	"warden": ["1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop", "Block_Attack", "1H_Melee_Attack_Slice_Diagonal"],
	"duelist": ["1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Horizontal"],
	"monk": ["Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Kick", "Unarmed_Melee_Attack_Punch_A"],
	"sage": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"druid": ["Spellcast_Raise", "Spellcast_Shoot", "Spellcast_Shoot"],
	"warlock": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"bard": ["1H_Melee_Attack_Stab", "Spellcast_Raise", "1H_Melee_Attack_Slice_Diagonal"],
	"barbarian": ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "1H_Melee_Attack_Slice_Horizontal"],
	"rogue": ["1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Stab"],
	"ranger": ["2H_Ranged_Shoot", "2H_Ranged_Shoot", "2H_Ranged_Reload"],
	"mage": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"necromancer": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"cleric": ["Spellcast_Raise", "1H_Melee_Attack_Chop", "Spellcast_Shoot"],
	"paladin": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop", "Block_Attack"],
}

func _strike(uid: String, p: Dictionary) -> bool:
	if boss_hp <= 0:
		return false
	var hero := _hero(uid)
	if hero.is_empty():
		return false
	# the hero's body must be ON the arena sand to land a blow (one with no body in the world still counts)
	var b = _body(uid)
	var a := _arena_info()
	if b != null and not a.is_empty():
		var ac: Vector3 = a["pos"]
		var d := Vector2(b.global_position.x - ac.x, b.global_position.z - ac.z).length()
		if d > float(a["r"]) - 1.0:
			return false
		if is_instance_valid(boss_node):
			var to: Vector3 = boss_node.global_position - b.global_position
			b.rotation.y = atan2(to.x, to.z)
		var _cls := String(hero.get("class", ""))
		var _swings: Array = SWINGS.get(_cls, SWINGS["knight"])
		p["n"] = int(p.get("n", 0)) + 1
		Rig.play(b._anim, String(_swings[int(p["n"]) % _swings.size()]))
		var _chest: Vector3 = b.global_position + Vector3(0, 1.2, 0)
		if _cls == "knight" and randf() < 0.35:
			Spells.fx(town, "shield_block", _chest, 0.8)
		elif randf() < 0.18:
			Spells.fx(town, "parry_flash", _chest, 0.8)
		if _cls == "ranger" and randf() < 0.3:
			Spells.fx(town, "wind_aura", b.global_position, 0.7, 1.5)
	# damage = hero attack stat, clamped 1-50
	var atk := clampi(int(hero.get("attack", 5)), 1, 50)
	# variance ±20 %
	var dmg := maxi(1, int(round(float(atk) * randf_range(0.8, 1.2) * STRIKE_SCALE)))
	boss_hp -= dmg
	p["blows"] = p.get("blows", 0) + 1
	p["damage"] = p.get("damage", 0) + dmg
	if is_instance_valid(boss_node) and boss_node.has_method("_number"):
		boss_node.call("_number", float(dmg), false)
	if is_instance_valid(boss_node):
		var big := dmg >= 20
		Spells.fx(town, "critical_hit" if big else "energy_hit", boss_node.global_position + Vector3(randf_range(-0.8, 0.8), randf_range(1.2, 3.0), randf_range(-0.8, 0.8)), 1.3 if big else 1.0)
	if boss_hp <= 0:
		boss_hp = 0
		_end_rally("won")
	return true

func _end_rally(result: String) -> void:
	outcome = result
	active = false
	_spawn_timer = randf_range(SPAWN_MIN, SPAWN_MAX)
	_hide_boss(result == "won")
	for _u in participants:
		_release(String(_u))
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
	_send_to_arena(user_id, participants.size() - 1)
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
	_release(user_id)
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
		"rally_arena": _arena_snap(),
	}

func _arena_snap() -> Dictionary:
	var a := _arena_info()
	if a.is_empty():
		return {}
	var c: Vector3 = a["pos"]
	return {"x": snappedf(c.x, 0.1), "z": snappedf(c.z, 0.1), "r": a["r"]}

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
