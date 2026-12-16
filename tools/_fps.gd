extends Node
## Live-town frame cost, inside a normal launch (town.gd adds it when JESTS_FPS is set), so the camera,
## Twitch, wildlife and weather are the game's own. JESTS_FPS=live measures the town as it is;
## JESTS_FPS=raid starts a raid first (use with JESTS_NO_TWITCH=1). Then one thing at a time is off.
var _t: Node3D

func _ready() -> void:
    _t = get_parent() as Node3D
    _run()

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await get_tree().process_frame

func _bodies() -> Array:
    var out: Array = []
    for n: Node in _t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null and n.get("_mdl") != null and n.get("_mdl") is Node3D:
            out.append(n)
    return out

func _measure(name: String, secs := 15.0) -> void:
    await _wait(3.0)
    var vp := get_tree().root.get_viewport_rid()
    var n := 0
    var sum := {"proc": 0.0, "phys": 0.0, "rcpu": 0.0, "gpu": 0.0, "draws": 0.0, "prims": 0.0}
    var worst := 0.0
    var t0 := Time.get_ticks_usec()
    var last := t0
    while Time.get_ticks_usec() - t0 < int(secs * 1e6):
        await get_tree().process_frame
        var now := Time.get_ticks_usec()
        worst = maxf(worst, float(now - last) / 1000.0)
        last = now
        n += 1
        sum.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
        sum.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
        sum.rcpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
        sum.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        sum.draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
        sum.prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
    var frame := float(last - t0) / 1000.0 / n
    print("[FPS] %-22s fps=%5.1f frame=%5.1f worst=%6.1f proc=%5.1f phys=%5.1f render_cpu=%5.1f gpu=%5.1f draws=%5d prims=%.2fM nodes=%d people=%d" % [
            name, 1000.0 / frame, frame, worst, sum.proc / n, sum.phys / n, sum.rcpu / n, sum.gpu / n,
            sum.draws / n, sum.prims / n / 1e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), (_t.get("people") as Array).size()])

func _anims(of: Array, on: bool) -> void:
    for p in of:
        if is_instance_valid(p):
            for a: AnimationPlayer in p.find_children("*", "AnimationPlayer", true, false):
                a.active = on

func _show(of: Array, on: bool) -> void:
    for p in of:
        if is_instance_valid(p) and p.get("_mdl") is Node3D:
            (p.get("_mdl") as Node3D).visible = on

func _run() -> void:
    RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
    get_tree().root.size = Vector2i(1920, 1080)
    await _wait(12.0)
    await _measure("calm")
    if OS.get_environment("JESTS_FPS") == "raid":
        _t.get("raids").call("raid", "bits_summon")
    await _wait(20.0)
    await _measure("as it is")
    print("[FPS] twitch=", _t.get_node_or_null("TwitchEventSub") != null, " camera=", get_viewport().get_camera_3d() != null)
    var who := _bodies()
    _anims(who, false)
    await _measure("- people frozen")
    _anims(who, true)
    _show(who, false)
    await _measure("- people hidden")
    _show(who, true)
    var wl = _t.get("wildlife_node")
    if wl is Node:
        (wl as Node).process_mode = Node.PROCESS_MODE_DISABLED
        await _measure("- wildlife stopped")
        (wl as Node).process_mode = Node.PROCESS_MODE_INHERIT
    var rd: Node = _t.get("raids")
    rd.process_mode = Node.PROCESS_MODE_DISABLED
    await _measure("- raid logic off")
    rd.process_mode = Node.PROCESS_MODE_INHERIT
    await _measure("- again", 20.0)
    var by := {}
    for n: Node in _t.find_children("*", "", true, false):
        by[n.get_class()] = int(by.get(n.get_class(), 0)) + 1
    var keys := by.keys()
    keys.sort_custom(func(a, b): return by[a] > by[b])
    var line := ""
    for k in keys.slice(0, 8):
        line += "%s=%d " % [k, by[k]]
    print("[FPS] node classes: ", line)
    get_tree().quit()
