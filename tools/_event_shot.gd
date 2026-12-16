extends SceneTree
## Town sky and events, one screenshot each. -> renders/events/
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 20, 30)
var _aim := Vector3.ZERO
var _clock := 0.5
var _hold_raid := true

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/events"))
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var eco = _t.get("economy")
        if eco:
            eco.clock = _clock
            eco._dis_cool = 1e9
        var rd = _t.get("raids")
        if rd and _hold_raid:
            rd.set("_raid_t", 9999.0)
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _save(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    img.save_png(ProjectSettings.globalize_path("res://renders/events/%s.png" % k))
    print("[EV] ", k, " fps=", Engine.get_frames_per_second())

func _run() -> void:
    for i in 60:
        await process_frame
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 55.0
    root.get_window().size = Vector2i(1920, 1080)
    _pos = Vector3(0, 16, 30)
    _aim = Vector3(0, 2, 0)
    await _wait(6.0)
    var day = _t.get("daylight")
    var only := OS.get_environment("EV_ONLY")
    if only == "" or only.contains("sky"):
        for pair: Array in [["night", 0.0], ["dawn", 0.25], ["noon", 0.5], ["dusk", 0.75]]:
            _clock = pair[1]
            await _wait(3.0)
            await _save("time_" + String(pair[0]))
        _clock = 0.5
        for w: String in ["clear", "overcast", "rain", "snow", "thunder"]:
            if day != null and day.WEATHERS.has(w):
                day.set_weather(w, true)
            else:
                _t.call("_weather_state", "clear", 0.0)
                _t.call("_weather_state", w, 0.9)
            await _wait(5.0)
            await _save("weather_" + w)
        if day != null:
            day.set_weather("clear", true)
    if only == "" or only.contains("town"):
        _t.call("start_festival", "market")
        await _wait(2.0)
        await _save("festival")
        _clock = 0.0
        await _wait(3.0)
        await _save("festival_night")
        _clock = 0.5
        var rd = _t.get("raids")
        var f: Node3D = rd.call("_fire", Vector3(8, 0, -8))
        _t.add_child(f)
        await _wait(3.0)
        _pos = Vector3(8, 9, 6)
        _aim = Vector3(8, 1, -8)
        await _wait(1.0)
        await _save("fire")
        _pos = Vector3(0, 16, 30)
        _aim = Vector3(0, 2, 0)
        _t.call("_screen_shockwave")
        await _wait(0.25)
        await _save("shockwave")
        _hold_raid = false
        rd.call("raid", "bits_summon")     # the paid host skips the level gate
        await _wait(8.0)
        var alive: Array = []
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n is Node3D and String(n.get_script().get_global_name() if n.get_script() else "") == "Monster":
                alive.append(n)
        print("[EV] raiders on the field=", alive.size(), " first at=", alive[0].global_position if alive.size() else null)
        if alive.size():
            var c: Vector3 = alive[0].global_position
            _pos = c + Vector3(8, 9, 12)
            _aim = c
            await _wait(1.0)
        await _save("raid")
        print("[EV] raid active=", rd.get("active") if rd.get("active") != null else rd.get("raid"))
    quit()
