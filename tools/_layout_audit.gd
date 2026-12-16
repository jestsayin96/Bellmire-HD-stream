extends SceneTree
## World layout audit on the live town: buildings against each other, roads, wall and gates; doors
## against their street; ground under them; trees in roads and yards; things floating or buried.
var t: Node3D

func _initialize() -> void:
    t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(t)
    _run()

func _poly(p: Dictionary) -> PackedVector2Array:
    var hb: Array = t.get("_house_box").get(String(p.get("shape", "a")), [Vector2(5, 5), Vector2.ZERO])
    var he: Vector2 = hb[0]
    var off: Vector2 = hb[1]
    var yaw := float(p["yaw"])
    var ax := Vector2(cos(yaw), -sin(yaw))
    var az := Vector2(sin(yaw), cos(yaw))
    var pos: Vector3 = p["pos"]
    var c := Vector2(pos.x, pos.z) + ax * off.x + az * off.y
    return PackedVector2Array([c - ax * he.x - az * he.y, c + ax * he.x - az * he.y, c + ax * he.x + az * he.y, c - ax * he.x + az * he.y])

func _area(a: PackedVector2Array, b: PackedVector2Array) -> float:
    var total := 0.0
    for poly: PackedVector2Array in Geometry2D.intersect_polygons(a, b):
        var s := 0.0
        for i in poly.size():
            s += poly[i].cross(poly[(i + 1) % poly.size()])
        total += absf(s) * 0.5
    return total

func _strip(a: Vector3, b: Vector3, hw: float) -> PackedVector2Array:
    var p := Vector2(a.x, a.z)
    var q := Vector2(b.x, b.z)
    var n := (q - p).normalized().orthogonal() * hw
    return PackedVector2Array([p + n, q + n, q - n, p - n])

func _name(p: Dictionary, i: int) -> String:
    var pos: Vector3 = p["pos"]
    var id := "#%d" % i
    var auth: Array = t.get("_auth").get("buildings", [])
    for b: Dictionary in auth:
        if Vector2(float(b["pos"][0]) - pos.x, float(b["pos"][1]) - pos.z).length() < 0.1:
            id = String(b["id"])
    return "%s %s (%.0f, %.0f)" % [id, p.get("landmark", p.get("shape")), pos.x, pos.z]

func _run() -> void:
    for i in 700:
        await process_frame
    var plots: Array = t.get("plots")
    var roads: Array = t.get("_road_segs")
    var polys: Array = []
    for p: Dictionary in plots:
        polys.append(_poly(p))
    print("[AUDIT] buildings=", plots.size(), " road segments=", roads.size())
    for i in plots.size():
        var p: Dictionary = plots[i]
        var poly: PackedVector2Array = polys[i]
        var nm := _name(p, i)
        for j in range(i + 1, plots.size()):
            var a := _area(poly, polys[j])
            if a > 1.0:
                print("[AUDIT] OVERLAP ", nm, " | ", _name(plots[j], j), " area=", snappedf(a, 0.1), " m2")
        for k in roads.size():
            var sg: Array = roads[k]
            var a := _area(poly, _strip(sg[0], sg[1], float(sg[2])))
            if a > 1.0:
                print("[AUDIT] ON-ROAD ", nm, " road seg ", k, " ", sg[0], "->", sg[1], " area=", snappedf(a, 0.1), " m2")
        # ground: how far the surface varies under the footprint
        var lo := 1e9
        var hi := -1e9
        for c: Vector2 in poly:
            var h: float = t.height_at(c.x, c.y)
            lo = minf(lo, h)
            hi = maxf(hi, h)
        var base: float = t.height_at((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
        if hi - base > 0.6 or base - lo > 0.6:
            print("[AUDIT] GROUND ", nm, " ground varies ", snappedf(lo - base, 0.1), "..+", snappedf(hi - base, 0.1), " m under it")
        # door: does the front look toward the nearest road?
        var pos := Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
        var best := 1e9
        var at := Vector2.ZERO
        for sg: Array in roads:
            var q := Geometry2D.get_closest_point_to_segment(pos, Vector2(sg[0].x, sg[0].z), Vector2(sg[1].x, sg[1].z))
            if pos.distance_to(q) < best:
                best = pos.distance_to(q)
                at = q
        var fwd := Vector2(sin(float(p["yaw"])), cos(float(p["yaw"])))
        if best < 25.0 and best > 0.5 and fwd.dot((at - pos) / best) < 0.2 and not p.get("back", false):
            print("[AUDIT] DOOR-AWAY ", nm, " nearest road ", snappedf(best, 0.1), " m, facing dot=", snappedf(fwd.dot((at - pos) / best), 0.01))
    # trees / rocks in a road or a building, and anything floating or buried
    var floating := {}
    var buried := {}
    var in_road: Array = []
    var in_house: Array = []
    for c: Node in t.get_children():
        if not (c is Node3D) or (c as Node3D).global_position.y < -50.0 or (c as Node3D).global_position.y > 150.0:
            continue
        if c.get("person_name") != null or String(c.name).begins_with("Wild_"):
            continue
        var n := c as Node3D
        var src := String(n.scene_file_path).get_file()
        var label := src if src != "" else String(n.name)
        var low := label.to_lower()
        var q := n.global_position
        if (low.contains("tree") or low.contains("rock") or low.contains("pine") or low.contains("birch")) and absf(q.x) < 200.0 and absf(q.z) < 120.0:
            if t.road_dist(q) < -0.3:
                in_road.append("%s (%.0f, %.0f)" % [label, q.x, q.z])
            for i in polys.size():
                if Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), polys[i]):
                    in_house.append("%s in %s" % [label, _name(plots[i], i)])
        var meshes := n.find_children("*", "MeshInstance3D", true, false)
        if n is MeshInstance3D:
            meshes.append(n)
        if meshes.is_empty() or meshes.size() > 80:
            continue
        var box := AABB()
        var first := true
        for mi: MeshInstance3D in meshes:
            if mi.mesh == null or not mi.visible:
                continue
            var b: AABB = mi.global_transform * mi.get_aabb()
            box = b if first else box.merge(b)
            first = false
        if first or box.size.x > 30.0 or box.size.z > 30.0 or src == "":
            continue
        var ctr := box.get_center()
        var g: float = t.height_at(ctr.x, ctr.z)
        if box.position.y > g + 1.2 and t.river_dist(ctr.x, ctr.z) > 12.0:
            var key := label
            floating[key] = floating.get(key, []) + ["(%.0f, %.1f, %.0f) gap %.1f" % [ctr.x, box.position.y, ctr.z, box.position.y - g]]
        elif box.end.y < g - 0.05:
            buried[label] = buried.get(label, []) + ["(%.0f, %.0f) top %.2f below ground" % [ctr.x, ctr.z, g - box.end.y]]
    print("[AUDIT] TREES-IN-ROAD ", in_road.size(), " ", in_road.slice(0, 20))
    print("[AUDIT] TREES-IN-HOUSE ", in_house.size(), " ", in_house.slice(0, 20))
    for k: String in floating:
        print("[AUDIT] FLOATING ", k, " x", floating[k].size(), " ", floating[k].slice(0, 3))
    for k: String in buried:
        print("[AUDIT] BURIED ", k, " x", buried[k].size(), " ", buried[k].slice(0, 3))
    var lane: Array = []
    for c: Node in t.get_children():
        if c is Node3D and String(c.name).find("Tree") >= 0 and not c.is_queued_for_deletion():
            var q: Vector3 = (c as Node3D).position
            if q.x > -166.0 and q.x < -148.0 and q.z > -70.0 and q.z < -40.0:
                lane.append(q)
    print("[AUDIT] archery lane trees=", lane)
    quit()
