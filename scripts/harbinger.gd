extends Node
## Harbinger the Third - the Shadow Guild's villain (Mr E's spec).
## - one ordinary townsperson is killed every 3-4 game days (never a hero/adventurer, never a named notable)
## - a prank around town about every other game hour; now and then he steals something
## - a guard who catches him takes him to the cells beside the barracks; he breaks out after 2 game days
## Game time comes from Economy (DAY_SECONDS real seconds per day, 24 game hours a day).

const KEY_MODEL := "Rogue_Hooded.glb"
const PRANK_HOURS := 2.0
const JAIL_DAYS := 2.0

const PRANKS := [
    "%s ties the baker's shoelaces together. The baker is not amused.",
    "%s swaps every sign on the market row. Nobody finds the smithy until noon.",
    "%s fills the well bucket with frogs.",
    "%s paints a moustache on the Chief's banner.",
    "%s rings the chapel bell at the wrong hour.",
    "%s hides all the left boots in town.",
    "%s sells a bucket of rain to a gullible pedlar.",
    "%s sets a goat loose in the market.",
    "%s whistles in the square and every dog in Bellmire answers.",
    "%s leaves a dead fish in the tavern's rafters.",
]
const THEFTS := [
    "%s lifts a purse in the market. The owner never noticed.",
    "%s makes off with a wheel of cheese.",
    "%s pockets a stallholder's takings and is gone in the crowd.",
    "%s steals the innkeeper's good spoons.",
    "%s walks off with a guard's helmet.",
]
const JAIL_LINES := [
    "%s is seized by the guard and thrown into the cells.",
    "%s is caught red-handed and marched to the barracks.",
]
const ESCAPE_LINES := [
    "%s has slipped his chains and left the cells empty. Bellmire's guard are livid.",
    "%s is gone from the cells. The lock was picked from the inside.",
]

var town: Node3D
var who: Townsfolk = null
var rng := RandomNumberGenerator.new()
var _state := "wait"            # wait | idle | prank | stalk | jailed
var _tick := 0.0
var _next_prank := 0.0          # game-time (seconds) of the next prank
var _next_kill := 0.0
var _release_at := 0.0
var _act_t := 0.0
var _victim: Townsfolk = null
var _theft := false
var _cell := Vector3.ZERO
var _jail_built := false
var kills := 0
var jailings := 0
var pranks := 0

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 3333

func _eco():
    return town.get("economy") if town else null

## seconds of game time since the start (days elapse in Economy)
func _now() -> float:
    var eco = _eco()
    if eco == null:
        return 0.0
    var d := float(eco.get("day"))
    return (d - 1.0) * float(Economy.DAY_SECONDS) + float(eco.hour()) / 24.0 * float(Economy.DAY_SECONDS)

func _hour_s() -> float:
    return float(Economy.DAY_SECONDS) / 24.0

func _shadow_door() -> Vector3:
    var v = town.get("valley")
    if v != null:
        var s: Dictionary = v.get("sites")
        if s.has("the Shadow Guild"):
            return (s["the Shadow Guild"] as Dictionary)["door"]
    return Vector3.INF

func _garrison_door() -> Vector3:
    var n = town.get("notables")
    if n != null and n.has_method("_garrison_door"):
        return (n._garrison_door() as Array)[0]
    return town.get("_market_pos")

func _say_feed(line: String) -> void:
    var feed = town.get("feed")
    if feed != null:
        (feed as Array).append(line)

func _spawn() -> void:
    var door := _shadow_door()
    if door == Vector3.INF or _eco() == null:
        return
    who = Townsfolk.new()
    who.role = "peasant"
    who.town = town
    who.model = KEY_MODEL
    who.tint = Color(0.34, 0.26, 0.50)
    who.size_k = 1.05
    who.speed = 6.6
    who.stay = false
    who.livery = Color(0.62, 0.40, 0.95)
    who.make_notable("Harbinger the Third", "Villain of the Shadow Guild")
    who.home = door
    who.home_in = Vector3.ZERO
    town.call("_put_folk", who, door + Vector3(0, 0, 1.5))
    var now := _now()
    _next_prank = now + _hour_s() * 1.0
    _next_kill = now + rng.randf_range(3.0, 4.0) * float(Economy.DAY_SECONDS)
    _build_jail()
    _state = "idle"
    print("[HARBINGER] spawned at ", door, " first kill in day ~", snappedf((_next_kill - now) / float(Economy.DAY_SECONDS), 0.1))

## the guard station's cells: four iron posts and a roof beside the barracks door
func _build_jail() -> void:
    if _jail_built:
        return
    # Mr E 15 Dec: a real Gaol building now exists (town._build_gaol); lock him in its first cell
    var gcs: Variant = town.get("gaol_cells")
    if gcs is Array and (gcs as Array).size() > 0:
        _cell = (gcs as Array)[0]
        _jail_built = true
        return
    var gd := _garrison_door()
    var base: Vector3 = town.call("keep_walkable", gd + Vector3(5.0, 0, 4.0))
    base.y = float(town.call("height_at", base.x, base.z))
    _cell = base
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.16, 0.16, 0.18)
    iron.metallic = 0.7
    iron.roughness = 0.5
    var root := Node3D.new()
    root.name = "GuardCells"
    root.position = base
    town.add_child(root)
    for sd in range(4):
        for k in range(4):
            var bar2 := MeshInstance3D.new()
            var cm2 := CylinderMesh.new()
            cm2.top_radius = 0.035
            cm2.bottom_radius = 0.035
            cm2.height = 2.4
            bar2.mesh = cm2
            bar2.material_override = iron
            var t := -1.2 + 0.8 * float(k)
            match sd:
                0: bar2.position = Vector3(t, 1.2, -1.2)
                1: bar2.position = Vector3(t, 1.2, 1.2)
                2: bar2.position = Vector3(-1.2, 1.2, t)
                3: bar2.position = Vector3(1.2, 1.2, t)
            root.add_child(bar2)
    var roof := MeshInstance3D.new()
    var rm := BoxMesh.new()
    rm.size = Vector3(2.7, 0.15, 2.7)
    roof.mesh = rm
    roof.material_override = iron
    roof.position = Vector3(0, 2.45, 0)
    root.add_child(roof)
    var sign_pos := base + Vector3(0, 0, 3.0)
    if town.has_method("_signpost"):
        town.call("_signpost", sign_pos, Vector3(0, 0, 1), "GUARD CELLS", iron, Color(0.9, 0.85, 0.7))
    _jail_built = true

func _near_guard(r: float) -> bool:
    for p in town.get("people"):
        if is_instance_valid(p) and p is Townsfolk and p != who and not (p is HeroBody) \
                and String((p as Townsfolk).role) == "guard" and not (p as Townsfolk).inside \
                and (p as Node3D).global_position.distance_to(who.global_position) < r:
            return true
    return false

func _go(dest: Vector3, wait := 8.0) -> void:
    who.stay = false
    who.leader = null
    who.stops = [[town.call("_snap", dest), Vector3.ZERO, wait]]
    who._stop_i = 0
    who._route = []
    who._wait = 0.0

func _town_spot() -> Vector3:
    var mp: Vector3 = town.get("_market_pos")
    return town.call("_near_market", rng, 16.0) if town.has_method("_near_market") else mp

func _pick_victim() -> Townsfolk:
    var pool: Array = []
    for p in town.get("people"):
        if is_instance_valid(p) and p is Townsfolk and not (p is HeroBody) and p != who \
                and (p as Townsfolk).notable_title == "" and not (p as Townsfolk).inside \
                and String((p as Townsfolk).role) != "guard" and String((p as Townsfolk).role) != "child":
            pool.append(p)
    if pool.is_empty():
        return null
    return pool[rng.randi() % pool.size()]

func _jail() -> void:
    _state = "jailed"
    jailings += 1
    _release_at = _now() + JAIL_DAYS * float(Economy.DAY_SECONDS)
    _victim = null
    who.stay = false
    who.shout_lines = []
    _go(_cell, 9999.0)
    _say_feed(_lore("jail", JAIL_LINES[rng.randi() % JAIL_LINES.size()] % who.person_name))
    print("[HARBINGER] jailed (#", jailings, ")")

## the Fixer's lore pool (data/lore_lines.json "harbinger_lines") first, the built-in line as fallback
func _lore(variant: String, fallback: String) -> String:
    return LorePool.pick("harbinger_lines", variant, {"name": who.person_name}, fallback)

func _escape() -> void:
    _say_feed(_lore("escape", ESCAPE_LINES[rng.randi() % ESCAPE_LINES.size()] % who.person_name))
    var door := _shadow_door()
    _go(door, 30.0)
    _state = "idle"
    _next_prank = _now() + _hour_s() * PRANK_HOURS
    print("[HARBINGER] escaped the cells")

func _process(delta: float) -> void:
    _tick -= delta
    if _tick > 0.0:
        return
    _tick = 0.5
    if town == null:
        return
    if who == null:
        _spawn()
        return
    if not is_instance_valid(who):
        return
    var now := _now()
    match _state:
        "jailed":
            if now >= _release_at:
                _escape()
        "idle":
            if now >= _next_kill:
                _victim = _pick_victim()
                if _victim != null:
                    _state = "stalk"
                    _act_t = 0.0
                else:
                    _next_kill = now + float(Economy.DAY_SECONDS)
            elif now >= _next_prank:
                _theft = rng.randf() < 0.3
                _go(_town_spot(), 6.0)
                _state = "prank"
                _act_t = 0.0
        "prank":
            _act_t += 0.5
            var near_stop: bool = who.stops.size() > 0 and who.global_position.distance_to((who.stops[0] as Array)[0]) < 3.0
            if near_stop or _act_t > 90.0:
                var pool: Array = THEFTS if _theft else PRANKS
                _say_feed(_lore("theft" if _theft else "prank", String(pool[rng.randi() % pool.size()]) % who.person_name))
                pranks += 1
                _next_prank = now + _hour_s() * PRANK_HOURS
                if _near_guard(10.0) and rng.randf() < (0.35 if _theft else 0.15):
                    _jail()
                else:
                    _go(_shadow_door(), 20.0)
                    _state = "idle"
        "stalk":
            if _victim == null or not is_instance_valid(_victim):
                _state = "idle"
                _next_kill = now + float(Economy.DAY_SECONDS)
                return
            _act_t += 0.5
            _go(_victim.global_position, 3.0)
            if who.global_position.distance_to(_victim.global_position) < 2.2 or _act_t > 120.0:
                if who.global_position.distance_to(_victim.global_position) < 4.0:
                    var nm := _victim.person_name
                    var role := String(_victim.role)
                    town.get("people").erase(_victim)
                    if _victim.has_meta("indoor_soul"):
                        town.set("indoor_souls", int(town.get("indoor_souls")) - 1)
                    _victim.queue_free()
                    kills += 1
                    _say_feed("%s the %s was found dead in the street. Whispers name %s." % [nm, role, who.person_name])
                    print("[HARBINGER] killed ", nm, " (#", kills, ")")
                    _next_kill = now + rng.randf_range(3.0, 4.0) * float(Economy.DAY_SECONDS)
                    _victim = null
                    if _near_guard(14.0):
                        _jail()
                    else:
                        _go(_shadow_door(), 20.0)
                        _state = "idle"
                else:
                    _victim = null
                    _state = "idle"
                    _next_kill = now + float(Economy.DAY_SECONDS) * 0.25
