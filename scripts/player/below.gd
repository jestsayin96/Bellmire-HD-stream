extends Node3D
## Playable mode: the dungeon as a one-person party (docs/playable/FEASIBILITY_2026-12-26.md, step 1b).
## A Delve of its own runs the floors, creatures, traps, loot and pay, with `driven` set so that it never chooses
## for the hero. This node is what joins it to the player: the hero's body below, the walls underfoot and behind
## the camera (it stands in for an interior room), and what E does down there. Nothing is saved.

## the switch: JESTS_PLAY_DUNGEON=1 or 0 overrides it
const ON := true
const LANE := 3              # its own place underground, clear of the watched parties'
const REACH := 2.6

static func enabled() -> bool:
	var e := OS.get_environment("JESTS_PLAY_DUNGEON")
	return ON if e == "" else e == "1"

var arena: Node
var player: Node3D
var town: Node3D
var delve: Delve
var AT := Vector3.ZERO       # where the floor is (player.move_from reads it)
var floors_entered := 0      # tests read these
var last_end := ""
var _top_me: Dictionary = {}
var _top_foes: Array = []
var _top_body: HeroBody
var _top_combat: RefCounted
var _seen_floor := -1
var _goal: Label             # top right: the floor, what is left, and which way

func setup(a: Node) -> void:
	arena = a
	player = a.player
	town = a.town
	_goal = arena.hud._label(arena.hud, 22, Color(1.0, 0.92, 0.6))
	_goal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_goal.offset_left = -520
	_goal.offset_right = -20
	_goal.offset_top = 14
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func active() -> bool:
	return delve != null

## the floor is built and the party stands on it
func ready_below() -> bool:
	return delve != null and delve.dun != null and is_instance_valid(delve.dun) and delve.state == "fight"

func go_down(start_floor := 1) -> void:
	if delve != null or arena._dead_t > 0.0:
		return
	if arena.coop != null and arena.coop.mode != "":
		arena.say("The scar is not open to two yet.")
		return
	var uid: String = player.uid
	var h: Dictionary = town.roster.get_hero(uid)
	if h.is_empty():
		return
	_top_body = player.body
	_top_me = arena.me
	_top_foes = arena.foes
	_top_combat = arena.combat
	delve = Delve.new()
	delve.driven = true
	delve.town = town
	delve.roster = town.roster
	delve.lane = LANE
	delve.start_floor = start_floor
	delve.player_say = arena.say
	town.add_child(delve)
	delve.knocked_out.connect(_knocked_out)
	delve.start([uid])
	if delve.party.is_empty():
		delve.queue_free()
		delve = null
		return
	delve.oil += 4.0                       # light enough for a few floors on your own
	var mem: Dictionary = delve.party[0]
	mem["cd"] = {}
	mem["gcd"] = 0.0
	var b: HeroBody = mem["body"]
	_top_body.visible = false
	b.driven = true
	town.chat.away[uid] = "below, in the scar"
	player.body = b
	player.frozen = true
	arena.me = mem
	arena.combat = delve.combat
	arena.foes = []
	arena.set_target(null)
	_seen_floor = -1
	last_end = ""
	arena.say("You go down into the scar.")

func _physics_process(_delta: float) -> void:
	_goal.text = goal_text()
	if delve == null:
		return
	if not ready_below():
		player.frozen = true
		arena.foes = []
		return
	if _seen_floor != delve.floor_no:
		_arrived()
	arena.foes = delve._foes()

## a new floor: stand the camera and the walls up round it
func _arrived() -> void:
	_seen_floor = delve.floor_no
	floors_entered += 1
	AT = delve.dun.global_position
	if player.room != self:
		player.room = self
	var b: HeroBody = player.body
	b.compact(false)
	for c in b.get_children():
		if c is Label3D or c.name == "SelectRing":
			c.visible = false
	b.reset_physics_interpolation()
	player.yaw = 0.0
	player.dist = minf(player.dist, 5.5)
	player._shown_d = 0.0
	player.cam.environment = DungeonHD.env_at(get_tree(), b.global_position)
	player.frozen = false
	arena.set_target(null)
	arena.say("Floor %d. Clear it, open what you find, then take the stairs." % delve.floor_no)

## which way a place is from where the camera looks
func _way(to: Vector3) -> String:
	var d: Vector3 = to - player.body.global_position
	var a := wrapf(atan2(-d.x, -d.z) - player.yaw, -PI, PI)
	var dir := "ahead"
	if absf(a) > 2.36:
		dir = "behind you"
	elif a > 0.78:
		dir = "to your left"
	elif a < -0.78:
		dir = "to your right"
	return "%d m %s" % [int(Vector2(d.x, d.z).length()), dir]

func _nearest(list: Array) -> Vector3:
	var me: Vector3 = player.body.global_position
	var best := Vector3.ZERO
	var bd := INF
	for p: Vector3 in list:
		if _flat(me, p) < bd:
			bd = _flat(me, p)
			best = p
	return best

func goal_text() -> String:
	if not ready_below():
		return "" if delve == null else "Going down..."
	var head := "Floor %d" % delve.floor_no
	var foes: Array = delve._foes()
	if not foes.is_empty():
		return "%s\n%d foe%s left, nearest %s" % [head, foes.size(), "" if foes.size() == 1 else "s", _way(_nearest(foes.map(func(f): return f.global_position)))]
	var chests: Array = delve._unsearched()
	if not chests.is_empty():
		return "%s cleared\n%d to loot, nearest %s\nstairs %s" % [head, chests.size(), _way(_nearest(chests.map(func(c): return c["node"].global_position))), _way(delve.dun.info["exit"] + AT)]
	return "%s cleared\nstairs down %s\nway out %s" % [head, _way(delve.dun.info["exit"] + AT), _way(delve.dun.info["entry"] + AT)]

# ---------------------------------------------------------------- the floor as a room (player.gd asks these)

func move(p: Vector3, step: Vector3, _r: float) -> Vector3:
	if not ready_below():
		return p
	var free := not delve._standable(p)     # already somewhere tight: any floor square will do
	for s: Vector3 in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		var q := p + s
		q.y = AT.y
		if s != Vector3.ZERO and (delve._standable(q) or (free and (delve.dun.info["cells"] as Dictionary).has(delve._cell_of(q)))):
			return q
	return p

func clear_length(head: Vector3, back: Vector3, want: float) -> float:
	if delve == null or delve.dun == null or not is_instance_valid(delve.dun):
		return want
	var cells: Dictionary = delve.dun.info.get("cells", {})
	var d := 0.2
	while d <= want:
		var p := head + back * d
		if p.y < AT.y + 0.25 or (p.y < AT.y + 3.5 and not cells.has(delve._cell_of(p))):
			return maxf(0.2, d - 0.2)
		d += 0.2
	return want

func door_spot() -> Vector3:
	return Vector3.INF

func bar_spot() -> Vector3:
	return Vector3.INF

# ---------------------------------------------------------------- what E does down here

func floor_clear() -> bool:
	return ready_below() and delve._foes().is_empty()

## [kind, place, chest] of what is in reach, or []
func near() -> Array:
	if not ready_below():
		return []
	var me: Vector3 = player.body.global_position
	for c: Dictionary in delve._unsearched():
		var at: Vector3 = (c["node"] as Node3D).global_position
		if _flat(me, at) < REACH:
			return ["chest", at, c]
	var exit: Vector3 = delve.dun.info["exit"] + AT
	if _flat(me, exit) < REACH + 0.8:
		return ["stairs", exit, null]
	var entry: Vector3 = delve.dun.info["entry"] + AT
	if _flat(me, entry) < REACH + 0.4:
		return ["leave", entry, null]
	return []

func prompt(n: Array) -> String:
	match String(n[0]):
		"chest":
			return "Gather the purse" if (n[2] as Dictionary).has("purse") else "Open the chest"
		"stairs":
			return "Go down a floor" if floor_clear() else "The way down (clear the floor first)"
	return "Climb out of the scar"

func interact() -> void:
	var n := near()
	if n.is_empty():
		return
	match String(n[0]):
		"chest":
			var cd: Dictionary = n[2]
			Rig.play(player.body._anim, "Use_Item")
			cd["searched"] = true
			if cd.has("purse"):
				delve._take_purse(arena.me, cd)
			else:
				delve._open_chest(arena.me, cd)
		"stairs":
			if not floor_clear():
				arena.say("Something is still moving on this floor.")
				return
			player.frozen = true
			arena.set_target(null)
			arena.foes = []
			delve._purses_left(delve._alive())
			delve._next_floor()
		"leave":
			leave()

func leave() -> void:
	if delve == null:
		return
	last_end = "left"
	delve._finish_now()
	arena.say("You climb out into the daylight.")
	_back(false)

func _knocked_out() -> void:
	last_end = "knocked out"
	arena.say("You are knocked out. You are carried out of the scar.")
	get_tree().create_timer(4.0).timeout.connect(_back.bind(true))

func _back(fell: bool) -> void:
	if delve == null:
		return
	var uid: String = player.uid
	var gone := delve
	delve = null
	player.room = null
	player.cam.environment = null
	player.body = _top_body
	arena.me = _top_me
	arena.foes = _top_foes
	arena.combat = _top_combat
	arena.set_target(null)
	arena.me["hp"] = arena.me["max"]
	arena.me["cd"] = {}
	town.chat.away.erase(uid)
	_top_body.visible = true
	player.frozen = false
	player._shown_d = 0.0
	if fell:
		player.go_to_square()
	else:
		var mouth: Vector3 = town._scar_info.get("mouth", town._market_pos)
		var fwd: Vector3 = town._scar_info.get("fwd", Vector3(0, 0, 1))
		var p: Vector3 = town._post_clear(mouth + fwd * 3.0, 0.6)
		p.y = town.height_at(p.x, p.z)
		player._warp(p, atan2(fwd.x, fwd.z))
	_top_body.refresh()
	gone.queue_free()

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
