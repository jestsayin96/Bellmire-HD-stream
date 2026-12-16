extends SceneTree
## load the town, wait for the startup [BODIES] lines; then bring on the late arrivals (a viewer's
## hero, adventurers, a raid) and count again. CENSUS_SHOT=1 (windowed) also films the town.
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3.ZERO
var _aim := Vector3.ZERO

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _shot(k: String, aim: Vector3, dist: float) -> void:
    var p := deg_to_rad(-48.0)
    _aim = aim
    _pos = aim + Vector3(0, -sin(p), cos(p)) * dist
    await _wait(1.5)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://renders/heroes/census_%s.png" % k))

func _run() -> void:
    await _wait(14.0)
    var roster = _t.get("roster")
    for k in 3:
        var id := "census%d" % k
        roster.fresh(id, "Viewer%d" % k, ["knight", "warden", "mage"][k], "human")
        _t.call("_raise", id)
    var adv = _t.get("adventurers")
    if adv:
        for k in 3:
            adv.make("", false)
    var rd = _t.get("raids")
    if rd:
        rd.call("raid", "bits_summon")
    await _wait(10.0)
    print("[BODIES] ---- after late arrivals")
    await load("res://scripts/body_census.gd").run(_t)
    if OS.get_environment("CENSUS_SHOT") != "":
        _cam = Camera3D.new()
        _t.add_child(_cam)
        _cam.fov = 55.0
        root.get_window().size = Vector2i(1920, 1080)
        await _shot("town_wide", Vector3(0, 0, -4), 120.0)
        await _shot("square_wide", Vector3(0, 1, -4), 45.0)
        await _shot("square_close", Vector3(0, 1, -2), 16.0)
        var kp: Array = []
        for n: Node3D in _t.find_children("*", "Node3D", true, false):
            if n.get("notable_title") != null and String(n.get("notable_title")) != "" and n.visible:
                kp.append(n)
        if kp.size():
            await _shot("notable_close", (kp[0] as Node3D).global_position + Vector3(0, 1, 0), 9.0)
    quit()
