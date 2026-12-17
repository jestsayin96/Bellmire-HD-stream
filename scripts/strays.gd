extends Node
## Strays: now and then one or two creatures wander up out of the scar onto the
## guild-post road. They prowl for a while, then the gate guards cut them down.
## Danger you can see, without a full raid (Mr E, Dec 15: "ones and twos").

const SLUGS := ["warrior", "cutpurse", "minion", "hewer"]
const LIFE := 45.0
var town: Node3D
var rng := RandomNumberGenerator.new()
var _t := 90.0
var _live: Array = []      # [{node, age, state}]
var spawned := 0
var felled := 0

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 2468
    _t = rng.randf_range(90.0, 150.0)

func _raid_on() -> bool:
    var r = town.get("raids")
    return r != null and bool(r.get("_live"))

var _warned := false

func _process(delta: float) -> void:
    if town == null:
        return
    _tick_live(delta)
    if not _camps_made:
        var v = town.get("valley")
        if v != null and not (v.get("camps") as Array).is_empty():
            _camps_made = true
            for cc in (v.get("camps") as Array):
                var cv: Vector3 = cc
                add_camp(cv, Vector3(-cv.x, 0, -cv.z).normalized())
    _tick_camps(delta)
    _t -= delta
    if _t <= 35.0 and not _warned and not _raid_on() and _live.is_empty():
        _warned = true
        var _sc0 = town.get("_scar_info")
        if typeof(_sc0) == TYPE_DICTIONARY and (_sc0 as Dictionary).has("mouth") and town.has_method("raid_warning"):
            town.call("raid_warning", "stray", _sc0["mouth"])
    if _t > 0.0:
        return
    _warned = false
    _t = rng.randf_range(180.0, 360.0)
    if _raid_on() or _live.size() > 0:
        return
    var sc = town.get("_scar_info")
    if typeof(sc) != TYPE_DICTIONARY or not (sc as Dictionary).has("mouth"):
        return
    var mouth: Vector3 = sc["mouth"]
    var post: Vector3 = sc["post"]
    var fwd: Vector3 = sc["fwd"]
    var n := 1 + (rng.randi() % 2)
    for i in range(n):
        var m := Monster.new()
        m.def = Bestiary.make(SLUGS[rng.randi() % SLUGS.size()])
        if m.def.is_empty():
            m.free()
            continue
        m.state = Monster.S.PATROL
        m.ground_fn = Callable(town, "height_at")
        m.max_hp = 30.0
        m.hp = 30.0
        m.home = mouth.lerp(post, 0.55)
        m.roam = 6.0
        var at: Vector3 = mouth + fwd * (5.0 + float(i) * 1.6)
        at.y = float(town.call("height_at", at.x, at.z))
        m.position = at
        town.add_child(m)
        _live.append({"node": m, "age": 0.0, "hit": false})
        spawned += 1
    if _live.size() > 0:
        var feed = town.get("feed")
        if feed != null:
            var fb := "%s crawl out of the scar and onto the guild road. The gate guards shout the alarm." % ("A creature" if _live.size() == 1 else "Two creatures")
            var nm := String(((_live[0]["node"] as Monster).def).get("name", "creature")).to_lower()
            (feed as Array).append(LorePool.pick("stray_lines", "emerge" if _live.size() == 1 else "spotted", {"name": nm, "place": "the guild road"}, fb))
        print("[STRAYS] ", _live.size(), " out of the scar")

func _tick_live(delta: float) -> void:
    for e in _live.duplicate():
        var m = e["node"]
        if not is_instance_valid(m):
            _live.erase(e)
            continue
        e["age"] += delta
        _engage(m, e, delta)

## Mr E Dec 15: a stray stood still while a hero walked right past and the guards ignored it. Now anything
## defending (a post guard or a hero above ground) within reach draws it, and the fight resolves in seconds.
func _defenders(p: Vector3, rad: float) -> Array:
    var out: Array = []
    for g in town.get("people"):
        if not is_instance_valid(g) or not (g is Townsfolk) or not (g as Townsfolk).visible:
            continue
        var ok: bool = (g is HeroBody) or (g as Townsfolk).has_meta("scar_guard")
        if not ok:
            continue
        if (g as Node3D).global_position.y < -100.0:
            continue                          # nothing on the surface reaches a delver
        if (g as Node3D).global_position.distance_to(p) < rad:
            out.append(g)
    return out

## audit: strays stopped ~40 m short of the post and were then "cut down" by guards who never came near. Now
## they walk down the road to whoever stands nearest (a hero close by, else the post), both sides swing, and
## only a real blow ends it.
func _engage(m: Monster, e: Dictionary, delta: float) -> void:
    if m.state == Monster.S.DEAD:
        return
    m.state = Monster.S.IDLE                  # walked from here, not by the monster's own wander
    var pos := m.global_position
    var near := _defenders(pos, 24.0)
    var best = null
    var bd := 1e9
    for g in near:
        var d: float = (g as Node3D).global_position.distance_to(pos)
        if d < bd:
            bd = d
            best = g
    if best == null:
        for g in town.get("people"):
            if is_instance_valid(g) and g is Townsfolk and (g as Townsfolk).has_meta("scar_guard"):
                best = g
                bd = (g as Node3D).global_position.distance_to(pos)
                break
    if best == null:
        if e["age"] > LIFE:                   # nobody on the door at all: it slinks back
            m.queue_free()
            _live.erase(e)
        return
    var to: Vector3 = (best as Node3D).global_position - pos
    to.y = 0.0
    m.rotation.y = lerp_angle(m.rotation.y, atan2(to.x, to.z), minf(delta * 6.0, 1.0))
    if to.length() > 2.2:
        var p := pos + to.normalized() * float(m.def.get("spd", 3.5)) * 0.6 * delta
        p.y = float(town.call("height_at", p.x, p.z))
        m.global_position = p
        m._play("walk")
    else:
        e["swing"] = float(e.get("swing", 0.0)) - delta
        if e["swing"] <= 0.0:
            e["swing"] = 1.6
            m._play("attack")
    var hitters := _defenders(m.global_position, 6.0)
    if hitters.is_empty():
        return
    for g in hitters:
        var back: Vector3 = m.global_position - (g as Node3D).global_position
        (g as Node3D).rotation.y = atan2(back.x, back.z)
        var ap: AnimationPlayer = (g as Townsfolk)._anim
        if ap != null and (not ap.is_playing() or String(ap.current_animation).contains("Idle")):
            Rig.play(ap, "1H_Melee_Attack_Chop")
    m.hp -= float(hitters.size()) * 4.0 * delta
    if m.hp <= 0.0:
        felled += 1
        var nm := String(m.def.get("name", "creature")).to_lower()
        var who = null
        for g in hitters:
            if g is HeroBody:
                who = g
        if who != null:
            var r = who.get("roster")
            if r != null:
                r.award(String(who.get("user_id")), 14, 12, 1)
            town.call("chronicle_line", "%s cuts down a %s on the guild road." % [String(who.get("person_name")), nm], "town")
        else:
            town.call("chronicle_line", LorePool.pick("stray_lines", "slain", {"name": nm}, "The post guards cut down a stray %s on the guild road." % nm), "town")
        _live.erase(e)
        m.queue_free()

## ---------------------------------------------------------------- bandit camp garrisons
## Mr E Dec 15: the bandits stood in one spot. Each camp now keeps a mixed garrison (bandit-folk stay as scenery,
## these are the fighters: a sorcerer, an imp, a puglin, a bowman, a brute) that mills about the fire and goes for any
## hero that comes within reach. Killed ones are replaced after a few minutes.
const CAMP_MIX := [["warlock", 38.0], ["imp", 26.0], ["puglin", 30.0], ["cutthroat", 44.0], ["warrior", 60.0], ["bowman", 36.0]]
var _camps_made := false
var _camp_mobs: Array = []     # {node, home, slug, hp0, wait}

func add_camp(c: Vector3, toward: Vector3) -> void:
    var side := Vector3(-toward.z, 0, toward.x)
    var n := 4 + (rng.randi() % 2)
    for i in range(n):
        var mx: Array = CAMP_MIX[(i + rng.randi() % 3) % CAMP_MIX.size()]
        var home := c + toward * 6.0 + side * (float(i) - float(n - 1) * 0.5) * 3.0
        _camp_mobs.append({"node": null, "home": home, "slug": String(mx[0]), "hp0": float(mx[1]), "wait": 2.0 + float(i)})

func _spawn_camp_mob(e: Dictionary) -> void:
    var m := Monster.new()
    m.def = Bestiary.make(String(e["slug"]))
    if m.def.is_empty():
        m.free()
        e["wait"] = 9999.0
        return
    m.state = Monster.S.PATROL
    m.ground_fn = Callable(town, "height_at")
    m.max_hp = float(e["hp0"])
    m.hp = float(e["hp0"])
    m.home = e["home"]
    m.roam = 7.0
    var at: Vector3 = e["home"]
    at.y = float(town.call("height_at", at.x, at.z))
    m.position = at
    town.add_child(m)
    e["node"] = m

func _tick_camps(delta: float) -> void:
    for e in _camp_mobs:
        var m = e["node"]
        if m == null or not is_instance_valid(m):
            e["node"] = null
            e["wait"] = float(e["wait"]) - delta
            if float(e["wait"]) <= 0.0:
                e["wait"] = 200.0
                _spawn_camp_mob(e)
            continue
        var pos: Vector3 = (m as Node3D).global_position
        var heroes: Array = []
        for g in town.get("people"):
            if is_instance_valid(g) and g is HeroBody and not (g.get("in_scar") == true or g.get("delving") == true):
                if (g as Node3D).global_position.distance_to(pos) < 20.0:
                    heroes.append(g)
        if heroes.is_empty():
            if (m as Monster).state == Monster.S.ATTACK:
                (m as Monster).state = Monster.S.PATROL
                (m as Monster).target = null
            continue
        (m as Monster).target = heroes[0]
        (m as Monster).state = Monster.S.ATTACK
        var hit := 0
        for h in heroes:
            if (h as Node3D).global_position.distance_to(pos) < 7.0:
                hit += 1
        if hit > 0:
            (m as Monster).hp -= float(hit) * 5.0 * delta
            if (m as Monster).hp <= 0.0:
                var who = heroes[0]
                var r = who.get("roster")
                if r != null:
                    r.award(String(who.get("user_id")), 22, 18, 1)
                town.call("chronicle_line", "%s cuts down a %s from the bandit camp." % [String(who.get("person_name")), String((m as Monster).def.get("name", "raider")).to_lower()], "town")
                (m as Monster).queue_free()
                e["node"] = null
                e["wait"] = rng.randf_range(150.0, 260.0)
