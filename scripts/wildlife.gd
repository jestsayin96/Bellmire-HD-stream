extends Node
const Swings := preload("res://scripts/swings.gd")
## Wild animals of the valley (Mr E, Dec 15: "wolves and bears are supposed to be hostile enemies ... as many animals as
## you can add ... fantasy animals on the top layer, not in the town"). Everything here lives OUTSIDE the walls, in the
## woods, the Mire and out on the meadow:
##   hostile: wolf packs, dire wolves, bears, bog boars, bog brutes, shadow hounds - they hunt any hero who walks
##            within their reach, fight him, and a hero who beats one is paid for it (gold, xp, a kill);
##   shy:     deer, stags, foxes, and the fantasy kind (a unicorn, a spirit stag) - they bolt when a hero comes near.
## The town itself is off-limits to all of them. Models: the UAA animal pack and the farm animals.

const UAA := "res://assets/animals/uaa/"
const FARM := "res://assets/animals/"
const CR := "res://assets/animals/cr/"
const CP := "res://assets/animals/cp/"
## kind -> {file, scale, speed, run, hp, atk, hostile, tint, glow, aggro, roam, name, anim:{idle,walk,run,attack,death}, pay}
const KINDS := {
    "wolf": {"file": CR + "Wolf.glb", "scale": 0.95, "speed": 2.3, "run": 5.4, "hp": 46.0, "hostile": true, "aggro": 15.0, "roam": 20.0,
        "tex": [CR + "T_Wolf.png", CR + "T_Wolf_Black.png", CR + "T_Wolf_White.png"], "tint": Color(1, 1, 1), "name": "wolf", "pay": [10, 24], "anim": {"walk": "Walk", "run": "Run", "attack": "Bite"}},
    "dire": {"file": CR + "Warg.glb", "scale": 1.15, "speed": 2.2, "run": 5.6, "hp": 120.0, "hostile": true, "aggro": 18.0, "roam": 22.0,
        "tex": [CR + "T_Warg.png", CR + "T_Warg_Ash.png", CR + "T_Warg_Black.png"], "tint": Color(1, 1, 1), "name": "warg", "pay": [30, 60], "anim": {"walk": "Walk", "run": "Run", "attack": "Lunge"}},
    "bear": {"file": CR + "Bear.glb", "scale": 1.0, "speed": 1.7, "run": 4.4, "hp": 180.0, "hostile": true, "aggro": 13.0, "roam": 22.0,
        "tex": [CR + "T_Bear.png", CR + "T_Bear_Old.png"], "tint": Color(1, 1, 1), "name": "bear", "pay": [40, 80], "anim": {"walk": "Walk", "run": "Run", "attack": "Swipe"}},
    "frostbear": {"file": FARM + "PolarBear.glb", "scale": 2.6, "speed": 1.6, "run": 4.8, "hp": 320.0, "hostile": true, "aggro": 15.0, "roam": 22.0,
        "tint": Color(0.75, 0.9, 1.3), "glow": Color(0.3, 0.55, 1.0), "name": "frost bear", "pay": [90, 160], "anim": {"walk": "Walk", "run": "Walk", "attack": "Idle"}},
    "reindeer": {"file": FARM + "Reindeer.glb", "scale": 1.0, "speed": 1.8, "run": 6.0, "hp": 45.0, "hostile": false, "flee": 14.0, "roam": 24.0,
        "tint": Color(1.0, 1.0, 1.0), "name": "reindeer", "anim": {"walk": "Walk", "run": "Walk"}},
    "starhart": {"file": FARM + "Reindeer.glb", "scale": 1.3, "speed": 1.7, "run": 6.4, "hp": 70.0, "hostile": false, "flee": 16.0, "roam": 26.0,
        "tint": Color(0.7, 1.3, 1.6), "glow": Color(0.3, 0.9, 0.8), "name": "starhart", "anim": {"walk": "Walk", "run": "Walk"}},
    "ghoulwolf": {"file": CR + "ZombieWolf.glb", "scale": 1.0, "speed": 2.2, "run": 5.2, "hp": 90.0, "hostile": true, "aggro": 17.0, "roam": 22.0,
        "tex": [CR + "T_ZombieWolf.png", CR + "T_ZombieWolf_Dark.png", CR + "T_ZombieWolf_Pale.png"], "tint": Color(1, 1, 1), "glow": Color(0.15, 0.4, 0.15), "name": "ghoul wolf", "pay": [35, 70], "anim": {"walk": "Walk", "run": "Run", "attack": "Bite"}},
    "rhino": {"file": CR + "Rhino.glb", "scale": 1.0, "speed": 1.8, "run": 5.4, "hp": 260.0, "hostile": true, "aggro": 14.0, "roam": 22.0,
        "tex": [CR + "T_Rhino.png"], "tint": Color(1, 1, 1), "name": "woolly rhino", "pay": [80, 140], "anim": {"walk": "Walk", "run": "Charge", "attack": "Gore"}},
    "mammoth": {"file": CR + "Mammoth.glb", "scale": 0.95, "speed": 1.5, "run": 3.8, "hp": 700.0, "hostile": true, "aggro": 15.0, "roam": 22.0,
        "tex": [CR + "T_Mammoth.png", CR + "T_Mammoth_Dark.png"], "tint": Color(1, 1, 1), "name": "woolly mammoth", "pay": [150, 260], "anim": {"walk": "Walk", "run": "Run", "attack": "TuskSwipe"}},
    "spider": {"file": CR + "Spider.glb", "scale": 1.0, "speed": 1.9, "run": 4.8, "hp": 140.0, "hostile": true, "aggro": 14.0, "roam": 18.0,
        "tex": [CR + "T_Spider.png", CR + "T_Spider_Pale.png"], "tint": Color(1, 1, 1), "name": "giant spider", "pay": [50, 100], "anim": {"walk": "Walk", "run": "Run", "attack": "Bite"}},
    "boar": {"file": FARM + "Pig.glb", "scale": 0.16, "speed": 1.9, "run": 5.0, "hp": 62.0, "hostile": true, "aggro": 12.0, "roam": 18.0,
        "tint": Color(0.38, 0.30, 0.24), "name": "bog boar", "pay": [14, 30], "anim": {"walk": "Walk", "run": "Run", "attack": "Jump"}},
    "brute": {"file": UAA + "Bull.gltf", "scale": 0.46, "speed": 1.5, "run": 3.9, "hp": 300.0, "hostile": true, "aggro": 16.0, "roam": 20.0,
        "tint": Color(0.30, 0.46, 0.28), "glow": Color(0.25, 0.6, 0.3), "name": "bog brute", "pay": [70, 130], "anim": {"walk": "Walk", "run": "Gallop", "attack": "Attack_Headbutt"}},
    "hound": {"file": UAA + "Husky.gltf", "scale": 0.34, "speed": 2.4, "run": 5.8, "hp": 85.0, "hostile": true, "aggro": 17.0, "roam": 22.0,
        "tint": Color(0.10, 0.08, 0.12), "glow": Color(0.7, 0.05, 0.1), "name": "shadow hound", "pay": [35, 70], "anim": {"walk": "Walk", "run": "Gallop", "attack": "Attack"}},
    "deer": {"file": CR + "Deer.glb", "scale": 1.0, "speed": 1.9, "run": 6.0, "hp": 30.0, "hostile": false, "flee": 12.0, "roam": 22.0,
        "tex": [CR + "T_Deer.png"], "tint": Color(1, 1, 1), "name": "deer", "anim": {"walk": "Walk", "run": "Run"}},
    "stag": {"file": UAA + "Stag.gltf", "scale": 0.38, "speed": 1.8, "run": 6.2, "hp": 40.0, "hostile": false, "flee": 14.0, "roam": 22.0,
        "tint": Color(0.80, 0.66, 0.50), "name": "stag", "anim": {"walk": "Walk", "run": "Gallop"}},
    "fox": {"file": UAA + "Fox.gltf", "scale": 0.17, "speed": 2.2, "run": 6.4, "hp": 18.0, "hostile": false, "flee": 10.0, "roam": 20.0,
        "tint": Color(1.0, 0.82, 0.62), "name": "fox", "anim": {"walk": "Walk", "run": "Gallop"}},
    "eagle": {"file": CR + "Eagle.glb", "scale": 0.9, "speed": 1.2, "run": 7.5, "hp": 22.0, "hostile": false, "flee": 22.0, "roam": 30.0, "lift": 1.6,
        "tex": [CR + "T_Eagle.png", CR + "T_Eagle_Bald.png"], "tint": Color(1, 1, 1), "name": "golden eagle", "note": "Takes to the air when a hero comes near.", "anim": {"walk": "Walk", "run": "Fly"}},
    "goat": {"file": CR + "Goat.glb", "scale": 1.0, "speed": 1.6, "run": 6.4, "hp": 28.0, "hostile": false, "flee": 11.0, "roam": 20.0,
        "tex": [CR + "T_Goat.png", CR + "T_Goat_Pied.png", CR + "T_Goat_White.png"], "tint": Color(1, 1, 1), "name": "mountain goat", "anim": {"walk": "Walk", "run": "Run"}},
    "hen": {"file": CR + "Chicken.glb", "scale": 1.4, "speed": 1.2, "run": 4.6, "hp": 8.0, "hostile": false, "flee": 6.0, "roam": 12.0,
        "tex": [CR + "T_Chicken.png", CR + "T_Chicken_Black.png", CR + "T_Chicken_White.png"], "tint": Color(1, 1, 1), "name": "hen", "anim": {"walk": "Walk", "run": "Run"}},
    "turtle": {"file": CR + "Turtle.glb", "scale": 0.45, "speed": 0.7, "run": 1.6, "hp": 90.0, "hostile": false, "flee": 5.0, "roam": 10.0,
        "tex": [CR + "T_Turtle.png"], "tint": Color(1, 1, 1), "name": "giant turtle", "note": "Slow, armoured, harmless.", "anim": {"walk": "Walk", "run": "Walk"}},
    "cat": {"file": CP + "animal_cat.glb", "scale": 1.0, "speed": 1.3, "run": 5.6, "hp": 10.0, "hostile": false, "flee": 8.0, "roam": 14.0,
        "tint": Color(1, 1, 1), "name": "wild cat", "anim": {"idle": "idle", "walk": "walk", "run": "run", "death": "death"}},
    "kit": {"file": CP + "animal_fox.glb", "scale": 0.6, "speed": 1.5, "run": 5.8, "hp": 10.0, "hostile": false, "flee": 8.0, "roam": 14.0,
        "tint": Color(1.0, 0.9, 0.78), "name": "fox kit", "anim": {"idle": "idle", "walk": "walk", "run": "run", "death": "death"}},
    "owl": {"file": CP + "animal_owl.glb", "scale": 0.9, "speed": 1.0, "run": 4.6, "hp": 10.0, "hostile": false, "flee": 9.0, "roam": 14.0,
        "tint": Color(1, 1, 1), "name": "owl", "anim": {"idle": "idle", "walk": "walk", "run": "walk", "death": "death"}},
    "unicorn": {"file": FARM + "Horse.glb", "scale": 0.24, "speed": 1.8, "run": 7.0, "hp": 60.0, "hostile": false, "flee": 16.0, "roam": 26.0,
        "tint": Color(1.6, 1.6, 1.8), "glow": Color(0.55, 0.5, 0.9), "name": "unicorn", "anim": {"walk": "Walk", "run": "Run"}},
    "spirit": {"file": UAA + "Stag.gltf", "scale": 0.44, "speed": 1.7, "run": 6.6, "hp": 60.0, "hostile": false, "flee": 16.0, "roam": 26.0,
        "tint": Color(0.5, 0.8, 1.6), "glow": Color(0.2, 0.55, 1.0), "name": "spirit stag", "anim": {"walk": "Walk", "run": "Gallop"}},
}
## [kind, biome, count]
const LOD_FAR := 85.0              # metres from the camera past which an animal is not drawn or animated
const PLAN := [
    ["wolf", "greenwood", 4], ["wolf", "northwood", 4], ["wolf", "eastwood", 3], ["wolf", "southwood", 2],
    ["dire", "greenwood", 1], ["dire", "northwood", 1], ["dire", "eastwood", 1],
    ["bear", "greenwood", 2], ["bear", "northwood", 2], ["bear", "southwood", 1],
    ["boar", "swamp", 4], ["brute", "swamp", 2], ["hound", "footing", 3],
    ["spider", "swamp", 3], ["ghoulwolf", "footing", 2], ["rhino", "eastwood", 1], ["mammoth", "northwood", 1],
    ["deer", "greenwood", 3], ["deer", "northwood", 3], ["deer", "eastwood", 2], ["deer", "southwood", 2],
    ["stag", "northwood", 2], ["stag", "eastwood", 1], ["stag", "greenwood", 1],
    ["fox", "greenwood", 2], ["fox", "northwood", 2], ["fox", "eastwood", 2], ["fox", "southwood", 2],
    ["unicorn", "greenwood", 1], ["spirit", "eastwood", 1],
    ["eagle", "northwood", 1], ["eagle", "eastwood", 1], ["goat", "northwood", 3], ["goat", "eastwood", 2], ["hen", "greenwood", 3],
    ["turtle", "swamp", 2], ["cat", "southwood", 1], ["cat", "greenwood", 1], ["kit", "greenwood", 2], ["kit", "southwood", 1],
    ["owl", "greenwood", 1], ["owl", "northwood", 1], ["owl", "southwood", 1],
    ["frostbear", "northwood", 1], ["reindeer", "northwood", 3], ["reindeer", "eastwood", 2], ["starhart", "greenwood", 1],
    ["reindeer", "snowfield", 4], ["frostbear", "snowfield", 1], ["goat", "stonefell", 4], ["eagle", "stonefell", 1],
    ["deer", "highmeadow", 3], ["fox", "highmeadow", 1],
]
var town: Node3D
var rng := RandomNumberGenerator.new()
var animals: Array = []      # one dict per animal (see _make)
var kills := 0
var _built := false
var _t := 6.0
var _tick := 0.0
var _hunt_t := 80.0
var _respawn: Array = []     # [seconds left, plan entry index]

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 8642

## Creatures pack: the GLBs carry no texture, so lay the coat PNG over each body mesh
func _skin(n: Node, tex: Texture2D) -> void:
    if n is MeshInstance3D and tex != null and String(n.name).ends_with("Body"):
        var m := StandardMaterial3D.new()
        m.albedo_texture = tex
        m.roughness = 0.9
        (n as MeshInstance3D).material_override = m
    for c in n.get_children():
        _skin(c, tex)

func _tint(n: Node, col: Color, glow: Color) -> void:
    if n is MeshInstance3D:
        var mi: MeshInstance3D = n
        var m := mi.get_active_material(0)
        if m is StandardMaterial3D:
            var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
            d.albedo_color = d.albedo_color * col
            if glow.a > 0.0:
                d.emission_enabled = true
                d.emission = glow
                d.emission_energy_multiplier = 0.8
            mi.material_override = d
    for c in n.get_children():
        _tint(c, col, glow)

## inside (or hard against) the wall: nothing wild goes there
func _in_town(p: Vector3) -> bool:
    var wi: Dictionary = town.get("_wall_info")
    if wi == null or not wi.has("ax"):
        return false
    var ax := float(wi["ax"]) + 12.0
    var az := float(wi["az"]) + 12.0
    return pow(absf(p.x) / ax, 4.0) + pow(absf(p.z) / az, 4.0) < 1.0

## where an animal may stand while chasing: dry ground outside the town
func _walk_ok(p: Vector3) -> bool:
    if _in_town(p):
        return false
    if town.call("river_dist", p.x, p.z) < 8.8:      # Mr E 16 Dec: the water is drawn 8 m either side; deer stood in it
        return false
    if bool(town.call("in_scar", p)):
        return false
    return true

## where it may wander to: ... and not across a road
func _spot_ok(p: Vector3) -> bool:
    return _walk_ok(p) and float(town.call("road_dist", p)) > 3.0

## _spot_ok for a step being taken. road_dist walks every road segment (~0.5 ms) and ran for every
## walking animal every frame (~7 ms of a 15 ms frame). A road cannot come nearer than the ground walked,
## so the last answer stands until the animal has covered the margin it had.
func _step_ok(a: Dictionary, p: Vector3) -> bool:
    if not _walk_ok(p):
        return false
    if a.has("road_at") and p.distance_to(a["road_at"]) < float(a["road_d"]) - 3.0:
        return true
    var d := float(town.call("road_dist", p))
    a["road_at"] = p
    a["road_d"] = d
    return d > 3.0

func _biome_centre(name: String) -> Array:
    var v = town.get("valley")
    if v == null:
        return []
    if name == "footing":
        var sites: Dictionary = v.get("sites")
        if sites.has("the Old Footing"):
            return [(sites["the Old Footing"] as Dictionary)["pos"], 26.0]
        return []
    var b: Dictionary = v.get("biomes")
    if b != null and b.has(name):
        return b[name]
    return []

func _make(plan_i: int) -> void:
    var pe: Array = PLAN[plan_i]
    var k: String = pe[0]
    var d: Dictionary = KINDS[k]
    var bc := _biome_centre(String(pe[1]))
    if bc.is_empty():
        return
    var home: Vector3 = bc[0]
    var rad: float = float(bc[1])
    var p := Vector3.ZERO
    var ok := false
    for tries in range(40):
        var a := rng.randf() * TAU
        var r := sqrt(rng.randf()) * rad
        p = home + Vector3(cos(a) * r, 0, sin(a) * r)
        if _spot_ok(p):
            ok = true
            break
    if not ok:
        return
    var sc: PackedScene = load(String(d["file"]))
    if sc == null:
        return
    var n: Node3D = sc.instantiate()
    n.scale = Vector3.ONE * float(d["scale"])
    p.y = float(town.call("height_at", p.x, p.z))
    n.position = p
    n.name = "Wild_%s_%d" % [k, animals.size()]
    town.add_child(n)
    if d.has("tex"):
        var tl: Array = d["tex"]
        _skin(n, load(String(tl[rng.randi() % tl.size()])))
    _tint(n, d["tint"], d.get("glow", Color(0, 0, 0, 0)))
    var ap: AnimationPlayer = Rig.find(n)
    if ap:
        Rig.play(ap, String((d["anim"] as Dictionary).get("idle", "Idle")))
    n.set_meta("wild_kind", String(d["name"]))
    n.set_meta("wild_note", ("Hostile. " if bool(d["hostile"]) else "Shy. ") + String(d.get("note", "")))
    var ent := {"node": n, "ap": ap, "home": home, "roam": minf(float(d["roam"]), rad + 10.0), "goal": p, "speed": float(d["speed"]),
        "kind": k, "wait": rng.randf_range(0.0, 6.0), "moving": false, "state": "wander", "hp": float(d["hp"]), "max": float(d["hp"]),
        "target": null, "swing": 0.0, "plan": plan_i, "pace": "", "flee_t": 0.0}
    n.set_meta("wild", ent)
    animals.append(ent)

func _build() -> void:
    if town.get("valley") == null:
        return
    for i in range(PLAN.size()):
        for j in range(int((PLAN[i] as Array)[2])):
            _make(i)
    _built = true
    var hostile := 0
    for a in animals:
        if bool(KINDS[a["kind"]]["hostile"]):
            hostile += 1
    print("[WILDLIFE] ", animals.size(), " animals in the valley (", hostile, " hostile)")

func _play(a: Dictionary, which: String) -> void:
    var ap: AnimationPlayer = a["ap"]
    if ap == null or a["pace"] == which:
        return
    a["pace"] = which
    var an: Dictionary = KINDS[a["kind"]]["anim"]
    var clip := String(an.get("idle", "Idle"))
    if which == "walk":
        clip = String(an.get("walk", "Walk"))
    elif which == "run":
        clip = String(an.get("run", "Run"))
    elif which == "attack":
        clip = String(an.get("attack", "Idle"))
    elif which == "death":
        clip = String(an.get("death", "Death"))
        if not ap.has_animation(clip):
            _topple(a["node"], ap)      # Mr E 16 Dec: reindeer, starhart, frost bear ship no death clip and stood on
            return
    Rig.play(ap, clip)

## no death clip: stop where it is and roll onto its side
func _topple(n: Node3D, ap: AnimationPlayer) -> void:
    ap.pause()
    var side := 1.0 if rng.randf() < 0.5 else -1.0
    var tw := n.create_tween()
    tw.tween_property(n, "rotation:z", 1.45 * side, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.parallel().tween_property(n, "position:y", n.position.y + 0.25, 0.6)

func _heroes() -> Array:
    var out: Array = []
    var hs = town.get("heroes")
    if hs == null:
        return out
    for uid in (hs as Dictionary):
        var h = (hs as Dictionary)[uid]
        if is_instance_valid(h):
            out.append(h)
    return out

func _hero_level(h) -> int:
    var r = h.get("roster")
    if r == null:
        return 1
    var hd: Dictionary = r.get_hero(String(h.get("user_id")))
    return maxi(1, int(hd.get("level", 1)))

func _process(delta: float) -> void:
    if town == null:
        return
    if not _built:
        _t -= delta
        if _t <= 0.0:
            _t = 3.0
            var v = town.get("valley")
            if v != null and (v.get("sites") as Dictionary).has("the Old Footing") and not (v.get("biomes") as Dictionary).is_empty():
                _build()
        return
    # respawns
    for r in _respawn.duplicate():
        r[0] = float(r[0]) - delta
        if float(r[0]) <= 0.0:
            _respawn.erase(r)
            _make(int(r[1]))
    _tick -= delta
    var heroes := _heroes()
    var look := _tick <= 0.0
    if look:
        _tick = 0.45
    var cam: Camera3D = get_viewport().get_camera_3d() if look else null
    for a in animals.duplicate():
        var n: Node3D = a["node"]
        if not is_instance_valid(n):
            animals.erase(a)
            continue
        # Dec 15 perf: 68 skinned animals cost ~10+ ms of script time. An animal far from the camera is
        # hidden and its animation switched off (it still walks and hunts - only the drawing stops).
        if cam != null and a["state"] != "dead":
            var far := cam.global_position.distance_to(n.global_position) > LOD_FAR
            # Mr E 16 Dec: a beast in a fight with a hero is always drawn and animated - a fight nobody can see
            # must not pay out. (A hidden beast kept hunting and credited gold and Chronicle lines unseen.)
            var _tg = a["target"]
            if far and _tg != null and is_instance_valid(_tg) and not (_tg as Node).has_meta("wild"):
                far = false
            if far != bool(a.get("far", false)):
                a["far"] = far
                n.visible = not far
                var lap = Rig.find(n)
                if lap != null:
                    (lap as AnimationPlayer).active = not far
        var d: Dictionary = KINDS[a["kind"]]
        if a["state"] == "dead":
            a["wait"] = float(a["wait"]) - delta
            if float(a["wait"]) <= 0.0:
                n.queue_free()
                animals.erase(a)
            continue
        if bool(d["hostile"]):
            _hostile(a, n, d, delta, heroes, look)
        else:
            _shy(a, n, d, delta, heroes, look)
    _hunt_t -= delta
    if _hunt_t <= 0.0:
        _hunt_t = rng.randf_range(70.0, 130.0)
        _send_hunter(heroes)

## ------------------------------------------------------------------ the hunters
func _hostile(a: Dictionary, n: Node3D, d: Dictionary, delta: float, heroes: Array, look: bool) -> void:
    var pos := n.global_position
    if look:
        var tgt = a["target"]
        if tgt != null and (not is_instance_valid(tgt) or _in_town(tgt.global_position)
                or tgt.global_position.distance_to(a["home"]) > float(a["roam"]) + float(d["aggro"]) + 12.0):
            a["target"] = null
            a["state"] = "wander"
        if a["target"] == null:
            var best := float(d["aggro"])
            for h in heroes:
                var hp3: Vector3 = h.global_position
                if _in_town(hp3):
                    continue
                var dd := Vector2(hp3.x - pos.x, hp3.z - pos.z).length()
                if dd < best:
                    best = dd
                    a["target"] = h
                    a["state"] = "chase"
            if a["target"] == null and String(a["kind"]) != "boar" and Time.get_ticks_msec() >= int(a.get("fed_until", 0)):
                var pb := float(d["aggro"]) * 0.9
                for o in animals:
                    if o == a or o["state"] == "dead" or bool(KINDS[o["kind"]]["hostile"]) or ["unicorn", "spirit", "starhart"].has(String(o["kind"])):
                        continue
                    var on: Node3D = o["node"]
                    if not is_instance_valid(on):
                        continue
                    var od := Vector2(on.global_position.x - pos.x, on.global_position.z - pos.z).length()
                    if od < pb:
                        pb = od
                        a["target"] = on
                        a["state"] = "chase"
    if a["state"] == "chase" and is_instance_valid(a["target"]):
        var tp3: Vector3 = (a["target"] as Node3D).global_position
        var to := Vector3(tp3.x - pos.x, 0.0, tp3.z - pos.z)
        var dist := to.length()
        n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
        if dist > 2.0:
            _play(a, "run")
            var np := pos + to.normalized() * float(d["run"]) * delta
            if _walk_ok(np):
                np.y = float(town.call("height_at", np.x, np.z))
                n.global_position = np
        else:
            _play(a, "attack")
            a["swing"] = float(a["swing"]) - delta
            if float(a["swing"]) <= 0.0:
                a["swing"] = 1.5
                if (a["target"] as Node).has_meta("wild"):
                    _maul(a, d, (a["target"] as Node).get_meta("wild"))
                else:
                    _exchange(a, n, d, a["target"])
        return
    _wander(a, n, d, delta)

## a predator brings down a deer, stag, fox or unicorn
var _fx_t := 0.0
## a claw-swipe flash where a blow lands - at most one every 0.35 s so a pack fight stays light
func _claw_fx(at: Vector3) -> void:
    var now := Time.get_ticks_msec() / 1000.0
    if now - _fx_t < 0.35:
        return
    _fx_t = now
    Spells.fx(town as Node, "claw_swipe", at + Vector3(0, 0.9, 0), 0.7)

func _maul(a: Dictionary, d: Dictionary, prey: Dictionary) -> void:
    if prey.has("node") and is_instance_valid(prey["node"]):
        _claw_fx((prey["node"] as Node3D).global_position)
    prey["hp"] = float(prey["hp"]) - 16.0 - rng.randf_range(0.0, 10.0)
    if float(prey["hp"]) <= 0.0 and prey["state"] != "dead":
        prey["state"] = "dead"
        a["fed_until"] = Time.get_ticks_msec() + 110000
        prey["wait"] = 20.0
        _play(prey, "death")
        a["target"] = null
        a["state"] = "wander"
        # Mr E 16 Dec: beast against beast stays on screen only - the Chronicle is for Bellmire's people
        _respawn.append([rng.randf_range(120.0, 220.0), int(prey["plan"])])

## one round of the fight: the hero hits back for what a hero of his level hits for
func _exchange(a: Dictionary, n: Node3D, d: Dictionary, h) -> void:
    # the hero answers with a real swing, facing the beast; no swing on screen, no blow
    # Soak 18 Dec: nor from a hero who is not on screen - no unseen fight, no unseen pay
    if not n.is_visible_in_tree() or h == null or not is_instance_valid(h) or h.get("_anim") == null or not (h as Node3D).is_visible_in_tree():
        return
    var to: Vector3 = n.global_position - (h as Node3D).global_position
    (h as Node3D).rotation.y = atan2(to.x, to.z)
    var hd0: Dictionary = (h.get("roster") as Roster).get_hero(String(h.get("user_id"))) if h.get("roster") != null else {}
    a["hswing"] = int(a.get("hswing", 0)) + 1
    Rig.play(h._anim, Swings.clip(String(hd0.get("class", "knight")), int(a["hswing"])))
    _claw_fx(n.global_position)
    var lvl := _hero_level(h)
    a["hp"] = float(a["hp"]) - (7.0 + float(lvl) * 1.6 + rng.randf_range(0.0, 6.0))
    if rng.randf() < 0.14:
        town.call("chronicle_line", "A %s savages %s on the road." % [String(d["name"]), String(h.get("person_name"))], "town")
    if float(a["hp"]) <= 0.0:
        _die(a, n, d, h)

func _die(a: Dictionary, n: Node3D, d: Dictionary, h) -> void:
    a["state"] = "dead"
    a["wait"] = 5.0
    a["target"] = null
    a["pace"] = ""
    _play(a, "death")
    kills += 1
    var pay: Array = d.get("pay", [5, 12])
    var gold := maxi(2, int(round(float(rng.randi_range(int(pay[0]), int(pay[1]))) * 0.3)))   # Mr E 15 Dec: heroes levelled far too fast on valley hunts (a wolf paid ~17 gold AND ~17 xp)
    var r = h.get("roster")
    if r != null:
        r.award(String(h.get("user_id")), gold, r.kill_xp(String(h.get("user_id")), 1, mini(gold, 25)), 1)
    town.call("chronicle_line", "%s slew a %s and took %d gold off the carcass." % [String(h.get("person_name")), String(d["name"]), gold], "town")
    var pl: int = int(a["plan"])
    _respawn.append([rng.randf_range(150.0, 260.0), pl])

## ------------------------------------------------------------------ the shy ones
func _shy(a: Dictionary, n: Node3D, d: Dictionary, delta: float, heroes: Array, look: bool) -> void:
    var pos := n.global_position
    if look and float(a["flee_t"]) <= 0.0:
        for h in heroes:
            var hp3: Vector3 = h.global_position
            if Vector2(hp3.x - pos.x, hp3.z - pos.z).length() < float(d["flee"]) and not _in_town(pos):
                a["flee_t"] = 3.5
                var away := Vector3(pos.x - hp3.x, 0.0, pos.z - hp3.z).normalized()
                var g := pos + away * 22.0
                if _walk_ok(g) and Vector2(g.x - (a["home"] as Vector3).x, g.z - (a["home"] as Vector3).z).length() < float(a["roam"]) + 18.0:
                    a["goal"] = g
                else:
                    a["goal"] = (a["home"] as Vector3)
                break
    if float(a["flee_t"]) > 0.0:
        a["flee_t"] = float(a["flee_t"]) - delta
        var to: Vector3 = (a["goal"] as Vector3) - pos
        to.y = 0.0
        if to.length() > 1.0:
            _play(a, "run")
            var np := pos + to.normalized() * float(d["run"]) * delta
            if _walk_ok(np):
                np.y = float(town.call("height_at", np.x, np.z)) + float(d.get("lift", 0.0))
                n.global_position = np
                n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
            return
    _wander(a, n, d, delta)

func _wander(a: Dictionary, n: Node3D, d: Dictionary, delta: float) -> void:
    a["wait"] = float(a["wait"]) - delta
    var pos := n.global_position
    var to: Vector3 = (a["goal"] as Vector3) - pos
    to.y = 0.0
    if float(a["wait"]) > 0.0:
        _play(a, "idle")
        return
    if to.length() < 0.8:
        a["wait"] = rng.randf_range(4.0, 12.0)
        for tries in range(12):
            var ang := rng.randf() * TAU
            var rr := rng.randf_range(3.0, float(a["roam"]))
            var g := (a["home"] as Vector3) + Vector3(cos(ang) * rr, 0, sin(ang) * rr)
            if _spot_ok(g):
                a["goal"] = g
                break
        return
    _play(a, "walk")
    var dir := to.normalized()
    var np := pos + dir * float(a["speed"]) * delta
    if not _step_ok(a, np):
        a["goal"] = pos
        return
    np.y = float(town.call("height_at", np.x, np.z))
    n.global_position = np
    n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))

## now and then an idle hero goes out after the nearest pack he can reach (not mid-raid, not mid-rally)
func _send_hunter(heroes: Array) -> void:
    var rd = town.get("raids")
    if rd != null and not (rd.get("raiders") as Array).is_empty():
        return
    var ry = town.get("rally")
    if ry != null and bool(ry.get("active")):
        return
    var best_a = null
    var best_d := 1e9
    var mk: Vector3 = town.get("_market_pos")
    for a in animals:
        if a["state"] == "dead" or not bool(KINDS[a["kind"]]["hostile"]):
            continue
        var n: Node3D = a["node"]
        if not is_instance_valid(n):
            continue
        var dd := Vector2(n.global_position.x - mk.x, n.global_position.z - mk.z).length()
        if dd < best_d and dd < 330.0:
            best_d = dd
            best_a = a
    if best_a == null:
        return
    for h in heroes:
        if String(h.get("errand")) != "" or _in_town(h.global_position) == false:
            continue
        var tn: Node3D = best_a["node"]
        var dest: Vector3 = tn.global_position + (mk - tn.global_position).normalized() * 6.0
        dest = town.call("keep_walkable", dest) as Vector3
        h.call("go", dest, "hunt", func(): h.set("errand", ""))
        town.call("chronicle_line", "%s sets out after the %ss beyond the walls." % [String(h.get("person_name")), String(KINDS[best_a["kind"]]["name"])], "town")
        return
