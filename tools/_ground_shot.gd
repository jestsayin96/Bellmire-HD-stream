extends SceneTree
## Water and toon grass: what they look like, and what the grass costs. -> renders/ground/
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/ground"))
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
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _save(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    img.save_png(ProjectSettings.globalize_path("res://renders/ground/%s.png" % k))
    print("[GND] ", k)

func _view(k: String, at: Vector3, off: Vector3) -> void:
    _aim = at
    _pos = at + off
    await _wait(2.0)
    await _save(k)

func _run() -> void:
    for i in 60:
        await process_frame
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 55.0
    root.get_window().size = Vector2i(1920, 1080)
    await _wait(5.0)
    var rp: PackedVector3Array = PackedVector3Array(_t.get("river_pts"))
    var bz: float = _t.get("_bridge_z")
    var near := rp[0]
    for q: Vector3 in rp:
        if absf(q.z - bz) < absf(near.z - bz):
            near = q
    await _view("water_bridge", near, Vector3(14, 12, 14))
    await _view("water_close", rp[rp.size() / 3], Vector3(5, 4, 6))
    await _view("water_wide", rp[rp.size() / 2], Vector3(0, 45, 40))
    var v = _t.get("valley")
    var biomes: Dictionary = v.biomes if v else {}
    print("[GND] biomes ", biomes.keys())
    for key: String in biomes:
        if String(key).to_lower().contains("mire") or String(key).to_lower().contains("swamp"):
            await _view("water_mire", biomes[key][0], Vector3(10, 11, 14))
    var g: Node3D = _t.get_node_or_null("ToonGrass")
    var field := Vector3(34, 0, 34)
    field.y = _t.call("height_at", field.x, field.z)
    await _view("grass_close", field, Vector3(3, 3, 5))
    await _view("grass_game", field, Vector3(0, 22, 20))
    if OS.get_environment("GND_SKIP_COST") != "":
        quit()
        return
    # cost: alternate many short spells and take the median frame, so town hitches and drift wash out
    _aim = field
    _pos = field + Vector3(0, 14, 14)
    var got := {"off": [], "on022": [], "on030": []}
    for r in 8:
        for ph: String in (["off", "on022", "on030"] if r % 2 == 0 else ["on030", "on022", "off"]):
            g.visible = ph != "off"
            (g.get_child(0, true) as Node3D).visible = ph != "off"
            if ph != "off":
                g.set("spacing", 0.30 if ph == "on030" else 0.22)
            await _wait(1.0)
            var t0 := Time.get_ticks_msec()
            var last := Time.get_ticks_usec()
            while Time.get_ticks_msec() - t0 < 4000:
                await process_frame
                var now := Time.get_ticks_usec()
                got[ph].append((now - last) / 1000.0)
                last = now
    for ph: String in got:
        var l: Array = got[ph]
        l.sort()
        print("[GND-MED] ", ph, " median frame ms=", snappedf(l[l.size() / 2], 0.01), " p25=", snappedf(l[l.size() / 4], 0.01), " p75=", snappedf(l[l.size() * 3 / 4], 0.01), " frames=", l.size())
    quit()
