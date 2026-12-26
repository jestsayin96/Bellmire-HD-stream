extends Node
## The dragon attack (Mr E, 15 Dec): a great wyrm comes down on the edge of the square. Heroes standing
## above ground and the town watch fight it; delvers are never pulled out of the dungeon and the pair at the
## scar keep their door. Nobody dies of it - it is a spectacle with a purse. It flies off if not felled.
## JESTS_DRAGON=1 brings one a few seconds after boot (verification).

const FIRST := [1500.0, 2400.0]       # s before the first
const GAP := [2700.0, 4200.0]
const LASTS := 180.0
const MIN_LEVEL := 3
const KINDS := ["emberdrake", "bog_wyrm", "ashwing", "stormwyrm"]

var town: Node
var active := false
var dragon: Monster = null
var dragon_name := ""
var hp := 0.0
var hp_max := 0.0
var time_left := 0.0
var fighters: Array = []        # bodies sent in
var blows := {}                 # hero user_id -> blows landed
var felled := 0                 # tests
var _next := 0.0
var _blow_t := 0.0
var _breath_t := 0.0
var _swing_t := 0.0
var _was: Dictionary = {}       # guard -> {stay, stops}
var _rng := RandomNumberGenerator.new()

func setup(t: Node) -> void:
	town = t
	_rng.randomize()
	_next = _rng.randf_range(FIRST[0], FIRST[1])
	if OS.get_environment("JESTS_DRAGON") != "":
		_next = 12.0

func _say(key: String, fallback: String) -> void:
	town.call("chronicle_line", LorePool.pick("dragon_lines", key, {"name": dragon_name}, fallback % dragon_name), "town")

func _busy() -> bool:
	var rally = town.get("rally")
	return bool(town.call("is_raid_on")) or bool(town.get("festival")) or (rally != null and bool(rally.get("active")))

func _process(delta: float) -> void:
	if town == null:
		return
	if active:
		_fight(delta)
		return
	_next -= delta
	if _next > 0.0:
		return
	var eco = town.get("economy")
	if _busy() or (eco != null and int(eco.town_level) < MIN_LEVEL and OS.get_environment("JESTS_DRAGON") == ""):
		_next = 120.0
		return
	start()

## where it lands: the roomiest patch of the square - furthest from every stall, prop and statue, so a 7 m body with a
## 10 m wing span stands clear of them all (in practice the open cobbles north or south of the two rows of stalls)
func _spot() -> Vector3:
	var mp: Vector3 = town.get("_market_pos")
	var best := mp + Vector3(12.0, 0.0, 0.0)
	var room := -1.0
	var props: Array = []
	for c in town.get_children():
		if c is Node3D and not (c is Townsfolk) and String((c as Node3D).scene_file_path).begins_with("res://assets/"):
			props.append((c as Node3D).global_position)
	var sq: Rect2 = town.get("_square_rect")
	for x in range(-28, 29, 4):
		for z in range(-26, 27, 4):
			var at := mp + Vector3(float(x), 0.0, float(z))
			if sq.size.x > 0.0 and not sq.grow(-7.0).has_point(Vector2(at.x, at.z)):
				continue
			var near := 99.0
			for q: Vector3 in props:
				near = minf(near, Vector2(q.x - at.x, q.z - at.z).length())
			for o in town.get("_objs"):
				near = minf(near, Vector2((o[0] as Vector3).x - at.x, (o[0] as Vector3).z - at.z).length() - float(o[1]))
			# 7 m clear is room enough; of those take the one nearest the middle of the square
			var score := minf(near, 7.0) * 10.0 - Vector2(x, z).length() * 0.1
			if score > room:
				room = score
				best = at
	best.y = float(town.call("height_at", best.x, best.z))
	return best

func start(kind := "") -> bool:
	if active or town == null or town.get("_market_pos") == Vector3.ZERO:
		return false
	var k: String = kind if Bestiary.BOSS_DEFS.has(kind) else KINDS[_rng.randi() % KINDS.size()]
	var b: Dictionary = (Bestiary.BOSS_DEFS[k] as Dictionary).duplicate()
	b["id"] = k
	var def := Bestiary.boss_def(b)
	def["h"] = 7.0                                # big over the square, not over the whole frame
	dragon_name = String(def["name"])
	dragon = Monster.new()
	dragon.def = def
	dragon.state = Monster.S.IDLE
	dragon.ground_fn = Callable(town, "height_at")
	var at := _spot()
	dragon.position = at + Vector3(0, 14.0, 0)
	dragon.ground_fn = Callable()                  # it holds its own height while it comes down
	town.add_child(dragon)
	var tw := dragon.create_tween()
	tw.tween_property(dragon, "position", at, 2.2).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		Spells.fx(town, "ground_slam", at + Vector3(0, 0.1, 0), 2.4))
	active = true
	time_left = LASTS
	blows = {}
	fighters = []
	_was = {}
	_call_out(at)
	hp_max = 120.0 + 90.0 * float(fighters.size())
	hp = hp_max
	_blow_t = 6.0
	_breath_t = 9.0
	Sfx.play("dragon_roar", -2.0)
	_say("arrive", "A shadow crosses the square: %s comes down on Bellmire! Heroes and watch, to arms!")
	print("[DRAGON] ", dragon_name, " lands; fighters=", fighters.size())
	return true

func _call_out(at: Vector3) -> void:
	var heroes: Array = []
	var guards: Array = []
	for p in town.get("people"):
		if not is_instance_valid(p) or not (p is Townsfolk):
			continue
		if p is HeroBody:
			var h: HeroBody = p
			# above ground, standing, and free: a delver stays below, a prisoner stays put
			if h.visible and not (town.chat.away as Dictionary).has(h.user_id) and h.global_position.y > -100.0 and h.roster != null and h.roster.is_alive(h.user_id) \
					and not h.fallen and not String(h.errand) in ["delve", "rally", "errand_mine", "errand_wood", "errand_camp", "errand_hunt"] \
					and float(h.roster.get_hero(h.user_id).get("jail_until", 0.0)) <= Time.get_unix_time_from_system():
				heroes.append(h)
		elif String(p.role) == "guard" and p.visible and not p.inside and not p.has_meta("scar_guard") \
				and String(p.gear_role) != "lookout" and String(p.notable_title) == "" and p.global_position.distance_to(at) < 130.0:
			guards.append(p)
	var i := 0
	for b in heroes + guards.slice(0, 8):
		var a := TAU * float(i) / 14.0
		var ring := 6.0 if i < 14 else 8.5
		var dest := at + Vector3(cos(a), 0, sin(a)) * ring
		dest.y = float(town.call("height_at", dest.x, dest.z))
		var body: Townsfolk = b
		body.speed = maxf(body.speed, 9.0)
		if body is HeroBody:
			(body as HeroBody).go(dest, "dragon")
		else:
			_was[body] = {"stay": body.stay, "stops": body.stops.duplicate()}
			body.stay = false
			body.stops = [[dest, Vector3.ZERO, LASTS]]
			body._stop_i = 0
			body._route = []
			body._wait = 0.0
		fighters.append(body)
		i += 1

func _near() -> Array:
	return fighters.filter(func(b): return is_instance_valid(b) and b.global_position.distance_to(dragon.global_position) < 11.0)

func _fight(delta: float) -> void:
	if not is_instance_valid(dragon):
		_end(false)
		return
	time_left -= delta
	if time_left <= 0.0:
		_end(false)
		return
	_swing_t -= delta
	if _swing_t > 0.0:
		return
	_swing_t = 0.5
	var near := _near()
	_blow_t -= 0.5
	_breath_t -= 0.5
	for b: Townsfolk in near:
		var to: Vector3 = dragon.global_position - b.global_position
		b.rotation.y = atan2(to.x, to.z)
		if b._anim != null and (not b._anim.is_playing() or String(b._anim.current_animation).contains("Idle")):
			Rig.play(b._anim, "1H_Melee_Attack_Chop")
	HealthBar3D.boss(dragon, dragon_name, hp, hp_max)
	# 90 hp a head: a fight of about a minute and a half
	for b: Townsfolk in near:
		var d := 0.55 * _rng.randf_range(0.6, 1.5)
		hp -= d
		if b is HeroBody:
			var uid := String((b as HeroBody).user_id)
			blows[uid] = int(blows.get(uid, 0)) + 1
	if _blow_t <= 0.0 and not near.is_empty():
		_blow_t = _rng.randf_range(2.4, 3.6)
		var v: Townsfolk = near[_rng.randi() % near.size()]
		var t2: Vector3 = v.global_position - dragon.global_position
		dragon.rotation.y = atan2(t2.x, t2.z)
		dragon.call("_play", "attack")
		Spells.fx(town, "energy_hit", v.global_position + Vector3(0, 1.1, 0), 1.0)
		if v._anim != null:
			Rig.play(v._anim, "Hit_A", 0.08)
	if _breath_t <= 0.0 and not near.is_empty():
		_breath_t = _rng.randf_range(10.0, 15.0)
		dragon.call("_play", "attack")
		var at: Vector3 = (near[_rng.randi() % near.size()] as Node3D).global_position
		Spells.fx(town, "ground_slam", at + Vector3(0, 0.1, 0), 1.8)
		Spells.cast("fire", dragon, at + Vector3(0, 0.8, 0))
		for b: Townsfolk in near:
			if b.global_position.distance_to(at) < 4.0 and b._anim != null:
				Rig.play(b._anim, "Hit_B", 0.08)
	if hp <= 0.0:
		_end(true)

func _end(slain: bool) -> void:
	active = false
	_next = _rng.randf_range(GAP[0], GAP[1])
	var roster = town.get("roster")
	if slain:
		felled += 1
		var names: Array = []
		for uid in blows:
			roster.award(String(uid), 40, 30, 1)
			names.append(String(roster.get_hero(String(uid)).get("name", "")))
		_say("slain", "%s crashes onto the cobbles and does not get up. Bellmire stands!")
		if not names.is_empty():
			town.call("chronicle_line", "%s share%s the dragon's purse: 40 gold each." % [", ".join(names.slice(0, 4)) + (" and %d more" % (names.size() - 4) if names.size() > 4 else ""), "s" if names.size() == 1 else ""], "town", names)
		if is_instance_valid(dragon):
			dragon.call("_play", "die")
			Spells.fx(town, "ground_slam", dragon.global_position + Vector3(0, 0.1, 0), 3.0)
			get_tree().create_timer(6.0).timeout.connect(dragon.queue_free)
	else:
		_say("leaves", "%s beats its wings and is gone over the wall. The square breathes again.")
		if is_instance_valid(dragon):
			dragon.ground_fn = Callable()
			var tw := dragon.create_tween()
			tw.tween_property(dragon, "position", dragon.position + Vector3(0, 40.0, 60.0), 4.0).set_ease(Tween.EASE_IN)
			tw.tween_callback(dragon.queue_free)
	print("[DRAGON] over, slain=", slain, " hp=", hp)
	_release()

## everyone goes back to what they were doing
func _release() -> void:
	var mp: Vector3 = town.get("_market_pos")
	for b in fighters:
		if not is_instance_valid(b):
			continue
		if b is HeroBody:
			if String((b as HeroBody).errand) == "dragon":
				var a := _rng.randf() * TAU
				(b as HeroBody).go(mp + Vector3(cos(a), 0, sin(a)) * 6.0, "home")
		elif _was.has(b):
			b.stay = _was[b]["stay"]
			b.stops = _was[b]["stops"]
			b._stop_i = 0
			b._route = []
			b._wait = 0.0
	fighters = []
