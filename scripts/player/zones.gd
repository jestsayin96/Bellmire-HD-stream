extends Node
## The fields outside the walls: two camps harder than the training ground south of town, and a field lord that
## comes on a clock. A camp's creatures exist only while you are near it, so it costs nothing from the town.

const Store := preload("res://scripts/player/store.gd")
## key -> name, middle, level it is meant for, how much tougher, how much better it pays, who lives there
const CAMPS := {
	"south": {"name": "South Meadow", "at": Vector2(0, 112), "level": 1},
	"west": {"name": "West Fields", "at": Vector2(-212, 24), "level": 4, "hard": 1.35, "worth": 2.0,
		"kinds": ["spider", "frog", "wasp", "puglin", "spider"]},
	"east": {"name": "East Reach", "at": Vector2(212, 12), "level": 8, "hard": 1.8, "worth": 3.5,
		"kinds": ["orc", "wraith", "q_yeti", "fiend"]},
}
const OFFSETS := [Vector2(-9, -7), Vector2(8, -5), Vector2(0, 8), Vector2(-12, 9), Vector2(13, 10)]
const LORDS := {"south": ["Old Gnasher", "rat"], "west": ["The Mire Mother", "spider"], "east": ["Grinhollow the Brute", "orc"]}
const WAKE := 90.0             # m: a camp fills when you come this near
const SLEEP := 135.0
const RESPAWN := 45.0

var arena: Node
var player: Node3D
var town: Node3D
var live := {}                 # camp key -> {slot -> Monster}
var fallen := {}               # "key:slot" -> seconds until it is back
var kills := {"south": 0, "west": 0, "east": 0, "lord": 0}
var lord: Monster
var lord_camp := ""
var lord_in := 240.0           # s until the next one
var every := 480.0
var _lord_left := 0.0
var _inside := ""

func setup(a: Node) -> void:
	arena = a
	player = a.player
	town = a.town

func on() -> bool:
	return bool(Store.opt["camps"]) and (arena.coop == null or arena.coop.mode != "join") \
		and (arena.below == null or not arena.below.active())

## which camp suits this hero
func camp_for(level: int) -> String:
	return "east" if level >= 8 else ("west" if level >= 4 else "south")

func _physics_process(delta: float) -> void:
	if arena == null or arena.me.is_empty() or player.body == null or not is_instance_valid(player.body) or not on():
		return
	var here := Vector2(player.body.global_position.x, player.body.global_position.z)
	for k in fallen.keys():
		fallen[k] -= delta
		if fallen[k] <= 0.0:
			fallen.erase(k)
	for key: String in CAMPS:
		var c: Dictionary = CAMPS[key]
		if not c.has("kinds"):
			continue
		var d := here.distance_to(c["at"])
		if d < WAKE:
			_fill(key)
		elif d > SLEEP and live.has(key):
			_empty(key)
		var inside := d < 40.0
		if inside and _inside != key:
			_inside = key
			arena.say("%s: for level %d and up" % [c["name"], c["level"]])
		elif not inside and _inside == key and d > 55.0:
			_inside = ""
	_lord_tick(delta, here)

func _fill(key: String) -> void:
	var c: Dictionary = CAMPS[key]
	if not live.has(key):
		live[key] = {}
	var kinds: Array = c["kinds"]
	for i in kinds.size():
		if (live[key].has(i) and is_instance_valid(live[key][i])) or fallen.has("%s:%d" % [key, i]):
			continue
		var m: Monster = arena._spawn(String(kinds[i]), c["at"] + OFFSETS[i])
		if m != null:
			m.set_meta("level", int(c["level"]))
			m.set_meta("elite", float(c.get("hard", 1.0)) > 1.0)
		if m == null:
			return
		_toughen(m, float(c["hard"]), float(c["worth"]))
		m.set_meta("camp", key)
		m.set_meta("slot", i)
		live[key][i] = m
		return                 # one a tick: no hitch on arrival

func _toughen(m: Monster, hard: float, worth: float) -> void:
	_set_health(m, float(m.def["boss_hp"]) * hard)
	m.set_meta("atk", float(m.get_meta("atk")) * hard)
	m.set_meta("worth", worth)

## Monster reads def["boss_hp"] when it finishes loading, which can be later than now
func _set_health(m: Monster, hp: float) -> void:
	m.def["boss_hp"] = hp
	m.max_hp = hp
	m.hp = hp

func _empty(key: String) -> void:
	for m in live[key].values():
		if is_instance_valid(m) and m != arena.target:
			arena.foes.erase(m)
			m.queue_free()
	live.erase(key)

## the arena reports every death above ground
func fell(m: Monster) -> void:
	var key := String(m.get_meta("camp", ""))
	if m == lord:
		kills["lord"] += 1
		lord = null
		lord_in = every
		_spoils(m)
		return
	if key == "":
		kills["south"] += 1
		return
	kills[key] += 1
	var slot := int(m.get_meta("slot", 0))
	fallen["%s:%d" % [key, slot]] = RESPAWN
	if live.has(key):
		live[key].erase(slot)

# ---------------------------------------------------------------- the field lord

func _lord_tick(delta: float, here: Vector2) -> void:
	if lord != null:
		if not is_instance_valid(lord):
			lord = null
			lord_in = every
			return
		_lord_left -= delta
		if _lord_left <= 0.0 and String(lord.get_meta("mood", "idle")) != "fight":
			arena.say("%s wanders off." % lord.def["name"])
			arena.foes.erase(lord)
			lord.queue_free()
			lord = null
			lord_in = every
		return
	if arena.guide != null and arena.guide.guiding():
		return                 # not while you are still learning to walk
	lord_in -= delta
	if lord_in <= 0.0:
		call_lord(camp_for(int(arena.me["h"].get("level", 1))))

func call_lord(key: String) -> void:
	var c: Dictionary = CAMPS[key]
	var who: Array = LORDS[key]
	var m: Monster = arena._spawn(String(who[1]), c["at"])
	if m != null:
		m.set_meta("level", int(c["level"]) + 2)
	if m == null:
		return
	m.def["name"] = who[0]
	m.def["boss"] = true
	m.def["boss_atk"] = float(arena.me["max"]) * 0.1       # the slam: step out of the red
	_toughen(m, 1.0, 8.0 * float(c.get("worth", 1.0)))
	_set_health(m, arena._average_blow() * 28.0 * float(c.get("hard", 1.0)))     # the same size fight whatever it looks like
	m.set_meta("atk", float(arena.me["max"]) * 0.045)
	m.set_meta("camp", key)
	m.scale = Vector3.ONE * 1.8
	_set_health(m, m.max_hp * arena.stream.on_lord(m))
	lord = m
	lord_camp = key
	_lord_left = 360.0
	arena.feel.banner("%s HAS COME" % String(m.def["name"]).to_upper(), "to the %s" % c["name"])

## what a lord leaves: the next piece of gear the smith could make, worn at once
func _spoils(_m: Monster) -> void:
	var r: Roster = town.roster
	var uid := String(arena.me["uid"])
	var level := int(arena.me["h"].get("level", 1))
	var found := r.find_gear(uid, clampi(level, 6, 9), 0.0, true)
	if found != "":
		player.body.refresh()
		arena.feel.banner("RARE FIND", found)
	else:
		r.award(uid, 200, 0, 0, 0)
		arena.feel.banner("THE LORD'S PURSE", "+200 gold: your gear is already the best a smith makes")
	player.save_play()
