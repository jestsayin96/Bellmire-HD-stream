extends SceneTree
## aerial shots: the town in six straight-down tiles, then every landmark and valley site at a slant
var t: Node3D
var cam: Camera3D
var pos := Vector3(0, 80, 1)
var aim := Vector3.ZERO

func _initialize() -> void:
    t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/layout"))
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
        for l: Node3D in root.find_children("*", "Label3D", true, false):
            l.visible = false
    return false

func _save(k: String) -> void:
    for i in 25:
        await process_frame
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    img.save_png(ProjectSettings.globalize_path("res://renders/layout/%s.png" % k))
    print("[SHOT] ", k, " at ", aim.snapped(Vector3.ONE))

func _run() -> void:
    for i in 500:
        await process_frame
    cam = Camera3D.new()
    t.add_child(cam)
    cam.fov = 55.0
    cam.far = 2000.0
    root.get_window().size = Vector2i(1920, 1080)
    var n := 0
    for z: float in [-55.0, 55.0]:
        for x: float in [-120.0, 0.0, 120.0]:
            aim = Vector3(x, 0, z)
            pos = Vector3(x, 118, z + 6.0)
            await _save("town_%d" % n)
            n += 1
    var spots := {}
    var lm: Dictionary = t.get("landmarks")
    for k: String in lm:
        var p: Vector3 = lm[k][0]
        if absf(p.x) > 178.0 or absf(p.z) > 100.0 or k.contains("mill") or k.contains("mine") or k.contains("gaol") or k.contains("barracks") or k.contains("tower"):
            spots[k] = p
    var v = t.get("valley")
    if v:
        for k: String in v.get("sites"):
            var s = v.get("sites")[k]
            spots[k] = s["pos"] if s is Dictionary else s
    var hub = t.get("hub_stand")
    if hub is Vector3 and hub != Vector3.ZERO:
        spots["logistics_hub"] = hub
    spots["archery_range"] = Vector3(-157, 0, -55)
    print("[SHOT] spots ", spots.keys())
    for k: String in spots:
        var p: Vector3 = spots[k]
        p.y = t.height_at(p.x, p.z)
        aim = p + Vector3(0, 2, 0)
        pos = p + Vector3(20, 28, 30)
        await _save("site_" + k.to_lower().replace(" ", "_").replace("'", ""))
    # the floating rocks the audit flagged
    for spot: Vector3 in [Vector3(252, 8, -62), Vector3(28, 3, -284)]:
        aim = spot
        pos = spot + Vector3(-14, 4, 16)
        await _save("rocks_%d" % int(spot.x))
    quit()
