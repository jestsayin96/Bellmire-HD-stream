extends Node
## Wild animals of the valley: wolf packs and a bear around the Ashwood, deer by the
## Old Footing. They wander their own ground, never into the river, the roads' middle
## or the town. (Mr E, Dec 15: "do we have wild bears, wild wolves?" - hunting jobs
## for them live in the town jobs board data.) Models: the UAA animal pack.

const UAA := "res://assets/animals/uaa/"
# kind -> [file, scale, speed, count, home site, roam, tint]
const KINDS := {
    "wolf": ["Wolf.gltf", 0.27, 2.4, 4, "the Ashwood", 18.0, Color(0.62, 0.62, 0.66)],
    "bear": ["Bull.gltf", 0.27, 1.7, 1, "the Ashwood", 22.0, Color(0.30, 0.20, 0.14)],
    "deer": ["Deer.gltf", 0.34, 1.9, 4, "the Old Footing", 20.0, Color(0.85, 0.72, 0.55)],
}
var town: Node3D
var rng := RandomNumberGenerator.new()
var animals: Array = []      # [{node, ap, home, roam, goal, speed, kind, wait}]
var _built := false
var _t := 6.0

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 8642

func _tint(n: Node, col: Color) -> void:
    if n is MeshInstance3D:
        var mi: MeshInstance3D = n
        var m := mi.get_active_material(0)
        if m is StandardMaterial3D:
            var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
            d.albedo_color = d.albedo_color * col
            mi.material_override = d
    for c in n.get_children():
        _tint(c, col)

func _spot_ok(p: Vector3) -> bool:
    if town.call("river_dist", p.x, p.z) < 7.0:
        return false
    if float(town.call("road_dist", p)) < 3.0:
        return false
    if bool(town.call("in_scar", p)):
        return false
    return true

func _build() -> void:
    var v = town.get("valley")
    if v == null:
        return
    var sites: Dictionary = v.get("sites")
    for k in KINDS:
        var d: Array = KINDS[k]
        if not sites.has(String(d[4])):
            continue
        var home: Vector3 = (sites[String(d[4])] as Dictionary)["pos"]
        # the Ashwood camp is the woodcutters' - keep the beasts a way off in the trees
        for i in range(int(d[3])):
            var p := Vector3.ZERO
            var ok := false
            for tries in range(30):
                var a := rng.randf() * TAU
                var r := rng.randf_range(10.0, float(d[5]))
                p = home + Vector3(cos(a) * r, 0, sin(a) * r)
                if _spot_ok(p):
                    ok = true
                    break
            if not ok:
                continue
            var sc: PackedScene = load(UAA + String(d[0]))
            if sc == null:
                continue
            var n: Node3D = sc.instantiate()
            n.scale = Vector3.ONE * float(d[1])
            p.y = float(town.call("height_at", p.x, p.z))
            n.position = p
            n.name = "Wild_%s_%d" % [k, i]
            town.add_child(n)
            _tint(n, d[6])
            var ap: AnimationPlayer = Rig.find(n)
            if ap:
                Rig.play(ap, "Idle")
            animals.append({"node": n, "ap": ap, "home": home, "roam": float(d[5]), "goal": p, "speed": float(d[2]),
                "kind": k, "wait": rng.randf_range(0.0, 6.0), "moving": false})
    _built = true
    print("[WILDLIFE] ", animals.size(), " animals in the valley")

func _process(delta: float) -> void:
    if town == null:
        return
    if not _built:
        _t -= delta
        if _t <= 0.0:
            _t = 3.0
            if town.get("valley") != null and (town.get("valley").get("sites") as Dictionary).has("the Old Footing"):
                _build()
        return
    for a in animals:
        var n: Node3D = a["node"]
        if not is_instance_valid(n):
            continue
        if n.global_position.distance_to(town.get("_market_pos")) > 250.0 and false:
            continue
        a["wait"] -= delta
        var pos := n.global_position
        var to: Vector3 = (a["goal"] as Vector3) - pos
        to.y = 0.0
        if a["wait"] > 0.0:
            if a["moving"]:
                a["moving"] = false
                if a["ap"]:
                    Rig.play(a["ap"], "Idle")
            continue
        if to.length() < 0.8:
            # pick the next place to go: somewhere on its own ground
            a["wait"] = rng.randf_range(4.0, 12.0)
            var g := Vector3.ZERO
            for tries in range(12):
                var ang := rng.randf() * TAU
                var rr := rng.randf_range(3.0, float(a["roam"]))
                g = (a["home"] as Vector3) + Vector3(cos(ang) * rr, 0, sin(ang) * rr)
                if _spot_ok(g):
                    a["goal"] = g
                    break
            continue
        if not a["moving"]:
            a["moving"] = true
            if a["ap"]:
                Rig.play(a["ap"], "Walk")
        var dir := to.normalized()
        var np := pos + dir * float(a["speed"]) * delta
        if not _spot_ok(np):
            a["goal"] = pos
            continue
        np.y = float(town.call("height_at", np.x, np.z))
        n.global_position = np
        n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))
