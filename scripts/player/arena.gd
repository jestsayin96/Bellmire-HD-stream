extends Node
## Playable mode: the training ground south of the walls. Spawns a few creatures, gives them a simple
## notice / chase / give-up brain, and runs the player's targeting, auto-attack and hotbar. The class
## abilities are the dungeon's own (scripts/combat.gd, data/abilities.json): this node answers the calls
## combat.gd makes on a Delve. Nothing here is saved; gold, XP and potions are not touched.

const Combat := preload("res://scripts/combat.gd")
const UI := preload("res://scripts/player/ui.gd")
const Telegraph := preload("res://scripts/player/telegraph.gd")
const SPOTS := [["minion", Vector2(9, 104)], ["slime", Vector2(-10, 106)], ["rat", Vector2(13, 118)], ["warrior", Vector2(-15, 120)]]
const NOTICE := 9.0
const LEASH := 28.0
const SWING := 2.0             # auto-attack, seconds
const FOE_SWING := 2.2
const MELEE := 2.4
const RANGED_REACH := 24.0
const TAB_REACH := 35.0
const GCD := 1.5
const RESPAWN := 20.0
## the two every class gets until its own are written
const UTILITY := [
	{"id": "second_wind", "name": "Second Wind", "cooldown": 30.0, "kind": "self_heal", "power": 0.3},
	{"id": "sprint", "name": "Sprint", "cooldown": 25.0, "kind": "sprint", "seconds": 8.0},
	{"id": "potion", "name": "Potion", "cooldown": 20.0, "kind": "potion", "power": 0.5},
]
const floor_no := 1
const ATK_PER_FLOOR := 0.5

var town: Node3D
var dun: Node3D                # combat.gd draws its floor marks here
var player: Node3D
var combat: RefCounted
var party: Array = []          # combat.gd's downed rules: nobody to get up out here
var me: Dictionary = {}
var foes: Array = []           # Monster nodes
var target: Monster = null
var attacking := false
var hud: CanvasLayer
var services: Node             # E: talk, shops, bank, inn, jobs
var below: Node                # the dungeon, when you are in it
var guide: CanvasLayer         # the guided start and the standing quest
var feel: CanvasLayer          # shake, hit pause and banners
var coop: Node                 # a second player, when there is one
var zones: Node                # the camps outside the walls and the field lord
var stream: CanvasLayer        # chat joining in, off unless switched on
var heavies := 0               # tests read these
var heavies_dodged := 0
var _ring: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _dead_t := 0.0
var sprint_t := 0.0

func setup(p: Node3D) -> void:
	HealthBar3D.fancy = true
	player = p
	town = p.town
	dun = town
	combat = Combat.new(self)
	_rng.randomize()
	var h: Dictionary = town.roster.get_hero(player.body.user_id)
	var hp: float = town.roster.max_hp(h)
	me = {"uid": player.body.user_id, "h": h, "body": player.body, "hp": hp, "max": hp, "cd": {}, "gcd": 0.0, "swing": 0.0}
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 4
	_ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.2, 0.15)
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	town.add_child(_ring)
	spawn_all()
	hud = load("res://scripts/player/hud.gd").new()
	add_child(hud)
	hud.setup(self)
	services = load("res://scripts/player/services.gd").new()
	add_child(services)
	services.setup(self)
	below = load("res://scripts/player/below.gd").new()
	add_child(below)
	below.setup(self)
	guide = load("res://scripts/player/guide.gd").new()
	add_child(guide)
	guide.setup(self)
	feel = load("res://scripts/player/feel.gd").new()
	add_child(feel)
	feel.setup(self)
	zones = load("res://scripts/player/zones.gd").new()
	add_child(zones)
	zones.setup(self)
	stream = load("res://scripts/player/stream.gd").new()
	add_child(stream)
	stream.setup(self)

# ---------------------------------------------------------------- creatures

func spawn_all() -> void:
	for s in SPOTS:
		_spawn(String(s[0]), s[1])

## the host's creature, shown here: it never thinks or falls on its own
func mirror(kind: String, at: Vector3, max_hp: float) -> Monster:
	var def: Dictionary = Bestiary.make(kind)
	def["boss_hp"] = max_hp
	var m := Monster.new()
	m.def = def
	m.ground_fn = func(x: float, z: float) -> float: return town.height_at(x, z)
	m.home = at
	m.position = at
	town.add_child(m)
	m.set_process(false)
	m.state = Monster.S.IDLE
	m.set_meta("mirror", true)
	m.set_meta("spot", [kind, Vector2(at.x, at.z)])
	foes.append(m)
	return m

func _spawn(kind: String, at: Vector2) -> Monster:
	if coop != null and coop.mode == "join":
		return null
	var def: Dictionary = Bestiary.make(kind)
	var m := Monster.new()
	def["boss_hp"] = _average_blow() * 6.0 * float(def.get("hp", 1.0))   # Monster takes its health from this as it loads
	m.def = def
	var p := _open(Vector3(at.x, 0.0, at.y))
	m.ground_fn = func(x: float, z: float) -> float: return town.height_at(x, z)
	m.home = p
	m.roam = 2.0
	m.position = p
	town.add_child(m)
	if below == null or not below.active():
		m.set_meta("level", 1)
	# training numbers, scaled to the hero: about six blows to fell one, and each of its blows takes a twentieth
	m.set_meta("atk", float(me["max"]) * 0.05 * float(def.get("atk", 1.0)))
	m.set_meta("spot", [kind, at])
	if below != null and below.active():
		below._top_foes.append(m)
	else:
		foes.append(m)
	return m

## the nearest point to p with room to fight: nothing solid within 6 m, dry ground
func _open(p: Vector3) -> Vector3:
	for ring in range(0, 30):
		for k in range(1 if ring == 0 else 16):
			var a := TAU * float(k) / 16.0
			var q := p + Vector3(cos(a), 0.0, sin(a)) * 2.0 * float(ring)
			if _roomy(q) and q.z > 100.0 and q.z < 126.0:
				q.y = town.height_at(q.x, q.z)
				return q
	p = town._post_clear(p, 0.8)
	p.y = town.height_at(p.x, p.z)
	return p

## solid_at only knows the map square asked about, so room is sampled point by point
func _roomy(q: Vector3) -> bool:
	if not _standable(q):
		return false
	for r in [1.5, 3.0, 4.5, 6.0]:
		for k in range(16):
			var a := TAU * float(k) / 16.0
			if not _standable(q + Vector3(cos(a), 0.0, sin(a)) * float(r)):
				return false
	return true

func alive(m) -> bool:
	return m != null and is_instance_valid(m) and m.state != Monster.S.DEAD

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _think(m: Monster, delta: float) -> void:
	if not is_instance_valid(player.body):
		return
	me["body"] = player.body
	var b: Node3D = player.body
	var mood := String(m.get_meta("mood", "idle"))
	var to_me := _flat(m.global_position, b.global_position)
	# with a guest about, it goes for whoever is nearer
	var guest: Dictionary = coop.nearer_guest(m, to_me) if coop != null else {}
	if not guest.is_empty():
		b = guest["body"]
		to_me = _flat(m.global_position, b.global_position)
	if _dead_t > 0.0:
		mood = "home" if mood != "idle" else "idle"
	elif mood == "idle" and (to_me < NOTICE or m.hp < m.max_hp):
		mood = "fight"
		combat.add_threat(m, me, 1.0)
	elif mood == "fight" and _flat(m.global_position, m.home) > LEASH:
		mood = "home"
		say(m.def.get("name", "It") + " gives up the chase.")
	elif mood == "home" and to_me < NOTICE * 0.6 and _flat(b.global_position, m.home) < LEASH * 0.7:
		mood = "fight"
	m.set_meta("mood", mood)
	var homing: float = float(m.get_meta("homing", 0.0)) + delta if mood == "home" else 0.0
	m.set_meta("homing", homing)
	if homing > 12.0:
		m.global_position = m.home       # stuck behind something on the way back
	var pace: float = combat.pace(m)
	var swing: float = float(m.get_meta("swing", 0.6)) - delta * pace
	m.set_meta("swing", swing)
	if mood == "idle":
		if m.state != Monster.S.PATROL:
			m.state = Monster.S.PATROL
		return
	m.state = Monster.S.IDLE        # moved and animated from here
	if mood == "home":
		if _flat(m.global_position, m.home) < 0.6:
			m.set_meta("mood", "idle")
			m.hp = m.max_hp
		else:
			_move_foe(m, m.home, delta)
		return
	if float(m.get_meta("wind", 0.0)) > 0.0:
		m.set_meta("wind", float(m.get_meta("wind")) - delta)
		return                       # feet planted for the heavy blow
	var reach := 1.5 + m._height() * 0.2
	if to_me > reach:
		if pace > 0.0 and not m.busy():
			_move_foe(m, b.global_position, delta * pace)
		return
	m.rotation.y = lerp_angle(m.rotation.y, atan2(b.global_position.x - m.global_position.x, b.global_position.z - m.global_position.z), minf(delta * 8.0, 1.0))
	if swing <= 0.0 and pace > 0.0:
		m.set_meta("swing", FOE_SWING)
		var n := int(m.get_meta("swings", 0)) + 1
		m.set_meta("swings", n)
		if n % 3 == 0 and guest.is_empty() and not bool(m.def.get("boss", false)):   # a lord has its slam
			heavies += 1
			var spot: Vector3 = b.global_position
			m.set_meta("wind", Telegraph.WIND)
			m.set_meta("swing", FOE_SWING + Telegraph.WIND)
			Telegraph.at(town, spot)
			get_tree().create_timer(Telegraph.WIND - 0.3).timeout.connect(func() -> void:
				if alive(m) and not combat.stunned(m):
					m._play("attack"))
			get_tree().create_timer(Telegraph.WIND).timeout.connect(_heavy_blow.bind(m, spot))
			return
		m._play("attack")
		if not guest.is_empty():
			get_tree().create_timer(clampf(m.impact(), 0.15, 0.8)).timeout.connect(func() -> void:
				if alive(m) and not combat.stunned(m) and is_instance_valid(b) and _flat(m.global_position, b.global_position) <= 2.6 + m._height() * 0.2:
					coop.strike_guest(guest, float(m.get_meta("atk", 5.0))))
			return
		get_tree().create_timer(clampf(m.impact(), 0.15, 0.8)).timeout.connect(_foe_blow.bind(m))

func _move_foe(m: Monster, to: Vector3, delta: float) -> void:
	var d := to - m.global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	d = d.normalized()
	var step := minf(float(m.def.get("spd", 3.5)), 5.0) * delta
	m.global_position = player.move_from(m.global_position, d * minf(step, 0.15))
	m.rotation.y = lerp_angle(m.rotation.y, atan2(d.x, d.z), minf(delta * 10.0, 1.0))
	for o in foes:
		if o != m and alive(o):
			var gap: Vector3 = m.global_position - o.global_position
			gap.y = 0.0
			if gap.length() < 0.9 and gap.length() > 0.01:
				m.global_position += gap.normalized() * (0.9 - gap.length()) * 0.5
	m._play("run")

## the telegraphed one: no roll, double weight, and only if you are still standing in it
func _heavy_blow(m, spot: Vector3) -> void:
	if not alive(m) or _dead_t > 0.0 or combat.stunned(m) or (below != null and below.active()):
		return
	if _flat(player.body.global_position, spot) > Telegraph.R:
		heavies_dodged += 1
		_float_text(me, "dodged", Color(0.7, 0.9, 1.0), 60, 2.4)
		return
	_hurt_me(float(m.get_meta("atk", 5.0)) * 2.0)

## the lord's slam is combat.gd's own: these are what it asks of us
func _soak(_m: Dictionary, dmg: float) -> float:
	return dmg * (0.6 if float(me.get("ward_t", 0.0)) > 0.0 else 1.0)

func _hero_hit(_m: Dictionary) -> void:
	Sfx.at("hit_impact", player.body.global_position)
	if float(me["hp"]) <= 0.0 and _dead_t <= 0.0:
		_fall()

func _hurt_me(dmg: float) -> void:
	if float(me.get("ward_t", 0.0)) > 0.0:
		dmg *= 0.6
	me["hp"] = float(me["hp"]) - dmg
	_float_text(me, "-%d" % int(maxf(1.0, dmg)), Color(1.0, 0.3, 0.2), 70, 2.2)
	Sfx.at("hit_impact", player.body.global_position)
	if float(me["hp"]) <= 0.0:
		_fall()
	elif player.still():
		Rig.play(player.body._anim, "Hit_A")

func _foe_blow(m) -> void:
	if not alive(m) or _dead_t > 0.0 or combat.stunned(m):
		return
	var b: Node3D = player.body
	if _flat(m.global_position, b.global_position) > 2.6 + m._height() * 0.2:
		return                     # you stepped out of reach
	var h: Dictionary = me["h"]
	var roll := _rng.randi_range(1, 20)
	if roll != 20 and roll + 4 < int(town.roster.armour_class(h)):
		combat.defend(me, m, String(Roster.CLASSES[String(h["class"])].get("offhand", "")).begins_with("shield"))
		return
	_hurt_me(float(m.get_meta("atk", 5.0)) * _rng.randf_range(0.8, 1.2) * (2.0 if roll == 20 else 1.0))

func _fall() -> void:
	me["hp"] = 0.0
	_dead_t = 6.0
	attacking = false
	target = null
	player.frozen = true
	player.body.fallen = true
	Rig.play(player.body._anim, "Death_B")
	say("You are knocked out. You will wake by the square.")

func _wake() -> void:
	me["hp"] = me["max"]
	player.body.fallen = false
	Rig.revive(player.body._anim)
	player.frozen = false
	player.go_to_square()

## a kill pays what a first-floor kill pays in the dungeon
func _reward(worth := 1.0) -> void:
	var r: Roster = town.roster
	var h: Dictionary = me["h"]
	var level := int(h.get("level", 1))
	var gold := int(Roster.kill_gold(1) * worth)
	var xp := int(h.get("xp", 0))
	r.award(me["uid"], gold, int(r.kill_xp(me["uid"], 1) * worth), 1, 0)
	_float_text(me, "+%d gold  +%d xp" % [gold, int(h.get("xp", 0)) - xp], Color(1.0, 0.85, 0.35), 62, 2.8)
	if int(h.get("level", 1)) > level:
		say("You are level %d!" % int(h["level"]))

# ---------------------------------------------------------------- targeting

func set_target(m: Monster) -> void:
	target = m
	if m == null:
		attacking = false

## Tab: the next one along, nearest first, among those in front of the camera (any, if none are)
func tab_target() -> void:
	var fwd := Vector3(-sin(player.yaw), 0.0, -cos(player.yaw))
	var list: Array = []
	var all: Array = []
	for m in foes:
		if not alive(m):
			continue
		var d: Vector3 = m.global_position - player.body.global_position
		d.y = 0.0
		if d.length() > TAB_REACH:
			continue
		all.append(m)
		if d.length() < 4.0 or fwd.dot(d.normalized()) > 0.3:
			list.append(m)
	if list.is_empty():
		list = all
	if list.is_empty():
		say("Nothing to target.")
		return
	list.sort_custom(func(a, b): return _flat(a.global_position, player.body.global_position) < _flat(b.global_position, player.body.global_position))
	set_target(list[(list.find(target) + 1) % list.size()])

## the creature drawn under this point of the screen, or null
func pick(at: Vector2) -> Monster:
	var cam: Camera3D = player.cam
	var best: Monster = null
	var bd := 1.0e9
	for m in foes:
		if not alive(m):
			continue
		var mid: Vector3 = m.global_position + Vector3(0, m._height() * 0.5, 0)
		if cam.is_position_behind(mid):
			continue
		var feet := cam.unproject_position(m.global_position)
		var head := cam.unproject_position(m.global_position + Vector3(0, m._height(), 0))
		var half := maxf(24.0, feet.distance_to(head) * 0.55)
		var d := at.distance_to(cam.unproject_position(mid))
		if d < half and d < bd:
			bd = d
			best = m
	return best

# ---------------------------------------------------------------- the hero's blows

func ranged() -> bool:
	return String(me["h"]["class"]) in Combat.RANGED

func reach_of(m: Monster) -> float:
	return (RANGED_REACH if ranged() else MELEE) + m._height() * 0.2

## "" when a blow can be struck now, else what to tell the player
func why_not() -> String:
	if not alive(target):
		return "You need a target."
	var b: Node3D = player.body
	var d: Vector3 = target.global_position - b.global_position
	d.y = 0.0
	if d.length() > reach_of(target):
		return "Out of range."
	var face := Vector3(sin(b.rotation.y), 0.0, cos(b.rotation.y))
	if face.dot(d.normalized()) < 0.2:
		if not player.still():
			return "You are facing the wrong way."
		b.rotation.y = atan2(d.x, d.z)
	return ""

func start_attack() -> void:
	if alive(target):
		attacking = true

## the hotbar: the class's own first (up to four), then the utilities
func slots() -> Array:
	var row: Dictionary = (Combat.data().get("classes", {}) as Dictionary).get(String(me["h"]["class"]), {})
	var no: Array = Combat.data().get("vetoed", [])
	var out: Array = (row.get("actives", []) as Array).filter(func(a): return not no.has(a["id"])).slice(0, 4)
	out.append_array(UTILITY)
	return out

func locked(a: Dictionary) -> bool:
	return int(me["h"].get("level", 1)) < int(a.get("level", 1))

func use_slot(i: int) -> void:
	var list := slots()
	if i < 0 or i >= list.size() or _dead_t > 0.0:
		return
	var a: Dictionary = list[i]
	if locked(a):
		say("%s opens at level %d." % [a["name"], int(a["level"])])
		return
	if float(me["cd"].get(a["id"], 0.0)) > 0.0 or float(me["gcd"]) > 0.0:
		say("Not ready yet.")
		return
	var kind := String(a["kind"])
	if kind == "self_heal" or kind == "potion":
		if float(me["hp"]) >= float(me["max"]):
			say("You are at full health.")
			return
		if kind == "potion":
			if int(me["h"].get("potions", 0)) <= 0:
				say("You have no potions. The apothecary sells them.")
				return
			me["h"]["potions"] = int(me["h"]["potions"]) - 1
		var got := _mend(me, float(me["max"]) * float(a["power"]))
		_float_text(me, "+%d" % int(got), Color(0.45, 1.0, 0.55), 70, 2.4)
		Spells.fx(town, "heal", player.body.global_position, 0.8)
	elif kind == "sprint":
		sprint_t = float(a["seconds"])
		_float_text(me, "Sprint", Color(1.0, 0.86, 0.4), 62, 2.6)
	else:
		if not kind in ["heal", "healall", "ward", "haste"]:
			if not alive(target):
				tab_target()
			var no := why_not()
			if String(a["kind"]) == "leap" and alive(target):     # a leap starts from further off
				var gap: Vector3 = target.global_position - player.body.global_position
				gap.y = 0.0
				no = "" if gap.length() <= combat.LEAP_REACH else "Out of range."
			if no != "":
				say(no)
				return
			attacking = true
		combat.use(a, me, target if alive(target) else null, foes.filter(alive), [me])
		_queue_idle()
	me["cd"][a["id"]] = float(a["cooldown"])
	me["gcd"] = GCD

func _auto(delta: float) -> void:
	me["swing"] = float(me["swing"]) - delta
	if not attacking or not alive(target) or float(me["swing"]) > 0.0 or why_not() != "":
		return
	var h: Dictionary = me["h"]
	me["swing"] = SWING * (0.7 if float((me.get("st", {}) as Dictionary).get("haste", 0.0)) > 0.0 else 1.0)
	var b: HeroBody = player.body
	var tgt := target
	var cls := String(h["class"])
	Rig.play(b._anim, "2H_Ranged_Shoot" if cls == "ranger" else ("Spellcast_Shoot" if ranged() else "1H_Melee_Attack_Chop"))
	_queue_idle()
	var deep: Delve = below.delve if below != null and below.active() else null
	var roll := _rng.randi_range(1, 20)
	var hit := roll == 20 or roll + int(town.roster.attack_bonus(h)) >= int(tgt.def.get("ac", 12))
	var land := func() -> void:
		if not alive(tgt) or not is_instance_valid(b):
			return
		if deep != null:
			if is_instance_valid(deep):
				deep.player_blow(me if not me.is_empty() else {}, tgt)
			return
		if not hit:
			tgt.show_result("miss")
			return
		var dmg := _hero_damage(h, roll == 20) * float(combat.guard_mult(tgt, b.global_position))
		tgt.hurt(dmg, roll == 20)
		combat.on_hit(me, tgt, dmg, roll == 20)
	if ranged():
		var arrow := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.02
		cm.height = 0.7
		arrow.mesh = cm
		town.add_child(arrow)
		arrow.global_position = b.global_position + Vector3(0, 1.3, 0)
		combat.shot(arrow, tgt, 26.0, 0.25, land)
	else:
		get_tree().create_timer(0.3).timeout.connect(land)

func _queue_idle() -> void:
	var ap: AnimationPlayer = player.body._anim
	if ap != null:
		ap.queue(Rig.idle_of(ap))

# ---------------------------------------------------------------- the tick

func _physics_process(delta: float) -> void:
	if me.is_empty():
		return
	if below != null and below.active():
		_below_tick(delta)
		return
	if _dead_t > 0.0:
		_dead_t -= delta
		if _dead_t <= 0.0:
			_wake()
	for id in me["cd"]:
		me["cd"][id] = maxf(0.0, float(me["cd"][id]) - delta)
	me["gcd"] = maxf(0.0, float(me["gcd"]) - delta)
	me["ward_t"] = maxf(0.0, float(me.get("ward_t", 0.0)) - delta)
	var st: Dictionary = me.get("st", {})
	for k in st.keys():
		st[k] = float(st[k]) - delta
		if st[k] <= 0.0:
			st.erase(k)
	sprint_t = maxf(0.0, sprint_t - delta)
	var top: float = town.roster.max_hp(me["h"])     # a level or new armour
	if not is_equal_approx(top, float(me["max"])):
		me["hp"] = maxf(0.0, float(me["hp"]) + maxf(0.0, top - float(me["max"])))
		me["max"] = top
	var fighting := false
	for m in foes.duplicate():
		if not alive(m):
			foes.erase(m)
			_reward(float(m.get_meta("worth", 1.0)))
			zones.fell(m)
			if not m.has_meta("camp"):
				var spot: Array = (m as Monster).get_meta("spot")
				get_tree().create_timer(RESPAWN).timeout.connect(_spawn.bind(String(spot[0]), spot[1]))
			continue
		if not m.has_meta("mirror"):
			_think(m, delta)
		fighting = fighting or String(m.get_meta("mood", "idle")) == "fight"
		if m.hp < m.max_hp or m == target:
			HealthBar3D.on(m, m._height() + 0.25, true).set_hp(m.hp, m.max_hp, true)
	if not fighting and _dead_t <= 0.0:
		me["hp"] = minf(float(me["max"]), float(me["hp"]) + float(me["max"]) * 0.04 * delta)
	if not alive(target):
		target = null
		attacking = false
	_ring.visible = target != null
	if target != null:
		_ring.global_position = target.global_position + Vector3(0, 0.08, 0)
		_ring.scale = Vector3.ONE * clampf(target._height() * 0.5, 0.5, 2.0)
	if _dead_t <= 0.0:
		_auto(delta)
	combat.tick(delta, [me], foes.filter(alive))

## in the dungeon the delve runs the creatures and the states; only the player's own clocks are kept here
func _below_tick(delta: float) -> void:
	for id in me.get("cd", {}):
		me["cd"][id] = maxf(0.0, float(me["cd"][id]) - delta)
	me["gcd"] = maxf(0.0, float(me.get("gcd", 0.0)) - delta)
	sprint_t = maxf(0.0, sprint_t - delta)
	if not alive(target):
		target = null
		attacking = false
	_ring.visible = target != null
	if target != null:
		_ring.global_position = target.global_position + Vector3(0, 0.08, 0)
		_ring.scale = Vector3.ONE * clampf(target._height() * 0.5, 0.5, 2.0)
	if below.ready_below() and float(me["hp"]) > 0.0:
		_auto(delta)

## damage numbers and state words are sized for the stream camera: less than half that up close
func _process(_delta: float) -> void:
	for o in foes + [player.body if player != null else null]:
		if o == null or not is_instance_valid(o):
			continue
		for n in (o as Node).find_children("*", "Label3D", true, false):
			var lb := n as Label3D
			if lb.name == "name_tag" and not lb.has_meta("sized") and o is Monster:
				lb.set_meta("sized", true)
				_dress(o, lb)
			elif lb.name != "name_tag" and not lb.has_meta("sized") and lb.visible:
				lb.set_meta("sized", true)
				lb.pixel_size *= 0.4
				lb.font = UI.title_font()
				lb.outline_size = maxi(lb.outline_size, 14)

## a creature's nameplate: its level, lettered, and a crest for a lord or a tough one
func _dress(m: Monster, lb: Label3D) -> void:
	lb.text = lb.text.capitalize()
	if m.has_meta("level"):
		lb.text = "%s  ·  %d" % [lb.text, int(m.get_meta("level"))]
	lb.font = UI.title_font()
	var boss := bool(m.def.get("boss", false))
	if boss or bool(m.get_meta("elite", false)):
		var s := Sprite3D.new()
		s.texture = UI.crest(boss)
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.010 if boss else 0.005
		s.shaded = false
		lb.add_child(s)
		s.position = Vector3(0, 1.1 if boss else 0.36, 0)

# ---------------------------------------------------------------- what combat.gd asks of its Delve

func say(text: String) -> void:
	if hud != null:
		hud.say(text)

func _say(text: String) -> void:
	say(text)

func _hero_damage(h: Dictionary, crit: bool) -> float:
	var r: Roster = town.roster
	var d: Array = r.weapon_dice(h)
	var n := int(d[0])
	var s := int(d[1])
	var md: int = r.mod(h, String(Roster.CLASSES[String(h["class"])].get("primary", "str")))
	var dice := 0
	for i in range(maxi(n, 1) * (2 if crit else 1)):
		dice += _rng.randi_range(1, maxi(s, 1))
	return maxf(1.0, float(dice + md) + r.attack(h) * 0.75 + r.acc_bonus(h, "dmg") - float(n) * float(s + 1) * 0.5 - float(md))

## what one auto-attack does on average: the yardstick for the training creatures' health
func _average_blow() -> float:
	var t := 0.0
	for i in range(40):
		t += _hero_damage(me["h"], false)
	return t / 40.0

func _strike(m: Dictionary, tgt: Monster, dmg: float, crit: bool, kind := "") -> void:
	if alive(tgt):
		tgt.hurt(dmg, crit, kind)

func _mend(o: Dictionary, amt: float) -> float:
	var before := float(o["hp"])
	o["hp"] = minf(float(o["max"]), before + amt)
	return float(o["hp"]) - before

func _give(m: Dictionary, name: String, secs: float) -> void:
	if not m.has("st"):
		m["st"] = {}
	m["st"][name] = secs

func _standable(p: Vector3) -> bool:
	return town.solid_at(p, 0.3).is_empty() and not town.in_river(p)

func _float_text(m: Dictionary, text: String, col: Color, size := 84, lift := 2.4) -> void:
	var b: Node3D = m["body"]
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = size
	lb.pixel_size = 0.0016
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.outline_size = 22
	lb.modulate = col
	lb.font = UI.title_font()
	town.add_child(lb)
	if UI.fx() == "full":
		lb.scale = Vector3.ONE * 1.5
		lb.create_tween().tween_property(lb, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	var p := b.global_position + Vector3(0, lift, 0)
	lb.global_position = p
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", p + Vector3(0, 1.0, 0), 1.0).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.chain().tween_callback(lb.queue_free)

func _exit_tree() -> void:
	if combat != null:
		combat.d = null
