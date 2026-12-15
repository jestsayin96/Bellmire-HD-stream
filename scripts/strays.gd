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

func _process(delta: float) -> void:
    if town == null:
        return
    _tick_live(delta)
    _t -= delta
    if _t > 0.0:
        return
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

func _guard_near(p: Vector3):
    var best = null
    var bd := 30.0
    for g in town.get("people"):
        if is_instance_valid(g) and g is Townsfolk and not (g is HeroBody) and (g as Townsfolk).has_meta("scar_guard"):
            var d: float = (g as Node3D).global_position.distance_to(p)
            if d < bd:
                bd = d
                best = g
    return best

func _tick_live(delta: float) -> void:
    for e in _live.duplicate():
        var m = e["node"]
        if not is_instance_valid(m):
            _live.erase(e)
            continue
        e["age"] += delta
        if e["age"] > LIFE and not bool(e["hit"]):
            var g = _guard_near(m.global_position)
            if g != null:
                m.target = g
                m.state = Monster.S.ATTACK
            e["hit"] = true
            e["age"] = LIFE
        elif bool(e["hit"]) and e["age"] > LIFE + 5.0:
            felled += 1
            var feed = town.get("feed")
            if feed != null:
                (feed as Array).append(LorePool.pick("stray_lines", "slain", {"name": String(m.def.get("name", "creature")).to_lower()}, "The gate guards cut down a stray %s on the guild road." % String(m.def.get("name", "creature"))))
            m.queue_free()
            _live.erase(e)
