extends SceneTree
## close looks at what the audit flagged, and the Gaol, the tower guards and the Logistics Hub
var t: Node3D
var cam: Camera3D
var pos := Vector3(0, 8, 8)
var aim := Vector3.ZERO

func _initialize() -> void:
    t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(t)
    _run()

func _process(_d: float) -> bool:
    if cam:
        var rd = t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        var eco = t.get("economy")
        if eco:
            eco.clock = 0.5
        cam.make_current()
        cam.global_position = pos
        cam.look_at(aim, Vector3.UP)
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _run() -> void:
    for i in 600:
        await process_frame
    cam = Camera3D.new()
    t.add_child(cam)
    cam.fov = 50.0
    root.get_window().size = Vector2i(1920, 1080)
    var spots := [["candle", Vector3(53, 2, -24), Vector3(4, 2, 5)], ["workbench", Vector3(-53, 1.2, 69), Vector3(5, 3, 6)],
            ["b031", Vector3(0, 0, 0), Vector3(14, 16, 18)], ["b035", Vector3(0, 0, 0), Vector3(14, 16, 18)],
            ["road_trees", Vector3(-163, 0, 96), Vector3(2, 24, 12)], ["hub", t.get("hub_stand"), Vector3(10, 9, 14)]]
    var auth: Array = t.get("_auth").get("buildings", [])
    for s: Array in spots:
        for b: Dictionary in auth:
            if b["id"] == s[0]:
                s[1] = Vector3(float(b["pos"][0]), 0, float(b["pos"][1]))
    var guards := 0
    var high: Array = []
    for n: Node3D in t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null and n.global_position.y > 3.0 and n.global_position.y < 100.0:
            high.append(n)
    for k in mini(2, high.size()):
        spots.append(["tower_guard_%d" % k, high[k].global_position, Vector3(6, 4, 8)])
    spots.append(["gaol_cells", Vector3(162.5, 0, 26.0), Vector3(-9, 8, 11)])
    var jail: Array = t.find_children("*aol*", "Node3D", true, false) + t.find_children("*ail*", "Node3D", true, false)
    var lm: Dictionary = t.get("landmarks")
    print("[SPOT] high people=", high.size(), " gaol nodes=", jail.map(func(n): return n.name).slice(0, 5), " landmarks=", lm.keys())
    for k: String in lm:
        if k.contains("gaol") or k.contains("jail") or k.contains("prison") or k.contains("barracks"):
            spots.append(["lm_" + k, lm[k][0], Vector3(12, 11, 16)])
    for s: Array in spots:
        var p: Vector3 = s[1]
        if p.y < 0.5:
            p.y = t.height_at(p.x, p.z)
        aim = p + Vector3(0, 1, 0)
        pos = p + s[2]
        for i in 30:
            await process_frame
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        img.resize(640, 360)
        img.save_png(ProjectSettings.globalize_path("res://renders/layout/spot_%s.png" % s[0]))
        print("[SPOT] ", s[0], " ", p.snapped(Vector3.ONE))
    quit()
