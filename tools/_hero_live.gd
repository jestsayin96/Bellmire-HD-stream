extends SceneTree
## Real heroes in the live town and in a delve, with whatever flags the environment sets.
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var rd = _t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _shot(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    var tag := "new" if OS.get_environment("UBH_ON") == "1" else "old"
    img.save_png(ProjectSettings.globalize_path("res://renders/heroes/live_%s_%s.png" % [tag, k]))

func _run() -> void:
    for i in 60:
        await process_frame
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 55.0
    root.get_window().size = Vector2i(1920, 1080)
    await _wait(5.0)
    var roster = _t.get("roster")
    var ids: Array = []
    var classes := ["knight", "barbarian", "rogue", "ranger", "mage"]
    for k in 5:
        var h: Dictionary = roster.fresh("live%d" % k, "Hero%d" % k, classes[k], "human")
        h["weapon"] = 3
        h["armour"] = 3
        h["oil"] = 5
        ids.append("live%d" % k)
    var Body = load("res://scripts/hero_body.gd")
    var made: Array = []
    for k in 5:
        var b: Node3D = Body.new()
        b.setup(roster, ids[k])
        b.town = _t
        b.stay = true
        _t.add_child(b)
        b.global_position = Vector3((k - 2) * 2.0, 0, 9)
        made.append(b)
    await _wait(3.0)
    var real := 0
    for b: Node3D in made:
        if b.get("_mdl") != null and (b.get("_mdl") as Node).has_meta("universal"):
            real += 1
    print("[LIVE] heroes=", made.size(), " realistic=", real)
    var p := deg_to_rad(-48.0)
    _aim = Vector3(0, 1.0, 9)
    _pos = _aim + Vector3(0, -sin(p), cos(p)) * 34.0
    await _wait(1.0)
    await _shot("town_rts")
    _pos = _aim + Vector3(0, -sin(p), cos(p)) * 13.0
    await _wait(1.0)
    await _shot("town_close")
    if OS.get_environment("LIVE_FPS") != "":
        var folk := 0
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("person_name") != null and n.get("_mdl") != null and (n.get("_mdl") as Node).has_meta("universal"):
                folk += 1
        _pos = Vector3(0, 1.0, -4) + Vector3(0, -sin(p), cos(p)) * 45.0
        _aim = Vector3(0, 1.0, -4)
        await _wait(8.0)
        var t0 := Time.get_ticks_usec()
        var f0 := Engine.get_process_frames()
        await _wait(60.0)
        print("[LIVE-FPS] realistic bodies in town=", folk, " fps=",
                snappedf((Engine.get_process_frames() - f0) / ((Time.get_ticks_usec() - t0) / 1e6), 0.1),
                " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
        await _shot("fps")
        quit()
        return
    for b: Node3D in made:
        b.queue_free()
    var d: Node = load("res://scripts/delve.gd").new()
    d.set("town", _t)
    d.set("roster", roster)
    d.set("start_floor", 3)
    _t.set("delve", d)
    _t.add_child(d)
    d.start(ids)
    for m: Dictionary in d.party:
        m["max"] = 100000.0
        m["hp"] = 100000.0
    var waited := 0.0
    while waited < 40.0 and (d.dun == null or not is_instance_valid(d.dun) or not d.dun.info.has("entry")):
        await _wait(0.5)
        waited += 0.5
    for k in 3:
        await _wait(9.0)
        var mid := Vector3.ZERO
        var n := 0
        for m: Dictionary in d.party:
            if is_instance_valid(m["body"]):
                mid += (m["body"] as Node3D).global_position
                n += 1
        _aim = mid / maxf(1, n) + Vector3(0, 0.8, 0)
        _pos = _aim + Vector3(0, -sin(p), cos(p)) * 12.0
        await _wait(0.3)
        await _shot("delve_%d" % k)
    print("[LIVE] delve floor=", d.floor_no, " state=", d.state, " kills=", d._kills)
    quit()
